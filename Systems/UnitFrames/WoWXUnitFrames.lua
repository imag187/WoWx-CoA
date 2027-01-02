-- WoWX player frame for the 3.3.5 client. Resource data is provided by class profiles.
if not GamePadX then return end
local GPX = GamePadX
local UnitFrames = {}
GPX.UnitFrames = UnitFrames
local statusColors={Magic={.35,.7,1},Curse={.7,.3,.9},Disease={.9,.8,.2},Poison={.2,.8,.3}}
local statusPriority={"Magic","Curse","Poison","Disease"}
local classPriority={MAGE={"Curse"},DRUID={"Curse","Poison"},PRIEST={"Magic","Disease"},WARLOCK={"Magic"},PALADIN={"Magic","Poison","Disease"},SHAMAN={"Curse","Poison","Disease"},ROGUE={"Poison"}}

function UnitFrames:CreateDebuffShade(frame)
    local layer=CreateFrame("Frame",nil,frame)
    layer:SetAllPoints(frame); layer:EnableMouse(false); layer:SetFrameLevel(frame:GetFrameLevel()+8)
    local tint=layer:CreateTexture(nil,"ARTWORK"); tint:SetAllPoints(layer); tint:SetTexture("Interface\\Buttons\\WHITE8X8"); layer:Hide()
    frame.statusShade,frame.statusShadeTexture=layer,tint
end

-- Match XPerl's cure-first type priority, but only promote capabilities that
-- WoWX has verified in the player's spellbook. Unknown classes use the
-- common Magic / Curse / Poison / Disease order instead of guessed dispels.
function UnitFrames:UpdateDebuffShade(frame,unit)
    if not frame.statusShade then return end
    local present={}
    local reader=UnitDebuff
    if reader then
        for index=1,40 do
            local name,_,_,_,kind=reader(unit,index)
            if not name then break end
            if statusColors[kind] then present[kind]=true end
        end
    end
    local cues=GPX.UnitFrameCues
    local capable=cues and cues.GetPlayerDispelTypes and cues:GetPlayerDispelTypes() or {}
    local class; if UnitClass then local _,token=UnitClass("player"); class=token end
    local order=classPriority[class] or statusPriority
    local selected
    for _,kind in ipairs(order) do if present[kind] and capable[kind] then selected=kind; break end end
    if not selected then for _,kind in ipairs(statusPriority) do if present[kind] and capable[kind] then selected=kind; break end end end
    if not selected then for _,kind in ipairs(statusPriority) do if present[kind] then selected=kind; break end end end
    local color=selected and statusColors[selected]
    if color then frame.statusShadeTexture:SetVertexColor(color[1],color[2],color[3],.26); frame.statusShade:Show()
    else frame.statusShade:Hide() end
    return selected
end

function UnitFrames:ApplyPortraitCamera(model)
    if model.SetCamera then pcall(model.SetCamera, model, 0) end
    if model.SetPortraitZoom then pcall(model.SetPortraitZoom, model, 1) end
    if model.SetCamDistanceScale then pcall(model.SetCamDistanceScale, model, 0.65) end
end
function UnitFrames:SetPortraitUnit(model, unit)
    model:SetUnit(unit)
    self:ApplyPortraitCamera(model)
end
function UnitFrames:InstallUnitMenu(frame, unit)
    if not (UIDropDownMenu_Initialize and UnitPopup_ShowMenu and ToggleDropDownMenu) then return end
    -- The legacy dropdown implementation derives child globals from GetName().
    local menuName = "WoWXUnitMenu_" .. unit
    local dropdown = _G[menuName] or CreateFrame("Frame", menuName, UIParent, "UIDropDownMenuTemplate")
    UIDropDownMenu_Initialize(dropdown, function(selfMenu)
        -- Secure group headers can assign a different unit to an existing
        -- button; resolve it when opening the menu, not when creating it.
        local unit = (frame.GetAttribute and frame:GetAttribute("unit")) or unit
        local menu, name, id = "TARGET", nil, nil
        if unit == "player" or (UnitIsUnit and UnitIsUnit(unit, "player")) then
            menu = "SELF"
        elseif unit == "focus" then
            menu = "FOCUS"
        elseif UnitIsUnit and UnitIsUnit(unit, "pet") then
            menu = "PET"
        elseif UnitIsPlayer and UnitIsPlayer(unit) then
            id = UnitInRaid and UnitInRaid(unit)
            if id then menu = "RAID_PLAYER"; name = UnitName(unit)
            elseif UnitInParty and UnitInParty(unit) then menu = "PARTY"; name = UnitName(unit)
            else menu = "PLAYER"; name = UnitName(unit) end
        else
            name = RAID_TARGET_ICON
        end
        UnitPopup_ShowMenu(selfMenu, menu, unit, name, id)
    end, "MENU")
    frame:SetAttribute("*type2", "menu")
    frame.menu = function(selfFrame)
        ToggleDropDownMenu(1, nil, dropdown, selfFrame, 0, 0)
    end
end
function UnitFrames:UpdateRaidMarker(frame, unit)
    if not frame or not frame.raidMarker then return end
    local index = GetRaidTargetIndex and GetRaidTargetIndex(unit)
    if index and SetRaidTargetIconTexture then
        SetRaidTargetIconTexture(frame.raidMarker, index)
        frame.raidMarker:Show()
    else frame.raidMarker:Hide() end
