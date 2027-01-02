local frames, contexts = {}, {}
local methods = {}
function CreateFrame(kind,name,parent)
 local f=setmetatable({kind=kind,name=name,parent=parent,shown=true,children={},hooks={},scripts={},events={}}, {__index=methods})
 if parent then table.insert(parent.children,f) end
 if name then _G[name]=f end; table.insert(frames,f);return f
end
function methods:GetChildren() return unpack(self.children) end
function methods:GetObjectType() return self.kind end
function methods:GetName() return self.name end
function methods:GetID() return self.id or 1 end
function methods:GetScript(k) return self.scripts[k] end
function methods:GetCenter() return self.x or 0,self.y or 0 end
function methods:IsVisible() return self.shown and (not self.parent or self.parent:IsVisible()) end
function methods:IsEnabled() return true end
function methods:HookScript(k,f) self.hooks[k]=f end
function methods:SetScript(k,f) self.scripts[k]=f end
function methods:RegisterEvent(e) self.events[e]=true end
function methods:Show() self.shown=true; if self.hooks.OnShow then self.hooks.OnShow(self) end end
function methods:Hide() self.shown=false; if self.hooks.OnHide then self.hooks.OnHide(self) end end
function InCombatLockdown() return false end
function HideUIPanel(f) f:Hide() end
GamePadX={db={enabled=true},UIMode={}}
function GamePadX:IsControllerEnabled() return true end
local mode=GamePadX.UIMode
function mode:RegisterContext(name,c) contexts[name]=c end
function mode:IsContextAvailable(name) return contexts[name] and contexts[name].isAvailable() end
function mode:Enter(name) self.activeContext=name end
function mode:Exit() self.activeContext=nil end
function mode:SwitchWindow() self.activeContext='bags' end
MerchantFrame=CreateFrame('Frame','MerchantFrame');MerchantFrame:Hide()
local a=CreateFrame('Button','MerchantItem1ItemButton',MerchantFrame);a.x=10;a.y=20
local b=CreateFrame('Button','MerchantItem2ItemButton',MerchantFrame);b.x=50;b.y=20
local currency=CreateFrame('Button','MerchantItem1ItemButtonCurrency1',MerchantFrame);currency.x=20;currency.y=20
local page=CreateFrame('Button','MerchantNextPageButton',MerchantFrame);page.x=80;page.y=10
local hidden=CreateFrame('Button','HiddenButton',MerchantFrame);hidden:Hide()
SpellBookFrame=CreateFrame('Frame','SpellBookFrame');SpellBookFrame:Hide();SpellBookFrame.bookType='spell'
SpellButton1=CreateFrame('CheckButton','SpellButton1',SpellBookFrame);SpellButton1.x=10;SpellButton1.y=20
local hovered=false
SpellButton1:SetScript('OnEnter',function() hovered=true end)
SpellButton1:SetScript('OnLeave',function() hovered=false end)
function SpellBook_GetSpellID(id) return id+10 end
function PickupSpell(id,book) _G.picked=id;_G.book=book end
function CursorHasItem() return false end
function IsPassiveSpell() return false end
function mode:GetNavigationKeys() return {confirm='SPACE',face={optionsLabel='Y',cancelLabel='B'}} end
LFDParentFrame=CreateFrame('Frame','LFDParentFrame');LFDParentFrame:Hide()
local queue=CreateFrame('Button','LFDQueueFrameFindGroupButton',LFDParentFrame);queue.x=10;queue.y=20
LFDDungeonReadyPopup=CreateFrame('Frame','LFDDungeonReadyPopup');LFDDungeonReadyPopup:Hide()
local enter=CreateFrame('Button','LFDDungeonReadyDialogEnterDungeonButton',LFDDungeonReadyPopup);enter.x=10;enter.y=10
local leave=CreateFrame('Button','LFDDungeonReadyDialogLeaveQueueButton',LFDDungeonReadyPopup);leave.x=50;leave.y=10
local readyclose=CreateFrame('Button','LFDDungeonReadyDialogCloseButton',LFDDungeonReadyPopup);readyclose.x=100;readyclose.y=20
DropDownList1=CreateFrame('Frame','DropDownList1');DropDownList1:Hide()
local choice=CreateFrame('Button','DropDownList1Button1',DropDownList1);choice.x=10;choice.y=10
dofile((os.getenv('WOWX_NAV_TEST_ROOT') or '.')..'/Systems/UI/NativeNavigation.lua')
MerchantFrame:Show()
local watcher
for _, f in ipairs(frames) do if f.events.MERCHANT_SHOW then watcher=f end end
assert(watcher and watcher.scripts.OnUpdate);watcher.scripts.OnUpdate(watcher)
assert(mode.activeContext=='merchant' and #contexts.merchant.getItems()==3)
assert(contexts.merchant.getConfirmClick(a)=='RightButton' and contexts.merchant.getConfirmClick(page)=='LeftButton')
for _, v in ipairs(contexts.merchant.getItems()) do assert(v~=currency) end
mode.currentFrame=a;assert(contexts.merchant.findNext(mode,contexts.merchant.getItems(),'RIGHT')==2)
MerchantFrame:Hide();assert(mode.activeContext=='bags')
SpellBookFrame:Show();watcher.scripts.OnUpdate(watcher)
assert(mode.activeContext=='nativespellbook' and #contexts.nativespellbook.getItems()==1)
mode.currentFrame=SpellButton1;contexts.nativespellbook.onFocus(mode,SpellButton1);assert(hovered)
assert(not contexts.nativespellbook.isDirectConfirm(SpellButton1))
contexts.nativespellbook.onConfirm(mode,SpellButton1);assert(picked==11 and book=='spell')
contexts.nativespellbook.onBlur(mode,SpellButton1);assert(not hovered)
SpellBookFrame:Hide();assert(mode.activeContext=='bags')
LFDParentFrame:Show();watcher.scripts.OnUpdate(watcher);assert(mode.activeContext=='dungeonfinder')
LFDDungeonReadyPopup:Show();watcher.scripts.OnUpdate(watcher)
assert(mode.activeContext=='dungeonready' and contexts.dungeonready.allowWindowSwitch==false)
local ready=contexts.dungeonready.getItems();assert(#ready==2 and ready[1]==enter and ready[2]==leave)
LFDDungeonReadyPopup:Hide();assert(mode.activeContext=='dungeonfinder')
DropDownList1:Show();watcher.scripts.OnUpdate(watcher);assert(mode.activeContext=='dropdown' and contexts.dropdown.getItems()[1]==choice)
DropDownList1:Hide();assert(mode.activeContext=='dungeonfinder')
print('Native merchant, spellbook and dungeon navigation, queue popup and dropdown: PASS')
