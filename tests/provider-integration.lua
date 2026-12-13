-- Run from the selected released provider's source checkout, with its emulator.
local root,mode,classFile,classID=assert(arg[1]),assert(arg[2]),assert(arg[3]),tonumber(arg[4])
local client=dofile('emulator/client.lua')
client.install({expansion='Forever',faction='Horde',raceName='Undead',raceFile='Scourge',raceId=5,classFile=classFile,classId=classID})
local emulator=dofile('emulator/metadata.lua')
local packageRoot=root..'/work/QuestieDB-provider-package/QuestieDB'
local toc=mode=='baked' and packageRoot..'/QuestieDB_Forever.toc' or 'QuestieDB.toc'
if mode=='baked' then
    local handle,header=emulator.load(toc,'QuestieDB')
    handle.map.Version=header.Version -- Official emulator normally exposes storage keys only.
end
local db=emulator.loadAddon(toc,'QuestieDB',mode=='baked' and packageRoot or nil)
assert(db.RequireContract(4))
local ns={}
for _,file in ipairs({'DungeonMapData.lua','ItemSources.lua','QuestieData.lua','Events.lua','Eligibility.lua'}) do
    assert(loadfile(root..'/addon/QuestsStarts/'..file))('QuestsStarts',ns)
end
local checks=0
local function check(ok,message)checks=checks+1 assert(ok,message)end
local ticks,scheduled=0,{}
C_Timer={After=function(_,fn)scheduled[#scheduled+1]=fn end}
debugprofilestop=function()ticks=ticks+1 return ticks end
local ready=0
ns.StartQuestieData(function()ready=ready+1 end)
check(not ns.Data and ready==0,'indexing must not run synchronously or expose partial data')
local batches=0
while #scheduled>0 do local fn=table.remove(scheduled,1)fn() batches=batches+1 assert(batches<100000) end
check(ready==1 and batches>1,'indexing yields and publishes exactly once')
local data=assert(ns.Data)
local zone=db.Support.Get('ZoneDB')
local mapIDs=assert(loadstring(zone.private.areaIdToUiMapId))()
for area,id in pairs(assert(loadstring(zone.private.areaIdToUiMapIdOverride))()) do mapIDs[area]=id end
local indexed=0
for id in pairs(ns.DungeonMaps) do
    local source=zone.private.dungeons[id]
    if source then
        indexed=indexed+1
        local dungeon=data.dungeons[id]
        check(dungeon and dungeon.name==source[1],'every rendered provider dungeon must be indexed: '..id)
        local entranceCount=0
        for _,location in ipairs(source[4] or {}) do
            local mapID=mapIDs[location[1]]
            if mapID and mapID>0 then
                entranceCount=entranceCount+1
                local found=false
                for _,entrance in ipairs(dungeon.entrances) do
                    if entrance.mapID==mapID and entrance.x==location[2]/100 and entrance.y==location[3]/100 then found=true end
                end
                check(found,'provider entrance must reach the rendered dungeon index: '..id)
            end
        end
        check(#dungeon.entrances==entranceCount,'no missing or invented provider entrances: '..id)
    end
end
check(indexed>21,'the retired 21-dungeon gate must not return')
check(data.revision=='1.1.7' or mode=='source','released provider version is retained for diagnostics')
local fields={'name','requiredClasses','requiredRaces','requiredLevel','preQuestSingle','preQuestGroup','parentQuest','requiredSkill'}
local serialize=dofile(root..'/tools/serialize.lua')
local function same(a,b)return serialize({a})==serialize({b})end
for id,q in pairs(data.quests) do
    for _,field in ipairs(fields) do
        local expected=db.Quest.Get(id,field)
        if expected==0 or type(expected)=='table' and not next(expected) then expected=nil end
        check(same(q[field],expected),'provider fact changed: '..id..' '..field)
    end
    check(q.sourceUnverified==nil,'no local quarantine flags')
end
for mapID,starters in pairs(data.maps) do
    for _,starter in ipairs(starters) do
        check(starter.mapID==mapID and starter.x>=0 and starter.x<=1 and starter.y>=0 and starter.y<=1,'valid map projection')
        for _,id in ipairs(starter.quests) do check(data.quests[id]~=nil,'starter references a readable quest') end
    end
end
for _,id in ipairs({78124,79624,78132,78270,96395,96403}) do
    if data.quests[id] then
        for _,field in ipairs({'requiredClasses','requiredRaces'}) do
            local value=db.Quest.Get(id,field)
            check((data.quests[id][field] or 0)==value,'retired override must not replace provider restriction')
        end
    end
end
if mode=='baked' and classFile=='PRIEST' then
    local f=assert(io.open(root..'/work/provider-tests/Priest.lua','wb'))
    f:write('return '..serialize(data)..'\n')f:close()
end
-- Fail clearly without a provider; never silently resurrect a bundled snapshot.
ns.Data=nil LibQuestieDB=nil
ns.StartQuestieData(function()error('missing provider initialized')end)
check(ns.Data==nil and ns.DataError~=nil,'missing provider fails explicitly')
LibQuestieDB={RequireContract=function()return false,'incompatible test provider' end}
ns.StartQuestieData(function()error('incompatible provider initialized')end)
check(ns.Data==nil and ns.DataError~=nil,'incompatible provider fails explicitly')
print(mode..' '..classFile..': '..checks..' provider integration checks; '..batches..' scheduled batches')