end
-- Use one edit handle for every unit surface, matching the bar's gold chrome.
function UnitFrames:CreateLayoutHandle(frame,label,onStart,onStop,width)
    local handle=CreateFrame("Button",nil,frame)
    handle:SetWidth(width or 150); handle:SetHeight(20); handle:SetPoint("BOTTOMLEFT",frame,"TOPLEFT",0,2)
    handle:SetFrameStrata("HIGH")
    handle:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=9})
    handle:SetBackdropColor(.1,.08,.03,.75); handle:SetBackdropBorderColor(.96,.8,.22,.85)
    local text=handle:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    text:SetPoint("CENTER",handle,"CENTER",0,0); text:SetText(label.." - Drag"); text:SetTextColor(1,.92,.58)
    handle:RegisterForDrag("LeftButton"); handle:SetScript("OnDragStart",onStart); handle:SetScript("OnDragStop",onStop)
    handle:Hide(); frame.editHandle=handle
    return handle
end
function UnitFrames:UpdateChrome()
    local bar=GPX.VisualBar
    local editing=bar and bar.IsEditChromeActive and bar:IsEditChromeActive()
    local r,g,b,a
    if editing then r,g,b,a=0.96,0.8,0.22,0.96 else r,g,b,a=0.22,0.66,0.98,0.9 end
    if self.frame then
        if self.frame.editHandle and not (InCombatLockdown and InCombatLockdown()) then
            if GPX.db and GPX.db.enabled and bar and not bar:IsLocked() and self:IsEnabled() then self.frame.editHandle:Show() else self.frame.editHandle:Hide() end
        end
        self.frame:SetBackdropBorderColor(r,g,b,a)
        if self.frame.portraitBorder then self.frame.portraitBorder:SetBackdropBorderColor(r,g,b,a) end
        if self.frame.levelBadge then self.frame.levelBadge:SetBackdropBorderColor(r,g,b,a) end
    end
    if self.UpdateOtherFrameChrome then self:UpdateOtherFrameChrome(r,g,b,a) end
    if self.UpdateOtherEditMode then self:UpdateOtherEditMode() end
    if self.Group then self.Group:UpdateEditMode() end
end

local function inCombat() return InCombatLockdown and InCombatLockdown() end
local function clamp(value, low, high) return math.max(low, math.min(high, value)) end

-- Smoothly move from green through yellow to red as health is lost.
function UnitFrames:UpdateHealthColor(bar, current, maximum)
    local fraction = clamp((tonumber(current) or 0) / math.max(1, tonumber(maximum) or 1), 0, 1)
    local r, g, b
    if fraction >= 0.5 then
        local t = (fraction - 0.5) * 2
        r, g, b = 1 - 0.82 * t, 0.8 - 0.1 * t, 0.1 + 0.15 * t
    else
        local t = fraction * 2
        r, g, b = 0.9 + 0.1 * t, 0.1 + 0.7 * t, 0.1
    end
    bar:SetStatusBarColor(r, g, b)
end

function UnitFrames:CreateLevelBadge(frame,unit)
    local badge=CreateFrame("Frame",nil,frame)
    badge:SetWidth(38); badge:SetHeight(20)
    -- Draw above the 3D portrait and its border, regardless of creation order.
    badge:SetFrameLevel(frame:GetFrameLevel()+10)
    badge:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=9,insets={left=2,right=2,top=2,bottom=2}})
    badge:SetBackdropColor(.04,.06,.1,.95); badge:SetBackdropBorderColor(.22,.66,.98,.9)
    local text=badge:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    text:SetPoint("CENTER",badge,"CENTER",0,0)
    badge.text=text; frame.levelBadge=badge; frame.levelBadgeUnit=unit or "player"
    self:PositionLevelBadge(frame)
end
function UnitFrames:PositionLevelBadge(frame)
    if not frame or not frame.levelBadge then return end
    local positions={left={"BOTTOMLEFT","BOTTOMLEFT",16},center={"BOTTOM","BOTTOM",0},right={"BOTTOMRIGHT","BOTTOMRIGHT",-16}}
    local cfg=self:GetConfig()
    local key=frame.levelBadgeUnit=="player" and "playerLevelPosition" or "targetLevelPosition"
    local position=cfg[key] or cfg.levelPosition or "right"
    local p=positions[position] or positions.right
    frame.levelBadge:ClearAllPoints(); frame.levelBadge:SetPoint(p[1],frame,p[2],p[3],-9)
    -- The cast bar shares the lower edge with the center/right badge.
    if frame.cast then
        frame.cast:ClearAllPoints()
        frame.cast:SetPoint("TOPLEFT",frame,"BOTTOMLEFT",60,position=="left" and -2 or -12)
    end
end
function UnitFrames:GetUnitHealthStatus(unit)
    if UnitIsPlayer and UnitIsPlayer(unit) and UnitIsConnected and not UnitIsConnected(unit) then return PLAYER_OFFLINE or "Offline" end
    if UnitIsGhost and UnitIsGhost(unit) then return GHOST or "Ghost" end
    if UnitIsDead and UnitIsDead(unit) then return DEAD or "Dead" end
    if UnitIsAFK then local value=UnitIsAFK(unit); if value==true or value==1 then return AFK or "AFK" end end
    if UnitIsDND then local value=UnitIsDND(unit); if value==true or value==1 then return DND or "DND" end end
