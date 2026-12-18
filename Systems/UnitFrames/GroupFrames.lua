-- Opt-in secure party and raid frames for CoA's 3.3.5-style client.
if not GamePadX or not GamePadX.UnitFrames then return end
local GPX,Units=GamePadX,GamePadX.UnitFrames
local Group={containers={},buttons={},byUnit={},nativeState={}}
Units.Group=Group
local function combat() return InCombatLockdown and InCombatLockdown() end
local function config()
    local c=Units:GetConfig(); c.groupFrames=c.groupFrames or {}; return c.groupFrames
end
local defaults={party={point="TOPLEFT",relativePoint="TOPLEFT",x=30,y=-330},raid={point="TOPLEFT",relativePoint="TOPLEFT",x=30,y=-520}}
local colors={Magic={.35,.7,1},Curse={.7,.3,.9},Disease={.9,.8,.2},Poison={.2,.8,.3}}
local function nativeFrames()
    local names={"PartyMemberFrame1","PartyMemberFrame2","PartyMemberFrame3","PartyMemberFrame4","PartyMemberBackground","CompactPartyFrame","CompactRaidFrameContainer"}
    local out={}; for _,name in ipairs(names) do if _G[name] then out[#out+1]=_G[name] end end; return out
end
function Group:IsEnabled() return config().enabled==true end
function Group:SuppressNative(suppress)
    for _,frame in ipairs(nativeFrames()) do
        local state=self.nativeState[frame]
        if suppress then
            if not state then state={alpha=frame:GetAlpha(),mouse=frame:IsMouseEnabled()}; self.nativeState[frame]=state end
            frame:SetAlpha(0); frame:EnableMouse(false)
        elseif not suppress and state then
            frame:SetAlpha(state.alpha); frame:EnableMouse(state.mouse and true or false); self.nativeState[frame]=nil
        end
    end
end
function Group:GetLayoutSnapshot()
    local c=config(); local result={}
    for _,kind in ipairs({"party","raid"}) do
        result[kind]={position=GPX:DeepCopy(c[kind.."Position"] or defaults[kind]),scale=tonumber(c[kind.."Scale"]) or 1,alpha=tonumber(c[kind.."Alpha"]) or 1}
    end
    result.raidGroups=GPX:DeepCopy(c.raidGroups or {})
    result.raidLinked=c.raidLinked~=false
    result.raidDirection=c.raidDirection
    return result
end
function Group:ApplyLayoutSnapshot(snapshot)
    if combat() or type(snapshot)~="table" then return false end
    local c=config()
    for _,kind in ipairs({"party","raid"}) do
        local s=snapshot[kind]; local frame=self.containers[kind]
        if s then
            if s.position then c[kind.."Position"]=GPX:DeepCopy(s.position) end
            if s.scale then c[kind.."Scale"]=tonumber(s.scale) or 1 end
            if s.alpha~=nil then c[kind.."Alpha"]=tonumber(s.alpha) or 1 end
            if frame then self:ApplyPosition(frame,kind) end
        end
    end
    if snapshot.raidGroups then c.raidGroups=GPX:DeepCopy(snapshot.raidGroups) end
    if snapshot.raidLinked~=nil then c.raidLinked=snapshot.raidLinked end
    if snapshot.raidDirection then c.raidDirection=snapshot.raidDirection end
    if self.containers.raid then self:ArrangeRaid() end
    return true
end
function Group:ApplyPosition(frame,kind)
    local c=config(); local p=c[kind.."Position"] or defaults[kind]
    frame:ClearAllPoints(); frame:SetPoint(p.point or "TOPLEFT",UIParent,p.relativePoint or "TOPLEFT",p.x or 0,p.y or 0)
    frame:SetScale(tonumber(c[kind.."Scale"]) or 1)
    frame:SetAlpha(tonumber(c[kind.."Alpha"]) or 1)
end
function Group:SetScale(kind,value)
    if combat() or not defaults[kind] then return false end
    local scale=math.max(.6,math.min(1.6,tonumber(value) or 1))
    config()[kind.."Scale"]=scale
    if self.containers[kind] then self.containers[kind]:SetScale(scale) end
    return true
end
-- Unit events can use a different token for the same player (for example,
-- "player" while that player is also represented by a raid token).
function Group:RebuildUnitIndex()
    self.byGUID={}
    if not UnitGUID then return end
    for _,button in ipairs(self.buttons) do
        if UnitExists(button.unit) then
            local guid=UnitGUID(button.unit)
            if guid then
                self.byGUID[guid]=self.byGUID[guid] or {}
                table.insert(self.byGUID[guid],button)
            end
        end
    end
end
function Group:UpdateUnit(unit,auras)
    local guid=UnitGUID and UnitGUID(unit)
    local targets=guid and self.byGUID and self.byGUID[guid] or self.byUnit[unit]
    if targets then for _,button in ipairs(targets) do self:UpdateButton(button,auras) end end
end
local function status(unit)
    if UnitIsConnected and not UnitIsConnected(unit) then return PLAYER_OFFLINE or "Offline" end
    if UnitIsGhost and UnitIsGhost(unit) then return GHOST or "Ghost" end
    if UnitIsDead and UnitIsDead(unit) then return DEAD or "Dead" end
    if UnitIsAFK then local value=UnitIsAFK(unit); if value==true or value==1 then return AFK or "AFK" end end
    if UnitIsDND then local value=UnitIsDND(unit); if value==true or value==1 then return DND or "DND" end end
end
function Group:UpdateAura(button)
    local unit=button.unit; local typed,other={},{}
    if UnitDebuff then
        for index=1,40 do
            local name,_,texture,count,kind=UnitDebuff(unit,index)
            if not name then break end
            local aura={index=index,name=name,texture=texture,count=count,kind=colors[kind] and kind or nil}
            local list=aura.kind and typed or other; list[#list+1]=aura
        end
    end
    local kind=Units.UpdateDebuffShade and Units:UpdateDebuffShade(button,unit)
    local c=kind and colors[kind]
    if c then
        button.auraTint:SetVertexColor(c[1],c[2],c[3],.34); button.auraTint:Show()
        button.dispelColor=c
    else
        button.auraTint:Hide(); button.dispelColor=nil
    end
    self:UpdateButtonBorder(button)
    local ordered={}
    for _,aura in ipairs(typed) do if aura.kind==kind then ordered[#ordered+1]=aura end end
    for _,aura in ipairs(typed) do if aura.kind~=kind then ordered[#ordered+1]=aura end end
    for _,aura in ipairs(other) do ordered[#ordered+1]=aura end
    for i,icon in ipairs(button.debuffs) do
        local chosen=ordered[i]
        if chosen then
            icon.index=chosen.index; icon.icon:SetTexture(chosen.texture)
            icon.count:SetText((tonumber(chosen.count) or 0)>1 and tostring(chosen.count) or "")
            local color=chosen.kind and colors[chosen.kind]
            if color then icon:SetBackdropBorderColor(color[1],color[2],color[3],1) else icon:SetBackdropBorderColor(.7,.7,.7,1) end
            icon:Show()
        else icon.index=nil; icon:Hide() end
        if icon.overflow then
            local remaining=#ordered-#button.debuffs
            icon.overflow:SetText(remaining>0 and ("+"..remaining) or "")
            icon.remaining={}; for index=#button.debuffs+1,#ordered do icon.remaining[#icon.remaining+1]=ordered[index].name end
        end
    end
    local helpful={}
    if config().showOwnBuffs~=false and UnitBuff then
        for index=1,40 do
            local name,_,texture,count,_,duration,expiration,caster=UnitBuff(unit,index)
            if not name then break end
            local ours=caster=="player" or (caster and UnitIsUnit and UnitIsUnit(caster,"player"))
            if ours then helpful[#helpful+1]={index=index,texture=texture,count=count,duration=duration,expiration=expiration} end
        end
        -- Temporary effects usually carry more immediate healing information.
        table.sort(helpful,function(a,b)
            local aTimed=(tonumber(a.duration) or 0)>0; local bTimed=(tonumber(b.duration) or 0)>0
            if aTimed~=bTimed then return aTimed end
            if aTimed and a.expiration~=b.expiration then return (tonumber(a.expiration) or 0)<(tonumber(b.expiration) or 0) end
            return a.index<b.index
        end)
    end
    for i,icon in ipairs(button.buffs) do
        local aura=helpful[i]
        if aura then
            icon.index=aura.index; icon.icon:SetTexture(aura.texture)
            icon.count:SetText((tonumber(aura.count) or 0)>1 and tostring(aura.count) or ""); icon:Show()
        else icon.index=nil; icon:Hide() end
    end
end
function Group:ShowOwnBuffs() return config().showOwnBuffs~=false end
function Group:SetShowOwnBuffs(enabled)
    config().showOwnBuffs=enabled and true or false
    for _,button in ipairs(self.buttons) do if UnitExists(button.unit) then self:UpdateAura(button) end end
end
function Group:UpdateButtonBorder(button)
    local c=button.dispelColor
    if self.editing then button:SetBackdropBorderColor(.96,.8,.22,.96)
    elseif c then button:SetBackdropBorderColor(c[1],c[2],c[3],.95)
    else button:SetBackdropBorderColor(.22,.66,.98,.9) end
end
function Group:UpdateIncomingHeals(button,health,maximum)
    local prediction=button.incoming
    if not UnitGetIncomingHeals or maximum<=0 then prediction:Hide(); return end
    local ok,amount=pcall(UnitGetIncomingHeals,button.unit)
    if not ok or type(amount)~="number" or amount<=0 then prediction:Hide(); return end
    local width=button.health:GetWidth() or 0
    local current=math.max(0,math.min(maximum,health))
    local predicted=math.min(math.max(0,maximum-current),amount)
    if width<=0 or predicted<=0 then prediction:Hide(); return end
    prediction:ClearAllPoints()
    prediction:SetPoint("TOPLEFT",button.health,"TOPLEFT",width*current/maximum,0)
    prediction:SetPoint("BOTTOMLEFT",button.health,"BOTTOMLEFT",width*current/maximum,0)
    prediction:SetWidth(width*predicted/maximum); prediction:Show()
end
function Group:UpdateReadyCheck(button)
    if not self.readyCheckActive or not GetReadyCheckStatus then button.ready:Hide(); return end
    local ok,value=pcall(GetReadyCheckStatus,button.unit)
    if not ok or not value then button.ready:Hide(); return end
    local texture=value=="ready" and READY_CHECK_READY_TEXTURE or value=="notready" and READY_CHECK_NOT_READY_TEXTURE or READY_CHECK_WAITING_TEXTURE
    if texture then button.ready:SetTexture(texture); button.ready:Show() else button.ready:Hide() end
end
function Group:UpdateRange(button)
    local unit=button.unit
    local outside=false
    if UnitInRange and (not UnitIsConnected or UnitIsConnected(unit)) then
        local inRange=UnitInRange(unit)
        outside=inRange==nil or inRange==false or inRange==0
    end
    if outside and self:GetRangeStyle()=="red" then
        button:SetAlpha(1); button.rangeTint:Show()
    else
        button:SetAlpha(outside and .45 or 1); button.rangeTint:Hide()
    end
end
function Group:UpdateThreat(button)
    if not UnitThreatSituation or not UnitExists(button.unit) then button.threat:Hide(); return end
    local ok,level=pcall(UnitThreatSituation,button.unit)
    if not ok or type(level)~="number" or level<=0 then button.threat:Hide(); return end
    local r,g,b
    if GetThreatStatusColor then r,g,b=GetThreatStatusColor(level) end
    if not r then r,g,b=1,level>=3 and .1 or level==2 and .45 or .8,.1 end
    button.threat:SetVertexColor(r,g,b,.95); button.threat:Show()
end
function Group:GetRangeStyle() return config().rangeStyle=="red" and "red" or "fade" end
function Group:SetRangeStyle(style)
    if style~="red" and style~="fade" then return false end
    config().rangeStyle=style
    for _,button in ipairs(self.buttons) do if UnitExists(button.unit) then self:UpdateRange(button) end end
    return true
end
local roleTextures={TANK="Tank",HEALER="Healer",DAMAGER="Damage"}
local function flag(value) return value==true or value==1 end
function Group:UpdateGroupStatus(button)
    local unit=button.unit
    local leader=false
    if UnitIsPartyLeader then
        local ok,result=pcall(UnitIsPartyLeader,unit); leader=ok and flag(result)
    elseif UnitIsGroupLeader then
        local ok,result=pcall(UnitIsGroupLeader,unit); leader=ok and flag(result)
    end
    if leader then button.leader:Show() else button.leader:Hide() end
    if leader~=(button.leaderShown==true) then
        button.name:ClearAllPoints()
        button.name:SetPoint("TOPLEFT",button,"TOPLEFT",leader and 16 or 5,-3)
        button.name:SetPoint("TOPRIGHT",button,"TOPRIGHT",-44,-3)
        button.leaderShown=leader
    end
    local role
    if UnitGroupRolesAssigned then
        local ok,tank,healer,damage=pcall(UnitGroupRolesAssigned,unit)
        if ok then
            if type(tank)=="string" then role=tank
            elseif flag(tank) then role="TANK" elseif flag(healer) then role="HEALER" elseif flag(damage) then role="DAMAGER" end
        end
    end
    local texture=roleTextures[role]
    if texture then button.role:SetTexture("Interface\\AddOns\\WoWX\\Textures\\GroupRoles\\"..texture); button.role:Show() else button.role:Hide() end
end
function Group:UpdateButton(button,auras)
    local unit=button.unit
    if not UnitExists(unit) then return end
    local name=UnitName(unit) or unit; local level=UnitLevel and UnitLevel(unit)
    button.name:SetText((level and level>0 and tostring(level).." " or "")..name)
    local maximum=math.max(1,UnitHealthMax(unit) or 1); local health=UnitHealth(unit) or 0
    button.health:SetMinMaxValues(0,maximum); button.health:SetValue(health); Units:UpdateHealthColor(button.health,health,maximum)
    button.healthText:SetText(status(unit) or tostring(health).." / "..tostring(maximum))
    self:UpdateIncomingHeals(button,health,maximum)
    local powerMax=UnitManaMax and UnitManaMax(unit) or 0
    if powerMax and powerMax>0 then
        button.power:SetMinMaxValues(0,powerMax); button.power:SetValue(UnitMana(unit) or 0)
        local powerType,powerToken; if UnitPowerType then powerType,powerToken=UnitPowerType(unit) end
        local color=PowerBarColor and ((powerToken and PowerBarColor[powerToken]) or PowerBarColor[powerType])
        if color then button.power:SetStatusBarColor(color.r,color.g,color.b) else button.power:SetStatusBarColor(.18,.45,.92) end
        button.power:Show()
    else button.power:Hide() end
    self:UpdateRange(button)
    self:UpdateThreat(button)
    Units:UpdateRaidMarker(button,unit)
    self:UpdateReadyCheck(button)
    self:UpdateGroupStatus(button)
    if auras then self:UpdateAura(button) end
end
function Group:CreateButton(parent,unit,index,kind)
    local f=CreateFrame("Button","WoWXGroup_"..unit,parent,"SecureUnitButtonTemplate")
    local width,height=kind=="party" and 160 or 100,kind=="party" and 40 or 34
    f:SetWidth(width); f:SetHeight(height); f:RegisterForClicks("AnyUp"); f:SetAttribute("unit",unit); f:SetAttribute("type1","target")
    f.unit=unit; if kind=="raid" then f.gridSlot=index end; Units:InstallUnitMenu(f,unit)
    f:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=9,insets={left=2,right=2,top=2,bottom=2}})
    if Units.CreateDebuffShade then Units:CreateDebuffShade(f) end
    f:SetBackdropColor(.04,.06,.1,.65); f:SetBackdropBorderColor(.22,.66,.98,.9)
    local health=CreateFrame("StatusBar",nil,f); health:SetPoint("TOPLEFT",f,"TOPLEFT",4,-15); health:SetPoint("TOPRIGHT",f,"TOPRIGHT",-4,-15); health:SetHeight(kind=="party" and 14 or 11)
    health:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    local incoming=health:CreateTexture(nil,"ARTWORK"); incoming:SetTexture("Interface\\Buttons\\WHITE8X8"); incoming:SetVertexColor(.25,.95,.55,.55); incoming:Hide()
    local tint=health:CreateTexture(nil,"OVERLAY"); tint:SetAllPoints(health); tint:SetTexture("Interface\\Buttons\\WHITE8X8"); tint:Hide()
    local rangeTint=health:CreateTexture(nil,"OVERLAY"); rangeTint:SetAllPoints(health); rangeTint:SetTexture("Interface\\Buttons\\WHITE8X8"); rangeTint:SetVertexColor(.9,.05,.05,.45); rangeTint:Hide()
    local text=health:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); text:SetPoint("CENTER",health,"CENTER",0,0)
    local name=f:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); name:SetPoint("TOPLEFT",f,"TOPLEFT",5,-3); name:SetPoint("TOPRIGHT",f,"TOPRIGHT",-44,-3); name:SetJustifyH("LEFT")
    local power=CreateFrame("StatusBar",nil,f); power:SetPoint("TOPLEFT",health,"BOTTOMLEFT",0,-1); power:SetPoint("TOPRIGHT",health,"BOTTOMRIGHT",0,-1); power:SetHeight(3)
    power:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar"); power:SetStatusBarColor(.18,.45,.92)
    local debuffs={}
    for i=1,3 do
        local debuff=CreateFrame("Frame",nil,f); debuff:SetWidth(13); debuff:SetHeight(13); debuff:SetPoint("TOPRIGHT",f,"TOPRIGHT",-2-(i-1)*14,-2)
        debuff:SetBackdrop({edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=5})
        local icon=debuff:CreateTexture(nil,"ARTWORK"); icon:SetPoint("TOPLEFT",debuff,"TOPLEFT",1,-1); icon:SetPoint("BOTTOMRIGHT",debuff,"BOTTOMRIGHT",-1,1)
        local count=debuff:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); count:SetPoint("BOTTOMRIGHT",debuff,"BOTTOMRIGHT",0,0)
        debuff.icon,debuff.count=icon,count; debuff:EnableMouse(true)
        if i==3 then local overflow=debuff:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); overflow:SetPoint("TOPLEFT",debuff,"TOPLEFT",-2,2); debuff.overflow=overflow end
        debuff:SetScript("OnEnter",function(self)
            if self.index and GameTooltip then
                GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetUnitDebuff(unit,self.index)
                if self.remaining and #self.remaining>0 then
                    GameTooltip:AddLine("Other harmful effects:",1,.82,0)
                    for _,name in ipairs(self.remaining) do GameTooltip:AddLine(name,1,1,1) end
                end
                GameTooltip:Show()
            end
        end)
        debuff:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end); debuff:Hide(); debuffs[i]=debuff
    end
    local buffs={}
    for i=1,2 do
        local buff=CreateFrame("Frame",nil,f); buff:SetWidth(11); buff:SetHeight(11); buff:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",15+(i-1)*12,2)
        local icon=buff:CreateTexture(nil,"ARTWORK"); icon:SetAllPoints(buff)
        local count=buff:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall"); count:SetPoint("BOTTOMRIGHT",buff,"BOTTOMRIGHT",0,0)
        buff.icon,buff.count=icon,count; buff:EnableMouse(true)
        buff:SetScript("OnEnter",function(self) if self.index and GameTooltip then GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetUnitBuff(unit,self.index); GameTooltip:Show() end end)
        buff:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
        buff:Hide(); buffs[i]=buff
    end
    local marker=f:CreateTexture(nil,"OVERLAY"); marker:SetTexture("Interface\\TargetingFrame\\UI-RaidTargetingIcons"); marker:SetWidth(15); marker:SetHeight(15); marker:SetPoint("TOP",f,"TOP",0,5); marker:Hide()
    local ready=f:CreateTexture(nil,"OVERLAY"); ready:SetWidth(15); ready:SetHeight(15); ready:SetPoint("LEFT",f,"LEFT",2,0); ready:Hide()
    local leader=f:CreateTexture(nil,"OVERLAY"); leader:SetTexture("Interface\\GroupFrame\\UI-Group-LeaderIcon"); leader:SetWidth(12); leader:SetHeight(12); leader:SetPoint("TOPLEFT",f,"TOPLEFT",3,-2); leader:Hide()
    local role=f:CreateTexture(nil,"OVERLAY"); role:SetWidth(16); role:SetHeight(16); role:SetPoint("BOTTOMRIGHT",f,"BOTTOMRIGHT",-2,2); role:Hide()
    local threat=f:CreateTexture(nil,"OVERLAY"); threat:SetTexture("Interface\\Buttons\\WHITE8X8"); threat:SetWidth(3); threat:SetPoint("TOPLEFT",f,"TOPLEFT",2,-3); threat:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",2,3); threat:Hide()
    f.health,f.healthText,f.name,f.power,f.auraTint,f.debuffs,f.raidMarker,f.incoming,f.ready,f.leader,f.role,f.buffs,f.rangeTint,f.threat=health,text,name,power,tint,debuffs,marker,incoming,ready,leader,role,buffs,rangeTint,threat
    -- UnitWatch can show a previously hidden slot after its unit changes.
    -- Refresh all displayed state before that slot is used again.
    f:SetScript("OnShow",function(self) Group:UpdateButton(self,true) end)
    if kind=="party" then f:SetPoint("TOPLEFT",parent,"TOPLEFT",0,-(index-1)*43)
    else local col=math.floor((index-1)/5); local row=(index-1)%5; f:SetPoint("TOPLEFT",parent,"TOPLEFT",col*103,-row*37) end
    RegisterUnitWatch(f)
    -- A non-secure representation leaves the watched button's visibility untouched.
    local preview=CreateFrame("Frame",nil,parent)
    preview:SetWidth(width); preview:SetHeight(height); preview:EnableMouse(false)
    if kind=="party" then preview:SetPoint("TOPLEFT",parent,"TOPLEFT",0,-(index-1)*43)
    else local group=math.floor((index-1)/5); local member=(index-1)%5; preview:SetPoint("TOPLEFT",parent,"TOPLEFT",group*103,-member*37) end
    preview:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=9})
    preview:SetBackdropColor(.04,.06,.1,.8); preview:SetBackdropBorderColor(.96,.8,.22,.96)
    local title=preview:CreateFontString(nil,"OVERLAY","GameFontNormalSmall")
    title:SetPoint("TOPLEFT",preview,"TOPLEFT",5,-3); title:SetText(kind=="party" and ("Party "..index) or ("Group "..(math.floor((index-1)/5)+1).." / "..((index-1)%5+1)))
    preview.title=title
    local bar=CreateFrame("StatusBar",nil,preview)
    bar:SetPoint("TOPLEFT",preview,"TOPLEFT",4,-15); bar:SetPoint("TOPRIGHT",preview,"TOPRIGHT",-4,-15)
    bar:SetHeight(kind=="party" and 14 or 11); bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    bar:SetMinMaxValues(0,100); bar:SetValue(80); bar:SetStatusBarColor(.18,.7,.25)
    local power=CreateFrame("StatusBar",nil,preview)
    power:SetPoint("TOPLEFT",bar,"BOTTOMLEFT",0,-1); power:SetPoint("TOPRIGHT",bar,"BOTTOMRIGHT",0,-1)
    power:SetHeight(3); power:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
    power:SetMinMaxValues(0,100); power:SetValue(60); power:SetStatusBarColor(.18,.45,.92)
    preview:Hide(); f.preview=preview
    self.buttons[#self.buttons+1]=f; self.byUnit[unit]=self.byUnit[unit] or {}; table.insert(self.byUnit[unit],f)
end
function Group:CreateContainer(kind)
    if self.containers[kind] then return end
    local f=CreateFrame("Frame","WoWX"..(kind=="party" and "Party" or "Raid").."Frames",UIParent,"SecureHandlerStateTemplate")
    f:SetWidth(kind=="party" and 160 or 8*103); f:SetHeight(kind=="party" and 4*43 or 5*37)
    f:SetClampedToScreen(true); f:SetMovable(true); f:EnableMouse(false)
    self:ApplyPosition(f,kind)
    local handle=CreateFrame("Button",nil,f)
    handle:SetWidth(175); handle:SetHeight(24); handle:SetPoint("BOTTOMLEFT",f,"TOPLEFT",0,2)
    handle:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=9})
    handle:SetBackdropColor(.1,.08,.03,.75); handle:SetBackdropBorderColor(.96,.8,.22,.85)
    local label=handle:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); label:SetPoint("CENTER",handle,"CENTER",0,0); label:SetText(kind=="party" and "Party frames" or "Raid frames")
    handle:RegisterForDrag("LeftButton"); handle:EnableMouseWheel(true); handle:Hide(); f.handle=handle
    handle:SetScript("OnMouseWheel",function(_,delta)
        if not combat() then Group:SetScale(kind,(tonumber(config()[kind.."Scale"]) or 1)+delta*.05) end
    end)
    handle:SetScript("OnEnter",function(self)
        if GameTooltip then GameTooltip:SetOwner(self,"ANCHOR_RIGHT"); GameTooltip:SetText("Drag to move; use the mouse wheel to resize."); GameTooltip:Show() end
    end)
    handle:SetScript("OnLeave",function() if GameTooltip then GameTooltip:Hide() end end)
    handle:SetScript("OnDragStart",function()
        if not combat() then f:StartMoving(); f.moving=true end
    end)
    handle:SetScript("OnDragStop",function()
        if not f.moving then return end
        f.moving=nil; f:StopMovingOrSizing()
        local point,_,relativePoint,x,y=f:GetPoint()
        config()[kind.."Position"]={point=point,relativePoint=relativePoint,x=x,y=y}
    end)
    self.containers[kind]=f
    if kind=="raid" then
        self.raidGroups={}
        for index=1,8 do
            local anchor=CreateFrame("Frame",nil,f)
            anchor:SetWidth(100); anchor:SetHeight(185); anchor:SetMovable(true)
            local drag=CreateFrame("Button",nil,anchor)
            drag:SetWidth(100); drag:SetHeight(18); drag:SetPoint("BOTTOMLEFT",anchor,"TOPLEFT",0,1)
            drag:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=8})
            drag:SetBackdropColor(.1,.08,.03,.75); drag:SetBackdropBorderColor(.96,.8,.22,.85)
            local text=drag:CreateFontString(nil,"OVERLAY","GameFontNormalSmall"); text:SetPoint("CENTER",drag,"CENTER",0,0); text:SetText("Group "..index)
            drag:RegisterForDrag("LeftButton"); drag:Hide(); anchor.handle=drag
            drag:SetScript("OnDragStart",function()
                if combat() then return end
                local moving=config().raidLinked~=false and f or anchor
                moving:StartMoving(); drag.moving=moving
            end)
            drag:SetScript("OnDragStop",function()
                local moving=drag.moving; if not moving then return end
                drag.moving=nil; moving:StopMovingOrSizing()
                if moving==f then
                    local point,_,relativePoint,x,y=f:GetPoint()
                    config().raidPosition={point=point,relativePoint=relativePoint,x=x,y=y}
                else
                    local x=anchor:GetLeft()-f:GetLeft(); local y=anchor:GetTop()-f:GetTop()
                    config().raidGroups=config().raidGroups or {}; config().raidGroups[index]={x=x,y=y}
                    anchor:ClearAllPoints(); anchor:SetPoint("TOPLEFT",f,"TOPLEFT",x,y)
                end
            end)
            self.raidGroups[index]=anchor
        end
    end
    for index=1,(kind=="party" and 4 or 40) do self:CreateButton(f,kind..index,index,kind) end
    f:Hide()
