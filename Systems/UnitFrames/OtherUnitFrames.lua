-- Secure target, focus, and pet frames for the CoA 3.3.5 client.
if not GamePadX or not GamePadX.UnitFrames then return end
local GPX, Units = GamePadX, GamePadX.UnitFrames
local frames, nativeState = {}, {}
local definitions = {
    pet = {label="Pet", unit="pet", native="PetFrame", point="TOPLEFT", x=30, y=-300, defaultScale=.5},
    pettarget = {label="Pet Target", unit="pettarget", native="PetFrameToT", point="TOPLEFT", x=300, y=-300, defaultScale=.5},
    target = {label="Target", unit="target", native="TargetFrame", x=-320, y=-220},
    targettarget = {label="Target of Target", unit="targettarget", native="TargetFrameToT", x=-320, y=-305, compact=true},
    focus = {label="Focus", unit="focus", native="FocusFrame", x=-320, y=-380},
}
local order = {"target", "targettarget", "focus", "pet", "pettarget"}
local function combat() return InCombatLockdown and InCombatLockdown() end
local function config() local c=Units:GetConfig(); c.otherFrames=c.otherFrames or {}; return c.otherFrames end
local function settings(key)
    local all=config(); all[key]=all[key] or {}; return all[key]
end
function Units:IsOtherFrameEnabled(key)
    if not definitions[key] then return false end
    local enabled=settings(key).enabled
    if enabled==nil then return (key=="pet" or key=="pettarget") or (key~="targettarget" and self:IsEnabled()) end
    return enabled==true
end
local function nativeVisible(key, hide)
    local native = _G[definitions[key].native]
    if not native then return end
    if hide then
        if not nativeState[key] then
            nativeState[key] = {alpha=native:GetAlpha(), mouse=native:IsMouseEnabled()}
        end
        native:SetAlpha(0); native:EnableMouse(false)
    elseif nativeState[key] then
        native:SetAlpha(nativeState[key].alpha or 1)
        native:EnableMouse(nativeState[key].mouse and true or false)
        nativeState[key]=nil
    end
