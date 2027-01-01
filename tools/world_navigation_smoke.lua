local methods, allFrames, bindings = {}, {}, {}
local combat = false
local interactionActive = true
local meta = {__index = function(_, k) if k:sub(1,1) == "_" or k=="GPXFocusRing" then return nil end return methods[k] or function() end end}
function CreateFrame(_, name, parent, template)
 local f=setmetatable({name=name,parent=parent,template=template,shown=true,scripts={},hooks={},events={},attrs={}},meta)
 if name then _G[name]=f end; allFrames[#allFrames+1]=f; return f
end
function methods:SetScript(n,f) self.scripts[n]=f end
function methods:GetScript(n) return self.scripts[n] end
function methods:HookScript(n,f) self.hooks[n]=f end
function methods:RegisterEvent(n) self.events[n]=true end
function methods:Show() local changed=not self.shown; self.shown=true; if changed and self.hooks.OnShow then self.hooks.OnShow(self) end end
function methods:Hide() local changed=self.shown; self.shown=false; if changed and self.hooks.OnHide then self.hooks.OnHide(self) end end
function methods:IsShown() return self.shown end
function methods:IsVisible() local p=rawget(self,"parent"); return self.shown and (not p or p:IsVisible()) end
function methods:IsEnabled() return self.enabled~=false end
function methods:GetName() return self.name end
function methods:CreateFontString() return CreateFrame('FontString',nil,self) end
function methods:SetAttribute(k,v) self.attrs[k]=v end
function methods:GetFrameLevel() return 1 end
function methods:GetVerticalScroll() return rawget(self,"offset") or 0 end
function methods:SetVerticalScroll(v) self.offset=v end
function methods:GetVerticalScrollRange() return 300 end
function methods:GetTop() return 100 end
function methods:GetBottom() return 0 end
function InCombatLockdown() return combat end
function GetBindingKey(command) if command=='JUMP' then return 'SPACE','F11' end end
function GetBindingAction(key) if key=='SPACE' then return interactionActive and 'INTERACTTARGET' or 'JUMP' elseif key=='F11' then return 'OTHER' end end
function RegisterStateDriver(frame,state,condition) frame.driver={state,condition} end
local clears=0
function ClearOverrideBindings() assert(not combat,'insecure binding clear in combat'); clears=clears+1; bindings={} end
function SetOverrideBindingClick(_,_,key,name,click) assert(not combat); bindings[key]={name,click} end
function hooksecurefunc(obj,name,hook) local orig=obj[name]; obj[name]=function(...) local result=orig(...); hook(...); return result end end
UIParent=CreateFrame('Frame','UIParent')
local setup={deviceId='xbox',actionButtonCount=9,actionKeys={'1','2','3','4','5','6','7','8','9'},jumpKey='0',menuKey='Z',modifiers={'SHIFT','ALT','CTRL'}}
GamePadX={db={enabled=true},ActionButtons={}}
function GamePadX:IsControllerEnabled() return true end
function GamePadX:GetProfile() return {setup=setup} end
function GamePadX:GetConfiguredActionButtonCount() return 9 end
function GamePadX:GetCombatSlotLabels() return {'X','Y','B','Back','Start','D-Left','D-Up','D-Right','D-Down'} end
function GamePadX:GetSetupActionKey(s,i) return s.actionKeys[i] end
local Bags=GamePadX.ActionButtons
function Bags:EnsureBagWindow()
 if not self.bagWindow then
  local frame=CreateFrame('Frame','BagWindow',UIParent); frame:Hide()
  local grid=CreateFrame('ScrollFrame','BagGrid',frame);grid._visibleHeight=85;grid._contentHeight=200;frame._wowxGrid=grid
  self.itemButtons={};for i=1,16 do self.itemButtons[i]=CreateFrame('Button','BagItem'..i,grid) end
  self.bagWindow=frame
 end
 return self.bagWindow
end
function Bags:EnsureBankWindow()
 if not self.bankWindow then local f=CreateFrame('Frame','BankWindow',UIParent);f:Hide();f._wowxGrid=CreateFrame('Frame',nil,f);f._wowxGrid._visibleHeight=85;f._wowxGrid._contentHeight=85;self.bankWindow=f;self.bankItemButtons={CreateFrame('Button','BankItem1',f)} end
 return self.bankWindow
end
function CloseQuest() if QuestFrame then QuestFrame:Hide() end end
function CloseGossip() if GossipFrame then GossipFrame:Hide() end end
function CloseBankFrame() end
local root=os.getenv('WOWX_NAV_TEST_ROOT') or '.'
dofile(root..'/Systems/UI/UIMode.lua')
dofile(root..'/Systems/UI/WorldNavigation.lua')
local mode=GamePadX.UIMode
GamePadX.InteractPrompt={Clear=function(self) assert(self.suspended); interactionActive=false end}
assert(mode.owner.template=='SecureHandlerStateTemplate' and mode.owner.driver[2]=='[combat] combat; nocombat')
assert(mode.owner.attrs['_onstate-combat']:find('self:ClearBindings()',1,true))
local bag=Bags:EnsureBagWindow();bag:Show()
assert(mode.activeContext=='bags' and mode.currentFrame:GetName()=='BagItem1')
assert(bindings['6'][1]=='WoWXUIModeLeft' and bindings['7'][1]=='WoWXUIModeUp' and bindings['8'][1]=='WoWXUIModeRight' and bindings['9'][1]=='WoWXUIModeDown')
assert(bindings['0'][1]=='BagItem1' and bindings['0'][2]=='LeftButton')
assert(not interactionActive and bindings.SPACE[1]=='BagItem1' and bindings.SPACE[2]=='LeftButton' and not bindings.F11)
assert(bindings['1'][1]=='BagItem1' and bindings['1'][2]=='RightButton')
mode:Move('DOWN');assert(mode.currentFrame:GetName()=='BagItem9' and bag._wowxGrid.offset==8 and bindings['0'][1]=='BagItem9')
mode:Move('RIGHT');assert(mode.currentFrame:GetName()=='BagItem10' and bindings['1'][1]=='BagItem10')
bag:Hide();assert(not mode.activeContext and not next(bindings))
setup.actionKeys[6]='F6';setup.actionKeys[7]='F7';setup.actionKeys[8]='F8';setup.actionKeys[9]='F9'
bag:Show();assert(bindings.F6[1]=='WoWXUIModeLeft' and bindings.F7[1]=='WoWXUIModeUp' and not bindings['6'])
bag:Hide()
local bank=Bags:EnsureBankWindow();bank:Show();assert(mode.activeContext=='bank' and bindings['0'][1]=='BankItem1');bank:Hide()
QuestFrame=CreateFrame('Frame','QuestFrame',UIParent); QuestFrameGreetingPanel=CreateFrame('Frame','QuestFrameGreetingPanel',QuestFrame)
QuestTitleButton1=CreateFrame('Button','QuestTitleButton1',QuestFrameGreetingPanel)
local watcher
for _,f in ipairs(allFrames) do if f.events.QUEST_GREETING then watcher=f end end
assert(watcher);watcher.scripts.OnEvent(watcher,'QUEST_GREETING');watcher.scripts.OnUpdate(watcher,.2)
assert(mode.activeContext=='quest' and bindings['0'][1]=='QuestTitleButton1' and bindings.SPACE[1]=='QuestTitleButton1')
QuestFrameGreetingPanel:Hide(); QuestFrameDetailPanel=CreateFrame('Frame','QuestFrameDetailPanel',QuestFrame)
QuestFrameAcceptButton=CreateFrame('Button','QuestFrameAcceptButton',QuestFrameDetailPanel)
watcher.scripts.OnEvent(watcher,'QUEST_DETAIL');watcher.scripts.OnUpdate(watcher,.2)
assert(mode.currentFrame==QuestFrameAcceptButton and bindings['0'][1]=='QuestFrameAcceptButton')
QuestFrameDetailPanel:Hide(); QuestFrameRewardPanel=CreateFrame('Frame','QuestFrameRewardPanel',QuestFrame)
QuestInfoItem1=CreateFrame('Button','QuestInfoItem1',QuestFrameRewardPanel); QuestInfoItem1.type='choice'
QuestInfoItem2=CreateFrame('Button','QuestInfoItem2',QuestFrameRewardPanel); QuestInfoItem2.type='reward'
QuestFrameCompleteQuestButton=CreateFrame('Button','QuestFrameCompleteQuestButton',QuestFrameRewardPanel)
watcher.scripts.OnEvent(watcher,'QUEST_COMPLETE');watcher.scripts.OnUpdate(watcher,.2)
assert(mode.currentFrame==QuestInfoItem1 and bindings['0'][1]=='QuestInfoItem1')
mode:Move('DOWN');assert(mode.currentFrame==QuestFrameCompleteQuestButton)
combat=true;bindings={} -- emulate the secure state driver's ClearBindings
local before=clears;mode.combatEvents.scripts.OnEvent(nil,'PLAYER_REGEN_DISABLED')
assert(not mode.activeContext and clears==before and not next(bindings))
combat=false;mode.combatEvents.scripts.OnEvent(nil,'PLAYER_REGEN_ENABLED')
assert(not next(bindings) and not mode.deferredFocus)
print('D-pad remapping, bag/bank focus, scroll, direct item actions, quest transitions, and combat cleanup: PASS')
