"""Assemble independently editable art layers; generated painting stays untouched.
Run with PYTHONPATH=work/art-python from the repository root.
"""
from pathlib import Path
from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops, ImageEnhance
import numpy as np
import cv2
import json, io, zipfile, xml.etree.ElementTree as ET, hashlib, sys

ROOT=Path(__file__).resolve().parents[2]
OUT=Path(__file__).resolve().parent
SIZE=(1536,1024)
layers=[]
def add(name,image,visible=True,opacity=1.0,mode='svg:src-over'):
    image=image.convert('RGBA')
    assert image.size==SIZE
    layers.append(dict(name=name,image=image,visible=visible,opacity=opacity,mode=mode))
    return image
def blank():return Image.new('RGBA',SIZE)
def png(im):
    b=io.BytesIO(); im.save(b,format='PNG');return b.getvalue()
def composite(items):
    result=blank()
    for layer in items:
        if not layer['visible']:continue
        src=layer['image'].copy()
        src.putalpha(src.getchannel('A').point(lambda a:round(a*layer['opacity'])))
        if layer['mode']=='svg:multiply':
            rgb=ImageChops.multiply(result.convert('RGB'),src.convert('RGB'))
            src=rgb.convert('RGBA');src.putalpha(layer['image'].getchannel('A').point(lambda a:round(a*layer['opacity'])))
        result=Image.alpha_composite(result,src)
    return result

paper=add('01 Parchment substrate',Image.open(OUT/'01-parchment.png'))
decor=Image.open(OUT/'03-banner-and-architecture-sketches.png').convert('RGBA').resize(SIZE,Image.Resampling.LANCZOS)
def decoration(box):
    im=blank();im.paste(decor.crop(box),box[:2]);return im
add('02 Rough Lordaeron gate architecture study',decoration((0,180,435,910)),opacity=.82)
add('03 Rough broken turret study',decoration((1160,350,1536,920)),opacity=.82)
floor=Image.open(OUT/'02-full-floor-material-pass.png').convert('RGBA').resize(SIZE,Image.Resampling.LANCZOS)
arr=np.asarray(floor);smooth=np.asarray(floor.filter(ImageFilter.GaussianBlur(3)))
# Remove the generated broad translucent halo outside the actual city.
outer=Image.fromarray(((arr[:,:,3]>245)*255).astype('uint8')).filter(ImageFilter.MedianFilter(3))
outer=outer.filter(ImageFilter.GaussianBlur(.6))
floor.putalpha(ImageChops.multiply(floor.getchannel('A'),outer))
ground=((smooth[:,:,0]>170)&(smooth[:,:,1]>146)&(smooth[:,:,2]>103)&(smooth[:,:,3]>245))
# Reuse the independently reviewed geometric mask rather than thresholding the
# new painting's darker texture into speckled islands.
binary=Image.open(OUT/'references/registered-walkable-ground.png').convert('L').point(lambda a:255 if a>110 else 0).filter(ImageFilter.MedianFilter(3))
# The ground is an editable material layer, replacing the unwanted marbling.
# Its grain comes from our independently generated parchment, not native map pixels.
gray=paper.convert('L');lum=np.asarray(gray).astype(float)
low=np.asarray(gray.filter(ImageFilter.GaussianBlur(14))).astype(float)
broad=np.asarray(gray.filter(ImageFilter.GaussianBlur(80))).astype(float)
material=(lum-low)*.60+(low-broad)*.35
rgb=np.clip(np.array([184,166,129])+material[:,:,None],0,255).astype('uint8')
ground_art=Image.fromarray(rgb).convert('RGBA');ground_art.putalpha(binary)
add('04 Quiet khaki vellum ground - isolated material',ground_art)
water=((arr[:,:,0]<arr[:,:,1]*1.02)&(arr[:,:,2]>arr[:,:,0]*.8)&(arr[:,:,3]>245))
watermask=Image.fromarray((water*255).astype('uint8')).filter(ImageFilter.MedianFilter(3))
architecture=floor.copy();architecture.putalpha(ImageChops.multiply(floor.getchannel('A'),ImageChops.invert(ImageChops.lighter(binary,watermask))))
add('05 Matte architectural ink and footprints',architecture)
water_art=floor.copy();water_art.putalpha(ImageChops.multiply(floor.getchannel('A'),watermask))
add('06 Slate canals and pools',water_art)
distance=cv2.distanceTransform((np.asarray(binary)>200).astype('uint8'),cv2.DIST_L2,5)
shade=np.where(distance>0,70*np.exp(-distance/5.0),0)
shadow_alpha=Image.fromarray(shade.astype('uint8')).filter(ImageFilter.GaussianBlur(.7))
shadow_alpha=ImageChops.multiply(shadow_alpha,binary)
shadow=Image.new('RGBA',SIZE,(65,43,22,0));shadow.putalpha(shadow_alpha)
add('07 Ground recesses and tight-passage shadows',shadow)
banner=decoration((370,0,1180,155))
banner_arr=np.array(banner).copy();banner_arr[:,:,:3]=np.clip(banner_arr[:,:,:3]*np.array([.84,.78,.66]),0,255).astype('uint8')
add('08 Worn matte title ribbon',Image.fromarray(banner_arr))
face=OUT/'references/FrizQT.ttf'
font=ImageFont.truetype(str(face),42)
title=blank();draw=ImageDraw.Draw(title)
text='RUINS OF LORDAERON';tracking=3
width=sum(draw.textlength(c,font=font) for c in text)+tracking*(len(text)-1)
x=(1536-width)/2
for c in text:
    draw.text((x+1.5,73),c,font=font,anchor='lm',fill=(87,55,20,225))
    draw.text((x,71),c,font=font,anchor='lm',fill=(224,181,61,255),stroke_width=1,stroke_fill=(110,75,25,240))
    x+=draw.textlength(c,font=font)+tracking