end
local function create(key)
    if frames[key] then return frames[key] end
    local def=definitions[key]
    local f=CreateFrame("Button", "WoWXUnit_"..key, UIParent, "SecureUnitButtonTemplate")
    f:SetWidth(def.compact and 180 or 240); f:SetHeight(def.compact and 42 or 58)
    f:SetScale(tonumber(settings(key).scale) or def.defaultScale or 1)
    f:SetAlpha(tonumber(settings(key).alpha) or 1)
    f:SetFrameStrata("MEDIUM"); f:SetClampedToScreen(true); f:EnableMouse(true); f:SetMovable(true)
    f:RegisterForDrag("LeftButton"); f:RegisterForClicks("AnyUp")
    f:SetAttribute("unit",def.unit); f:SetAttribute("type1","target")
    Units:InstallUnitMenu(f,def.unit)
    local marker=f:CreateTexture(nil,"OVERLAY")
    marker:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    marker:SetWidth(20); marker:SetHeight(20); marker:SetPoint("TOP",f,"TOP",0,8); marker:Hide()
    f.raidMarker=marker
    Units:CreateLevelBadge(f,def.unit); Units:CreateClassificationBadge(f)
    f:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
    if Units.CreateDebuffShade then Units:CreateDebuffShade(f) end
    f:SetBackdropColor(.04,.06,.1,.38); f:SetBackdropBorderColor(.22,.66,.98,.9)
    local portrait
    if not def.compact then
        local portraitBackground=f:CreateTexture(nil,"BACKGROUND")
        portraitBackground:SetPoint("TOPLEFT",f,"TOPLEFT",5,-5); portraitBackground:SetWidth(48); portraitBackground:SetHeight(48)
        portraitBackground:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background"); portraitBackground:SetVertexColor(.06,.09,.13,.9)
        portrait=CreateFrame("PlayerModel",nil,f); portrait:SetAllPoints(portraitBackground); portrait:EnableMouse(false)
        pcall(portrait.SetScript,portrait,"OnModelLoaded",function(model) Units:ApplyPortraitCamera(model) end)
        local portraitBorder=CreateFrame("Frame",nil,f); portraitBorder:SetAllPoints(portraitBackground); portraitBorder:EnableMouse(false)
        portraitBorder:SetFrameLevel(portrait:GetFrameLevel()+1)
        portraitBorder:SetBackdrop({edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=8})
        portraitBorder:SetBackdropBorderColor(.22,.66,.98,.9)
        f.portraitBorder=portraitBorder
    end
    local left=def.compact and 6 or 60; local width=def.compact and 168 or 174
    local name=f:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    name:SetPoint("TOPLEFT",f,"TOPLEFT",left,-5); name:SetWidth(width); name:SetJustifyH("LEFT")
    local health=CreateFrame("StatusBar",nil,f); health:SetPoint("TOPLEFT",f,"TOPLEFT",left,def.compact and -20 or -22); health:SetWidth(width); health:SetHeight(def.compact and 12 or 14)
    health:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); health:SetStatusBarColor(.18,.7,.25)
    local healthText=health:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); healthText:SetPoint("CENTER",health,"CENTER",0,0)
    local power=CreateFrame("StatusBar",nil,f); power:SetPoint("TOPLEFT",f,"TOPLEFT",left,-40); power:SetWidth(width); power:SetHeight(10)
    power:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); power:SetStatusBarColor(.18,.45,.92)
    local powerText=power:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); powerText:SetPoint("CENTER",power,"CENTER",0,0)
    if def.compact then power:Hide() end
    f.portrait,f.nameText,f.health,f.healthText,f.power,f.powerText=portrait,name,health,healthText,power,powerText
    if not def.compact then
        f.auras={}
        for index=1,80 do
            local aura=CreateFrame("Button",nil,f)
            aura:SetWidth(24); aura:SetHeight(24)
            local icon=aura:CreateTexture(nil,"ARTWORK"); icon:SetAllPoints(aura)
            local cooldown=CreateFrame("Cooldown",nil,aura,"CooldownFrameTemplate"); cooldown:SetAllPoints(aura)
            local border=aura:CreateTexture(nil,"OVERLAY")
            border:SetTexture("Interface\\Buttons\\UI-Debuff-Overlays"); border:SetAllPoints(aura); border:SetTexCoord(.296875,.5703125,0,.515625); border:Hide()
            local countLayer=CreateFrame("Frame",nil,aura); countLayer:SetAllPoints(aura); countLayer:SetFrameLevel(cooldown:GetFrameLevel()+1)
            local count=countLayer:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); count:SetPoint("BOTTOMRIGHT",countLayer,"BOTTOMRIGHT",0,0)
            aura:SetScript("OnEnter",function(self)
                if not GameTooltip or not self.auraIndex then return end
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
                if self.filter=="HARMFUL" then GameTooltip:SetUnitDebuff(def.unit,self.auraIndex)
                else GameTooltip:SetUnitBuff(def.unit,self.auraIndex) end
                GameTooltip:Show()
            end)
            aura:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
            aura.icon,aura.count,aura.cooldown,aura.border=icon,count,cooldown,border; aura:Hide(); f.auras[index]=aura
        end
        f.aurasDirty=true
        local cast=CreateFrame("StatusBar",nil,f)
        cast:SetPoint("TOPLEFT",f,"BOTTOMLEFT",60,-2); cast:SetWidth(174); cast:SetHeight(10)
        cast:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); cast:SetStatusBarColor(.9,.68,.2)
        local castText=cast:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); castText:SetPoint("CENTER",cast,"CENTER",0,0)
        cast:Hide(); f.cast,f.castText=cast,castText
        Units:PositionLevelBadge(f)
    end
    local function startMove()
        if not combat() and GPX.VisualBar and not GPX.VisualBar:IsLocked() then f:StartMoving(); f.moving=true end
    end
    local function stopMove()
        if not f.moving then return end
        f.moving=nil; f:StopMovingOrSizing()
        local point,_,relativePoint,x,y=f:GetPoint()
        settings(key).position={point=point,relativePoint=relativePoint,x=x,y=y}
    end
    f:SetScript("OnDragStart",startMove); f:SetScript("OnDragStop",stopMove)
    Units:CreateLayoutHandle(f,def.label,startMove,stopMove)
    f:SetScript("OnShow",function(self)
        if UnitExists(def.unit) then
            self.aurasDirty=true
            if self.portrait then Units:SetPortraitUnit(self.portrait,def.unit) end
            Units:UpdateOtherFrame(key)
        end
    end)
    local p=settings(key).position
    local anchor=def.point or "TOPRIGHT"
    if p then f:SetPoint(p.point or anchor,UIParent,p.relativePoint or anchor,p.x or def.x,p.y or def.y)
    else f:SetPoint(anchor,UIParent,anchor,def.x,def.y) end
    f:Hide(); frames[key]=f
    return f