end
function UnitFrames:UpdateLevelBadge(frame,unit)
    local badge=frame.levelBadge
    if not badge then return end
    local level=UnitLevel and UnitLevel(unit)
    badge.text:SetText(level and level>0 and tostring(level) or "??")
    local color
    if unit~="player" and level and level>0 and GetQuestDifficultyColor then color=GetQuestDifficultyColor(level) end
    if unit~="player" and (not level or level<=0) then color={r=1,g=.1,b=.1} end
    badge.text:SetTextColor(color and color.r or 1,color and color.g or .82,color and color.b or 0)
end
function UnitFrames:CreateClassificationBadge(frame)
    local badge=CreateFrame("Frame",nil,frame)
    badge:SetWidth(36); badge:SetHeight(18); badge:SetPoint("TOPRIGHT",frame,"TOPRIGHT",-5,9)
    local icon=badge:CreateTexture(nil,"OVERLAY")
    icon:SetWidth(17); icon:SetHeight(17); icon:SetPoint("RIGHT",badge,"RIGHT",0,0)
    icon:SetTexture("Interface\\Icons\\INV_Misc_Head_Dragon_01"); icon:SetVertexColor(1,.8,.25)
    local rareIcon=badge:CreateTexture(nil,"OVERLAY")
    rareIcon:SetWidth(17); rareIcon:SetHeight(17); rareIcon:SetPoint("RIGHT",icon,"LEFT",-1,0)
    rareIcon:SetTexture("Interface\\Icons\\INV_Misc_Head_Dragon_01"); rareIcon:SetVertexColor(1,.25,.2)
    local text=badge:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    text:SetPoint("RIGHT",badge,"LEFT",0,0); text:SetJustifyH("RIGHT")
    badge.icon,badge.rareIcon,badge.text=icon,rareIcon,text; frame.classificationBadge=badge
end
function UnitFrames:UpdateClassificationBadge(frame,unit)
    local badge=frame.classificationBadge
    if not badge then return end
    local cfg=self:GetConfig()
    local classification=unit~="player" and UnitClassification and UnitClassification(unit) or nil
    local labels={elite="Elite",rare="Rare",rareelite="Rare Elite",worldboss="Boss"}
    local label=labels[classification]
    badge.text:SetText(label or "")
    local dragon=unit=="player" and cfg.playerDragon==true or unit~="player" and label and cfg.targetDragon~=false
    if dragon then
        if classification=="rare" then badge.icon:SetVertexColor(1,.25,.2) else badge.icon:SetVertexColor(1,.8,.25) end
        badge.icon:Show()
        if classification=="rareelite" then badge.rareIcon:Show() else badge.rareIcon:Hide() end
    else badge.icon:Hide(); badge.rareIcon:Hide() end
    if label or dragon then badge:Show() else badge:Hide() end
end
function UnitFrames:RefreshBadges()
    if inCombat() then self.pendingBadgeLayout=true; return end
    self.pendingBadgeLayout=nil
    if self.frame then self:PositionLevelBadge(self.frame); self:UpdateClassificationBadge(self.frame,"player") end
    if self.RefreshOtherBadges then self:RefreshOtherBadges() end
end

function UnitFrames:GetConfig()
    GPX.db.ui = GPX.db.ui or {}
    GPX.db.ui.unitFrames = GPX.db.ui.unitFrames or {}
    local cfg = GPX.db.ui.unitFrames
    if cfg.enabled == nil then cfg.enabled = true end
    return cfg
end
function UnitFrames:IsEnabled() return self:GetConfig().enabled == true end
function UnitFrames:GetResourceDisplayMode(classToken)
    local choices = self:GetConfig().resourceDisplayModes
    local selected=choices and choices[classToken]
    if selected=="client" or selected=="wowx" then return selected end
    return "wowx"
end
function UnitFrames:SetResourceDisplayMode(classToken, mode)
    if inCombat() then GPX:Print("Change resource display after combat."); return false end
    if (classToken ~= "REAPER" and classToken ~= "SUNCLERIC") or (mode ~= "client" and mode ~= "wowx") then return false end
    local cfg = self:GetConfig()
    cfg.resourceDisplayModes = cfg.resourceDisplayModes or {}
    cfg.resourceDisplayModes[classToken] = mode
    self:Update()
    if classToken=="SUNCLERIC" and mode=="wowx" and not self:GetNativeSolarFrame() then
        GPX:Print("Sun Cleric: client resource orb was not found; its artwork has not been hidden.")
    end
    return true
end
function UnitFrames:IsSunClericSolarResource(resource)
    return resource and resource.enabled ~= false
        and (resource.displayType == "pips" or resource.displayType == "fragments" or resource.displayType == "bar")
        and (resource.id == "suncleric_solar" or tonumber(resource.auraID) == 500149)
end
function UnitFrames:HasSunClericSolarResource(profile)
    for _,resource in ipairs(profile and profile.resources or {}) do
        if self:IsSunClericSolarResource(resource) then return true end
    end
    return false
end
function UnitFrames:IsReaperSoulResource(resource)
    return resource and resource.enabled ~= false
        and (resource.displayType == "pips" or resource.displayType == "fragments" or resource.displayType == "bar")
        and (resource.id == "reaper_souls" or tonumber(resource.auraID) == 500363 or tonumber(resource.fragmentSpellID) == 805077)
end
function UnitFrames:HasReaperSoulResource(profile)
    for _, resource in ipairs(profile and profile.resources or {}) do
        if self:IsReaperSoulResource(resource) then return true end
    end
    return false