end
function Group:SetRaidLinked(linked)
    if combat() then return false end
    config().raidLinked=linked and true or false; return true
end
function Group:SetRaidDirection(direction)
    if combat() or (direction~="across" and direction~="down") then return false end
    config().raidDirection=direction
    self:ArrangeRaid(); return true
end
function Group:ArrangeRaid()
    local parent=self.containers.raid
    if not parent then return false end
    if combat() then self.pendingRaidLayout=true; return false end
    if not GetNumRaidMembers or not GetRaidRosterInfo then return false end
    local count=tonumber(GetNumRaidMembers()) or 0
    if count<1 then count=0 end
    count=math.min(40,count)
    local slots,used,counts={},{},{}
    for index=1,count do
        local name,_,subgroup=GetRaidRosterInfo(index)
        subgroup=tonumber(subgroup)
        if not name or not subgroup or subgroup<1 or subgroup>8 or subgroup~=math.floor(subgroup) then
            self.pendingRaidLayout=true; return false
        end
        counts[subgroup]=(counts[subgroup] or 0)+1
        if counts[subgroup]>5 then self.pendingRaidLayout=true; return false end
        local slot=(subgroup-1)*5+counts[subgroup]
        slots[index]=slot; used[slot]=true
    end
    local nextFree=1
    for index=count+1,40 do
        while used[nextFree] do nextFree=nextFree+1 end
        slots[index]=nextFree; used[nextFree]=true
    end
    local down=config().raidDirection=="down"
    parent:SetWidth(down and 5*103 or 8*103); parent:SetHeight(down and 8*37 or 5*37)
    for index=1,8 do
        local anchor=self.raidGroups[index]; local saved=config().raidGroups and config().raidGroups[index]
        local x=saved and saved.x or (down and 0 or (index-1)*103)
        local y=saved and saved.y or (down and -(index-1)*37 or 0)
        anchor:ClearAllPoints(); anchor:SetPoint("TOPLEFT",parent,"TOPLEFT",x,y)
    end
    for index=1,40 do
        local button=self.byUnit["raid"..index] and self.byUnit["raid"..index][1]
        local slot=slots[index]
        if button and (button.gridSlot~=slot or button.gridDirection~=down) then
            local group=math.floor((slot-1)/5); local member=(slot-1)%5
            local col,row=down and member or group,down and group or member
            button:ClearAllPoints(); button:SetPoint("TOPLEFT",self.raidGroups[group+1],"TOPLEFT",down and member*103 or 0,down and 0 or -member*37); button.gridSlot=slot; button.gridDirection=down
            if button.preview then
                button.preview:ClearAllPoints(); button.preview:SetPoint("TOPLEFT",self.raidGroups[group+1],"TOPLEFT",down and member*103 or 0,down and 0 or -member*37)
                button.preview.title:SetText("Group "..(group+1).." / "..(member+1))
            end
        end
    end
    self.pendingRaidLayout=nil; return true