end
function Units:UpdateOtherEditMode()
    if combat() then self.pendingOtherFrames=true; return end
    local editing=GPX.db and GPX.db.enabled and GPX.VisualBar and not GPX.VisualBar:IsLocked()
    for _,key in ipairs(order) do
        local f,def=frames[key],definitions[key]
        if f and self:IsOtherFrameEnabled(key) then
            if editing then
                if not f.editWatching then
                    if UnregisterUnitWatch then UnregisterUnitWatch(f) end
                    f.editWatching=true
                end
                if f.editHandle then f.editHandle:Show() end
                if not UnitExists(def.unit) then
                    if not f.editPreview then
                        f.editPreview=true; f.nameText:SetText(def.label.." (preview)")
                        f.health:SetMinMaxValues(0,100); f.health:SetValue(80); f.health:SetStatusBarColor(.18,.7,.25)
                        f.healthText:SetText("80 / 100")
                        if f.power then f.power:SetMinMaxValues(0,100); f.power:SetValue(60) end
                        if f.powerText then f.powerText:SetText("60 / 100") end
                        if f.auras then for _,aura in ipairs(f.auras) do aura:Hide() end end
                        if f.cast then f.cast:Hide() end
                    end
                elseif f.editPreview then
                    f.editPreview=nil; f.aurasDirty=true; self:UpdateOtherFrame(key)
                end
                if not f:IsShown() then f:Show() end
            elseif f.editWatching then
                f.editWatching=nil; f.editPreview=nil
                if f.editHandle then f.editHandle:Hide() end
                if RegisterUnitWatch then RegisterUnitWatch(f) end
                self:UpdateOtherFrame(key)
            end
        end
    end
end
function Units:GetOtherFrame(key) return frames[key] end
function Units:GetOtherFrameSettings(key) if definitions[key] then return settings(key) end end
function Units:UpdateOtherFrameChrome(r,g,b,a)
    for _,f in pairs(frames) do
        f:SetBackdropBorderColor(r,g,b,a)
        if f.portraitBorder then f.portraitBorder:SetBackdropBorderColor(r,g,b,a) end
        if f.levelBadge then f.levelBadge:SetBackdropBorderColor(r,g,b,a) end
    end
end
function Units:RefreshOtherBadges()
    for _,key in ipairs(order) do
        local f=frames[key]
        if f then self:PositionLevelBadge(f); self:UpdateClassificationBadge(f,definitions[key].unit) end
    end
end
function Units:GetLayoutSnapshot()
    local cfg=self:GetConfig()
    local snapshot={player={position=GPX:DeepCopy(cfg.position or {point="TOPLEFT",relativePoint="TOPLEFT",x=30,y=-220}),scale=tonumber(cfg.scale) or 1,alpha=tonumber(cfg.alpha) or 1}, other={}}
    for _,key in ipairs(order) do
        local def, value=definitions[key],settings(key)
        snapshot.other[key]={position=GPX:DeepCopy(value.position or {point=def.point or "TOPRIGHT",relativePoint=def.point or "TOPRIGHT",x=def.x,y=def.y}),scale=tonumber(value.scale) or def.defaultScale or 1,alpha=tonumber(value.alpha) or 1}
    end
    if self.Group then snapshot.group=self.Group:GetLayoutSnapshot() end
    return snapshot
end
function Units:ApplyLayoutSnapshot(snapshot)
    if type(snapshot)~="table" or combat() then return false end
    local cfg=self:GetConfig()
    if snapshot.player then
        if snapshot.player.position then self:SetPosition(snapshot.player.position) end
        if snapshot.player.scale then
            cfg.scale=tonumber(snapshot.player.scale) or 1
            if self.frame then self.frame:SetScale(cfg.scale) end
        end
    end
    if snapshot.player and snapshot.player.alpha~=nil then
        cfg.alpha=tonumber(snapshot.player.alpha) or 1
        if self.frame then self.frame:SetAlpha(cfg.alpha) end
    end
    for _,key in ipairs(order) do
        local saved=snapshot.other and snapshot.other[key]
        if saved then
            local value=settings(key)
            if saved.position then value.position=GPX:DeepCopy(saved.position) end
            if saved.scale then value.scale=tonumber(saved.scale) or 1 end
            if saved.alpha~=nil then value.alpha=tonumber(saved.alpha) or 1 end
            local f,p=frames[key],value.position
            if f then
                if p then f:ClearAllPoints(); f:SetPoint(p.point or "TOPRIGHT",UIParent,p.relativePoint or "TOPRIGHT",p.x or 0,p.y or 0) end
                f:SetScale(value.scale or 1)
                if saved.alpha~=nil then f:SetAlpha(value.alpha) end
            end
        end
    end
    if snapshot.group and self.Group then self.Group:ApplyLayoutSnapshot(snapshot.group) end
    return true
