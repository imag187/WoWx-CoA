local methods={}
function methods:SetScript(key,fn) self.scripts[key]=fn end
function methods:HookScript(key,fn) self.hooks[key]=fn end
function methods:RegisterEvent() end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:SetID(id) self.id=id end
function methods:GetName() return self.name end
function methods:SetParent(parent) self.parent=parent end
function methods:GetParent() return self.parent end
function methods:SetChecked(value) self.checked=value end
function methods:SetTexture(value) self.texture=value end
function methods:SetVertexColor(...) self.color={...} end
local meta={__index=function(_,key) if key=='_wowxStanceVisibilityWatched' then return nil end return methods[key] or function() end end}
function CreateFrame(kind,name,parent,template)
 local frame=setmetatable({scripts={},hooks={},name=name,parent=parent,template=template},meta)
 if name then _G[name]=frame end
 return frame
end
UIParent=CreateFrame('Frame')
GamePadX={db={}}
local fighting=false
function InCombatLockdown() return fighting end
dofile('Systems/Transport/VisualBar.lua')
local bar=GamePadX.VisualBar
local enabled=true
function bar:ShouldReplaceBlizzardBars() return enabled end
local refreshes=0
function bar:UpdateDetachedClassBars() refreshes=refreshes+1 end
local owned=bar:GetOwnedStanceButtons(UIParent)
assert(#owned==10 and owned[1].template=='ShapeshiftButtonTemplate' and owned[1].id==1)
_G.WoWXOwnedStanceButton1Icon=CreateFrame('Texture')
function GetNumShapeshiftForms() return 1 end
function GetShapeshiftFormInfo() return 'underwalk-icon','Underwalk',true,true end
bar:RefreshOwnedStanceVisuals()
assert(WoWXOwnedStanceButton1Icon.texture=='underwalk-icon' and owned[1].checked==1)
local native=CreateFrame('Frame',nil,UIParent)
ShapeshiftBarFrame=native
bar:SetNativeStanceSuppressed(true)
assert(native.parent~=UIParent)
bar:SetNativeStanceSuppressed(false)
assert(native.parent==UIParent)
ShapeshiftBarFrame=nil
local button=CreateFrame('Button')
bar:WatchStanceButton(button)
local first=button.hooks.OnShow
bar:WatchStanceButton(button)
assert(button.hooks.OnShow==first and button.hooks.OnHide)
button.hooks.OnShow(button)
local timer=bar.stanceRecoveryTimer
assert(timer.shown and refreshes==0)
timer.scripts.OnUpdate(timer,.1)
assert(timer.shown and refreshes==0)
timer.scripts.OnUpdate(timer,.2)
assert(not timer.shown and refreshes==1)
button.hooks.OnHide(button)
fighting=true
timer.scripts.OnUpdate(timer,.3)
assert(not timer.shown and refreshes==1 and bar.pendingAttributeRefresh)
bar.pendingAttributeRefresh=nil
button.hooks.OnShow(button)
assert(bar.pendingAttributeRefresh and not timer.shown)
fighting=false; enabled=false; bar.pendingAttributeRefresh=nil
button.hooks.OnShow(button)
assert(not timer.shown and not bar.pendingAttributeRefresh)
local position={anchor='BOTTOMRIGHT',relativePoint='BOTTOMRIGHT',x=80,y=208}
function bar:GetStoredStancePosition() return position end
local host=CreateFrame('Frame')
function host:SetPoint(...) self.point={...} end
ShapeshiftBarFrame=CreateFrame('Frame')
function ShapeshiftBarFrame:SetPoint(...) self.changedPosition=true end
bar.stanceHostFrame=host
bar:SyncStanceFramePositions()
assert(position.x==-8 and host.point[4]==-8 and host.point[5]==208 and not rawget(ShapeshiftBarFrame,'changedPosition'))
local originalManagerEntry={anchor='BOTTOM'}
UIPARENT_MANAGED_FRAME_POSITIONS={ShapeshiftBarFrame=originalManagerEntry}
bar:UpdateStancePositionManagement(true)
assert(UIPARENT_MANAGED_FRAME_POSITIONS.ShapeshiftBarFrame==nil)
bar:UpdateStancePositionManagement(false)
assert(UIPARENT_MANAGED_FRAME_POSITIONS.ShapeshiftBarFrame==originalManagerEntry)
function UIParent:GetLeft() return 0 end
function UIParent:GetRight() return 1920 end
function UIParent:GetTop() return 1080 end
function UIParent:GetBottom() return 0 end
function UIParent:GetEffectiveScale() return 1 end
function host:GetLeft() return 1900 end
function host:GetRight() return 1980 end
function host:GetTop() return 450 end
function host:GetBottom() return 400 end
function host:GetEffectiveScale() return 1 end
function host:GetPoint() return 'BOTTOMRIGHT',UIParent,'BOTTOMRIGHT',80,208 end
function bar:SaveAuxFramePosition(frame,key) self.savedFrame=frame; self.savedKey=key end
assert(bar:ClampStanceHost(host) and host.point[4]==12 and bar.savedKey=='stancePoint')
function host:GetLeft() return -30 end
function host:GetRight() return 50 end
function host:GetTop() return 1100 end
function host:GetBottom() return 1050 end
assert(bar:ClampStanceHost(host) and host.point[4]==118 and host.point[5]==180)
fighting=true
assert(not bar:ClampStanceHost(host))
print('Stance recovery coalescing, visibility hooks and combat deferral: PASS')
fighting=false; enabled=true
GamePadX.db.ui={visualBar={}}
local wowxBags=true
GamePadX.ActionButtons={GetShowState=function() return wowxBags end}
ShapeshiftBarFrame=nil; bar.stanceHostFrame=nil
local nativeParent=CreateFrame('Frame',nil,UIParent)
CharacterBag0Slot=CreateFrame('Button','CharacterBag0Slot',nativeParent)
bar:UpdateBlizzardBars(); assert(CharacterBag0Slot.parent~=nativeParent)
wowxBags=false; bar:UpdateBlizzardBars(); assert(CharacterBag0Slot.parent==UIParent)
wowxBags=true; bar:UpdateBlizzardBars(); assert(CharacterBag0Slot.parent~=UIParent)
enabled=false; bar:UpdateBlizzardBars(); assert(CharacterBag0Slot.parent==nativeParent)
print('Native bag buttons restore and re-hide with WoWX bag ownership: PASS')
