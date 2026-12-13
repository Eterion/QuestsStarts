"""Build the independently editable Excavation Site map and verified game tiles.
Run from repo root with PYTHONPATH=work/art-python; --export writes addon tiles.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import numpy as np
import json,io,zipfile,xml.etree.ElementTree as ET,hashlib,sys

OUT=Path(__file__).resolve().parent
ROOT=OUT.parents[1]
SIZE=(1536,1024)
layers=[]
def blank():return Image.new('RGBA',SIZE)
def add(name,im,visible=True,opacity=1.):
    im=im.convert('RGBA');assert im.size==SIZE
    layers.append(dict(name=name,image=im,visible=visible,opacity=opacity));return im
def composite():
    result=blank()
    for layer in layers:
        if not layer['visible']:continue
        src=layer['image'].copy();src.putalpha(src.getchannel('A').point(lambda a:round(a*layer['opacity'])))
        result=Image.alpha_composite(result,src)
    return result
def png(im):
    b=io.BytesIO();im.save(b,format='PNG');return b.getvalue()
def T(point):return (round(60+point[0]*1.15),round(200+point[1]*1.15))

registration=json.loads((OUT/'references/encounter-registration.json').read_text())
paper=add('01 Quiet aged parchment',Image.open(OUT/'01-parchment.png').resize(SIZE,Image.Resampling.LANCZOS))
decor=Image.open(OUT/'03-ribbon-and-fossil-study.png').convert('RGBA').resize(SIZE,Image.Resampling.LANCZOS)
def decoration(box):
    im=blank();im.paste(decor.crop(box),box[:2]);return im
add('02 Rough raptor fossil margin study',decoration((900,700,1536,1024)),opacity=.76)
paint=Image.open(OUT/'02-terrain-paint.png').convert('RGBA').resize(SIZE,Image.Resampling.LANCZOS)
mask=Image.open(OUT/'references/traced-playable-mask.png').convert('L')
watermask=Image.open(OUT/'references/traced-water-mask.png').convert('L')
# Explicit source-derived domain removes the generated broad outer halo.
domain=Image.new('L',SIZE);ImageDraw.Draw(domain).polygon([T(p) for p in registration['terrainTrace']['playable']],fill=255)
domain=domain.filter(ImageFilter.MaxFilter(91)).filter(ImageFilter.GaussianBlur(.8))
paint.putalpha(ImageChops.multiply(paint.getchannel('A'),domain))
props=Image.new('L',SIZE);pd=ImageDraw.Draw(props)
for x,y,w,h in [(497,411,38,9),(491,465,9,34),(510,407,9,15),(365,402,17,14),(240,301,20,20)]:
    pd.rectangle((*T((x-3,y-3)),*T((x+w+3,y+h+3))),fill=255)
groundmask=ImageChops.subtract(ImageChops.subtract(mask,watermask),props)
def painted_part(name,part):
    im=paint.copy();im.putalpha(ImageChops.multiply(paint.getchannel('A'),part));add(name,im)
painted_part('03 Continuous pale valley ground',groundmask)
painted_part('04 Slate marsh and island shore',watermask)
painted_part('05 Recessed cliffs and central rock mass',ImageChops.invert(mask))
painted_part('06 Small excavation camp and ruin marks',props)
banner=decoration((370,0,1170,175));ba=np.array(banner).copy()
ba[:,:,:3]=np.clip(ba[:,:,:3]*np.array([.89,.85,.76]),0,255).astype('uint8')
add('07 Worn two-line title ribbon',Image.fromarray(ba))
face=str(OUT/'references/FrizQT.ttf')
title=blank();d=ImageDraw.Draw(title)
for text,size,y,tracking in [('EXCAVATION SITE',42,71,2.5),('WETLANDS',30,135,2)]:
    f=ImageFont.truetype(face,size)
    width=sum(d.textlength(c,font=f) for c in text)+tracking*(len(text)-1);x=(1536-width)/2
    for c in text:
        d.text((x+1.5,y+2),c,font=f,anchor='lm',fill=(74,48,16,240))
        d.text((x,y),c,font=f,anchor='lm',fill=(222,180,64,255),stroke_width=1,stroke_fill=(116,78,25,220))
        x+=d.textlength(c,font=f)+tracking
add('08 Game-font title lettering',title)
composite().save(OUT/'04-foundation-review.png')

walk=ImageChops.subtract(mask,props).filter(ImageFilter.MinFilter(5))
walk.save(OUT/'Walkable-ground-mask.png')
encounters={r['name']:r for r in registration['markers'] if r['name']!='Instance entrance'}
zones=[
 ('Saltspine',(120,140,174),[(645,192),(707,188),(757,220),(759,268),(726,290),(675,277),(650,244)]),
 ('Shadetooth',(180,116,103),[(425,276),(482,279),(524,298),(519,330),(482,352),(432,344),(410,310)]),
 ('Highland Horror',(133,159,96),[(228,250),(268,248),(292,271),(295,305),(259,326),(222,303),(213,277)]),
 ('Relic Guardian',(204,169,77),[(435,409),(486,401),(535,424),(544,464),(511,493),(458,483),(433,451)]),
]
base=np.asarray(composite().convert('RGB')).astype(float)
weights=np.array([.299,.587,.114]);luma=base@weights
wash_metrics=[]
for name,color,points in zones:
    alpha=Image.new('L',SIZE);ImageDraw.Draw(alpha).polygon([T(p) for p in points],fill=90 if name=='Highland Horror' else 120)
    alpha=alpha.filter(ImageFilter.GaussianBlur(11));alpha=ImageChops.multiply(alpha,walk)
    x,y=encounters[name]['master']
    center=Image.new('L',SIZE);ImageDraw.Draw(center).ellipse((x-14,y-14,x+14,y+14),fill=25)
    alpha=ImageChops.subtract(alpha,center.filter(ImageFilter.GaussianBlur(6)))
    color=np.array(color,dtype=float);tinted=np.clip(luma[:,:,None]*.97*(color/(color@weights)),0,255)
    im=Image.fromarray(tinted.astype('uint8')).convert('RGBA');im.putalpha(alpha)
    add('Encounter pigment - '+name,im)
    assert not np.any((np.asarray(alpha)>0)&(np.asarray(walk)==0))
    active=np.asarray(alpha)>40
    wash_metrics.append({'name':name,'medianTintLuminanceRatio':round(float(np.median((tinted@weights)[active]/luma[active])),4)})
composite().save(OUT/'05-encounter-washes-review.png')
skull=Image.open(OUT/'references/native-skull.png').convert('RGBA').resize((38,44),Image.Resampling.LANCZOS)
for name,_,_ in zones:
    x,y=map(round,encounters[name]['master']);assert mask.getpixel((x,y))>0
    im=blank();im.alpha_composite(skull,(x-19,y-22));add('Native encounter skull - '+name,im)
entrance=next(r for r in registration['markers'] if r['name']=='Instance entrance')
x,y=map(round,entrance['master']);portal=Image.open(OUT/'references/native-portal.png').convert('RGBA').resize((41,41),Image.Resampling.LANCZOS)
im=blank();im.alpha_composite(portal,(x-20,y-20));add('Native entrance and exit portal',im)
labels=blank();d=ImageDraw.Draw(labels);f=ImageFont.truetype(face,20)
for text,xy in [('LOST MARSH',(892,363)),("STALKER'S THICKET",(545,430)),('LOST DIG SITE',(230,754)),('SITE OF THE GUARDIAN',(694,842))]:
    d.text(xy,text,font=f,fill=(49,36,18,255),anchor='mm')
halo=Image.new('RGBA',SIZE,(209,180,120,0));halo.putalpha(labels.getchannel('A').filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(.4)).point(lambda a:round(a*.8)))
add('Area names - restrained glyph edging',halo);add('Area names - dark game-font lettering',labels)
add('REFERENCE - playable ground and shallow marsh mask',walk.convert('RGBA'),visible=False)
add('REFERENCE - registered client minimap',Image.open(OUT/'references/registered-client.png'),visible=False)
add('REFERENCE - measured topology guide',Image.open(OUT/'references/layout-guide.png'),visible=False)
final=composite();final.save(OUT/'Wetlands-master.png')
native=final.convert('RGB').resize((1003,668),Image.Resampling.LANCZOS);native.save(OUT/'Wetlands-native.png')
padded=Image.new('RGB',(1024,768));padded.paste(native,(0,0));padded.save(OUT/'Wetlands-padded.png')
root=ET.Element('image',version='0.0.3',w='1536',h='1024',name='Excavation Site Wetlands - layered v1');stack=ET.SubElement(root,'stack')
with zipfile.ZipFile(OUT/'Wetlands.ora','w') as z:
    z.writestr('mimetype','image/openraster',compress_type=zipfile.ZIP_STORED)
    for i,layer in reversed(list(enumerate(layers))):
        src=f'data/layer{i:02}.png';z.writestr(src,png(layer['image']),compress_type=zipfile.ZIP_DEFLATED)
        ET.SubElement(stack,'layer',name=layer['name'],src=src,x='0',y='0',opacity=str(layer['opacity']),visibility='visible' if layer['visible'] else 'hidden',**{'composite-op':'svg:src-over'})
    z.writestr('stack.xml',ET.tostring(root));z.writestr('mergedimage.png',png(final))
    thumb=final.copy();thumb.thumbnail((256,256));z.writestr('Thumbnails/thumbnail.png',png(thumb))
metadata={'master':SIZE,'native':[1003,668],'layers':[dict(name=l['name'],visible=l['visible'],opacity=l['opacity']) for l in layers],
 'registration':registration,'washMetrics':wash_metrics,'placementLimit':'Projected external reference locations, not live spawn measurements. Terrain is a simplified map-scale client trace.'}
(OUT/'production.json').write_text(json.dumps(metadata,indent=2))
if '--export' in sys.argv:
    dest=ROOT/'addon/QuestsStarts/Maps/ExcavationSite';dest.mkdir(exist_ok=True)
    hashes={};restored=Image.new('RGB',(1024,768))
    for i in range(12):
        x,y=(i%4)*256,(i//4)*256;tile=padded.crop((x,y,x+256,y+256));path=dest/f'Wetlands_{i+1}.tga';tile.save(path,format='TGA')
        raw=path.read_bytes();assert raw[2]==2 and raw[16]==24
        decoded=Image.open(path).convert('RGB');assert decoded.tobytes()==tile.tobytes();restored.paste(decoded,(x,y))
        hashes[path.name]=hashlib.sha256(raw).hexdigest()
    assert restored.tobytes()==padded.tobytes()
    (OUT/'export-sha256.json').write_text(json.dumps(hashes,indent=2))
    print('Exported and pixel-verified twelve uncompressed 24-bit game tiles.')
print(f'Built {len(layers)} editable layers, four encounters, one shared portal.')
