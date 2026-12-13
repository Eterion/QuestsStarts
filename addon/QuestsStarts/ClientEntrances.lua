local _,ns=...
-- Client map facts supplement missing provider locations in a session-only
-- view. Never write these back into QuestieDB or the consumer's quest index.
local cache={}
local discovered={}
local identity,catalogue,journalAPI,poiAPI
local empty={}
ns.ClientEntranceRevision=0

function ns.InvalidateClientEntrances()
    cache={}
    discovered={}
    ns.ClientEntranceRevision=ns.ClientEntranceRevision+1
end

local function call(fn,...)
    if type(fn)~='function' then return end
    local ok,value=pcall(fn,...)
    if ok then return value end
end
local function normalized(name)
    return type(name)=='string' and name:lower():match('^%s*(.-)%s*$'):gsub('%s+',' ') or nil
end
local function add(index,key,id)
    if key==nil or key=='' or key==0 then return end
    if index[key]==nil then index[key]=id
    elseif index[key]~=id then index[key]=false end -- Ambiguous identities cannot place a pin.
end
local function zoneMap(mapID,data)
    if not mapID then return false end
    local info=C_Map and call(C_Map.GetMapInfo,mapID)
    if info and type(info.mapType)=='number' then
        return info.mapType>=3 and info.mapType~=4 -- Zone/micro maps, never world/continents/instances.
    end
    -- If map metadata is unavailable, only query a recorded outdoor parent.
    for _,definition in pairs(ns.DungeonMaps or {}) do if definition.parent==mapID then return true end end
    for _,dungeon in pairs(data.dungeons or {}) do if dungeon.parent==mapID then return true end end
    return false
end
local function readMap(mapID,data)
    if cache[mapID] then return cache[mapID] end
    local result={}
    cache[mapID]=result
    if not zoneMap(mapID,data) then return result end
    local names,journals,journalByDungeon={},{},{}
    local ej=C_EncounterJournal
    for id,definition in pairs(ns.DungeonMaps or {}) do
        local dungeon=data.dungeons and data.dungeons[id]
        if not dungeon or #(dungeon.entrances or {})==0 then
            add(names,normalized(definition.name),id)
            if dungeon then add(names,normalized(dungeon.name),id) end
            local journal=ej and call(ej.GetInstanceForGameMap,definition.instanceID)
            if type(journal)=='number' and journal>0 then
                add(journals,journal,id)
                journalByDungeon[id]=journal
                add(names,normalized(call(EJ_GetInstanceInfo,journal)),id)
            end
        end
    end
    local seen={}
    local function accept(info)
        if type(info)~='table' or info.isPrimaryMapForPOI==false then return end
        local byJournal=journals[info.journalInstanceID]
        if byJournal==false then return end
        local id=byJournal or names[normalized(info.name)]
        if not id then return end
        if info.journalInstanceID and info.journalInstanceID>0 and journalByDungeon[id]
            and journalByDungeon[id]~=info.journalInstanceID then return end
        local position=info.position
        if type(position)~='table' and type(position)~='userdata' then return end
        local x,y
        if position and type(position.GetXY)=='function' then x,y=position:GetXY()
        elseif type(position)=='table' then x,y=position.x,position.y end
        if issecretvalue and (issecretvalue(x) or issecretvalue(y)) then return end
        if type(x)~='number' or type(y)~='number' or not (x>=0 and x<=1 and y>=0 and y<=1) then return end
        local key=('%d:%.6f:%.6f'):format(id,x,y)
        if seen[key] then return end
        seen[key]=true
        local locations=result[id] or {};result[id]=locations
        local location={mapID=mapID,x=x,y=y,source='client',areaPoiID=info.areaPoiID}
        locations[#locations+1]=location
        local all=discovered[id] or {};discovered[id]=all
        all[#all+1]=location
    end
    local records=ej and call(ej.GetDungeonEntrancesForMap,mapID)
    if type(records)=='table' then for _,info in ipairs(records) do accept(info) end end
    local poi=C_AreaPoiInfo
    local ids=poi and call(poi.GetAreaPOIForMap,mapID)
    if type(ids)=='table' then
        for _,id in ipairs(ids) do accept(call(poi.GetAreaPOIInfo,mapID,id)) end
    end
    return result
end

function ns.GetDungeonEntranceLocations(id,data,mapID)
    local dungeon=data.dungeons and data.dungeons[id]
    if dungeon and #(dungeon.entrances or {})>0 then return dungeon.entrances end
    local definition=ns.DungeonMaps and ns.DungeonMaps[id]
    if not definition then return empty end
    local currentJournal=C_EncounterJournal and C_EncounterJournal.GetDungeonEntrancesForMap
    local currentPOI=C_AreaPoiInfo and C_AreaPoiInfo.GetAreaPOIForMap
    if identity~=data or catalogue~=ns.DungeonMaps or journalAPI~=currentJournal or poiAPI~=currentPOI then
        ns.InvalidateClientEntrances()
        identity,catalogue,journalAPI,poiAPI=data,ns.DungeonMaps,currentJournal,currentPOI
    end
    local parent=dungeon and dungeon.parent or definition.parent
    -- Prefer the requested zone; native client facts may correct the catalogue's
    -- broad parent association without modifying its source metadata.
    if mapID and zoneMap(mapID,data) then
        readMap(mapID,data)
    end
    if parent and parent~=mapID then readMap(parent,data) end
    return discovered[id] or empty
end