end
function UnitFrames:IsNativeOathChainEnabled() return self:GetConfig().nativeOathChain == true end
function UnitFrames:SetNativeOathChainEnabled(enabled)
    if inCombat() then GPX:Print("Change Oath Chain placement after combat."); return false end
    self:GetConfig().nativeOathChain = enabled and true or false
    self:RefreshVisibility()
    return true
end

-- WoW 3.3.5 servers may expose a custom spell by name but omit its ID in UnitAura.
local function auraInfo(id, filter)
    if not id or not UnitAura then return 0 end
    local wanted = tonumber(id)
    local wantedName = GetSpellInfo and GetSpellInfo(wanted) or nil
    local function scan(which)
        for index = 1, 40 do
            local name, _, _, count, _, duration, expiration, _, _, _, spellID = UnitAura("player", index, which)
            if not name then break end
            if (spellID and tonumber(spellID) == wanted) or (wantedName and name == wantedName) then
                return math.max(1, tonumber(count) or 0), tonumber(duration), tonumber(expiration)
            end
        end
        return 0
    end
    if filter == "HARMFUL_OR_HELPFUL" then
        local first, firstDuration, firstExpiration = scan("HELPFUL")
        local second, secondDuration, secondExpiration = scan("HARMFUL")
        if second > first then return second, secondDuration, secondExpiration end
        return first, firstDuration, firstExpiration
    end
    return scan(filter == "HARMFUL" and "HARMFUL" or "HELPFUL")
end
local function auraCount(id, filter) return (auraInfo(id, filter)) end

