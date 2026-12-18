local methods={}
function methods:CreateFontString() return CreateFrame("FontString",nil,self) end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:RegisterEvent(e) self.events[e]=true end
function methods:SetAttribute(k,v) self.attrs[k]=v end
function methods:SetValue(v) self.value=v end
function methods:SetWidth(v) self.width=v end
function methods:GetFrameLevel() return 1 end
function methods:SetUnit(v) self.unit=v end
function methods:SetText(v) self.text=v end
function methods:SetAlpha(v) self.alpha=v end
function methods:GetAlpha() return self.alpha end
function methods:EnableMouse(v) self.mouse=v end
function methods:IsMouseEnabled() return self.mouse end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsShown() return self.shown end
function methods:GetPoint() return "TOPLEFT",UIParent,"TOPLEFT",7,-9 end
function methods:SetPoint(...) self.point={...} end
function methods:StartMoving() self.started=true end
function methods:StopMovingOrSizing() self.stopped=true end
local frames={}
local meta={__index=function(_,k) if k=='portrait' or k=='editPreview' or k=='editWatching' or k=='editHandle' then return nil end return methods[k] or function() end end}
function CreateFrame(kind,name,parent) local f=setmetatable({scripts={},events={},attrs={},alpha=1,mouse=true},meta); frames[#frames+1]=f; if name then _G[name]=f end; return f end
UIParent=CreateFrame('Frame'); TargetFrame=CreateFrame('Frame'); TargetFrameToT=CreateFrame('Frame'); FocusFrame=CreateFrame('Frame'); PetFrame=CreateFrame('Frame')
local layoutLocked=false
local c={}; GamePadX={db={enabled=true},VisualBar={IsLocked=function() return layoutLocked end},UnitFrames={GetConfig=function() return c end}}
function GamePadX.UnitFrames:IsEnabled() return true end
function GamePadX.UnitFrames:InstallUnitMenu(frame,unit) frame.menuUnit=unit end
function GamePadX.UnitFrames:CreateLayoutHandle(frame,label,start,stop)
 local h=CreateFrame('Button',nil,frame); h:SetScript('OnDragStart',start); h:SetScript('OnDragStop',stop); h:Hide(); frame.editHandle=h
end
function GamePadX.UnitFrames:UpdateRaidMarker(frame,unit) frame.markerUnit=unit end
function GamePadX.UnitFrames:UpdateHealthColor(bar,current,maximum) bar.healthFraction=current/maximum end
function GamePadX.UnitFrames:GetUnitHealthStatus() return nil end
function GamePadX.UnitFrames:CreateLevelBadge(frame) frame.levelBadge={} end
function GamePadX.UnitFrames:CreateClassificationBadge(frame) frame.classificationBadge={} end
function GamePadX.UnitFrames:UpdateLevelBadge(frame,unit) frame.badgeLevel=UnitLevel(unit) end
function GamePadX.UnitFrames:UpdateClassificationBadge() end
function GamePadX.UnitFrames:PositionLevelBadge() end
function GamePadX.UnitFrames:SetPosition(position) c.position=GamePadX:DeepCopy(position) end
function GamePadX:DeepCopy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=self:DeepCopy(v) end return c end
function GamePadX.UnitFrames:ApplyPortraitCamera(model) model.camera=0 end
function GamePadX.UnitFrames:SetPortraitUnit(model,unit) model:SetUnit(unit); self:ApplyPortraitCamera(model) end
function GamePadX:Print(v) end
local locked=false; local petExists=false
function InCombatLockdown() return locked end
function UnitExists(unit) return unit=='target' or unit=='targettarget' or (unit=='pet' and petExists) end
function UnitName(unit) return unit end
function UnitLevel(unit) return unit=='target' and 12 or -1 end
function UnitHealth() return 43 end
function UnitHealthMax() return 100 end
function UnitMana() return 20 end
function UnitManaMax() return 80 end
function UnitPowerType() return 0 end
function UnitAura(unit,index,filter)
 if unit=='target' and index<=2 and filter=='HARMFUL' then return 'Test debuff '..index,nil,'debuff-icon',2 end
 if unit=='target' and filter=='HELPFUL' and index<=6 then return 'Buff '..index,nil,'buff-icon',1 end
end
function UnitCastingInfo(unit)
 if unit=='target' then return 'Test cast',nil,nil,nil,1000,3000 end
end
function GetTime() return 2 end
function SetPortraitTexture(tex,unit) tex.unit=unit end
function RegisterUnitWatch(f) f.watch=true end
function UnregisterUnitWatch(f) f.watch=false end
dofile('Systems/UnitFrames/OtherUnitFrames.lua')
local u=GamePadX.UnitFrames
assert(u:IsOtherFrameEnabled('target') and u:IsOtherFrameEnabled('focus') and not u:IsOtherFrameEnabled('targettarget'))
assert(u:SetOtherFrameEnabled('target',true))
assert(u:IsOtherFrameEnabled('pet') and WoWXUnit_pet.attrs.unit=='pet' and WoWXUnit_pet.editPreview)
assert(u:IsOtherFrameEnabled('pettarget') and WoWXUnit_pettarget.attrs.unit=='pettarget')
assert(u:GetLayoutSnapshot().other.pet.scale==.5 and u:GetLayoutSnapshot().other.pettarget.scale==.5)
assert(PetFrame.alpha==0 and WoWXUnit_pet.nameText.text=='Pet (preview)')
assert(WoWXUnit_pettarget.shown and WoWXUnit_pettarget.editHandle.shown and not WoWXUnit_pettarget.watch)
assert(WoWXUnit_target.editHandle.shown and WoWXUnit_focus.editHandle.shown)
WoWXUnit_pettarget.editHandle.scripts.OnDragStart(); WoWXUnit_pettarget.editHandle.scripts.OnDragStop()
assert(c.otherFrames.pettarget.position.x==7)
layoutLocked=true; u:UpdateOtherEditMode(); assert(WoWXUnit_pettarget.watch and not WoWXUnit_pettarget.editHandle.shown)
layoutLocked=false; u:UpdateOtherEditMode(); assert(WoWXUnit_pettarget.shown and WoWXUnit_pettarget.editHandle.shown)
petExists=true
local unitEvents=frames[#frames]
-- Locate the unit event handler; creation adds child frames after it.
for _,frame in ipairs(frames) do if frame.events.UNIT_PET then unitEvents=frame; break end end
unitEvents.scripts.OnEvent(unitEvents,'UNIT_PET','player')
assert(not WoWXUnit_pet.watch and WoWXUnit_pet.nameText.text=='pet' and WoWXUnit_pet.health.value==43 and WoWXUnit_pet.powerText.text=='20 / 80')
assert(WoWXUnit_pet.portrait.unit=='pet')
assert(u:SetOtherFrameEnabled('pet',false) and PetFrame.alpha==1 and not WoWXUnit_pet.watch)

assert(WoWXUnit_target.attrs.unit=='target' and WoWXUnit_target.attrs.type1=='target' and not WoWXUnit_target.watch)
assert(WoWXUnit_target.menuUnit=='target' and WoWXUnit_target.markerUnit=='target' and #WoWXUnit_target.auras==80)
assert(TargetFrame.alpha==0 and TargetFrame.mouse==false and WoWXUnit_target.nameText.text=='target' and WoWXUnit_target.badgeLevel==12)
assert(WoWXUnit_target.health.value==43 and WoWXUnit_target.portrait.unit=='target')
assert(WoWXUnit_target.powerText.text=='20 / 80')
assert(WoWXUnit_target.health.healthFraction==.43)
assert(WoWXUnit_target.auras[1].icon and WoWXUnit_target.auras[1].count.text=='2')
assert(WoWXUnit_target.auras[1].width==24 and WoWXUnit_target.auras[2].shown)
assert(WoWXUnit_target.auras[2].point[4]==31 and WoWXUnit_target.auras[41].point[5]==-31)
assert(WoWXUnit_target.auras[46].shown and WoWXUnit_target.auras[46].auraIndex==6)
assert(WoWXUnit_target.cast.shown and WoWXUnit_target.cast.value==2000 and WoWXUnit_target.castText.text=='Test cast')
assert(u:SetOtherFrameEnabled('targettarget',true))
assert(WoWXUnit_targettarget.nameText.text=='targettarget' and WoWXUnit_targettarget.badgeLevel==-1)
assert(WoWXUnit_targettarget.health.healthFraction==.43)
assert(rawget(WoWXUnit_targettarget,'portrait')==nil and WoWXUnit_target.portrait.camera==0)
locked=true; assert(not u:SetOtherFrameEnabled('target',false) and TargetFrame.alpha==0)
locked=false; assert(u:SetOtherFrameEnabled('target',false))
assert(TargetFrame.alpha==1 and TargetFrame.mouse==true and not WoWXUnit_target.watch)
WoWXUnit_targettarget.scripts.OnDragStart(WoWXUnit_targettarget)
WoWXUnit_targettarget.scripts.OnDragStop(WoWXUnit_targettarget)
assert(c.otherFrames.targettarget.position.x==7)
c.otherFrames.targettarget.alpha=.4
local snapshot=u:GetLayoutSnapshot()
c.otherFrames.targettarget.alpha=.9
c.otherFrames.targettarget.position.x=99
u:ApplyLayoutSnapshot(snapshot)
assert(c.otherFrames.targettarget.position.x==7 and c.otherFrames.targettarget.alpha==.4)
print('Secure target frames, levels, native restore, combat guard and moving: PASS')
