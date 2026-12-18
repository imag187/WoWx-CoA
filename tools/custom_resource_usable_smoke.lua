local methods={}
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:RegisterEvent(e) self.events[e]=true end
function methods:SetOwner() end
function methods:ClearLines() end
function methods:Hide() end
local scans=0
function methods:SetAction(slot) self.slot=slot; scans=scans+1 end
function methods:NumLines() return 1 end
local meta={__index=function(_,key) return methods[key] or function() end end}
function CreateFrame(_,name) local f=setmetatable({scripts={},events={}},meta); if name then _G[name]=f end; return f end
UIParent=CreateFrame('Frame')
local resource={label='Solar Power',auraID=500149,displayType='bar',enabled=true}
GamePadX={db={},GetActiveClassProfile=function() return {resources={resource}} end}
function GetSpellInfo() return 'Solar Power' end
function InCombatLockdown() return false end
local line='Requires 20 Solar Power'
local r,g,b=1,.1,.1
WoWXResourceScanTooltipTextLeft1={GetText=function() return line end,GetTextColor=function() return r,g,b end}
dofile('Systems/Transport/VisualBar.lua')
local bar=GamePadX.VisualBar
local updates=0
function bar:UpdateAll() updates=updates+1 end
assert(bar:GetCustomResourceBlocked(1) and scans==1)
assert(bar:GetCustomResourceBlocked(1) and scans==1)
r,g,b=1,1,1
WoWXVisualBarEvents.scripts.OnEvent(nil,'UNIT_AURA','target')
assert(bar:GetCustomResourceBlocked(1) and scans==1)
WoWXVisualBarEvents.scripts.OnEvent(nil,'UNIT_AURA','player')
assert(not bar:GetCustomResourceBlocked(1) and scans==2 and updates==1)
line='Requires melee range'; r,g,b=1,.1,.1
WoWXVisualBarEvents.scripts.OnEvent(nil,'ACTIONBAR_SLOT_CHANGED')
assert(not bar:GetCustomResourceBlocked(1) and scans==3)
line='Requires 20 Solar Power'
resource.enabled=false
assert(not bar:GetCustomResourceBlocked(1) and scans==3)
resource.enabled=true
function bar:IsEditChromeActive() return false end
function bar:IsNativeUtilitySlot() return false end
function bar:GetActionChargeState() end
function bar:GetResolvedCooldown() return 0,0,0 end
function bar:IsReactiveSpellActive() return false end
function CooldownFrame_SetTimer() end
function IsUsableAction() return true,false end
function IsActionInRange() return 1 end
function GetActionInfo() return 'spell',123 end
local icon={SetVertexColor=function(self,red,green,blue) self.color={red,green,blue} end}
local button={display={slot=1},cooldown={},icon=icon,SetAlpha=function(self,a) self.alpha=a end,
 SetBackdropColor=function() end,SetBackdropBorderColor=function() end}
bar.resourceTooltipCache=nil; bar:UpdateButtonVisualState(button)
assert(icon.color[1]==.45 and button.alpha==.82)
r,g,b=1,1,1; bar.resourceTooltipCache=nil; bar:UpdateButtonVisualState(button)
assert(icon.color[1]==1 and button.alpha==1)
print('Custom resource tooltip detection, caching, player aura refresh and unrelated red lines: PASS')
