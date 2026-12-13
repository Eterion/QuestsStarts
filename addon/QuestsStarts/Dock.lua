local _,ns=...
local syncing,queued=false,false
local watched=setmetatable({},{__mode='k'})
local hookedPlaces
local column
local selected='quests'
local storyDirty=true
local lastStoryMap
local lastStorySelection
local viewportKey
local tabBand=32
local alphaFrames={'QuestLogButton','ZoneButton','DungeonButton','StoryButton','DungeonFrame','ZoneFrame'}

local function inCombat()return InCombatLockdown and InCombatLockdown()end
local function questLog()return WorldMapFrame.QuestLog or QuestMapFrame end
local function nativeQuestPreference(shown)
    -- Blizzard's M binding compares this preference with QuestLog:IsShown().
    -- Keep them consistent while a replacement page is selected so M closes
    -- the map immediately instead of taking its temporary-quest-log branch.
    if SetCVar and GetCVarBool and GetCVarBool('questLogOpen')~=shown then
        SetCVar('questLogOpen',shown and 1 or 0)
    end
end

function ns.GetStorySurfaces()
    local places=SpokenPlaces
    if not (places and SpokenPlacesPanel and SpokenPlacesPanelToggle) then return end
    if places.IsPartOn and not places:IsPartOn() then return end
    if places.Get and places:Get('showMapPanel')==false then return end
    return SpokenPlacesPanel,SpokenPlacesPanelToggle
end

local function border(frame,shown,isMap)
    if shown and not frame.DockBorder then
        local edge=CreateFrame('Frame',nil,frame,isMap and 'NineSlicePanelTemplate' or 'QuestLogBorderFrameTemplate')
        edge:ClearAllPoints();edge:SetAllPoints(frame)
        if isMap then NineSliceUtil.ApplyLayoutByName(edge,'InsetFrameTemplate') end
        frame.DockBorder=edge
    end
    if frame.DockBorder then
        frame.DockBorder:SetFrameStrata(frame:GetFrameStrata())
        frame.DockBorder:SetFrameLevel(frame:GetFrameLevel()+30)
        frame.DockBorder:SetShown(shown)
    end
end

function ns.LayoutDockPanel(frame,maximized)
    -- All pages now fit inside the map's quest-log slot. Their former floating
    -- title/close chrome is redundant in both layouts.
    frame.DockMaximized=true
    if frame.TitleContainer then frame.TitleContainer:Hide() end
    if frame.NineSlice then frame.NineSlice:Hide() end
    if frame.CloseButton then frame.CloseButton:Hide() end
    if frame.close then frame.close:Hide() end
    border(frame,true)
    if frame.Bg then
        frame.Bg:ClearAllPoints()
        frame.Bg:SetPoint('TOPLEFT',frame,'TOPLEFT',4,-4)
        frame.Bg:SetPoint('BOTTOMRIGHT',frame,'BOTTOMRIGHT',-4,4)
    end
    if frame.rim then
        frame.rim:Hide()
        local holder=frame.rim:GetParent()
        if holder then holder:SetPoint('TOPLEFT',frame,'TOPLEFT',7,-5) end
    end
    local banner=frame.DetailBanner or frame.Header
    if banner then
        banner:SetPoint('TOPLEFT',frame,'TOPLEFT',4,-4)
        banner:SetPoint('TOPRIGHT',frame,'TOPRIGHT',-4,-4)
    end
    local search=frame.Search or frame.OverviewSearch
    if search then search:SetPoint('TOPLEFT',frame,'TOPLEFT',24,-9) end
    if frame.OverviewSearch then frame.OverviewSearch:SetPoint('TOPRIGHT',frame,'TOPRIGHT',-34,-9) end
    if frame.MapScope then frame.MapScope:SetPoint('TOPRIGHT',frame,'TOPRIGHT',-104,-8) end
    if frame.PanelSurface then
        ns.LayoutChecklistPanelBackground(frame)
        ns.SetChecklistEmptyBackground(frame)
    end
end

function ns.QueueDock()
    if queued then return end
    queued=true
    C_Timer.After(0,function()queued=false;ns.SyncDock()end)
end

function ns.SelectMapPanel(key,refresh)
    if inCombat() then return end
    if key=='dungeons' then if not ns.DungeonsOpen then ns.OpenDungeons() end;return end
    if key=='zones' then if not ns.ZoneQuestsOpen then ns.OpenZoneQuests() end;return end
    if key=='story' and not ns.GetStorySurfaces() then return end
    if key=='story' and selected=='story' and not refresh then return end
    if key~='story' then key='quests' end
    selected=key
    ns.DungeonsOpen=false;ns.ZoneQuestsOpen=false
    storyDirty=true
    ns.SyncDock()