end
function Group:UpdateEditMode()
    if combat() then self.pendingRefresh=true; return end
    local active=GPX.db and GPX.db.enabled and self:IsEnabled()
    local editing=active and GPX.VisualBar and not GPX.VisualBar:IsLocked() or false
    self.editing=editing
    for kind,frame in pairs(self.containers) do
        if active then
            local driver=editing and "show" or (kind=="party" and "[@raid1,exists] hide; [@party1,exists] show; hide" or "[@raid1,exists] show; hide")
            RegisterStateDriver(frame,"visibility",driver)
            if editing then frame.handle:Show() else frame.handle:Hide() end
        else frame.handle:Hide() end
    end
    if self.raidGroups then for _,anchor in ipairs(self.raidGroups) do if editing then anchor.handle:Show() else anchor.handle:Hide() end end end
    for _,button in ipairs(self.buttons) do
        self:UpdateButtonBorder(button)
        if button.preview then
            if editing and not UnitExists(button.unit) then button.preview:Show() else button.preview:Hide() end
        end
    end
end
function Group:Refresh()
    if combat() then self.pendingRefresh=true; return end
    self.pendingRefresh=nil
    local enabled=GPX.db and GPX.db.enabled and self:IsEnabled()
    if enabled then
        if not (RegisterStateDriver and UnregisterStateDriver and RegisterUnitWatch) then
            GPX:Print("Group frames are unavailable on this client; native frames remain enabled."); return
        end
        local ok,err=pcall(function() self:CreateContainer("party"); self:CreateContainer("raid") end)
        if not ok then
            self.creationFailed=tostring(err)
            config().enabled=false
            for _,frame in pairs(self.containers) do UnregisterStateDriver(frame,"visibility"); frame:Hide() end
            self:SuppressNative(false); GPX:Print("Group frames could not start; native frames remain enabled: "..tostring(err)); return
        end
        self:UpdateEditMode()
        self:ArrangeRaid()
        self:SuppressNative(true)
        self:RebuildUnitIndex()
        for _,button in ipairs(self.buttons) do self:UpdateButton(button,true) end
    else
        for _,frame in pairs(self.containers) do if UnregisterStateDriver then UnregisterStateDriver(frame,"visibility") end; frame:Hide() end
        self:SuppressNative(false)
    end
