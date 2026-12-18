-- CoA / 3.3.5 exploration notes. Locations are observed player positions,
-- not a server database or an assertion that a resource is currently spawned.
if not GamePadX then return end
local GPX=GamePadX
local Map={pins={}}
GPX.DiscoveryMap=Map
local herbs={peacebloom=true,silverleaf=true,earthroot=true,mageroyal=true,briarthorn=true,stranglekelp=true,bruiseweed=true,wildsteelbloom=true,grave_moss=true,kingsblood=true,liferoot=true,fadeleaf=true,goldthorn=true,khadgars_whisker=true,wintersbite=true,firebloom=true,purple_lotus=true,arthas_tears=true,sungrass=true,blindweed=true,ghost_mushroom=true,gromsblood=true,golden_sansam=true,dreamfoil=true,mountain_silversage=true,plaguebloom=true,icecap=true,black_lotus=true,felweed=true,dreaming_glory=true,ragveil=true,terocone=true,ancient_lichen=true,netherbloom=true,nightmare_vine=true,mana_thistle=true,goldclover=true,talandras_rose=true,tiger_lily=true,adder_s_tongue=true,lichbloom=true,icethorn=true,frost_lotus=true}
local icons={mine="Interface\\Icons\\Trade_Mining",herb="Interface\\Icons\\Trade_Herbalism",treasure="Interface\\Icons\\INV_Misc_Chest_01",note="Interface\\Icons\\INV_Misc_Note_01"}
local function classify(name)
    if type(name)~="string" then return nil end
    local n=string.lower(name)
    if n:find("vein",1,true) or n:find("deposit",1,true) or n:find("ore node",1,true) then return "mine" end
    if herbs[n:gsub("[^%w]+","_"):gsub("_+$","")] then return "herb" end
    if n:find("chest",1,true) or n:find("footlocker",1,true) then return "treasure" end
end
function Map:GetConfig()
    if not GPX.db then return nil end
    GPX.db.ui=GPX.db.ui or {}; GPX.db.ui.discoveryMap=GPX.db.ui.discoveryMap or {}
    return GPX.db.ui.discoveryMap
end
function Map:GetRealmData()
    WoWXProfilesDB=WoWXProfilesDB or {}; WoWXProfilesDB.mapDiscoveries=WoWXProfilesDB.mapDiscoveries or {}
    local realm=(GetRealmName and GetRealmName()) or ""
    if realm=="" then return nil end
    WoWXProfilesDB.mapDiscoveries[realm]=WoWXProfilesDB.mapDiscoveries[realm] or {nodes={}}
    return WoWXProfilesDB.mapDiscoveries[realm]
end
function Map:PlayerPosition()
    if not (GetPlayerMapPosition and GetCurrentMapAreaID and SetMapToCurrentZone) then return nil end
    if WorldMapFrame and WorldMapFrame:IsShown() then return nil end
    SetMapToCurrentZone()
    local zone=GetCurrentMapAreaID(); local x,y=GetPlayerMapPosition("player")
    if not zone or zone<=0 or not x or not y or x<=0 or y<=0 then return nil end
    local floor=GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    return zone,floor,x,y