add('09 Native Friz title lettering',title)
composite(layers).save(OUT/'04-foundation-review.png')
mask=binary.filter(ImageFilter.GaussianBlur(.7));mask.save(OUT/'Walkable-ground-mask.png')
registration=json.loads((OUT/'encounter-registration.json').read_text())
encounters={row['name'].replace('’',"'"):row for row in registration['encounters']}
encounters['Rare captain patrol']={'name':'Rare captain patrol','master':[774,308],
    'source':'Representative north-court patrol point from existing surface reference; not an exact spawn'}
# Boss numbers in an atlas indicate an encounter area, not an exact NPC spawn.
# Keep the skull on neighboring walkable ground when a label lands on a prop.
walk=np.asarray(binary)>200
for row in encounters.values():
    row['sourceMaster']=list(row['master'])
    x,y=[round(v) for v in row['master']]
    candidates=[]
    for dy in range(-24,25):
        for dx in range(-24,25):
            if walk[y+dy,x+dx]:candidates.append((dx*dx+dy*dy,x+dx,y+dy))
    if candidates:
        _,x,y=min(candidates);row['master']=[x,y]
zones=[
    ('Witherfang',(118,181,99),[(1002,346),(1064,343),(1073,385),(1066,445),(1078,491),(1060,534),(1008,529),(1005,479),(1014,440),(1002,401)]),
    ('Bjork',(107,131,183),[(504,308),(563,296),(610,318),(668,340),(678,373),(647,410),(580,416),(529,397),(501,354)]),
    ('The Abandoned',(173,112,180),[(507,521),(565,508),(615,517),(655,546),(657,599),(624,636),(562,629),(516,604),(498,566)]),
    ('Viktor the Vile',(185,104,87),[(490,673),(548,648),(608,658),(653,697),(669,754),(641,802),(570,832),(521,792),(496,739)]),
    ("Rath'mael",(96,172,144),[(630,592),(676,594),(712,619),(746,649),(745,691),(718,726),(665,730),(624,702),(606,657)]),
    ('The Baron',(214,168,67),[(829,636),(884,630),(940,658),(970,705),(956,756),(925,797),(864,790),(821,751),(806,698)]),
    ('Rare captain patrol',(168,109,146),[(733,236),(769,223),(809,235),(819,282),(812,322),(784,338),(746,323),(731,283)]),
]
# Each wash is a tinted copy of the actual floor lightness, not flat paint.
# Alpha therefore mixes two equally textured images instead of erasing grain.
base_rgb=np.asarray(composite(layers).convert('RGB')).astype(float)
luma_weights=np.array([.299,.587,.114])
base_luma=base_rgb@luma_weights
wash_metrics=[]
for name,color,points in zones:
    alpha=Image.new('L',SIZE); ImageDraw.Draw(alpha).polygon(points,fill=80 if name=='Rare captain patrol' else 140)
    alpha=alpha.filter(ImageFilter.GaussianBlur(9))
    alpha=ImageChops.multiply(alpha,mask)
    xy=encounters[name]['master']
    # A softer center leaves the floor and the small native skull legible.
    center=Image.new('L',SIZE); ImageDraw.Draw(center).ellipse((xy[0]-18,xy[1]-18,xy[0]+18,xy[1]+18),fill=50)
    alpha=ImageChops.subtract(alpha,center.filter(ImageFilter.GaussianBlur(9)))
    pigment=np.array(color,dtype=float)
    # Keep 97% of the floor's luminance and ALL of its luminance variation.
    # This avoids the opaque candy-colored airbrush patches of v3.
    tinted=np.clip(base_luma[:,:,None]*.97*(pigment/(pigment@luma_weights)),0,255)
    wash=Image.fromarray(tinted.astype('uint8')).convert('RGBA');wash.putalpha(alpha)
    add('Textured encounter tint - '+name,wash)
    active=np.asarray(alpha)>40
    if active.any():
        ratio=np.median((tinted@luma_weights)[active]/base_luma[active])
        wash_metrics.append({'name':name,'medianTintLuminanceRatio':round(float(ratio),4)})