end

function ns.CloseDungeons()
    ns.DungeonsOpen=false
    if ns.DungeonFrame then ns.DungeonFrame:Hide() end
    if selected=='dungeons' then selected='quests' end
    ns.SyncDock()
end
function ns.CloseZoneQuests()
    ns.ZoneQuestsOpen=false
    if ns.ZoneFrame then ns.ZoneFrame:Hide() end
    if selected=='zones' then selected='quests' end
    ns.SyncDock()
end

local function watch(frame)
    if not frame or watched[frame] then return end
    watched[frame]=true
    frame:HookScript('OnShow',function()if not syncing then ns.SyncDock() end end)
    frame:HookScript('OnHide',function()if not syncing then ns.QueueDock() end end)
    frame:HookScript('OnSizeChanged',function()if not syncing then ns.QueueDock() end end)
    hooksecurefunc(frame,'SetPoint',function()if not syncing and WorldMapFrame:IsShown() then ns.QueueDock() end end)
end

function ns.SetupDockHooks()
    watch(questLog())
    local story,toggle=ns.GetStorySurfaces()
    if not story then return end
    watch(story);watch(toggle)
    local places=SpokenPlaces
    ns.SetupSpokenEntranceInput(places)
    if hookedPlaces==places then return end
    hookedPlaces=places
    if type(places.SetMapPanelCollapsed)=='function' then
        hooksecurefunc(places,'SetMapPanelCollapsed',function(_,collapsed)
            if syncing or SpokenPlaces~=places or not WorldMapFrame:IsShown() then return end
            if collapsed==false then ns.SelectMapPanel('story',true)
            elseif selected=='story' then ns.SelectMapPanel('quests') end
        end)
    end
    if type(places.RefreshPanel)=='function' then
        hooksecurefunc(places,'RefreshPanel',function()
            if SpokenPlaces~=places then return end
            storyDirty=true
            if not syncing then ns.SyncDock() end
        end)
    end
    if type(places.ShowMapStory)=='function' then
        hooksecurefunc(places,'ShowMapStory',function(_,mapID,entry)
            ns.SetFullscreenExternalStory(mapID,entry)
            if WorldMapFrame:IsShown() then ns.SelectMapPanel('story',true) end
        end)
    end
    if type(places.ClearMapStory)=='function' then
        hooksecurefunc(places,'ClearMapStory',function(_,mapID)
            ns.ClearFullscreenExternalStory(mapID);storyDirty=true;ns.QueueDock()
        end)
    end
end

local function createTextTab(host,key,label)
    local button=CreateFrame('Button',nil,host,'PanelTopTabButtonTemplate')
    button:SetText(label);button:SetHeight(tabBand)
    button:SetScript('OnClick',function()ns.SelectMapPanel(key)end)
    return button
end
local function getColumn()
    if column then return column end
    -- Keep custom buttons outside the map's gamepad navigation tree.
    column=CreateFrame('Frame',nil,UIParent)
    column.TabBar=CreateFrame('Frame',nil,column)
    column.Quests=createTextTab(column.TabBar,'quests',ns.L.questLog)
    column.Zones=createTextTab(column.TabBar,'zones',ns.L.zoneQuests)
    column.Dungeons=createTextTab(column.TabBar,'dungeons',ns.L.dungeons)
    column.Story=createTextTab(column.TabBar,'story',ns.L.spokenLore)
    ns.MapPanelColumn=column
    return column
end

-- Exactly one shared column, independent of which page is visible.
function ns.GetMaximizedMapSize(parentWidth,parentHeight,spacer,panelWidth,artWidth,artHeight)
    local sideWidth=panelWidth+5
    local canvasWidth=math.min(math.max(1,parentWidth-30-sideWidth),math.max(1,parentHeight-spacer-2)*artWidth/artHeight)
    return canvasWidth+sideWidth,canvasWidth*artHeight/artWidth+spacer+2
end

