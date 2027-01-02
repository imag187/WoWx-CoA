-- Lightweight session totals for the 3.3.5 combat log; no external meter required.
if not GamePadX then return end
local GPX = GamePadX
local Meter = { totals={}, owners={}, elapsed=0 }
GPX.DamageMeter = Meter
local function config()
    GPX.db.ui = GPX.db.ui or {}
    GPX.db.ui.damageMeter = GPX.db.ui.damageMeter or {}
    return GPX.db.ui.damageMeter
end
function Meter:IsEnabled() return GPX.db and config().enabled == true end
function Meter:GetLayoutSnapshot()
    local c=config()
    return {enabled=c.enabled==true, mode=c.mode or "damage", point=GPX:DeepCopy(c.point), width=c.width, height=c.height}
end
function Meter:ApplyLayoutSnapshot(value)
    if type(value)~="table" then return end
    GPX.db.ui.damageMeter=GPX:DeepCopy(value)
    self:Refresh()
end
function Meter:SetEnabled(enabled)
    config().enabled=enabled and true or false
    self:Refresh()
end
function Meter:Toggle() self:SetEnabled(not self:IsEnabled()); GPX:Print(self:IsEnabled() and "Damage meter shown." or "Damage meter hidden.") end
function Meter:ToggleMode()
    local c=config(); c.mode=c.mode=="healing" and "damage" or "healing"; self:Render()
end
function Meter:Reset() self.totals={};self:Render() end
function Meter:RefreshRoster()
    local owners={}
    local function add(unit,pet)
        if not UnitGUID then return end
        local guid=UnitGUID(unit)
        if not guid then return end
        local name=UnitName and UnitName(unit) or unit
        local localized,token
        if UnitClass then localized,token=UnitClass(unit) end
        local colors=RAID_CLASS_COLORS or {}
        local custom=CUSTOM_CLASS_COLORS or {}
        local normalized=tostring(localized or ""):upper():gsub("[%s%-]","")
        local class=((custom[normalized] or colors[normalized]) and normalized) or token
        local entry={guid=guid,name=name or unit,class=class}
        owners[guid]=entry
        local petGuid=UnitGUID(pet)
        if petGuid then owners[petGuid]=entry end
    end
    add("player","pet")
    for i=1,4 do add("party"..i,"partypet"..i) end
    for i=1,40 do add("raid"..i,"raidpet"..i) end
    self.owners=owners
end
function Meter:Record(event, sourceGUID, amount, overheal)
    if not self:IsEnabled() or not (GPX.db and GPX.db.enabled) then return end
    local owner=self.owners[sourceGUID]
    if not owner then return end
    amount=tonumber(amount)
    if not amount or amount<=0 then return end
    local mode
    if event=="SWING_DAMAGE" or event=="RANGE_DAMAGE" or event=="SPELL_DAMAGE" or event=="SPELL_PERIODIC_DAMAGE" or event=="DAMAGE_SHIELD" or event=="DAMAGE_SPLIT" then mode="damage"
    elseif event=="SPELL_HEAL" or event=="SPELL_PERIODIC_HEAL" then mode="healing";amount=math.max(0,amount-math.max(0,tonumber(overheal) or 0))
    else return end
    local entry=self.totals[owner.guid] or {damage=0,healing=0}
    entry.name,entry.class=owner.name,owner.class
    entry[mode]=entry[mode]+amount
    self.totals[owner.guid]=entry
