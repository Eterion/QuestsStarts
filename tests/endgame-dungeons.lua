return function(ns,check)
    local originalData,originalMaps=ns.Data,ns.DungeonMaps
    local player={level=60,raceMask=16,classMask=16,completed=function()return false end,active=function()return false end}
    ns.DungeonMaps={}
    local fixture={quests={[1]={name='Other faction',requiredRaces=1}},pickups={},dungeons={
        [900001]={name='No quests',quests={},entrances={{mapID=1420,x=.2,y=.3}}},
        [900002]={name='Other faction only',quests={1},entrances={{mapID=1420,x=.4,y=.5}}},
    }}
    local entries=ns.ListDungeons(fixture,player)
    check(#entries==2 and entries[1].mapOnly and entries[2].mapOnly,
        'empty and character-ineligible quest lists must not remove dungeons from the browser')
    check(#ns.ListDungeons(fixture,player,1420)==2 and #ns.ListDungeons(fixture,player,1411)==0,
        'empty-quest dungeon cards retain their actual zone scope')
    ns.Data=fixture
    local drawn={}
    local fixtureMap={AcquirePin=function(_,_,id,x,y)drawn[id]={x,y}end}
    ns.DrawDungeonEntrances(fixtureMap,1420)
    check(drawn[900001] and drawn[900002] and drawn[900001][1]==.2 and drawn[900002][2]==.5,
        'entrance rendering is independent of recorded or eligible quest counts')
    ns.Data,ns.DungeonMaps=originalData,originalMaps

    -- Audit every provider-backed instance, not a named-dungeon exception.
    local byMap={}
    for id,dungeon in pairs(ns.Data.dungeons) do
        for _,entrance in ipairs(dungeon.entrances) do
            byMap[entrance.mapID]=byMap[entrance.mapID] or {}
            byMap[entrance.mapID][#byMap[entrance.mapID]+1]={id=id,x=entrance.x,y=entrance.y}
        end
    end
    for mapID,expected in pairs(byMap) do
        local actual={}
        ns.DrawDungeonEntrances({AcquirePin=function(_,_,_,x,y,ids)
            for _,id in ipairs(ids) do actual[#actual+1]={id=id,x=x,y=y} end
        end},mapID)
        for _,location in ipairs(expected) do
            local found=false
            for _,pin in ipairs(actual) do
                if pin.id==location.id and pin.x==location.x and pin.y==location.y then found=true end
            end
            check(found,'every indexed entrance renders on its zone map: '..location.id)
        end
    end

    local captured={}
    local oldRect=C_Map.GetMapRectOnMap
    C_Map.GetMapRectOnMap=nil
    local map={AcquirePin=function(_,template,id,x,y,ids)captured[#captured+1]={id=id,x=x,y=y,ids=ids}end}
    ns.DrawDungeonEntrances(map,1427)
    check(#captured==1 and #captured[1].ids==2,'Depths and Spire share one entrance pin in Searing Gorge')
    local group=captured[1].ids
    check(group[1]==1584 and group[2]==1583,'shared entrance names are deterministically sorted')
    ns.DrawDungeonEntrances(map,1427)
    check(#captured==1 and ns.lastEntranceCount==1,'same-map refresh retains entrance frames instead of reshuffling pooled overlaps')
    ns.Settings.showEntrances=false ns.DrawDungeonEntrances(map,1427)
    check(ns.lastEntranceCount==0,'entrance cache respects the map filter')
    ns.Settings.showEntrances=true ns.DrawDungeonEntrances(map,1427)
    check(#captured==2 and ns.lastEntranceCount==1,'re-enabling entrance pins rebuilds their cache')
    captured={} ns.DrawDungeonEntrances(map,1418)
    check(#captured==2 and #captured[1].ids==1 and #captured[2].ids==1,'different Uldaman entrances remain separate pins')
    C_Map.GetMapRectOnMap=oldRect
    local oldMenu,oldShowMap,oldWaypoint=MenuUtil,ns.ShowDungeonMap,ns.SetPickupWaypoint
    local choices,opened={},nil
    MenuUtil={CreateContextMenu=function(owner,generator)
        check(owner==WorldMapFrame,'shared entrance menu has a stable owner across pin refreshes')
        generator(nil,{CreateTitle=function()end,CreateButton=function(_,text,fn)choices[#choices+1]={text=text,fn=fn}end})
    end}
    ns.ShowDungeonMap=function(id)opened=id end
    ns.SetPickupWaypoint=function()error('entrance choices must not create waypoints')end
    ns.OpenEntranceDungeons(group)
    check(#choices==2 and not opened,'shared entrance waits for an explicit dungeon choice')
    choices[1].fn() check(opened==1584,'shared entrance choice opens Depths')
    choices[2].fn() check(opened==1583,'shared entrance choice opens Spire')
    local oldTimer,oldFoci,oldOver,oldCursor,oldModifier=C_Timer,GetMouseFoci,MouseIsOver,GetCursorPosition,IsModifierKeyDown
    local oldEnumerate=WorldMapFrame.EnumeratePinsByTemplate
    local sharedPin={dungeonID=1584,dungeonIDs=group,IsShown=function()return true end}
    local native={pinTemplate='DungeonEntrancePinTemplate',name='Blackrock Spire',GetParent=function()return WorldMapFrame end}
    GetMouseFoci=function()return {native}end
    MouseIsOver=function(pin)return pin==sharedPin end
    GetCursorPosition=function()return 100,100 end
    IsModifierKeyDown=function()return false end
    C_Timer={After=function(_,fn)fn()end}
    WorldMapFrame.EnumeratePinsByTemplate=function(_,template)
        local emitted=false
        return function()if template==ns.EntrancePinTemplate and not emitted then emitted=true return sharedPin end end
    end
    choices={} opened=nil
    ns.HandleEntranceMouse('GLOBAL_MOUSE_DOWN','LeftButton') ns.HandleEntranceMouse('GLOBAL_MOUSE_UP','LeftButton')
    check(#choices==2 and not opened,'covering native Spire marker preserves the visible shared entrance choice')
    choices[1].fn() check(opened==1584,'covering native marker does not make Depths inaccessible')
    C_Timer=oldTimer GetMouseFoci=oldFoci MouseIsOver=oldOver GetCursorPosition=oldCursor IsModifierKeyDown=oldModifier
    WorldMapFrame.EnumeratePinsByTemplate=oldEnumerate
    MenuUtil=oldMenu ns.ShowDungeonMap=oldShowMap ns.SetPickupWaypoint=oldWaypoint
end