local function layoutColumn(map,maximized,hasStory)
    local host=getColumn()
    local scale=map:GetEffectiveScale()/UIParent:GetEffectiveScale()
    host:SetScale(scale)
    host:SetFrameStrata(maximized and 'FULLSCREEN' or 'HIGH')
    host:SetFrameLevel(map:GetFrameLevel()+15)
    local textTabs={host.Quests,host.Zones,host.Dungeons,host.Story}
    local total,previous=6,nil
    for _,button in ipairs(textTabs) do
        PanelTemplates_TabResize(button,0)
        button:ClearAllPoints()
        if previous then button:SetPoint('BOTTOMLEFT',previous,'BOTTOMRIGHT',2,0)
        else button:SetPoint('BOTTOMLEFT',host.TabBar,'TOPLEFT',3,-tabBand) end
        button:SetShown(maximized)
        total=total+button:GetWidth()+2;previous=button
    end
    -- QuestLog's rows, scroll contents and illustration have fixed native
    -- widths. Fit the navigation row to that slot, not the slot to its labels.
    local width=map.questLogWidth or 333
    local tabScale=math.min(1,width/total)
    host.TabBar:SetScale(tabScale)
    host.TabBar:ClearAllPoints()
    host.TabBar:SetPoint('TOPLEFT',host,'TOPLEFT',0,0)
    host.TabBar:SetSize(total,tabBand)
    host.TabBar:SetShown(maximized)
    host.TabHeight=math.ceil(tabBand*tabScale)
    if maximized then
        local parentWidth,parentHeight=map:GetParent():GetSize()
        local layers=C_Map.GetMapArtLayers and C_Map.GetMapArtLayers(map:GetMapID())
        local art=layers and layers[1]
        local w,h=ns.GetMaximizedMapSize(parentWidth,parentHeight,map.TitleCanvasSpacerFrame:GetHeight(),width,
            art and art.layerWidth or 1002,art and art.layerHeight or 668)
        if math.abs(map:GetWidth()-w)>.01 or math.abs(map:GetHeight()-h)>.01 then map:SetSize(w,h) end
    elseif map.minimizedWidth and map.SetWidth then
        local widthWithPanel=map.minimizedWidth+width
        if math.abs(map:GetWidth()-widthWithPanel)>.01 then map:SetWidth(widthWithPanel) end
    end
    host:ClearAllPoints()
    -- The map's navigation spacer belongs above the canvas, not above this
    -- column. Start under the map title just like the windowed quest log.
    local top=25
    host:SetPoint('TOPRIGHT',map,'TOPRIGHT',-3,-top)
    host:SetPoint('BOTTOMRIGHT',map,'BOTTOMRIGHT',-3,3)
    host:SetWidth(width);host:Show()
    -- Preserve the native viewport's vertical anchors, reserve the same width
    -- whether the actual quest log is shown or another page replaces it.
    local canvas=map.ScrollContainer
    if canvas then
        local anchorMatches=false
        for index=1,canvas:GetNumPoints() do
            local point,relative,relativePoint,x=canvas:GetPoint(index)
            if point=='RIGHT' and relative==host and relativePoint=='LEFT' and x==0 then anchorMatches=true end
        end
        local key=table.concat({map:GetWidth(),map:GetHeight(),width,maximized and 1 or 0},':')
        local changed=not anchorMatches or viewportKey~=key
        viewportKey=key
        canvas:SetPoint('RIGHT',host,'LEFT',0,0)
        border(canvas,maximized,true)
        if changed and map.OnFrameSizeChanged then map:OnFrameSizeChanged() end
    end
    if map.TitleCanvasSpacerFrame then
        map.TitleCanvasSpacerFrame:SetPoint('BOTTOMRIGHT',map,'TOPRIGHT',-3-width,-map.TitleCanvasSpacerFrame:GetHeight())
    end
    return host
end

local function anchorPage(frame,host,maximized,isQuestLog)
    if not frame then return end
    if not isQuestLog then
        local parent=frame:GetParent() or UIParent
        frame:SetScale(host:GetEffectiveScale()/parent:GetEffectiveScale())
        frame:SetFrameStrata(host:GetFrameStrata())
        frame:SetFrameLevel(host:GetFrameLevel()+1)
    end
    frame:ClearAllPoints()
    local offset=maximized and host.TabHeight or 0
    frame:SetPoint('TOPLEFT',host,'TOPLEFT',0,-offset)
    frame:SetPoint('BOTTOMRIGHT',host,'BOTTOMRIGHT',0,0)
    if not isQuestLog then ns.LayoutDockPanel(frame,maximized)
    else
        -- Blizzard caps the native illustration at its atlas height. A tall
        -- fullscreen log needs a dark base below it, without stretching art.
        if maximized and not frame.DockBackdrop then
            frame.DockBackdrop=frame:CreateTexture(nil,'BACKGROUND',nil,-8)
            frame.DockBackdrop:SetAllPoints(frame)
            frame.DockBackdrop:SetColorTexture(.075,.067,.05,1)
        end
        if frame.DockBackdrop then frame.DockBackdrop:SetShown(maximized) end
    end