end
function Units:UpdateOtherFrame(key)
    local f,def=frames[key],definitions[key]
    if not f or not UnitExists(def.unit) then return end
    local unit=def.unit
    if f.aurasDirty and self.UpdateDebuffShade then self:UpdateDebuffShade(f,unit) end
    self:UpdateRaidMarker(f,unit)
    f.nameText:SetText(UnitName(unit) or def.label)
    self:UpdateLevelBadge(f,unit); self:UpdateClassificationBadge(f,unit)
    local maximum=math.max(1,UnitHealthMax(unit) or 1); local current=UnitHealth(unit) or 0
    f.health:SetMinMaxValues(0,maximum); f.health:SetValue(current)
    self:UpdateHealthColor(f.health,current,maximum)
    f.healthText:SetText(self:GetUnitHealthStatus(unit) or (tostring(current).." / "..tostring(maximum)))
    if not def.compact then
        local maxPower=math.max(1,UnitManaMax(unit) or 1)
        f.power:SetMinMaxValues(0,maxPower); f.power:SetValue(UnitMana(unit) or 0)
        f.powerText:SetText(tostring(UnitMana(unit) or 0).." / "..tostring(maxPower))
        local powerType=UnitPowerType and UnitPowerType(unit) or 0
        local colors={[0]={.18,.45,.92},[1]={.9,.18,.18},[2]={1,.5,.2},[3]={.95,.8,.15},[6]={.2,.8,.95}}
        local c=colors[powerType] or colors[0]; f.power:SetStatusBarColor(c[1],c[2],c[3])
        if UnitAura and f.aurasDirty then
            f.aurasDirty=false
            local debuffCount=0
            for index=1,40 do if not UnitAura(unit,index,"HARMFUL") then break end; debuffCount=debuffCount+1 end
            for _,filter in ipairs({"HARMFUL","HELPFUL"}) do
                local offset=filter=="HARMFUL" and 0 or 40
                for index=1,40 do
                    local aura=f.auras[offset+index]
                    local auraName,_,icon,count,debuffType,duration,expiration=UnitAura(unit,index,filter)
                    if auraName then
                        local row=math.floor((index-1)/6)+(filter=="HELPFUL" and math.ceil(debuffCount/6) or 0)
                        aura:ClearAllPoints(); aura:SetPoint("TOPLEFT",f,"TOPRIGHT",5+((index-1)%6)*26,-5-row*26)
                        aura.auraIndex,aura.filter=index,filter
                        aura.icon:SetTexture(icon); aura.count:SetText((tonumber(count) or 0)>1 and tostring(count) or ""); aura:Show()
                        if filter=="HARMFUL" then
                            local color=DebuffTypeColor and (DebuffTypeColor[debuffType] or DebuffTypeColor.none)
                            aura.border:SetVertexColor(color and color.r or .8,color and color.g or 0,color and color.b or 0); aura.border:Show()
                        else aura.border:Hide() end
                        if CooldownFrame_SetTimer and duration and duration>0 and expiration then
                            CooldownFrame_SetTimer(aura.cooldown,expiration-duration,duration,1); aura.cooldown:Show()
                        else aura.cooldown:Hide() end
                    else aura:Hide() end
                end
            end
        end
        local name,rank,displayName,icon,startMS,endMS
        if UnitCastingInfo then name,rank,displayName,icon,startMS,endMS=UnitCastingInfo(unit) end
        local channel=false
        if not name and UnitChannelInfo then name,rank,displayName,icon,startMS,endMS=UnitChannelInfo(unit); channel=true end
        if name and startMS and endMS and endMS>startMS and GetTime then
            local now=GetTime()*1000
            f.cast:SetMinMaxValues(startMS,endMS)
            f.cast:SetValue(channel and math.max(startMS,endMS-(now-startMS)) or math.min(endMS,now))
            f.castText:SetText(name); f.cast:Show()
        else f.cast:Hide() end
    end