end
function Group:SetEnabled(enabled)
    if combat() then GPX:Print("Change group frames after combat."); return false end
    if enabled and self.creationFailed then GPX:Print("Group frames could not start earlier. Reload the interface before trying again."); return false end
    if enabled and not (RegisterStateDriver and UnregisterStateDriver and RegisterUnitWatch) then GPX:Print("Group frames are unavailable on this client; native frames remain enabled."); return false end
    config().enabled=enabled and true or false; self:Refresh(); return true
end
local events=CreateFrame("Frame")
for _,event in ipairs({"ADDON_LOADED","PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PARTY_MEMBERS_CHANGED","PARTY_LEADER_CHANGED","PLAYER_ROLES_ASSIGNED","ROLE_CHANGED_INFORM","LFG_ROLE_CHECK_UPDATE","LFG_UPDATE","RAID_ROSTER_UPDATE","UNIT_AURA","UNIT_HEALTH","UNIT_MAXHEALTH","UNIT_HEAL_PREDICTION","UNIT_MANA","UNIT_MAXMANA","UNIT_RAGE","UNIT_ENERGY","UNIT_DISPLAYPOWER","UNIT_LEVEL","UNIT_NAME_UPDATE","UNIT_CONNECTION","UNIT_FLAGS","RAID_TARGET_UPDATE","READY_CHECK","READY_CHECK_CONFIRM","READY_CHECK_FINISHED"}) do pcall(events.RegisterEvent,events,event) end
pcall(events.RegisterEvent,events,"SPELLS_CHANGED")
pcall(events.RegisterEvent,events,"UNIT_THREAT_SITUATION_UPDATE")
pcall(events.RegisterEvent,events,"UNIT_THREAT_LIST_UPDATE")
events:SetScript("OnEvent",function(_,event,unit)
    if event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" or event=="PLAYER_REGEN_ENABLED" then Group:Refresh(); return end
    if not GPX.db or not GPX.db.enabled or not Group:IsEnabled() then return end
    if event=="ADDON_LOADED" then
        if combat() then Group.pendingRefresh=true else Group:SuppressNative(true) end
        return
    end
    if event=="READY_CHECK" or event=="READY_CHECK_CONFIRM" or event=="READY_CHECK_FINISHED" then
        Group.readyCheckActive=true; Group.readyCheckExpires=event=="READY_CHECK_FINISHED" and (GetTime()+6) or nil
        for _,button in ipairs(Group.buttons) do if UnitExists(button.unit) then Group:UpdateReadyCheck(button) end end
        return
    end
    if event=="SPELLS_CHANGED" or event=="PARTY_MEMBERS_CHANGED" or event=="RAID_ROSTER_UPDATE" or event=="RAID_TARGET_UPDATE" or event=="PARTY_LEADER_CHANGED" or event=="PLAYER_ROLES_ASSIGNED" or event=="ROLE_CHANGED_INFORM" or event=="LFG_ROLE_CHECK_UPDATE" or event=="LFG_UPDATE" then
        if not combat() then Group:SuppressNative(true) end
        if event=="RAID_ROSTER_UPDATE" then Group:ArrangeRaid() end
        if event~="RAID_TARGET_UPDATE" then Group:RebuildUnitIndex() end
        for _,button in ipairs(Group.buttons) do Group:UpdateButton(button,true) end
        if Group.editing and not combat() then Group:UpdateEditMode() end
    elseif unit then
        Group:UpdateUnit(unit,event=="UNIT_AURA")
    end
end)
events:SetScript("OnUpdate",function(self,elapsed)
    if not GPX.db or not GPX.db.enabled or not Group:IsEnabled() then return end
    self.elapsed=(self.elapsed or 0)+elapsed; if self.elapsed<.5 then return end; self.elapsed=0
    local clearReady=Group.readyCheckExpires and GetTime()>=Group.readyCheckExpires
    if clearReady then Group.readyCheckExpires=nil; Group.readyCheckActive=nil end
    for _,button in ipairs(Group.buttons) do
        if button:IsVisible() then
            Group:UpdateRange(button)
            if clearReady then Group:UpdateReadyCheck(button) end
        end
    end
end)