composite(layers).save(OUT/'05-encounter-washes-review.png')

skull=Image.open(OUT/'references/native-skull.png').convert('RGBA').resize((38,44),Image.Resampling.LANCZOS)
for name,_,_ in zones:
    xy=encounters[name]['master'];im=blank()
    im.alpha_composite(skull,(round(xy[0]-skull.width/2),round(xy[1]-skull.height/2)))
    add('Native skull - '+name,im)
# Existing surface reference places the instance portal in the NE entry hall.
# It is a single portal usable in both directions, not a second invented exit.
portal_xy=(886,280)
portal=Image.open(OUT/'references/native-portal.png').convert('RGBA').resize((41,41),Image.Resampling.LANCZOS)
im=blank();im.alpha_composite(portal,(portal_xy[0]-20,portal_xy[1]-20))
add('Instance entrance and exit - NE hall',im)
# Native-style dark names with a narrow glyph-shaped parchment edge.
# No backing rectangle or filled label strip.
font=ImageFont.truetype(str(face),20)
labels=blank();draw=ImageDraw.Draw(labels)
for text,xy,anchor in [
    ('MARKET STREET',(420,450),'rm'),
    ("KING'S ALLEY",(1140,452),'lm'),
    ('LORDAERON\nGRAVEYARD',(425,767),'rm'),
    ('LORDAMERE OVERLOOK',(780,985),'mm'),
]:
    draw.multiline_text(xy,text,font=font,fill=(42,29,13,255),anchor=anchor,align='center',spacing=2)