end
function Units:RefreshOtherFrames()
    if combat() then self.pendingOtherFrames=true; return end
    self.pendingOtherFrames=nil
    for _,key in ipairs(order) do
        local enabled=GPX.db and GPX.db.enabled and self:IsOtherFrameEnabled(key)
        local f=frames[key]
        if enabled then
            f=f or create(key)
            f.editPreview=nil; f.editWatching=nil
            if RegisterUnitWatch then RegisterUnitWatch(f) end
            nativeVisible(key,true)
            if f.portrait and UnitExists(definitions[key].unit) then Units:SetPortraitUnit(f.portrait,definitions[key].unit) end
            self:UpdateOtherFrame(key)
        else
            if f then f.editPreview=nil; f.editWatching=nil; if f.editHandle then f.editHandle:Hide() end; if UnregisterUnitWatch then UnregisterUnitWatch(f) end; f:Hide() end
            nativeVisible(key,false)
        end
    end
    self:UpdateOtherEditMode()
end
function Units:SetOtherFrameEnabled(key,enabled)
    if not definitions[key] then return false end
    if combat() then GPX:Print("Change unit frames after combat."); return false end
    settings(key).enabled=enabled and true or false
    self:RefreshOtherFrames(); return true
end
local events=CreateFrame("Frame")
for _,event in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_LEVEL_UP","PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED","UNIT_PET","RAID_TARGET_UPDATE","UNIT_TARGET","UNIT_LEVEL","UNIT_CLASSIFICATION_CHANGED","UNIT_CONNECTION","UNIT_FLAGS","UNIT_AURA","UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_MANA","UNIT_MAXMANA","UNIT_RAGE","UNIT_ENERGY","UNIT_RUNIC_POWER","UNIT_DISPLAYPOWER","UNIT_PORTRAIT_UPDATE","UNIT_MODEL_CHANGED","UNIT_SPELLCAST_START","UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_DELAYED","UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_CHANNEL_UPDATE","UNIT_SPELLCAST_CHANNEL_STOP","UNIT_SPELLCAST_INTERRUPTED","UNIT_SPELLCAST_FAILED"}) do pcall(events.RegisterEvent,events,event) end
pcall(events.RegisterEvent,events,"SPELLS_CHANGED")
events:SetScript("OnEvent",function(_,event,unit)
    if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then Units:RefreshOtherFrames() end
    if event=="PLAYER_REGEN_ENABLED" and Units.pendingBadgeLayout then Units:RefreshBadges() end
    for _,key in ipairs(order) do
        local f=frames[key]; local token=definitions[key].unit
        if f and (not unit or event=="PLAYER_LEVEL_UP" or unit==token or (key=="targettarget" and unit=="target") or (key=="pettarget" and event=="UNIT_TARGET" and unit=="pet") or (key=="pettarget" and event=="UNIT_PET" and unit=="player") or (key=="pet" and event=="UNIT_PET" and unit=="player")) then
            if event=="UNIT_AURA" or event=="SPELLS_CHANGED" or event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_FOCUS_CHANGED" or event=="PLAYER_ENTERING_WORLD" or event=="UNIT_TARGET" or event=="UNIT_PET" then f.aurasDirty=true end
            if f.portrait and UnitExists(token) and (event=="PLAYER_TARGET_CHANGED" or event=="PLAYER_FOCUS_CHANGED" or event=="UNIT_TARGET" or event=="UNIT_PORTRAIT_UPDATE" or event=="UNIT_MODEL_CHANGED" or event=="UNIT_PET") then Units:SetPortraitUnit(f.portrait,token) end
            Units:UpdateOtherFrame(key)
        end
    end
    Units:UpdateOtherEditMode()
end)
events:SetScript("OnUpdate",function(self,elapsed)
    self.elapsed=(self.elapsed or 0)+elapsed
    if self.elapsed < .15 then return end
    self.elapsed=0
    for _,key in ipairs({"target","focus"}) do
        local f=frames[key]
        if f and f.cast and f.cast:IsShown() then Units:UpdateOtherFrame(key) end
    end
end)