function UnitFrames:GetResourceDetails(resource)
    if not resource or (not resource.showCountdown and not resource.modifierAuraID) then return "", false end
    local count, _, expiration = auraInfo(resource.auraID, resource.filter)
    if count <= 0 then return "", false end
    local parts = {}
    local modifier = auraCount(resource.modifierAuraID, resource.filter)
    if modifier > 0 and tonumber(resource.modifierPerStack) then
        parts[#parts + 1] = "+" .. tostring(math.floor(modifier * resource.modifierPerStack + .5)) .. "%"
    end
    local timed = resource.showCountdown and expiration and expiration > 0 and GetTime
    if timed then parts[#parts + 1] = tostring(math.ceil(math.max(0, expiration - GetTime()))) .. "s" end
    return table.concat(parts, "  "), timed and expiration > GetTime() or false
end

function UnitFrames:GetResourceValue(resource)
    if not resource or resource.enabled == false then return nil end
    local maxValue = tonumber(resource.maxValue) or 0
    if maxValue <= 0 then return nil end
    if resource.engineResource then
        local types = { mana = 0, rage = 1, energy = 3, runic_power = 6 }
        local power = types[resource.engineResource]
        if power and UnitPower and UnitPowerMax then
            local maximum = UnitPowerMax("player", power) or 0
            if maximum > 0 then return UnitPower("player", power) or 0, maximum end
        end
        return nil
    end
    local count = auraCount(resource.auraID, resource.filter)
    local value = resource.useCount and count or math.min(count, 1)
    if resource.secondaryAuraID then
        local alternate = auraCount(resource.secondaryAuraID, resource.filter)
        value = math.max(value, resource.useCount and alternate or math.min(alternate, 1))
    end
    if resource.displayType == "fragments" then
        local divider = math.max(1, tonumber(resource.fragmentDivideBy or resource.fragmentCount) or 3)
        value = value + auraCount(resource.fragmentSpellID, resource.filter) / divider
        if auraCount(resource.infusionSpellID, resource.filter) > 0 then value = maxValue end
    end
    return clamp(value, 0, maxValue), maxValue
end

function UnitFrames:CreateFrame()
    if self.frame or inCombat() then return end
    local frame = CreateFrame("Button", "WoWXPlayerFrame", UIParent, "SecureUnitButtonTemplate")
    frame:SetWidth(240); frame:SetHeight(58)
    frame:SetScale(tonumber(self:GetConfig().scale) or 1)
    frame:SetAlpha(tonumber(self:GetConfig().alpha) or 1)
    frame:SetFrameStrata("MEDIUM"); frame:SetClampedToScreen(true)
    frame:EnableMouse(true); frame:SetMovable(true); frame:RegisterForDrag("LeftButton")
    frame:RegisterForClicks("AnyUp"); frame:SetAttribute("unit", "player"); frame:SetAttribute("type1", "target")
    self:InstallUnitMenu(frame, "player")
    frame:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=12,insets={left=3,right=3,top=3,bottom=3}})
    self:CreateDebuffShade(frame)
    frame:SetBackdropColor(0.04, 0.06, 0.10, 0.38); frame:SetBackdropBorderColor(0.22, 0.66, 0.98, 0.9)
    local portraitBackground = frame:CreateTexture(nil, "BACKGROUND")
    portraitBackground:SetPoint("TOPLEFT", frame, "TOPLEFT", 5, -5)
    portraitBackground:SetWidth(48); portraitBackground:SetHeight(48)
    portraitBackground:SetTexture("Interface\\Tooltips\\UI-Tooltip-Background")
    portraitBackground:SetVertexColor(0.06, 0.09, 0.13, 0.9)
    local portrait = CreateFrame("PlayerModel", nil, frame)
    portrait:SetAllPoints(portraitBackground); portrait:EnableMouse(false)
    pcall(portrait.SetScript, portrait, "OnModelLoaded", function(model) UnitFrames:ApplyPortraitCamera(model) end)
    self:SetPortraitUnit(portrait, "player")
    local portraitBorder = CreateFrame("Frame", nil, frame)
    portraitBorder:SetAllPoints(portraitBackground); portraitBorder:EnableMouse(false)
    portraitBorder:SetFrameLevel(portrait:GetFrameLevel() + 1)
    portraitBorder:SetBackdrop({edgeFile="Interface\\Tooltips\\UI-Tooltip-Border", edgeSize=8})
    portraitBorder:SetBackdropBorderColor(0.22, 0.66, 0.98, 0.9)
    local name = frame:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    name:SetPoint("TOPLEFT", frame, "TOPLEFT", 60, -5); name:SetWidth(174); name:SetJustifyH("LEFT")
    local raidMarker = frame:CreateTexture(nil, "OVERLAY")
    raidMarker:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons")
    raidMarker:SetWidth(20); raidMarker:SetHeight(20); raidMarker:SetPoint("TOP", frame, "TOP", 0, 8); raidMarker:Hide()
    frame.raidMarker = raidMarker
    self:CreateLevelBadge(frame,"player"); self:CreateClassificationBadge(frame)
    local health = CreateFrame("StatusBar", nil, frame)
    health:SetPoint("TOPLEFT", frame, "TOPLEFT", 60, -22); health:SetWidth(174); health:SetHeight(14)
    health:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); health:SetStatusBarColor(0.18, 0.7, 0.25)
    local healthText = health:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    healthText:SetPoint("CENTER", health, "CENTER", 0, 0)
    local power = CreateFrame("StatusBar", nil, frame)
    power:SetPoint("TOPLEFT", frame, "TOPLEFT", 60, -40); power:SetWidth(174); power:SetHeight(10)
    power:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); power:SetStatusBarColor(0.18, 0.45, 0.92)
    local powerText = power:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    powerText:SetPoint("CENTER", power, "CENTER", 0, 0)
    local rows = {}
    for rowIndex = 1, 3 do
        -- The badge straddles the bottom edge; start the resource row just
        -- below it so neither the bar nor its label draws through the badge.
        local y = -12 - (rowIndex - 1) * 16
        local label = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        label:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 8, y); label:SetWidth(86); label:SetJustifyH("LEFT")
        local background = frame:CreateTexture(nil, "BACKGROUND")
        background:SetTexture("Interface\\Buttons\\WHITE8X8")
        background:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 98, y)
        background:SetWidth(138); background:SetHeight(10); background:SetVertexColor(.12,.14,.18,0)
        local bar = CreateFrame("StatusBar", nil, frame)
        bar:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 98, y); bar:SetWidth(138); bar:SetHeight(10)
        bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); bar:SetMinMaxValues(0, 1); bar:SetValue(0)
        local pips, backgrounds = {}, {}
        for index = 1, 10 do
            local bg = frame:CreateTexture(nil, "BACKGROUND")
            bg:SetTexture("Interface\\Buttons\\WHITE8X8"); bg:SetVertexColor(.22,.23,.26,0)
            bg:SetWidth(12); bg:SetHeight(10); bg:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 98 + (index - 1) * 14, y)
            local pip = CreateFrame("StatusBar", nil, frame)
            pip:SetWidth(12); pip:SetHeight(10); pip:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 98 + (index - 1) * 14, y)
            pip:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); pip:SetMinMaxValues(0, 1); pip:SetValue(0)
            pips[index], backgrounds[index] = pip, bg
        end
        local detail = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        detail:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 116, y); detail:SetWidth(115); detail:SetJustifyH("LEFT")
        rows[rowIndex] = { label=label, detail=detail, background=background, bar=bar, pips=pips, backgrounds=backgrounds }
    end
    frame.nameText, frame.health, frame.healthText, frame.power = name, health, healthText, power
    frame.portrait, frame.portraitBorder, frame.powerText = portrait, portraitBorder, powerText
    frame.resourceRows = rows
    frame.oathIcons = {}
    for index = 1, 3 do
        local icon = CreateFrame("Frame", nil, frame)
        icon:SetWidth(22); icon:SetHeight(22)
        icon:SetPoint("TOPLEFT", frame, "BOTTOMLEFT", 98 + (index - 1) * 26, -23)
        local texture = icon:CreateTexture(nil, "ARTWORK")
        texture:SetAllPoints(icon)
        local count = icon:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        count:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT", -1, 1)
        icon.texture, icon.count = texture, count
        icon:Hide()
        frame.oathIcons[index] = icon
    end
    frame:SetScript("OnUpdate", function(selfFrame, elapsed)
        if not selfFrame.hasTimedResource then return end
        selfFrame.timerElapsed = (selfFrame.timerElapsed or 0) + elapsed
        if selfFrame.timerElapsed >= 0.25 then
            selfFrame.timerElapsed = 0
            UnitFrames:Update()
        end
    end)
    local function startMove()
        if not inCombat() and GPX.VisualBar and not GPX.VisualBar:IsLocked() then
            frame:StartMoving(); frame.moving = true
        end
    end
    local function stopMove()
        if not frame.moving then return end
        frame.moving = nil; frame:StopMovingOrSizing()
        local point, _, relativePoint, x, y = frame:GetPoint()
        UnitFrames:GetConfig().position = {point=point, relativePoint=relativePoint, x=x, y=y}
    end
    frame:SetScript("OnDragStart",startMove); frame:SetScript("OnDragStop",stopMove)
    self:CreateLayoutHandle(frame,"Player",startMove,stopMove)
    frame:Hide(); self.frame = frame
    self:UpdateChrome()
    local pos = self:GetConfig().position
    if pos then frame:SetPoint(pos.point or "TOPLEFT", UIParent, pos.relativePoint or "TOPLEFT", pos.x or 30, pos.y or -220)
    else frame:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 30, -220) end
