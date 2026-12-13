local root = arg[1] or '.'
local ns, checks = {}, 0
local function loadAddon(name) assert(loadfile(root..'/addon/QuestsStarts/'..name))('QuestsStarts', ns) end
local function check(value, message) checks=checks+1 assert(value, message) end
loadAddon('Events.lua')
loadAddon('Eligibility.lua')
loadAddon('Requirements.lua')
loadAddon('BlockedActions.lua')
loadAddon('Story.lua')
loadAddon('ItemSources.lua')
loadAddon('DungeonMapData.lua')
loadAddon('ClientEntrances.lua')
loadAddon('DungeonPlanner.lua')
loadAddon('ZonePlanner.lua')
do
    local quests={
        [1]={name='Second',questLevel=1,preQuestSingle={2}},
        [2]={name='First',questLevel=10,nextQuestInChain=1,preQuestSingle={4}},
        [3]={name='Other class',requiredClasses=2},
        [4]={name='Outside the zone'},
    }
    local ids={[1]=true,[2]=true,[3]=true}
    local player={classMask=1,active=function(id)return id==1 end,completed=function(id)return id==2 end}
    local plan=ns.BuildZoneChecklist(quests,ids,{[1]='Wailing Caverns'},player,true)
    check(plan.total==2 and plan.accepted==1 and plan.completed==1,'zone progress counts only eligible character quests in scope')
    check(#plan.chains==1 and plan.chains[1].steps[1].id==2 and plan.chains[1].steps[2].id==1,
        'zone chains preserve prerequisite order even when level sorting would reverse it')
    check(plan.chains[1].steps[1].previous[4] and plan.chains[1].steps[2].dungeon=='Wailing Caverns',
        'zone chain retains a known outside prerequisite and dungeon association')
    local filtered=ns.BuildZoneChecklist(quests,ids,{},player,false)
    check(#filtered.chains[1].visible==1 and filtered.chains[1].visible[1].id==1 and filtered.completed==1,
        'hiding a completed step preserves its chain and completion total')
    local tooltip=ns.ZoneChainTooltipSteps(filtered.chains[1],quests,player)
    check(#tooltip==3 and tooltip[1].id==4 and tooltip[2].id==2 and tooltip[2].complete
        and tooltip[3].id==1 and tooltip[3].active,'chain tooltip retains outside and hidden steps in order with quest status')