glyph_alpha=labels.getchannel('A')
halo_alpha=glyph_alpha.filter(ImageFilter.MaxFilter(3)).filter(ImageFilter.GaussianBlur(.35)).point(lambda a:round(a*.82))
halo=Image.new('RGBA',SIZE,(211,180,116,0));halo.putalpha(halo_alpha)
add('Area names - narrow glyph edge',halo)
add('Area names - dark ink',labels)
add('REFERENCE - walkable ground mask',mask.convert('RGBA'),visible=False)
add('REFERENCE - registered client tiles',Image.open(OUT/'references/registered-client.png'),visible=False)
final=composite(layers)
final.save(OUT/'Surface-master.png')
native=final.convert('RGB').resize((1003,668),Image.Resampling.LANCZOS)
native.save(OUT/'Surface-native.png')
padded=Image.new('RGB',(1024,768));padded.paste(native,(0,0));padded.save(OUT/'Surface-padded.png')
thumb=final.copy();thumb.thumbnail((256,256))
tree=ET.Element('image',{'version':'0.0.3','w':'1536','h':'1024','name':'Ruins of Lordaeron - layered rebuild v5'})
stack=ET.SubElement(tree,'stack')
with zipfile.ZipFile(OUT/'Surface.ora','w') as z:
    z.writestr('mimetype','image/openraster',compress_type=zipfile.ZIP_STORED)
    for index,layer in reversed(list(enumerate(layers))):
        path=f'data/layer{index:02}.png'
        ET.SubElement(stack,'layer',{'name':layer['name'],'src':path,'x':'0','y':'0','opacity':str(layer['opacity']),'visibility':'visible' if layer['visible'] else 'hidden','composite-op':layer['mode']})
        z.writestr(path,png(layer['image']),compress_type=zipfile.ZIP_DEFLATED)
    z.writestr('stack.xml',ET.tostring(tree,encoding='utf-8'))
    z.writestr('mergedimage.png',png(final),compress_type=zipfile.ZIP_DEFLATED)
    z.writestr('Thumbnails/thumbnail.png',png(thumb))
metadata={'master':SIZE,'native':[1003,668],'layers':[dict(name=x['name'],visible=x['visible'],opacity=x['opacity'],mode=x['mode']) for x in layers],
          'washMetrics':wash_metrics,'registration':registration,'encounters':list(encounters.values()),'portal':{'master':portal_xy,'source':'Existing registered surface portal reference; needs in-game confirmation'},
          'notes':['V5: complete foundation repaint, isolated vellum ground, matte architecture, separate water, Friz lettering, blank ribbon and source-based architecture studies.','No Atlas or Reyes image pixels are included. Atlas was used only to compare geography and encounter marker locations.','Encounter placements are approximate reference locations; not live spawn measurements.']}
(OUT/'production.json').write_text(json.dumps(metadata,indent=2),encoding='utf8')
if '--export' in sys.argv:
    target=ROOT/'addon/QuestsStarts/Maps/RuinsOfLordaeron'
    hashes={}
    for index in range(12):
        x,y=(index%4)*256,(index//4)*256
        tile=padded.crop((x,y,x+256,y+256))
        path=target/f'Surface_{index+1}.tga'
        tile.save(path,format='TGA')
        raw=path.read_bytes();assert raw[2]==2 and raw[16]==24,'Expected uncompressed 24-bit TGA'
        assert Image.open(path).convert('RGB').tobytes()==tile.tobytes()
        hashes[path.name]=hashlib.sha256(raw).hexdigest()
    restored=Image.new('RGB',(1024,768))
    for index in range(12):restored.paste(Image.open(target/f'Surface_{index+1}.tga'),((index%4)*256,(index//4)*256))
    assert restored.tobytes()==padded.tobytes(),'Export differs from padded preview'
    (OUT/'export-sha256.json').write_text(json.dumps(hashes,indent=2))
    print('Exported and pixel-verified 12 uncompressed 24-bit game tiles.')
print(f'Built {len(layers)} editable layers and native-size review.')
