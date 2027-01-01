local methods, frames, bindings, states = {}, {}, {}, {}
local combat, near, hostile, npc, controller, holding, mouseover = false, true, false, true, true, false, false
local meta={__index=function(_,k) if k:sub(1,1)=='_' then return nil end return methods[k] or function() end end}
function CreateFrame(_,name,parent,template)
 local f=setmetatable({name=name,parent=parent,template=template,shown=true,scripts={},events={},attrs={}},meta)
 if name then _G[name]=f end;frames[#frames+1]=f;return f
end
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:RegisterEvent(k) self.events[k]=true end
function methods:SetAttribute(k,v) self.attrs[k]=v end
function methods:CreateFontString() return CreateFrame('FontString') end
function methods:SetText(v) self.text=v end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown end
function methods:GetEffectiveScale() return 1 end
function methods:GetCenter() return 300, 200 end
function methods:GetTop() return 220 end
function methods:SetPoint(...) self.point={...} end
function RegisterStateDriver(frame,state,condition) states[frame]={state,condition} end
function InCombatLockdown() return combat end
function CursorHasItem() return holding end
function ClearOverrideBindings(owner) assert(not combat); for key,v in pairs(bindings) do if v.owner==owner then bindings[key]=nil end end end
function SetOverrideBinding(owner,_,key,action) assert(not combat);bindings[key]={owner=owner,action=action} end
function GetBindingAction(key,override)
 if override and bindings[key] then return bindings[key].action end
 if key=='SPACE' then return 'JUMP' end
 if key=='1' then return 'ACTIONBUTTON1' end
 if key=='E' then return 'INTERACTTARGET' end
 return ''
end
function GetBindingKey(action) if action=='INTERACTTARGET' then return 'E' end end
function GetBindingText(key) return key end
function UnitExists(unit) return unit == "mouseover" and mouseover or unit == "target" and npc end
function UnitIsPlayer() return false end
function UnitCanAttack() return hostile end
function UnitIsDeadOrGhost() return false end
function CheckInteractDistance() return near end
function hooksecurefunc(obj,name,hook) local orig=obj[name];obj[name]=function(...) local v=orig(...);hook(...);return v end end
UIParent=CreateFrame('Frame','UIParent')
local plate=CreateFrame('Frame','NamePlate')
C_NamePlate={GetNamePlateForUnit=function() return plate end}
local setup={deviceId='xbox',actionKeys={'1','2','3','4','5','6','7','8','9'},jumpKey='0'}
GamePadX={db={enabled=true,ui={visualBar={}}},UIMode={}}
function GamePadX:IsControllerEnabled() return controller end
function GamePadX:GetProfile() return {setup=setup} end
function GamePadX:GetSetupActionKey(s,i) return s.actionKeys[i] end
function GamePadX:GetConfiguredActionButtonCount() return 9 end
function GamePadX:GetCombatDisplayLabels() return {'X','Y','B','Back','Start','D-Left','D-Up','D-Right','D-Down'} end
function GamePadX:GetConfirmLabel() return 'A' end
function GamePadX:Print() end
function GamePadX.UIMode:Enter(name) if GamePadX.InteractPrompt then GamePadX.InteractPrompt:Clear() end; self.activeContext=name end
function GamePadX.UIMode:Exit() self.activeContext=nil end
local root=os.getenv('WOWX_INTERACT_TEST_ROOT') or '.'
dofile(root..'/Systems/UI/InteractPrompt.lua')
local p=GamePadX.InteractPrompt
assert(p.owner.template=='SecureHandlerStateTemplate' and states[p.owner][2]=='[combat] combat; nocombat')
assert(p.owner.attrs['_onstate-combat']:find('self:ClearBindings()',1,true))
p:Update();assert(bindings['1'].action=='INTERACTTARGET' and p.label.text=='[X] Interact' and p.display.shown)
assert(p.display.point[4]==300 and p.display.point[5]==228)
mouseover=true;p:Update();assert(bindings['1'].action=='INTERACTMOUSEOVER')
mouseover=false;p:Update();assert(bindings['1'].action=='INTERACTTARGET')
holding=true;p:Update();assert(not bindings['1'] and not p.display.shown)
holding=false;p:Update();assert(bindings['1'].action=='INTERACTTARGET')
near=false;p:Update();assert(not bindings['1'] and not p.display.shown and GetBindingAction('1',true)=='ACTIONBUTTON1')
near=true;setup.interactKey='SPACE';p:Update();assert(bindings.SPACE.action=='INTERACTTARGET' and p.label.text=='[A] Interact')
GamePadX.UIMode:Enter('bags');assert(not bindings.SPACE and not p.display.shown)
GamePadX.UIMode:Exit();assert(bindings.SPACE.action=='INTERACTTARGET')
hostile=true;p:Update();assert(not bindings.SPACE);hostile=false
p:Toggle();assert(GamePadX.db.ui.visualBar.showInteractPrompt==false and not p.display.shown)
p:Toggle();assert(bindings.SPACE.action=='INTERACTTARGET')
combat=true;bindings={} -- emulate secure state-driver release
local e;for _,f in ipairs(frames) do if f.events.PLAYER_REGEN_DISABLED then e=f end end
assert(e);e.scripts.OnEvent(e,'PLAYER_REGEN_DISABLED');p:Update();assert(not p.display.shown and not next(bindings))
combat=false;e.scripts.OnEvent(e,'PLAYER_REGEN_ENABLED');assert(bindings.SPACE.action=='INTERACTTARGET')
setup.interactKey=nil;controller=false;p:Update();assert(not bindings.SPACE and p.label.text=='[E] Interact')
print('Context interaction defaults, custom binding, labels, range, navigation and combat release: PASS')