end

function ns.SyncDockAlpha()
    local alpha=WorldMapFrame:GetAlpha()
    if column and column:GetAlpha()~=alpha then column:SetAlpha(alpha) end
    for _,key in ipairs(alphaFrames) do
        local frame=ns[key]
        if frame and frame:GetAlpha()~=alpha then frame:SetAlpha(alpha) end
    end
    local story=ns.GetStorySurfaces()
    if story then story:SetAlpha(story:GetParent()==WorldMapFrame and 1 or alpha) end
    if ns.StoryButton and not story then ns.StoryButton:SetAlpha(alpha*.4) end
end

local function extendMapFadeHover()
    local fader=PlayerMovementFrameFader
    if not (fader and fader.AddDeferredFrame and GetCVarBool) then return end
    local map=WorldMapFrame
    fader.AddDeferredFrame(map,.5,1,.5,function()
        if not GetCVarBool('mapFade') or map:IsMouseOver() then return false end
        local story=ns.GetStorySurfaces()
        for _,frame in ipairs({ns.DungeonFrame or false,ns.ZoneFrame or false,story or false}) do
            if frame and frame:IsVisible() and frame:IsMouseOver() then return false end
        end
        return true
    end)
end

function ns.SyncDock()
    if syncing or not ns.DungeonButton then return end
    if inCombat() then
        if not WorldMapFrame:IsShown() then
            for _,frame in ipairs({column or false,ns.QuestLogButton,ns.ZoneButton,ns.DungeonButton,
                ns.StoryButton,ns.DungeonFrame or false,ns.ZoneFrame or false,ns.GetStorySurfaces() or false}) do
                if frame then frame:Hide() end
            end
        end
        return
    end
    syncing=true
    ns.SetupDockHooks()
    local map=WorldMapFrame
    if map.SidePanelToggle then map.SidePanelToggle:Hide() end
    local story,oldToggle=ns.GetStorySurfaces()
    if oldToggle then oldToggle:Hide() end
    if ns.DungeonsOpen then selected='dungeons' elseif ns.ZoneQuestsOpen then selected='zones' end
    if selected=='story' and not story then selected='quests' end
    if not map:IsShown() then
        nativeQuestPreference(true)
        if column then column:Hide() end
        for _,frame in ipairs({ns.QuestLogButton,ns.ZoneButton,ns.DungeonButton,ns.StoryButton,
            ns.DungeonFrame or false,ns.ZoneFrame or false,story or false}) do if frame then frame:Hide() end end
        syncing=false;return
    end
    local maximized=map.IsMaximized and map:IsMaximized()
    local previousViewport=viewportKey
    local host=layoutColumn(map,maximized,story~=nil)
    local native=questLog()
    -- Do not call SetQuestLogPanelShown/SetDisplayState: those write forbidden
    -- panel-manager attributes. The map keeps its native quest-log object/parent.
    anchorPage(native,host,maximized,true)
    if native then
        nativeQuestPreference(selected=='quests')
        native:SetFrameStrata(host:GetFrameStrata())
        native:SetShown(selected=='quests')
    end
    if ns.DungeonFrame then ns.DungeonFrame:SetShown(selected=='dungeons') end
    if ns.ZoneFrame then ns.ZoneFrame:SetShown(selected=='zones') end
    if story then
        if selected=='story' then
            local mapID=map:GetMapID()
            if storyDirty or lastStoryMap~=mapID or lastStorySelection~=SpokenPlaces.selected or not story:IsShown() then
                storyDirty=false;lastStoryMap=mapID;lastStorySelection=SpokenPlaces.selected
                ns.RefreshFullscreenStory(story,SpokenPlaces)
            end
            story:Show()
        else story:Hide() end
    end
    -- Spoken listens to QuestLog's visibility and can reposition its page from
    -- those callbacks. Apply our slot anchors after the visibility changes.
    for _,frame in ipairs({ns.DungeonFrame or false,ns.ZoneFrame or false,story or false}) do
        if frame then anchorPage(frame,host,maximized) end
    end
    local keys={'quests','zones','dungeons','story'}
    local sideTabs={ns.QuestLogButton,ns.ZoneButton,ns.DungeonButton,ns.StoryButton}
    local textTabs={host.Quests,host.Zones,host.Dungeons,host.Story}
    local previous
    for index,key in ipairs(keys) do
        local tab=sideTabs[index]
        tab:SetScale(map:GetEffectiveScale()/UIParent:GetEffectiveScale())
        tab:SetFrameStrata(host:GetFrameStrata());tab:SetFrameLevel(host:GetFrameLevel()+20)
        tab:ClearAllPoints()
        if previous then tab:SetPoint('TOPLEFT',previous,'BOTTOMLEFT',0,-3)
        else tab:SetPoint('TOPLEFT',map.BorderFrame or map,'TOPRIGHT',0,-30) end
        tab:SetChecked(selected==key);tab:SetShown(not maximized)
        if key=='story' then
            -- Keep the four positions stable without a Places module installed.
            tab:SetAlpha(story and map:GetAlpha() or .4)
            tab.tooltipText=story and ns.L.spokenLore or ns.L.spokenUnavailable
        end
        if selected==key then PanelTemplates_SelectTab(textTabs[index]) else PanelTemplates_DeselectTab(textTabs[index]) end
        if key=='story' and not story then PanelTemplates_SetDisabledTabState(textTabs[index]) end
        previous=tab
    end
    ns.ActiveMapPanel=selected
    ns.SyncDockAlpha()
    syncing=false
    if viewportKey~=previousViewport then
        if ns.DungeonsOpen and ns.DungeonFrame then ns.UpdateDungeonFrame()
        elseif ns.ZoneQuestsOpen and ns.ZoneFrame then ns.UpdateZoneFrame() end
    end