end
loadAddon('Clusters.lua')
local done, active = {}, {}
local state = {level=10,raceMask=16,classMask=16,completed=function(id)return done[id] or false end,active=function(id)return active[id] or false end}
local function available(q) return ns.IsAvailable(1, {[1]=q}, state) end
check(available({}) == true, 'ordinary quest passes')
check(available({requiredLevel=11}) == false, 'minimum level')
check(available({requiredMaxLevel=9}) == false, 'maximum level')
check(available({requiredRaces=4294967373}) == false, 'Horde race excluded from Forever Alliance mask')
check(available({requiredRaces=8589934770}) == true, 'Horde race in high-bit faction mask')
state.raceMask=8589934592
check(available({requiredRaces=8589934770}) == true, 'Skyborne bit preserved above 32 bits')
check(available({requiredRaces=4294967373}) == false, 'opposite Skyborne bit excluded')
state.raceMask=16
check(available({requiredClasses=8}) == false, 'class gate')
check(available({questLevel=60,requiredLevel=1}) == false, 'high-level recommendation with low minimum stays hidden')
check(available({questLevel=15}) == true, 'nearby higher-level quest allowed')
check(available({questLevel=16}) == false, 'far higher-level quest hidden')
state.showLowLevel=false state.trivialRange=5
check(available({questLevel=4}) == false, 'native low-level filter hides trivial quests')
state.showLowLevel=true
check(available({questLevel=4}) == true, 'native low-level filter reveals trivial quests')
state.showLowLevel=nil
check(available({zoneOrSort=-366,questLevel=60}) == false, 'inactive holiday hidden')
state.holidays={lunar=true}
check(available({zoneOrSort=-366,questLevel=60}) == true, 'active holiday allows its low-minimum scaled quest')
check(available({zoneOrSort=-22}) == false, 'generic seasonal quest is never enabled by unrelated holiday')
check(ns.IsEventAvailable(ns.GetQuestEvent(8828,{}),{holidays={winter=true},monthDay=1224})==false,'Winter presents wait for December 25')
check(ns.IsEventAvailable(ns.GetQuestEvent(8828,{}),{holidays={winter=true},monthDay=1225})==true,'Winter presents open December 25')
check(ns.IsEventAvailable(ns.GetQuestEvent(8828,{}),{holidays={winter=true},monthDay=102})==true,'Winter presents cross year boundary')
check(ns.IsEventAvailable(ns.GetQuestEvent(8828,{}),{holidays={},monthDay=1225})==false,'calendar confirmation required even inside date window')
state.holidays=nil
local calendarOffset
C_DateAndTime={GetCurrentCalendarTime=function()return {year=2026,month=12,monthDay=25,hour=12,minute=0}end}
C_Calendar={
    GetMonthInfo=function()return {year=2026,month=11}end,
    GetNumDayEvents=function(offset,day)calendarOffset=offset return 2 end,
    GetHolidayInfo=function(_,_,index)
        if index==1 then return {name='Feast of Winter Veil',startTime={year=2026,month=12,monthDay=15},endTime={year=2027,month=1,monthDay=2}} end
        return {name="Hallow's End",startTime={year=2026,month=10,monthDay=18},endTime={year=2026,month=11,monthDay=2}}
    end,
}
local holidays,monthDay=ns.ReadHolidays()
check(calendarOffset==1 and monthDay==1225,'calendar lookup respects displayed month without changing it')
check(holidays.winter and not holidays.hallow,'only currently active holiday passes actual server time interval')
C_Calendar=nil C_DateAndTime=nil
done[1]=true check(available({}) == false, 'completed hidden') done[1]=nil
active[1]=true check(available({}) == false, 'accepted hidden') active[1]=nil
check(available({preQuestSingle={2,3}}) == false, 'OR prerequisites not fulfilled')
done[3]=true check(available({preQuestSingle={2,3}}) == true, 'OR prerequisite fulfilled')
check(available({preQuestGroup={2,3}}) == false, 'AND prerequisite incomplete')
done[2]=true check(available({preQuestGroup={2,3}}) == true, 'AND prerequisites fulfilled')
check(available({exclusiveTo={2}}) == false, 'exclusive completed quest')
check(available({parentQuest=4}) == false, 'parent must be active')
active[4]=true check(available({parentQuest=4}) == true, 'active parent')
check(available({disabledByQuest=4}) == false, 'active disabling quest')
check(available({availableStartingWith=4}) == true, 'active enabling quest')
check(available({availableUntilCompleted=3}) == false, 'completed disabling quest')
check(available({requiredSkill={164,50}}) == nil, 'unknown profession never presented as ready')
check(available({specialFlags=2}) == nil, 'event gated never presented as ready')
check(ns.IsAvailable(999, {}, state) == nil, 'missing data never presented as ready')
local data = {maps={[1420]={{name='Giver',quests={1,1,2,3}}}},quests={[1]={},[2]={requiredSkill={164,50}},[3]={requiredLevel=99}}}
done, active = {}, {}
local groups=ns.BuildGroups(data,1420,state,false)
check(#groups==1 and #groups[1].quests==1, 'grouping and duplicate removal')
groups=ns.BuildGroups(data,1420,state,true)
check(#groups[1].quests==2 and groups[1].quests[2].uncertain, 'uncertain opt-in is labelled')
check(#ns.BuildGroups(data,1420,state,false,{[1]=true})==0, 'native offer suppression')
check(#ns.BuildGroups(data,999,state,true)==0, 'unsupported map empty')
data.quests[2]={zoneOrSort=-404}
check(#ns.BuildGroups(data,1420,state,true)[1].quests==1,'uncertainty toggle cannot re-enable inactive holiday')
local nearby={{starter={x=.1,y=.1},quests={{id=1}}},{starter={x=.11,y=.1},quests={{id=2}}},{starter={x=.8,y=.8},quests={{id=3}}}}
local clusters=ns.ClusterGroups(nearby,1000,700,28)
check(#clusters==2 and #clusters[1].groups==2,'overlapping different givers share one pin')
check(#ns.ClusterGroups(nearby,4000,2800,28)==3,'zoom separates nearby givers')
check(#ns.ClusterGroups({},1000,700,28)==0,'empty map clusters safely')

-- Current released-provider projection, built by provider-integration.lua.
UnitClass=function()return 'Priest','PRIEST',5 end
ns.Data=assert(loadfile(root..'/work/provider-tests/Priest.lua'))()
data=ns.Data
check(data.faction=='Horde' and data.maps[1420], 'correct faction and map')
check(data.maps[1411] and #data.maps[1411]>0,'Durotar pickup and recorded item-source data is included')
state.level=1
check(ns.IsAvailable(363,data.quests,state)==true, 'Rude Awakening is available to a new Undead priest')
check(ns.IsAvailable(364,data.quests,state)==true, 'optional breadcrumb does not lock The Mindless Ones')
check(ns.IsAvailable(3901,data.quests,state)==false, 'Rattling the Rattlecages waits for its prerequisite')
done[364]=true
check(ns.IsAvailable(3901,data.quests,state)==true, 'Rattling the Rattlecages unlocks after The Mindless Ones')
check(ns.IsAvailable(363,data.quests,state)==false, 'completed follow-up hides its obsolete breadcrumb')
done[364]=nil
check(ns.IsAvailable(4641,data.quests,state)==true,'fresh Undead can pick up Your Place In The World in Durotar')
local durotarGroups,durotarStats=ns.BuildGroups(data,1411,state,false)
check(#durotarGroups>0 and durotarStats.eligible>0,'Durotar has real eligible pickups at level 1')
state.level=20 state.showLowLevel=false
durotarGroups,durotarStats=ns.BuildGroups(data,1411,state,false)
check(#durotarGroups==0 and (durotarStats.hidden['low-level filter'] or 0)>0,'high-level empty Durotar map explains low-level filtering')
state.showLowLevel=true
durotarGroups,durotarStats=ns.BuildGroups(data,1411,state,false)
check(#durotarGroups>0,'native low-level setting reveals unvisited starting-zone quests')
state.level=1 state.showLowLevel=nil
for _, id in ipairs({8652,8828,8861,8902,1657,8322}) do
    check(ns.IsAvailable(id,data.quests,state)==false,'actual inactive seasonal pickup stays hidden: '..id)
end
for _, starter in ipairs(data.maps[1420]) do
    check(starter.x>=0 and starter.x<=1 and starter.y>=0 and starter.y<=1, 'normalized map coordinates')
    for _, id in ipairs(starter.quests) do check(data.quests[id]~=nil,'pickup references a quest') end
end

-- Smoke-load runtime against client API doubles; exercises map lifecycle and native menu hookup.
CreateFromMixins=function(...)
    local out={} for i=1,select('#',...) do for k,v in pairs(select(i,...)) do out[k]=v end end return out
end
MapCanvasPinMixin={OnReleased=function()end}
MapCanvasDataProviderMixin={OnAdded=function(self,map)self.map=map end,GetMap=function(self)return self.map end}
CreateColor=function(r,g,b,a)return {r=r,g=g,b=b,a=a} end
local menuCallback, handler, timers, acquired, menuCount = nil,nil,{},0,0
Menu={ModifyMenu=function(tag,callback)check(tag=='MENU_WORLD_MAP_TRACKING','native map menu tag')menuCallback=callback end}
loadAddon('Locale.lua') loadAddon('Map.lua') loadAddon('Entrances.lua') loadAddon('Input.lua') loadAddon('DungeonUI.lua') loadAddon('ZoneUI.lua')
-- Shared-dock lifecycle is exercised with stateful native-template doubles below.
ns.InstallDungeonButton=function()end ns.SyncDock=function()end ns.QueueDock=function()end
ns.InstallDungeonMaps=function()end
ns.IsDungeonMapShown=function()return false end
ns.GetDisplayedDungeonMapID=function()end
ns.ShowDungeonMap=function()end
ns.CloseDungeons=function()ns.DungeonsOpen=false if ns.DungeonFrame then ns.DungeonFrame:Hide()end end
CreateFrame=function(kind,name)return {SetScript=function(_,script,fn)if kind=='Frame' and name==nil and script=='OnEvent' then handler=fn end end,RegisterEvent=function()end,SetSize=function()end,SetPoint=function()end,SetText=function()end} end
C_Timer={After=function(_,fn)timers[#timers+1]=fn end}
WorldMapFrame={
    AddCanvasClickHandler=function(self,callback,priority)self.addonClickHandler=callback check(priority==100,'map input registered before default canvas navigation')end,
    AddDataProvider=function(self,provider)provider:OnAdded(self)end,
    RemoveAllPinsByTemplate=function()acquired=0 end,
    IsShown=function()return true end,GetMapID=function()return 1420 end,
    EnumeratePinsByTemplate=function()return function()end end,
    AcquirePin=function(self,template,cluster,map)if template==ns.PinTemplate then check(map==self:GetMapID() and #cluster.groups>0,'cluster pin payload') acquired=acquired+1 end end,
    GetCanvas=function()return {GetWidth=function()return 1000 end,GetHeight=function()return 700 end}end,
    GetCanvasScale=function()return 1 end,GetGlobalPinScale=function()return 1 end,
}
UnitRace=function()return 'Undead','Scourge',5 end
UnitLevel=function()return 1 end
UnitFactionGroup=function()return 'Horde' end
C_QuestLog={IsQuestFlaggedCompleted=function(id)return done[id] or false end,IsOnQuest=function()return false end}
C_Map={}
local cvars={showQuestLevel=false,showQuestDifficultyColor=false,questPOI=true}
GetCVarBool=function(name)return cvars[name]end
C_Minimap={IsTrackingHiddenQuests=function()return false end}
SlashCmdList={}
QuestsStartsDB={showFlightMasters=true,flightDiscovery={testCharacter={[1]=true}}}
ns.StartQuestieData=function(onReady)onReady()end -- Provider scheduling is exercised independently.
loadAddon('Core.lua')
handler(nil,'ADDON_LOADED','QuestsStarts')
check(type(menuCallback)=='function','menu modification installed')
handler(nil,'ADDON_ACTION_BLOCKED','QuestsStarts','Test protected action')
check(ns.Settings.blockedActions.total==1,'runtime event handler captures blocked actions instead of treating them as refresh requests')
local menuButtons=0
local filterLabels={}
local filterSetters={}
local rootMenu={CreateDivider=function()end,CreateTitle=function(_,label)check(label=='QuestsStarts','addon filters have a heading')end,
    CreateCheckbox=function(_,label,getter,setter)
        check(type(getter())=='boolean','filter state')
        menuCount=menuCount+1
        filterLabels[menuCount]=label
        filterSetters[label]=setter
    end,CreateButton=function()menuButtons=menuButtons+1 end}
menuCallback(nil,rootMenu)
check(menuCount==6,'native menu contains quest and entrance filters without the removed flight master filter')
check(table.concat(filterLabels,'|')=='Quest Givers|Repeatable Quests|Quest-Starting Items and Books|Dungeon Entrances|Turned-In Library Books|Unverified Quest Pickups',
    'primary map filters come before supplemental filters')
check(ns.GetPlayerState().showRepeatable==true,'repeatable markers remain visible by default')
check(ns.Settings.showFlightMasters==nil and ns.Settings.flightDiscovery==nil,
    'removed flight feature settings and discovery cache are discarded on upgrade')
filterSetters['Repeatable Quests']()
check(ns.GetPlayerState().showRepeatable==false,'map filter toggles repeatable markers off')
filterSetters['Repeatable Quests']()
check(menuButtons==0,'map filter contains no redundant dungeon navigation item')
local pending=timers timers={} for _,fn in ipairs(pending)do fn()end
check(acquired>0,'real generated data produces map pins')
local shownBefore=WorldMapFrame.IsShown
WorldMapFrame.IsShown=function()return false end
ns.Provider:OnHide()
check(ns.lastState==nil and ns.lastGroups==nil and ns.lastNativeOffers==nil and acquired==0,
    'closing the map releases marker snapshots and removes pins')
local hiddenTimers=#timers
handler(nil,'BAG_UPDATE_DELAYED') handler(nil,'QUEST_LOG_UPDATE') handler(nil,'SKILL_LINES_CHANGED')
check(#timers==hiddenTimers,'background inventory, quest and skill events schedule no hidden-map refreshes')
WorldMapFrame.IsShown=shownBefore
local refreshBefore,hiddenCalls=ns.Refresh,0
ns.Refresh=function()hiddenCalls=hiddenCalls+1 return refreshBefore()end
ns.QueueRefresh()
WorldMapFrame.IsShown=function()return false end
pending=timers timers={} for _,fn in ipairs(pending)do fn()end
check(hiddenCalls==0,'a queued refresh is discarded if the map closes before its timer fires')
ns.Refresh=refreshBefore
WorldMapFrame.IsShown=shownBefore
ns.Provider:OnShow()
pending=timers timers={} for _,fn in ipairs(pending)do fn()end
check(acquired>0 and ns.lastState~=nil,'reopening the map rebuilds fresh eligibility and markers after skipped background events')
WorldMapFrame.questsStartsEntrances={}
ns.IsDungeonMapShown=function()return true end
ns.Refresh()
check(acquired==0 and not WorldMapFrame.questsStartsEntrances,'RFC overlay clears the city pins')
check(ns.HandleCanvasClick(WorldMapFrame,'LeftButton'),'RFC consumes the left click before city pin selection')
ns.IsDungeonMapShown=function()return false end
ns.Refresh()
check(acquired>0,'ordinary map pins resume after leaving the RFC overlay')
C_QuestLog.GetTitleForQuestID=function()end
GetQuestDifficultyColor=function()return {r=1,g=.5,b=0}end
local text,color=ns.QuestText({id=363})
check(not text:find('[',1,true) and color.r==1 and color.g==1,'native level and color toggles off')
cvars.showQuestLevel=true cvars.showQuestDifficultyColor=true
handler(nil,'CVAR_UPDATE','showQuestLevel')
pending=timers timers={} for _,fn in ipairs(pending)do fn()end
text,color=ns.QuestText({id=363})
check(text:find('[1]',1,true) and color.g==.5,'native level and color toggles update immediately')
cvars.questPOI=false
handler(nil,'CVAR_UPDATE','questPOI')
pending=timers timers={} for _,fn in ipairs(pending)do fn()end
check(acquired>0,'accepted-quest objective filter cannot hide independent pickup pins')
cvars.questPOI=true
SlashCmdList.QUESTSSTARTS('off')
pending=timers timers={} for _,fn in ipairs(pending)do fn()end
check(acquired==0,'turning filter off removes pins')
local printed={}
local oldPrint=print
print=function(message)printed[#printed+1]=message end
SlashCmdList.QUESTSSTARTS('on')
SlashCmdList.QUESTSSTARTS('')
print=oldPrint
check(table.concat(printed,'\n'):find('pass filters',1,true),'slash status explains candidate eligibility')
printed={} print=function(message)printed[#printed+1]=message end
SlashCmdList.QUESTSSTARTS('diagnose')
print=oldPrint
local diagnostic=ns.Settings.mapDiagnostic
check(diagnostic and diagnostic.mapID==1420 and diagnostic.player.classID==5
    and diagnostic.player.classMask==16 and diagnostic.quests[363].addonMarker,
    'diagnostic captures the live map, raw player class and actually displayed addon quests')
local capturedCount=0
for _ in pairs(diagnostic.quests) do capturedCount=capturedCount+1 end
check(capturedCount==ns.lastStats.total and diagnostic.player.name==nil,
    'diagnostic includes hidden as well as visible map candidates without recording character names')
local oldDiagnosticPins=WorldMapFrame.EnumeratePinsByTemplate
WorldMapFrame.EnumeratePinsByTemplate=function()
    local index=0
    return function()
        index=index+1
        if index<=2 then return {questID=index==1 and 363 or 999999,IsShown=function()return true end} end
    end
end
printed={} print=function(message)printed[#printed+1]=message end
diagnostic=ns.SaveMapDiagnostic()
print=oldPrint
check(diagnostic.quests[363].nativeMarker and not diagnostic.quests[363].addonMarker
    and diagnostic.quests[999999].nativeMarker and diagnostic.quests[999999].quest==nil,
    'diagnostic distinguishes native offers from addon markers and retains native quests absent from the export')
WorldMapFrame.EnumeratePinsByTemplate=oldDiagnosticPins
local mapGetter=WorldMapFrame.GetMapID
WorldMapFrame.GetMapID=function()return 947 end
printed={} print=function(message)printed[#printed+1]=message end
SlashCmdList.QUESTSSTARTS('')
print=oldPrint
check(table.concat(printed,'\n'):find('No pickup data for map 947',1,true),'unsupported map status explains coverage')
printed={} print=function(message)printed[#printed+1]=message end
SlashCmdList.QUESTSSTARTS('diagnose')
print=oldPrint
check(ns.Settings.mapDiagnostic==diagnostic and table.concat(printed,'\n'):find('not captured',1,true),
    'an unsupported map cannot overwrite a captured diagnostic with stale player or marker state')
local riverglades=ns.Data.maps[2548]
ns.Data.maps[2548]={} -- Exercise an empty map independently of upstream coverage.
WorldMapFrame.GetMapID=function()return 2548 end
printed={} print=function(message)printed[#printed+1]=message end
SlashCmdList.QUESTSSTARTS('')
print=oldPrint
check(table.concat(printed,'\n'):find('No NPC or object pickup locations are recorded',1,true),'empty source map is distinguished from unsupported coverage and player filtering')
ns.Data.maps[2548]=riverglades
WorldMapFrame.GetMapID=mapGetter

-- Tooltip exposes every member and context menu routes each row to its own giver.
ns.Filters={showLevels=true,difficultyColor=false}
local lines,buttons,destination={},{},nil
GameTooltipText={GetFont=function()return 'body.ttf',12,'' end}
local headerFont={GetFont=function()return 'header.ttf',16,'' end}
local tooltipHooks,tooltipFonts={},{}
GameTooltip={
    SetOwner=function(self,owner)self.owner=owner end,
    IsOwned=function(self,owner)return self.owner==owner end,
    HookScript=function(_,event,fn)tooltipHooks[event]=fn end,
    ClearLines=function(self)if tooltipHooks.OnTooltipCleared then tooltipHooks.OnTooltipCleared(self)end lines={}end,
    SetText=function(_,s)lines[#lines+1]=s end,
    AddLine=function(_,s)
        lines[#lines+1]=s
        local index=#lines
        if not tooltipFonts[index] then
            local line={font=index==1 and headerFont or GameTooltipText}
            line.GetFontObject=function(self)return self.font end
            line.SetFontObject=function(self,font)self.font=font local _,size=font:GetFont() self.size=size end
            line.SetFont=function(self,_,size)self.size=size end
            line:SetFontObject(line.font)
            tooltipFonts[index]=line
        end
    end,
    NumLines=function()return #lines end,
    GetLeftLine=function(self,index)check(self~=GameTooltip,'shared Blizzard tooltip fonts are never modified')return tooltipFonts[index]end,
    Show=function(self)self.shown=true end,
    Hide=function(self)self.shown=false if tooltipHooks.OnHide then tooltipHooks.OnHide(self)end end,
}
C_Map={CanSetUserWaypointOnMap=function()return true end,SetUserWaypoint=function(point)destination=point end}
UiMapPoint={CreateFromCoordinates=function(map,x,y)return {map=map,x=x,y=y}end}
local giverMenus={}
MenuUtil={CreateContextMenu=function(_,generator)generator(nil,{
    CreateTitle=function(_,title)check(title==ns.L.starts,'pickup menu retains its navigation heading')end,
    CreateButton=function(_,label,callback)
        check(callback==nil,'giver is a submenu rather than a waypoint action')
        giverMenus[#giverMenus+1]=label
        return {CreateButton=function(_,_,action)buttons[#buttons+1]=action end}
    end,
})end}
local group1={starter={name='First giver',x=.1,y=.1},quests={{id=363}}}
local group2={starter={name='Second giver',x=.11,y=.1},quests={{id=364}}}
local pin=CreateFromMixins(QuestsStartsPickupPinMixin)
pin.cluster={starter=group1.starter,groups={group1,group2}} pin.mapID=1420
local oldTooltipCreate=CreateFrame
CreateFrame=function(kind,name,parent,template)
    check(kind=='GameTooltip' and name=='QuestsStartsPickupTooltip' and template=='GameTooltipTemplate','pickup tooltip uses its own native tooltip frame')
    return CreateFromMixins(GameTooltip)
end
pin:OnMouseEnter()
CreateFrame=oldTooltipCreate
local combined=table.concat(lines,'\n')
check(combined:find('First giver',1,true) and combined:find('Second giver',1,true),'combined hover exposes both overlapping givers')
check(lines[1]==' ' and lines[2]=='First giver' and lines[3]:sub(1,3)=='  [' and lines[4]==' ' and lines[5]=='Second giver','tooltip uses shallow quest indentation and a spacer above each giver')
check(tooltipFonts[1].size==6 and tooltipFonts[4].size==6,'giver spacers are half the normal text height, including the first row')
check(tooltipFonts[2].size==12 and tooltipFonts[5].size==12 and tooltipFonts[3].size==12 and tooltipFonts[6].size==12,'every giver and quest explicitly uses the same body text size')
pin:OnMouseUpAction('LeftButton')
check(ns.PickupTooltip~=GameTooltip and not ns.PickupTooltip.shown and next(tooltipHooks)==nil,'pickup tooltip hides without changing shared tooltip hooks')
check(#buttons==2,'cluster click opens individual quest choices')
check(giverMenus[1]=='First giver' and giverMenus[2]=='Second giver','menu nests quests under the same giver order as the tooltip')
buttons[2]()
check(destination.x==.11 and destination.map==1420,'chosen quest routes to exact second giver')
pin.cluster={starter=group1.starter,groups={group1}}
pin:OnMouseUpAction('LeftButton')
check(destination.x==.1,'single pickup retains direct click waypoint')
local twoQuests={starter=group1.starter,quests={{id=363},{id=364}}}
pin.cluster={starter=group1.starter,groups={twoQuests,group2}}
pin:OnMouseEnter()
check(tooltipFonts[4].size==12 and tooltipFonts[5].size==6 and tooltipFonts[6].size==12,'reused spacer becomes full-size quest text and reused text becomes a half-row spacer')
pin.cluster={starter=group1.starter,groups={group1,group2}}
pin:OnMouseEnter()
check(tooltipFonts[4].size==6 and tooltipFonts[5].size==12 and tooltipFonts[6].size==12,'changing group sizes again restores every reused quest and giver row')
pin:OnMouseLeave()
check(not ns.PickupTooltip.shown,'leaving a pickup hides its dedicated tooltip')
local itemStarter={kind='Item',id=2839,name='A Letter to Yvette',droppedBy='Rattlecage Soldier',x=.4,y=.5}
pin.cluster={starter=itemStarter,groups={{starter=itemStarter,quests={{id=361}}},group2}}
pin:OnMouseEnter()
check(lines[2]=='A Letter to Yvette (drops from Rattlecage Soldier)','item tooltip identifies the item and its drop source')
local before=#giverMenus
pin:OnMouseUpAction('LeftButton')
check(giverMenus[before+1]==lines[2],'item menu and tooltip use the same source heading')
pin:OnMouseLeave()
assert(loadfile(root..'/tests/item-sources.lua'))()(ns,check,root)
assert(loadfile(root..'/tests/requirements.lua'))()(ns,check)
assert(loadfile(root..'/tests/dungeons.lua'))()(ns,check,loadAddon)
assert(loadfile(root..'/tests/endgame-dungeons.lua'))()(ns,check)
assert(loadfile(root..'/tests/input.lua'))()(ns,check)
assert(loadfile(root..'/tests/dungeon-maps.lua'))()(ns,check,loadAddon,root)
assert(loadfile(root..'/tests/performance-regressions.lua'))()(ns,check)
assert(loadfile(root..'/tests/blocked-actions.lua'))()(ns,check)
assert(loadfile(root..'/tests/story.lua'))()(ns,check)
assert(loadfile(root..'/tests/client-entrances.lua'))()(ns,check)
print('Passed '..checks..' checks (offline; in-game appearance is not validated).')