end
function Map:Record(kind,name)
    local data=self:GetRealmData(); local zone,floor,x,y=self:PlayerPosition()
    if not data or not zone or not kind or not name or name=="" then return false end
    local now=time and time() or nil
    for _,node in ipairs(data.nodes) do
        if node.zone==zone and node.floor==floor and node.kind==kind and node.name==name
            and math.abs(node.x-x)<.001 and math.abs(node.y-y)<.001 then
            if now and node.lastCollected and now>=node.lastCollected then node.lastInterval=now-node.lastCollected end
            node.lastCollected=now; node.count=(node.count or 1)+1
            self:Refresh(); return true
        end
    end
    data.nodes[#data.nodes+1]={zone=zone,floor=floor,x=x,y=y,kind=kind,name=name,firstSeen=now,lastCollected=now,count=1}
    self:Refresh(); return true
end
function Map:Refresh()
    for _,pin in ipairs(self.pins) do pin:Hide() end
    local cfg=self:GetConfig()
    if not cfg or cfg.showPins==false or not GPX.db.enabled or not WorldMapFrame or not WorldMapFrame:IsShown() or not WorldMapButton or not GetCurrentMapAreaID then return end
    local data=self:GetRealmData(); if not data then return end
    local zone=GetCurrentMapAreaID(); local floor=GetCurrentMapDungeonLevel and GetCurrentMapDungeonLevel() or 0
    local index=0
    for _,node in ipairs(data.nodes) do
        if node.zone==zone and node.floor==floor and type(node.x)=="number" and type(node.y)=="number" then
            index=index+1
            if index>300 then break end
            local pin=self.pins[index]
            if not pin then
                pin=CreateFrame("Button",nil,WorldMapButton); pin:SetWidth(16); pin:SetHeight(16)
                pin:SetFrameLevel(WorldMapButton:GetFrameLevel()+5)
                local texture=pin:CreateTexture(nil,"ARTWORK"); texture:SetAllPoints(pin); pin.icon=texture
                pin:SetScript("OnEnter",function(self)
                    if not GameTooltip or not self.node then return end
                    local n=self.node; GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText(n.name)
                    GameTooltip:AddLine("Observed location (approximate)",.8,.85,1)
                    if n.firstSeen and date then GameTooltip:AddLine("First recorded: "..date("%Y-%m-%d %H:%M",n.firstSeen),1,1,1) end
                    if n.count and n.count>1 then GameTooltip:AddLine("Nearby matching collections: "..n.count,1,1,1) end
                    if n.lastInterval then GameTooltip:AddLine("Between last collections: "..math.floor(n.lastInterval/60).."m "..(n.lastInterval%60).."s (not a respawn timer)",.8,.85,1) end
                    GameTooltip:Show()
                end)
                pin:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
                self.pins[index]=pin
            end
            pin.node=node; pin.icon:SetTexture(icons[node.kind] or icons.note)
            pin:ClearAllPoints(); pin:SetPoint("CENTER",WorldMapButton,"TOPLEFT",node.x*WorldMapButton:GetWidth(),-node.y*WorldMapButton:GetHeight()); pin:Show()
        end
    end
end
function Map:CaptureTooltip()
    if not GameTooltip or not GameTooltip.IsShown or not GameTooltip:IsShown() then return end
    local text=_G.GameTooltipTextLeft1
    local name=text and text.GetText and text:GetText()
    local kind=classify(name)
    if kind then self.hover={name=name,kind=kind,at=GetTime and GetTime() or 0}
    elseif name and self.hover and name~=self.hover.name then self.hover=nil end
end
function Map:OnEvent(event,...)
    local cfg=self:GetConfig()
    if event=="PLAYER_LOGIN" then
        if WorldMapFrame and WorldMapFrame.HookScript then WorldMapFrame:HookScript("OnShow",function() Map:Refresh() end) end
        if WorldMapButton and WorldMapButton.HookScript then WorldMapButton:HookScript("OnSizeChanged",function() Map:Refresh() end) end
        if hooksecurefunc and WorldMapFrame_Update then hooksecurefunc("WorldMapFrame_Update",function() Map:Refresh() end) end
    elseif event=="UNIT_SPELLCAST_SENT" and cfg and cfg.record~=false and GPX.db.enabled then
        local unit,spell,_,target=...
        if unit~="player" then return end
        local kind
        if GetSpellInfo and spell==GetSpellInfo(2575) then kind="mine"
        elseif GetSpellInfo and spell==GetSpellInfo(2366) then kind="herb"
        elseif GetSpellInfo and (spell==GetSpellInfo(3365) or spell==GetSpellInfo(22810) or spell==GetSpellInfo(1804)) then kind="treasure" end
        self.pendingGather=nil
        if kind then
            self:CaptureTooltip()
            local h=self.hover; local now=GetTime and GetTime() or 0
            local name=type(target)=="string" and target~="" and target or (h and now-h.at<=5 and h.name)
            -- Chests require a recognizable object name; gathering casts can
            -- use any target name, including server-specific herbs or veins.
            if name and (kind~="treasure" or classify(name)=="treasure") then
                self.pendingGather={name=name,kind=kind,at=now}
            end
        end
    elseif event=="UNIT_SPELLCAST_FAILED" or event=="UNIT_SPELLCAST_INTERRUPTED" then
        local unit=...; if unit=="player" then self.pendingGather=nil end
    elseif event=="LOOT_OPENED" and cfg and cfg.record~=false and GPX.db.enabled then
        self:CaptureTooltip()
        local h=self.hover; local pending=self.pendingGather; local now=GetTime and GetTime() or 0
        if pending and now-pending.at<=20 then
            if self:Record(pending.kind,pending.name) then self.pendingGather=nil; self.hover=nil end
        elseif h and h.kind=="treasure" and now-h.at<=1 then
            if self:Record(h.kind,h.name) then self.hover=nil end
        end
    elseif event=="LOOT_CLOSED" then self.pendingGather=nil; self.hover=nil
    elseif event=="ZONE_CHANGED_NEW_AREA" then self:Refresh() end
end
function Map:Slash(message)
    local cmd,rest=tostring(message or ""):match("^(%S+)%s*(.*)$")
    cmd=string.lower(cmd or "status")
    if cmd=="mark" then
        if rest=="" then GPX:Print("Use /wowx map mark <name> to save your current location."); return end
        GPX:Print(self:Record("note",rest) and "Saved your current location on this realm's world map." or "Location unavailable; close the world map and try again.")
    else
        local data=self:GetRealmData(); GPX:Print("Map discoveries: "..tostring(data and #data.nodes or 0).." on this realm. /wowx map mark <name> saves your location.")
    end
end
local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","UNIT_SPELLCAST_SENT","UNIT_SPELLCAST_FAILED","UNIT_SPELLCAST_INTERRUPTED","LOOT_OPENED","LOOT_CLOSED","ZONE_CHANGED_NEW_AREA"}) do pcall(events.RegisterEvent,events,event) end
events:SetScript("OnEvent",function(_,event,...) Map:OnEvent(event,...) end)
events:SetScript("OnUpdate",function(self,elapsed)
    self.elapsed=(self.elapsed or 0)+elapsed
    if self.elapsed<.25 then return end; self.elapsed=0
    local cfg=Map:GetConfig()
    if cfg and cfg.record~=false and GPX.db.enabled then Map:CaptureTooltip() end
end)
