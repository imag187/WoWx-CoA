local methods={}
function methods:SetScript(name,fn) self.scripts[name]=fn end
function methods:CreateTexture() return CreateFrame('Texture') end
function methods:RegisterEvent() end
local meta={__index=function(_,key) if key:sub(1,1)=='_' then return nil end return methods[key] or function() end end}
function CreateFrame(_,name) local f=setmetatable({scripts={}},meta); if name then _G[name]=f end; return f end
UIParent=CreateFrame(); KEYRING_CONTAINER=-2; BANK_CONTAINER=-1
GamePadX={db={enabled=true,ui={}}}
function GamePadX:Print(msg) self.lastMessage=msg end
function ContainerIDToInventoryID(id) return id+19 end
function GetNumBankSlots() return 1 end
local held,kind,equip,action=nil,nil,nil,nil
function CursorHasItem() return held end
function GetCursorInfo() return kind,123,'item:123' end
function GetItemInfo() return 'item',nil,nil,nil,nil,nil,nil,nil,equip end
function PickupBagFromSlot(slot) action={'pickup',slot} end
function PutItemInBag(slot) action={'insert',slot} end
function PutItemInBackpack() action={'backpack'} end
function PutKeyInKeyRing() action={'keyring'} end
local combat=false
function InCombatLockdown() return combat end
dofile('Systems/Bags/ActionButtons.lua')
local b=GamePadX.ActionButtons
function b:RefreshBagWindow() end
function b:RefreshBankWindow() end
local bag=b:CreateBagSlotButton(UIParent,1)
bag.scripts.OnClick(bag); assert(GamePadX.db.ui.actionButtons.selectedBagID==1)
bag.scripts.OnDragStart(bag); assert(action[1]=='pickup' and action[2]==20)
held=true; kind='item'; equip='INVTYPE_BAG'; action=nil
bag.scripts.OnReceiveDrag(bag); assert(action[1]=='insert' and action[2]==20)
action=nil; bag.scripts.OnClick(bag); assert(action[1]=='insert' and GamePadX.db.ui.actionButtons.selectedBagID==1)
equip='INVTYPE_HEAD'; action=nil; bag.scripts.OnReceiveDrag(bag); assert(action[1]=='insert' and action[2]==20)
local backpack=b:CreateBagSlotButton(UIParent,0); action=nil; backpack.scripts.OnReceiveDrag(backpack); assert(action[1]=='backpack')
local key=b:CreateBagSlotButton(UIParent,-2); action=nil; key.scripts.OnReceiveDrag(key); assert(action[1]=='keyring')
local bank=b:CreateBagSlotButton(UIParent,5); bank._isBankSelector=true; b._bankIsOpen=true
equip='INVTYPE_BAG'; action=nil; bank.scripts.OnReceiveDrag(bank); assert(action[1]=='insert' and action[2]==24)
local locked=b:CreateBagSlotButton(UIParent,6); locked._isBankSelector=true
action=nil; locked.scripts.OnReceiveDrag(locked); assert(not action and GamePadX.lastMessage)
held=nil; action=nil; locked.scripts.OnDragStart(locked); assert(not action)
print('Bag selection, pickup, swap, item placement, backpack, keyring and bank slot guards: PASS')
local updates,nativeUpdates,bankShows=0,0,0
function b:UpdateAll() updates=updates+1 end
function b:ToggleBankWindow(show) if show then bankShows=bankShows+1 end end
GamePadX.VisualBar={UpdateBlizzardBars=function() nativeUpdates=nativeUpdates+1 end}
b._bankIsOpen=false
assert(b:SetFeatureEnabled(false) and not b:IsFeatureEnabled() and updates==1 and nativeUpdates==1)
function b:EnsureBankWindow() error('disabled bags must not open the WoWX bank') end
WoWXActionButtonsEventFrame.scripts.OnEvent(nil,'BANKFRAME_OPENED')
assert(b._bankIsOpen)
assert(b:SetFeatureEnabled(true) and b:IsFeatureEnabled() and bankShows==1)
combat=true; assert(not b:SetFeatureEnabled(false) and b:IsFeatureEnabled())
print('Bags and bank feature toggle, native handoff, open-bank transition and combat guard: PASS')