end

local function createSideTab(name,label,artwork,key)
    local tab=CreateFrame('Frame',name,UIParent,'LargeSideTabButtonTemplate')
    tab.tooltipText=label;tab.Icon:SetTexture(artwork);tab:SetFillToInterior(true)
    tab:SetChecked(false);tab:EnableMouse(true)
    tab:SetCustomOnMouseUpHandler(function(_,button)
        if button and button~='LeftButton' then return end
        ns.SelectMapPanel(key)
    end)
    return tab
end

function ns.InstallDungeonButton()
    ns.QuestLogButton=createSideTab('QuestsStartsQuestLogButton',ns.L.questLog,'Interface\\QuestFrame\\UI-QuestLog-BookIcon','quests')
    ns.ZoneButton=createSideTab('QuestsStartsZoneButton',ns.L.zoneQuests,'Interface\\Icons\\Achievement_Quests_Completed_01','zones')
    ns.DungeonButton=createSideTab('QuestsStartsDungeonsButton',ns.L.dungeons,'Interface\\LFGFrame\\UI-LFG-PORTRAIT','dungeons')
    ns.StoryButton=createSideTab('QuestsStartsStoryButton',ns.L.spokenLore,'Interface\\Icons\\INV_Misc_Map02','story')
    WorldMapFrame:HookScript('OnShow',function()
        extendMapFadeHover()
        selected='quests';ns.DungeonsOpen=false;ns.ZoneQuestsOpen=false;storyDirty=true
        ns.SyncDock();ns.QueueDock()
    end)
    WorldMapFrame:HookScript('OnHide',function()
        selected='quests';ns.DungeonsOpen=false;ns.ZoneQuestsOpen=false;storyDirty=true
        nativeQuestPreference(true)
        ns.SyncDock()
    end)
    WorldMapFrame:HookScript('OnSizeChanged',function()if not syncing then ns.QueueDock() end end)
    WorldMapFrame:HookScript('OnUpdate',ns.SyncDockAlpha)
    -- Post-hooks only; never replace Blizzard methods or call its panel manager.
    for _,method in ipairs({'UpdateMaximizedSize','UpdateSpacerFrameAnchoring','SynchronizeDisplayState'}) do
        if type(WorldMapFrame[method])=='function' then
            hooksecurefunc(WorldMapFrame,method,function()if not syncing then ns.SyncDock() end end)
        end
    end
    for _,method in ipairs({'HandleUserActionOpenQuestLog','HandleUserActionToggleQuestLog'}) do
        if type(WorldMapFrame[method])=='function' then
            hooksecurefunc(WorldMapFrame,method,function()
                if WorldMapFrame:IsShown() then ns.SelectMapPanel('quests') end
            end)
        end
    end
    if QuestMapFrame_OpenToQuestDetails then
        hooksecurefunc('QuestMapFrame_OpenToQuestDetails',function()ns.SelectMapPanel('quests')end)
    end
    local events=CreateFrame('Frame')
    events:RegisterEvent('PLAYER_REGEN_ENABLED')
    events:SetScript('OnEvent',ns.SyncDock)
    ns.SyncDock()
end