end

-- CoA already supplies the class-specific chain, including individual Oaths.
-- Anchor it to our player frame without replacing its scripts or saved position.
function UnitFrames:SetNativeOathSuppressed(suppress)
    local native = _G.CoAResourceSegmentBar
    if not native then return end
    if inCombat() and native.IsProtected and native:IsProtected() then self.pendingRefresh = true; return end
    if suppress and not self.oathVisibilityHooked and native.HookScript then
        self.oathVisibilityHooked = true
        native:HookScript("OnShow", function(chain)
            if not UnitFrames.suppressNativeOath then return end
            UnitFrames.nativeOathWasShown = true
            if inCombat() and chain.IsProtected and chain:IsProtected() then
                UnitFrames.pendingRefresh = true
            else
                chain:Hide()
            end
        end)
    end
    self.suppressNativeOath = suppress and true or false
    if suppress then
        if native:IsShown() then self.nativeOathWasShown = true; native:Hide() end
    elseif self.nativeOathWasShown then
        self.nativeOathWasShown = nil
        native:Show()
    end
end

function UnitFrames:GetNativeSolarFrame()
    return _G.CoAResourceOrb or _G.CoaResourceOrb
end
function UnitFrames:SetNativeSolarSuppressed(suppress)
    local native=self:GetNativeSolarFrame()
    if not native then return end
    if inCombat() and native.IsProtected and native:IsProtected() then self.pendingRefresh=true; return end
    if suppress and self.solarHookedFrame~=native and native.HookScript then
        native:HookScript("OnShow",function(bar)
            if not UnitFrames.suppressNativeSolar or UnitFrames.solarHookedFrame~=bar then return end
            UnitFrames.nativeSolarWasShown=true
            if inCombat() and bar.IsProtected and bar:IsProtected() then UnitFrames.pendingRefresh=true else bar:Hide() end
        end)
        self.solarHookedFrame=native
    end
    self.suppressNativeSolar=suppress and true or false
    if suppress then
        if native:IsShown() then self.nativeSolarWasShown=true; native:Hide() end
    elseif self.nativeSolarWasShown then
        self.nativeSolarWasShown=nil; native:Show()
    end
end

