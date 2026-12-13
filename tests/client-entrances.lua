return function(ns,check)
    local oldData,oldCatalogue,oldSettings=ns.Data,ns.DungeonMaps,ns.Settings
    local oldJournal,oldPOI,oldInstanceInfo,oldMap=C_EncounterJournal,C_AreaPoiInfo,EJ_GetInstanceInfo,C_Map
    local providerLocations={{mapID=1434,x=.1,y=.2}}
    local data={dungeons={[1]={name='Known',parent=1434,entrances=providerLocations,quests={}}},quests={}}
    ns.Data=data
    ns.DungeonMaps={
        [1]={instanceID=1001,name='Known',parent=1434},
        [2]={instanceID=1002,name='The Drowned City',parent=1434,levelLow=35,levelHigh=40},
        [3]={instanceID=1003,name='Other Missing',parent=1434},
        [4]={instanceID=1004,name='Unavailable',parent=1434},
    }
    ns.Settings={showEntrances=true}
    C_Map={GetMapInfo=function(id)return {mapType=id==1415 and 2 or 3}end}
    local calls=0
    local records={
        {name='Localized client name',journalInstanceID=502,areaPoiID=44,position={GetXY=function()return .4,.6 end}},
        {name='Known',journalInstanceID=501,position={x=.8,y=.9}},
        {name='Unrelated landmark',position={x=.2,y=.3}},
        {name='Unavailable',position={x=2,y=.4}},
        {name='Unavailable',position=5},
        {name='Unavailable',position={x=0/0,y=.4}},
        {name='Unavailable',position={x=.5,y=.5},isPrimaryMapForPOI=false},
        {name='The Drowned City',journalInstanceID=999,position={x=.5,y=.5}},
    }
    C_EncounterJournal={
        GetInstanceForGameMap=function(id)return id-500 end,
        GetDungeonEntrancesForMap=function()calls=calls+1;return records end,
    }
    EJ_GetInstanceInfo=function(id)if id==502 then return 'Localized client name' end end
    C_AreaPoiInfo={
        GetAreaPOIForMap=function()return {44,55,66}end,
        GetAreaPOIInfo=function(_,id)
            if id==44 then return {name='The Drowned City',position={x=.4,y=.6}} end
            if id==55 then return {name='Other Missing',position={x=0,y=1}} end
        end,
    }
    local locations=ns.GetDungeonEntranceLocations(2,data,1434)
    check(#locations==1 and locations[1].x==.4 and locations[1].y==.6 and locations[1].source=='client',
        'journal identities resolve localized client entrance coordinates and deduplicate matching area POIs')
    check(ns.GetDungeonEntranceLocations(1,data,1434)==providerLocations and providerLocations[1].x==.1,
        'client fallback never replaces recorded provider entrances')
    check(#ns.GetDungeonEntranceLocations(3,data,1434)==1,'native area POIs can supply an exact-name entrance when the journal list does not')
    check(#ns.GetDungeonEntranceLocations(4,data,1434)==0,'invalid coordinates, non-primary POIs and unrelated landmarks cannot invent an entrance')
    check(calls==1,'one client query per zone serves the entire missing-dungeon catalogue')
    check(not data.dungeons[2] and #providerLocations==1,'client locations do not mutate the quest provider or create quest records')
    local player={level=40,completed=function()return false end,active=function()return false end}
    local listed=ns.ListDungeons(data,player,1434)
    local missing={}
    for _,row in ipairs(listed) do missing[row.id]=row.entranceMissing end
    check(missing[2]==false and missing[3]==false and missing[4]==true,'cards and pins agree on native entrance availability')
    local pins,removed={},0
    local map={
        RemoveAllPinsByTemplate=function()removed=removed+1 end,
        AcquirePin=function(_,template,id,x,y,ids)pins[#pins+1]={id=id,x=x,y=y,ids=ids} end,
    }
    ns.DrawDungeonEntrances(map,1434)
    local drawn={}
    for _,pin in ipairs(pins) do drawn[pin.id]=pin end
    check(drawn[1] and drawn[1].x==.1 and drawn[2] and drawn[2].x==.4 and drawn[3] and #pins==3,
        'drawing merges known provider entrances with client-only dungeons at their native zone positions')
    local oldTooltip,tooltipName=GameTooltip,nil
    GameTooltip={SetOwner=function()end,SetText=function(_,name)tooltipName=name end,AddLine=function()end,Show=function()end}
    QuestsStartsEntrancePinMixin.OnMouseEnter({dungeonID=2,dungeonIDs={2}})
    check(tooltipName=='The Drowned City','a client-only dungeon pin can display its tooltip without a provider dungeon record')
    GameTooltip=oldTooltip
    ns.DrawDungeonEntrances(map,1434)
    check(#pins==3 and removed==1,'unchanged client entrance pins remain pooled across refreshes')
    ns.DrawDungeonEntrances(map,1415)
    check(ns.lastEntranceCount==0 and #pins==3,'client fallback does not project entrances onto continent maps')
    records[1].position.GetXY=function()return .45,.65 end
    C_AreaPoiInfo.GetAreaPOIForMap=function()return {}end
    ns.InvalidateClientEntrances()
    ns.DrawDungeonEntrances(map,1434)
    check(pins[#pins].id==2 and pins[#pins].x==.45,'client POI invalidation refreshes positions and invalidates the rendered-pin cache')
    ns.Settings.showEntrances=false;ns.DrawDungeonEntrances(map,1434)
    local count=removed
    ns.DrawDungeonEntrances(map,1434)
    check(ns.lastEntranceCount==0 and removed==count,'disabled entrance filter suppresses native fallback and preserves the empty cache')
    -- If the API is present but cannot map a custom instance ID, an exact,
    -- unambiguous client POI name still supplies actual client coordinates.
    C_EncounterJournal.GetInstanceForGameMap=nil
    C_EncounterJournal.GetDungeonEntrancesForMap=function()return {}end
    C_AreaPoiInfo.GetAreaPOIForMap=function()return {44}end
    ns.InvalidateClientEntrances()
    check(#ns.GetDungeonEntranceLocations(2,data,1434)==1,'custom dungeons can resolve by exact native POI name without a journal mapping')
    ns.DungeonMaps[5]={instanceID=1005,name='The Drowned City',parent=1434}
    ns.InvalidateClientEntrances()
    check(#ns.GetDungeonEntranceLocations(2,data,1434)==0,'ambiguous names are rejected rather than attaching a marker to an arbitrary dungeon')
    C_EncounterJournal=nil;C_AreaPoiInfo=nil
    check(#ns.GetDungeonEntranceLocations(2,data,1434)==0,'unavailable client APIs leave the missing state intact')
    C_EncounterJournal={GetDungeonEntrancesForMap=function()error('not available')end}
    check(#ns.GetDungeonEntranceLocations(2,data,1434)==0,'client API failures do not break addon rendering')
    ns.Data,ns.DungeonMaps,ns.Settings=oldData,oldCatalogue,oldSettings
    C_EncounterJournal,C_AreaPoiInfo,EJ_GetInstanceInfo,C_Map=oldJournal,oldPOI,oldInstanceInfo,oldMap
    ns.InvalidateClientEntrances()
end