end
function Meter:Create()
    if self.frame then return end
    local f=CreateFrame("Frame","WoWXDamageMeter",UIParent)
    f:SetFrameStrata("LOW");f:SetMovable(true);f:EnableMouse(true);f:RegisterForDrag("LeftButton")
    f:SetBackdrop({bgFile="Interface\\Tooltips\\UI-Tooltip-Background",edgeFile="Interface\\Tooltips\\UI-Tooltip-Border",edgeSize=10,insets={left=3,right=3,top=3,bottom=3}})
    f:SetBackdropColor(.04,.06,.1,.88);f:SetBackdropBorderColor(.22,.42,.58,.9)
    f:SetScript("OnDragStart",function(selfFrame)
        if GPX.VisualBar and not GPX.VisualBar:IsLocked() and not (InCombatLockdown and InCombatLockdown()) then selfFrame:StartMoving() end
    end)
    f:SetScript("OnDragStop",function(selfFrame)
        selfFrame:StopMovingOrSizing();local point,_,relative,x,y=selfFrame:GetPoint()
        config().point={point=point or "CENTER",relativePoint=relative or point or "CENTER",x=x or 0,y=y or 0}
    end)
    local title=CreateFrame("Button",nil,f);title:SetPoint("TOPLEFT",f,"TOPLEFT",8,-5);title:SetWidth(180);title:SetHeight(20)
    local text=title:CreateFontString(nil,"OVERLAY","GameFontNormal");text:SetPoint("LEFT",title,"LEFT",0,0);title:SetScript("OnClick",function() Meter:ToggleMode() end);f.title=text
    f.rows={}
    for i=1,8 do
        local bar=CreateFrame("StatusBar",nil,f);bar:SetPoint("TOPLEFT",f,"TOPLEFT",8,-29-(i-1)*18);bar:SetPoint("TOPRIGHT",f,"TOPRIGHT",-8,-29-(i-1)*18);bar:SetHeight(16)
        bar:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar");bar:SetMinMaxValues(0,1)
        local left=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");left:SetPoint("LEFT",bar,"LEFT",4,0)
        local right=bar:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall");right:SetPoint("RIGHT",bar,"RIGHT",-4,0)
        bar.left,bar.right=left,right;f.rows[i]=bar
    end
    self.frame=f
end
function Meter:Refresh()
    if not GPX.db then return end
    if not self:IsEnabled() or not GPX.db.enabled then if self.frame then self.frame:Hide() end;return end
    self:Create();local c=config();local f=self.frame;local p=c.point or {point="BOTTOMRIGHT",relativePoint="BOTTOMRIGHT",x=-40,y=220}
    f:ClearAllPoints();f:SetPoint(p.point or "BOTTOMRIGHT",UIParent,p.relativePoint or "BOTTOMRIGHT",p.x or 0,p.y or 0)
    f:SetWidth(tonumber(c.width) or 245);f:SetHeight(tonumber(c.height) or 180);f:Show();self:RefreshRoster();self:Render()
end
function Meter:Render()
    if not self.frame or not self.frame:IsShown() then return end
    local mode=config().mode=="healing" and "healing" or "damage"
    self.frame.title:SetText(mode=="healing" and "Healing  |  click to change" or "Damage  |  click to change")
    local list={};for _,entry in pairs(self.totals) do if entry[mode]>0 then list[#list+1]=entry end end
    table.sort(list,function(a,b) if a[mode]==b[mode] then return a.name<b.name end return a[mode]>b[mode] end)
    local maximum=list[1] and list[1][mode] or 1
    for i,bar in ipairs(self.frame.rows) do
        local entry=list[i]
        if entry then
            local colors=RAID_CLASS_COLORS or {};local custom=CUSTOM_CLASS_COLORS or {};local color=custom[entry.class] or colors[entry.class] or {r=.55,g=.65,b=.75}
            bar:SetStatusBarColor(color.r or .55,color.g or .65,color.b or .75,.9);bar:SetValue(entry[mode]/maximum)
            bar.left:SetText(i..". "..entry.name);bar.right:SetText(tostring(math.floor(entry[mode]+.5)));bar:Show()
        else bar:Hide() end
    end
end
local events=CreateFrame("Frame")
for _,e in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PARTY_MEMBERS_CHANGED","RAID_ROSTER_UPDATE","UNIT_PET","COMBAT_LOG_EVENT_UNFILTERED"}) do events:RegisterEvent(e) end
events:SetScript("OnEvent",function(_,event,...)
    if event=="COMBAT_LOG_EVENT_UNFILTERED" then
        local _,subevent,sourceGUID,_,_,_,_,_,a,b,c,amount,overheal=...
        if subevent=="SWING_DAMAGE" then Meter:Record(subevent,sourceGUID,a,b)
        else Meter:Record(subevent,sourceGUID,amount,overheal) end
    elseif event=="PLAYER_LOGIN" or event=="PLAYER_ENTERING_WORLD" then Meter:Refresh()
    else Meter:RefreshRoster() end
end)
events:SetScript("OnUpdate",function(_,elapsed) Meter.elapsed=Meter.elapsed+elapsed;if Meter.elapsed>=1 then Meter.elapsed=0;Meter:Render() end end)