function UnitFrames:UpdateNativeOathChain(wanted)
    if inCombat() then self.pendingRefresh = true; return end
    local native = _G.CoAResourceSegmentBar
    if not wanted or not native or not self.frame then
        if self.attachedOathChain then
            local chain, points = self.attachedOathChain, self.oathChainPoints or {}
            self.attachedOathChain, self.oathChainPoints = nil, nil
            chain:ClearAllPoints()
            for _, point in ipairs(points) do chain:SetPoint(unpack(point)) end
        end
        return
    end
    if self.attachedOathChain == native then
        local _, relative = native:GetPoint(1)
        if relative ~= self.frame then
            native:ClearAllPoints()
            native:SetPoint("TOP", self.frame, "BOTTOM", 0, -36)
        end
        return
    end
    local points = {}
    for index = 1, native:GetNumPoints() do
        points[#points + 1] = { native:GetPoint(index) }
    end
    if #points == 0 then return end
    native:ClearAllPoints()
    -- CoA's visible ornament extends above the segment bar's frame bounds.
    native:SetPoint("TOP", self.frame, "BOTTOM", 0, -36)
    self.attachedOathChain, self.oathChainPoints = native, points
    if hooksecurefunc and not self.oathChainHooked then
        self.oathChainHooked = true
        hooksecurefunc(native, "SetPoint", function(chain)
            if UnitFrames.attachedOathChain ~= chain or UnitFrames.anchoringOathChain then return end
            local _, relative = chain:GetPoint(1)
            if relative == UnitFrames.frame then return end
            if inCombat() and chain.IsProtected and chain:IsProtected() then
                UnitFrames.pendingRefresh = true
                return
            end
            UnitFrames.anchoringOathChain = true
            local ok = pcall(function()
                chain:ClearAllPoints()
                chain:SetPoint("TOP", UnitFrames.frame, "BOTTOM", 0, -36)
            end)
            UnitFrames.anchoringOathChain = false
            if not ok then UnitFrames.pendingRefresh = true end
        end)
    end
end

function UnitFrames:Update()
    local frame = self.frame
    if not frame or not frame:IsShown() then return end
    self:UpdateDebuffShade(frame,"player")
    frame.nameText:SetText(UnitName("player") or "Player")
    self:UpdateLevelBadge(frame,"player"); self:UpdateClassificationBadge(frame,"player")
    self:UpdateRaidMarker(frame, "player")
    local maxHealth = math.max(1, UnitHealthMax("player") or 1)
    local health = UnitHealth("player") or 0
    frame.health:SetMinMaxValues(0, maxHealth); frame.health:SetValue(health)
    self:UpdateHealthColor(frame.health, health, maxHealth)
    frame.healthText:SetText(self:GetUnitHealthStatus("player") or (tostring(health) .. " / " .. tostring(maxHealth)))
    local maxPower = math.max(1, UnitManaMax("player") or 1)
    local currentPower = UnitMana("player") or 0
    frame.power:SetMinMaxValues(0, maxPower); frame.power:SetValue(currentPower)
    frame.powerText:SetText(tostring(currentPower) .. " / " .. tostring(maxPower))
    local powerType = UnitPowerType and UnitPowerType("player") or 0
    local colours = {[0]={0.18,0.45,0.92},[1]={0.9,0.18,0.18},[2]={1,0.5,0.2},[3]={0.95,0.8,0.15},[6]={0.2,0.8,0.95}}
    local colour = colours[powerType] or colours[0]; frame.power:SetStatusBarColor(colour[1], colour[2], colour[3])
    local profile = GPX:GetActiveClassProfile()
    local detectedClass = GPX.SettingsUI and GPX.SettingsUI.GetDetectedResourceClass and GPX.SettingsUI:GetDetectedResourceClass()
    local isTemplar = profile and profile.classToken == "TEMPLAR" and (not detectedClass or detectedClass == "TEMPLAR")
    local isReaper = profile and profile.classToken == "REAPER" and (not detectedClass or detectedClass == "REAPER")
    local isSunCleric = profile and profile.classToken == "SUNCLERIC" and (not detectedClass or detectedClass == "SUNCLERIC")
    local reaperClientMode = isReaper and self:GetResourceDisplayMode("REAPER") == "client"
    local solarClientMode = isSunCleric and self:GetResourceDisplayMode("SUNCLERIC") == "client"
    local useNativeChain = isTemplar and self:IsNativeOathChainEnabled()
    if (useNativeChain and not self.attachedOathChain) or (not useNativeChain and self.attachedOathChain) then
        self:UpdateNativeOathChain(useNativeChain)
    end
    local suppressNative = (isTemplar and not self:IsNativeOathChainEnabled())
        or (isReaper and not reaperClientMode and self:HasReaperSoulResource(profile))
    if (self.suppressNativeOath and true or false) ~= (suppressNative and true or false) then
        self:SetNativeOathSuppressed(suppressNative)
    end
    local suppressSolar=isSunCleric and not solarClientMode and self:HasSunClericSolarResource(profile)
    if (self.suppressNativeSolar and true or false) ~= (suppressSolar and true or false) then
        self:SetNativeSolarSuppressed(suppressSolar)
    end
    local resources = {}
    for _, resource in ipairs(profile and profile.resources or {}) do
        if not (self.attachedOathChain and resource.id == "templar_oath_chain")
            and not (reaperClientMode and self:IsReaperSoulResource(resource))
            and not (solarClientMode and self:IsSunClericSolarResource(resource))
            and resource.enabled ~= false and (resource.displayType == "pips" or resource.displayType == "fragments" or resource.displayType == "bar") then
            resources[#resources + 1] = resource
        end
    end
    frame.hasTimedResource = false
    for rowIndex, row in ipairs(frame.resourceRows) do
        local resource = resources[rowIndex]
        local value, maximum = self:GetResourceValue(resource)
        local isBar = value and resource.displayType == "bar"
        local c = resource and resource.color or {}
        local label = value and tostring(resource.label or resource.id or "Resource") or ""
        local detail, timed = self:GetResourceDetails(resource)
        if resource and resource.id == "templar_oath_chain" and not self.attachedOathChain then
            -- The chain aura counts all Oaths; individual Oath buffs are not
            -- interchangeable and may have different effects.
            local count, _, expiration = auraInfo(resource.auraID, resource.filter)
            if count > 0 then
                detail = tostring(count) .. " Oath" .. (count == 1 and "" or "s")
                timed = resource.showCountdown and expiration and expiration > GetTime() or false
                if timed then detail = detail .. "  " .. tostring(math.ceil(expiration - GetTime())) .. "s" end
            else
                detail, timed = "", false
            end
        end
        if maximum ~= 1 and detail ~= "" then
            local room = math.max(0, 12 - #detail)
            label = room > 0 and (string.sub(label, 1, room) .. " " .. detail) or detail
        end
        row.label:SetText(#label > 13 and (string.sub(label, 1, 11) .. "..") or label)
        row.detail:SetText(maximum == 1 and detail or "")
        frame.hasTimedResource = frame.hasTimedResource or timed
        row.background:SetVertexColor(.12, .14, .18, isBar and .9 or 0)
        row.bar:SetMinMaxValues(0, maximum or 1); row.bar:SetValue(isBar and value or 0)
        row.bar:SetStatusBarColor(c.r or .8, c.g or .75, c.b or .3, isBar and 1 or 0)
        for index, pip in ipairs(row.pips) do
            local visible = value and not isBar and index <= math.min(10, maximum)
            row.backgrounds[index]:SetVertexColor(.22, .23, .26, visible and .9 or 0)
            pip:SetStatusBarColor(c.r or .8, c.g or .75, c.b or .3, visible and 1 or 0)
            pip:SetValue(visible and clamp(value - (index - 1), 0, 1) or 0)
        end
    end
    local oaths = {}
    if isTemplar and not self.attachedOathChain and UnitAura then
        for index = 1, 40 do
            local name, _, icon, count, _, _, _, _, _, _, spellID = UnitAura("player", index, "HELPFUL")
            if not name then break end
            if string.match(name, "^Oath:%s*") then
                oaths[#oaths + 1] = {name=name, icon=icon, count=tonumber(count) or 0, id=tonumber(spellID) or 0}
            end
        end
        table.sort(oaths, function(a, b) if a.id == b.id then return a.name < b.name end return a.id < b.id end)
    end
    for index, icon in ipairs(frame.oathIcons) do
        local oath = oaths[index]
        if oath then
            icon.texture:SetTexture(oath.icon or "Interface\\Icons\\INV_Misc_QuestionMark")
            icon.count:SetText(oath.count > 1 and tostring(oath.count) or "")
            icon:Show()
        else
            icon:Hide()
        end
    end
end

function UnitFrames:SetPosition(position)
    if type(position) ~= "table" then return end
    self:GetConfig().position = {point=position.point, relativePoint=position.relativePoint, x=position.x, y=position.y}
    if inCombat() then self.pendingPosition = true; return end
    self.pendingPosition = nil
    if self.frame then
        self.frame:ClearAllPoints()
        self.frame:SetPoint(position.point or "TOPLEFT", UIParent, position.relativePoint or "TOPLEFT", position.x or 30, position.y or -220)
    end
end

function UnitFrames:RefreshVisibility()
    if not GPX.db then return end
    if inCombat() then self.pendingRefresh = true; return end
    self.pendingRefresh = nil
    if self.pendingPosition then self:SetPosition(self:GetConfig().position) end
    if self.pendingBadgeLayout then self:RefreshBadges() end
    local enabled = self:IsEnabled() and GPX.db.enabled
    if enabled then
        local presets = WoWXSystems and WoWXSystems.ResourcePresets
        if presets and presets.UpgradeKnownResources then presets:UpgradeKnownResources(GPX:GetActiveClassProfile()) end
        self:CreateFrame()
        if self.frame then
            self:SetPortraitUnit(self.frame.portrait, "player")
            self.frame:Show()
        end
        if PlayerFrame and PlayerFrame:IsShown() then self.restoreBlizzard = true; PlayerFrame:Hide() end
        self:Update()
    else
        self:SetNativeOathSuppressed(false)
        self:SetNativeSolarSuppressed(false)
        self:UpdateNativeOathChain(false)
        if self.frame then self.frame:Hide() end
        if self.restoreBlizzard and PlayerFrame then PlayerFrame:Show(); self.restoreBlizzard = nil end
    end
    if self.Group then self.Group:Refresh() end
end
function UnitFrames:SetEnabled(enabled)
    if inCombat() then GPX:Print("Change player frame settings after combat."); return false end
    self:GetConfig().enabled = enabled and true or false
    if enabled and GPX.SettingsUI and GPX.SettingsUI.SyncSelectedClassProfileToPlayer then
        if not GPX:GetActiveClassProfileId() then
            GPX.SettingsUI:SyncSelectedClassProfileToPlayer(true)
        else
            local detected = GPX.SettingsUI:GetDetectedResourceClass()
            if detected and detected ~= GPX:GetActiveClassProfileId() then
                GPX:Print("Player frame uses " .. tostring(GPX:GetActiveClassProfileId()) .. "; detected " .. detected .. ". Review Classes if needed.")
            end
        end
    end
    self:RefreshVisibility()
    if self.RefreshOtherFrames then self:RefreshOtherFrames() end
    return true
end

local events = CreateFrame("Frame")
for _, event in ipairs({"PLAYER_LOGIN", "PLAYER_ENTERING_WORLD", "PLAYER_REGEN_ENABLED", "PLAYER_LEVEL_UP", "PLAYER_DEAD", "PLAYER_ALIVE", "PLAYER_UNGHOST", "RAID_TARGET_UPDATE", "UNIT_CONNECTION", "UNIT_FLAGS", "UNIT_LEVEL", "UNIT_PORTRAIT_UPDATE", "UNIT_MODEL_CHANGED", "UNIT_HEALTH", "UNIT_MAXHEALTH", "UNIT_MANA", "UNIT_MAXMANA", "UNIT_RAGE", "UNIT_MAXRAGE", "UNIT_ENERGY", "UNIT_MAXENERGY", "UNIT_RUNIC_POWER", "UNIT_MAXRUNIC_POWER", "UNIT_DISPLAYPOWER", "UNIT_AURA"}) do pcall(events.RegisterEvent, events, event) end
pcall(events.RegisterEvent,events,"SPELLS_CHANGED")
events:SetScript("OnEvent", function(_, event, unit)
    if event == "PLAYER_LOGIN" or event == "PLAYER_ENTERING_WORLD" or event == "PLAYER_REGEN_ENABLED" then
        if GPX.db and not GPX:GetActiveClassProfileId() and GPX.SettingsUI and GPX.SettingsUI.EnsureDetectedResourceProfile then
            local detected = GPX.SettingsUI:EnsureDetectedResourceProfile(true)
            if detected then GPX:SetActiveClassProfileId(detected) end
        end
        UnitFrames:RefreshVisibility()
    elseif unit == "player" or event == "SPELLS_CHANGED" or event == "PLAYER_LEVEL_UP" or event == "PLAYER_DEAD" or event == "PLAYER_ALIVE" or event == "PLAYER_UNGHOST" or event == "RAID_TARGET_UPDATE" then
        if (event == "UNIT_PORTRAIT_UPDATE" or event == "UNIT_MODEL_CHANGED") and UnitFrames.frame then
            UnitFrames:SetPortraitUnit(UnitFrames.frame.portrait, "player")
        end
        UnitFrames:Update()
    end
end)
