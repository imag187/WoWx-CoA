local allFrames={}
local methods={}
function methods:RegisterEvent(e) self.events[e]=true end
function methods:CreateFontString() return CreateFrame("FontString",nil,self) end
function methods:CreateTexture() return CreateFrame("Texture",nil,self) end
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:SetValue(v) self.value=v end
function methods:SetStatusBarColor(r,g,b) self.healthColor={r,g,b} end
function methods:SetBackdropBorderColor(r,g,b,a) self.border={r,g,b,a} end
function methods:GetFrameLevel() return 1 end
function methods:SetFrameLevel(level) self.frameLevel=level end
function methods:SetText(v) self.text=v end
function methods:SetTextColor(r,g,b) self.textColor={r,g,b} end
function methods:SetVertexColor(r,g,b) self.vertexColor={r,g,b} end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsShown() return self.shown end
function methods:GetPoint() return "TOPLEFT", UIParent, "TOPLEFT", 100, -120 end
function methods:GetNumPoints() return 1 end
function methods:SetPoint(...) self.lastPoint={...} end
function methods:ClearAllPoints() self.lastPoint=nil end
function methods:StartMoving() self.started=true end
function methods:StopMovingOrSizing() self.stopped=true end
local meta={__index=function(_,key) if key=="cast" or key=="timerElapsed" or key=="statusAuras" or key=="statusGUID" or key=="statusSequence" then return nil end return methods[key] or function() end end}
function CreateFrame(kind,name,parent) local frame=setmetatable({scripts={},events={},name=name,parent=parent,shown=true},meta); if name then _G[name]=frame end; allFrames[#allFrames+1]=frame; return frame end
UIParent=CreateFrame("Frame"); PlayerFrame=CreateFrame("Frame")
GamePadX={db={enabled=true,ui={}},VisualBar={IsLocked=function() return true end}}
function GamePadX:Print() end
function UnitName() return "Chaintail" end
function UnitHealth() return 400 end
function UnitHealthMax() return 500 end
function UnitMana() return 75 end
function UnitManaMax() return 100 end
function UnitPowerType() return 0 end
function UIDropDownMenu_Initialize(frame,initialize,mode)
 assert(frame.name, 'legacy dropdown frames must be named')
 frame.initialize=initialize
end
local popupUnit
function UnitPopup_ShowMenu(_,_,unit) popupUnit=unit end
function ToggleDropDownMenu() end
function GetSpellInfo(id) return "Spell "..tostring(id) end
local stacks={[500363]=1,[805077]=2}
function UnitAura(_,index,filter)
 local ids={500363,805077}; local id=ids[index]
 if not id or filter~="HELPFUL" or not stacks[id] then return nil end
 return "Spell "..id,nil,nil,stacks[id],nil,nil,nil,nil,nil,nil,id
end
local resource={id="souls",label="Souls",displayType="fragments",maxValue=3,auraID=500363,fragmentSpellID=805077,fragmentDivideBy=3,filter="HELPFUL",useCount=true}
function GamePadX:GetActiveClassProfile() return {resources={resource}} end
function GamePadX:GetActiveClassProfileId() return "REAPER" end
dofile("Systems/UnitFrames/WoWXUnitFrames.lua")
local module=GamePadX.UnitFrames
local editFrame=CreateFrame("Frame")
local started,stopped=false,false
local editHandle=module:CreateLayoutHandle(editFrame,"Player",function() started=true end,function() stopped=true end)
editHandle.scripts.OnDragStart(); editHandle.scripts.OnDragStop()
assert(started and stopped and editFrame.editHandle==editHandle and not editHandle.shown)

local effects={}
function UnitDebuff(_,i) local e=effects[i]; if e then return e.name,nil,nil,1,e.kind,10,e.expires,'enemy',nil,nil,e.id end end
local shadeFrame=CreateFrame('Frame'); module:CreateDebuffShade(shadeFrame)
effects={{name='Poison',kind='Poison',id=1,expires=10}}; assert(module:UpdateDebuffShade(shadeFrame,'player')=='Poison')
effects[2]={name='Curse',kind='Curse',id=2,expires=10}; assert(module:UpdateDebuffShade(shadeFrame,'player')=='Curse')
effects[3]={name='Magic',kind='Magic',id=3,expires=10}; assert(module:UpdateDebuffShade(shadeFrame,'player')=='Magic')
effects[1],effects[2]=effects[2],effects[1]; assert(module:UpdateDebuffShade(shadeFrame,'player')=='Magic')
GamePadX.UnitFrameCues={GetPlayerDispelTypes=function() return {Poison=true} end}
assert(module:UpdateDebuffShade(shadeFrame,'player')=='Poison')
GamePadX.UnitFrameCues={GetPlayerDispelTypes=function() return {Poison=true,Curse=true} end}
function UnitClass() return 'Druid','DRUID' end
assert(module:UpdateDebuffShade(shadeFrame,'player')=='Curse')
UnitClass=nil
GamePadX.UnitFrameCues=nil
table.remove(effects,3); assert(module:UpdateDebuffShade(shadeFrame,'player')=='Curse')
effects[2].expires=20; assert(module:UpdateDebuffShade(shadeFrame,'player')=='Curse')
table.remove(effects,2); assert(module:UpdateDebuffShade(shadeFrame,'player')=='Curse')
table.remove(effects,1); assert(module:UpdateDebuffShade(shadeFrame,'player')==nil)
effects={}; assert(module:UpdateDebuffShade(shadeFrame,'player')==nil and not shadeFrame.statusShade.shown)
UnitDebuff=nil
local menuButton=CreateFrame('Button'); local assigned='party1'
function menuButton:GetAttribute(key) if key=='unit' then return assigned end end
module:InstallUnitMenu(menuButton,'party1')
WoWXUnitMenu_party1.initialize(WoWXUnitMenu_party1); assert(popupUnit=='party1')
assigned='raid4'; WoWXUnitMenu_party1.initialize(WoWXUnitMenu_party1); assert(popupUnit=='raid4')
function UnitIsPlayer(unit) return unit=='player' end
function UnitIsConnected() return false end
assert(module:GetUnitHealthStatus('player')=='Offline')
assert(module:GetUnitHealthStatus('target')==nil)
function UnitIsGhost(unit) return unit=='target' end
assert(module:GetUnitHealthStatus('target')=='Ghost')
UnitIsPlayer=nil; UnitIsConnected=nil; UnitIsGhost=nil
local testFrame=CreateFrame('Frame')
function UnitLevel(unit) if unit=='target' then return 15 elseif unit=='focus' then return -1 else return 12 end end
function GetQuestDifficultyColor(level) assert(level==15); return {r=1,g=.5,b=.25} end
function UnitClassification(unit) return unit=='target' and 'rareelite' or 'normal' end
module:CreateLevelBadge(testFrame); module:CreateClassificationBadge(testFrame)
assert(testFrame.levelBadge.frameLevel==11)
module:UpdateLevelBadge(testFrame,'target'); assert(testFrame.levelBadge.text.text=='15' and testFrame.levelBadge.text.textColor[2]==.5)
module:UpdateLevelBadge(testFrame,'focus'); assert(testFrame.levelBadge.text.text=='??' and testFrame.levelBadge.text.textColor[1]==1)
module:UpdateClassificationBadge(testFrame,'target'); assert(testFrame.classificationBadge.text.text=='Rare Elite' and testFrame.classificationBadge.icon.shown)
assert(testFrame.classificationBadge.rareIcon.shown and testFrame.classificationBadge.icon.vertexColor[2]==.8)
module:GetConfig().targetDragon=false; module:UpdateClassificationBadge(testFrame,'target')
assert(testFrame.classificationBadge.text.text=='Rare Elite' and not testFrame.classificationBadge.icon.shown and not testFrame.classificationBadge.rareIcon.shown)
module:GetConfig().levelPosition='left'; module:PositionLevelBadge(testFrame); assert(testFrame.levelBadge.lastPoint[1]=='BOTTOMLEFT')
module:GetConfig().levelPosition='right'; module:PositionLevelBadge(testFrame); assert(testFrame.levelBadge.lastPoint[1]=='BOTTOMRIGHT')
module:GetConfig().playerLevelPosition='left'; module:GetConfig().targetLevelPosition='right'
module:PositionLevelBadge(testFrame); assert(testFrame.levelBadge.lastPoint[1]=='BOTTOMLEFT')
local targetBadge=CreateFrame('Frame'); module:CreateLevelBadge(targetBadge,'target')
assert(targetBadge.levelBadge.lastPoint[1]=='BOTTOMRIGHT')
targetBadge.cast=CreateFrame('StatusBar'); module:PositionLevelBadge(targetBadge)
assert(targetBadge.levelBadge.lastPoint[5]==-9 and targetBadge.cast.lastPoint[5]==-12)
module:GetConfig().targetLevelPosition='left'; module:PositionLevelBadge(targetBadge)
assert(targetBadge.levelBadge.lastPoint[1]=='BOTTOMLEFT' and targetBadge.cast.lastPoint[5]==-2)
module:GetConfig().targetLevelPosition='center'; module:PositionLevelBadge(targetBadge)
assert(targetBadge.cast.lastPoint[5]==-12)
module:GetConfig().targetLevelPosition=nil; module:GetConfig().levelPosition=nil
module:PositionLevelBadge(targetBadge); assert(targetBadge.levelBadge.lastPoint[1]=='BOTTOMRIGHT')
local colorProbe=CreateFrame('StatusBar')
module:UpdateHealthColor(colorProbe,100,100); assert(math.abs(colorProbe.healthColor[1]-.18)<.001 and math.abs(colorProbe.healthColor[2]-.7)<.001)
module:UpdateHealthColor(colorProbe,50,100); assert(colorProbe.healthColor[1]==1 and colorProbe.healthColor[2]==.8)
module:UpdateHealthColor(colorProbe,0,100); assert(colorProbe.healthColor[1]==.9 and colorProbe.healthColor[2]==.1)
assert(module:IsEnabled(), "CoA player frame should default to enabled")
local value,max=module:GetResourceValue(resource)
assert(math.abs(value-5/3)<.0001 and max==3)
assert(module:SetEnabled(true))
assert(not PlayerFrame:IsShown() and module.frame:IsShown())
assert(module.frame.health.value==400 and module.frame.power.value==75)
GamePadX.VisualBar.IsEditChromeActive=function() return false end
module:UpdateChrome()
assert(module.frame.border[1]==0.22 and module.frame.portraitBorder.border[3]==0.98)
GamePadX.VisualBar.IsEditChromeActive=function() return true end
module:UpdateChrome()
assert(module.frame.border[1]==0.96 and module.frame.portraitBorder.border[2]==0.8)
GamePadX.VisualBar.IsLocked=function() return false end
module.frame.scripts.OnDragStart(module.frame)
module.frame.scripts.OnDragStop(module.frame)
assert(module.frame.started and module.frame.stopped and module:GetConfig().position.x==100)
CoAResourceSegmentBar=CreateFrame("Frame", "CoAResourceSegmentBar", UIParent)
CoAResourceSegmentBar.GetPoint=function(self) local p=rawget(self,"lastPoint"); if p then return unpack(p) end return "TOPLEFT",UIParent,"TOPLEFT",100,-120 end
CoAResourceSegmentBar.HookScript=function(self,event,fn) self.scripts[event]=fn end
function hooksecurefunc(object, method, hook)
 local original=object[method]
 object[method]=function(self, ...) original(self, ...); hook(self, ...) end
end
module:UpdateNativeOathChain(true)
assert(CoAResourceSegmentBar.lastPoint[1]=="TOP" and CoAResourceSegmentBar.lastPoint[2]==module.frame)
CoAResourceSegmentBar:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
assert(CoAResourceSegmentBar.lastPoint[1]=="TOP" and CoAResourceSegmentBar.lastPoint[2]==module.frame)
module:UpdateNativeOathChain(false)
assert(CoAResourceSegmentBar.lastPoint[1]=="TOPLEFT" and CoAResourceSegmentBar.lastPoint[4]==100)
module:SetNativeOathSuppressed(true)
assert(not CoAResourceSegmentBar:IsShown())
CoAResourceSegmentBar:Show(); CoAResourceSegmentBar.scripts.OnShow(CoAResourceSegmentBar)
assert(not CoAResourceSegmentBar:IsShown())
module:SetNativeOathSuppressed(false)
assert(CoAResourceSegmentBar:IsShown())
CoAResourceSegmentBar=nil
hooksecurefunc=nil
local combat=true
function InCombatLockdown() return combat end
assert(not module:SetEnabled(false) and module:IsEnabled())
module:SetPosition({point="CENTER",relativePoint="CENTER",x=80,y=40})
assert(module.pendingPosition and module.frame.lastPoint[1]~="CENTER")
combat=false
module:RefreshVisibility()
assert(not module.pendingPosition and module.frame.lastPoint[1]=="CENTER" and module.frame.lastPoint[4]==80)
GamePadX.db.enabled=false; module:RefreshVisibility()
assert(PlayerFrame:IsShown() and not module.frame:IsShown())
GamePadX.db.enabled=true; module:RefreshVisibility()
assert(not PlayerFrame:IsShown() and module.frame:IsShown())
assert(module.frame.resourceRows[1].pips[1].value==1)
assert(math.abs(module.frame.resourceRows[1].pips[2].value-2/3)<.0001)
assert(module:SetEnabled(false) and PlayerFrame:IsShown() and not module.frame:IsShown())
print("Player frame lifecycle, health, power and fragment rendering: PASS")

-- Templar Oath Chain uses an aura timer and a second aura's percent stacks.
local now=100
function GetTime() return now end
function UnitAura(_, index, filter)
 local ids={704576,804904}; local id=ids[index]
 if not id or filter~="HELPFUL" then return nil end
 local count=(id==804904) and 2 or 4
 return "Spell "..id,nil,nil,count,nil,10,105,nil,nil,nil,id
end
local oath={id="templar_oath_chain",label="Oath Chain",displayType="pips",maxValue=1,auraID=704576,filter="HELPFUL",showCountdown=true,modifierAuraID=804904,modifierPerStack=10}
function GamePadX:GetActiveClassProfile() return {resources={oath}} end
assert(module:SetEnabled(true))
assert(module.frame.resourceRows[1].pips[1].value==1)
assert(module.frame.resourceRows[1].detail.text=="4 Oaths  5s")
now=102; module.frame.scripts.OnUpdate(module.frame,0.25)
assert(module.frame.resourceRows[1].detail.text=="4 Oaths  3s")
print("Templar Oath Chain total and timer: PASS")

oath.showCountdown=false; module:Update()
assert(module.frame.resourceRows[1].detail.text=="4 Oaths" and not module.frame.hasTimedResource)
oath.id="other_resource"
oath.showCountdown=true; oath.maxValue=3; module:Update()
assert(module.frame.resourceRows[1].detail.text=="" and module.frame.resourceRows[1].label.text:find("3s",1,true))
print("Bonus display without timer and multi-pip timer visibility: PASS")

function UnitAura(_, index, filter)
 if filter ~= "HELPFUL" then return nil end
 if index == 1 then return "Oath Chain",nil,"chain",4,nil,15,110,nil,nil,nil,704576 end
 if index == 2 then return "Oath: Condemn",nil,"condemn",2,nil,0,0,nil,nil,nil,804922 end
 if index == 3 then return "Oath: Righteous Lunge",nil,"lunge",2,nil,0,0,nil,nil,nil,804904 end
end
oath.id="templar_oath_chain"; oath.maxValue=1
function GamePadX:GetActiveClassProfile() return {classToken="TEMPLAR",resources={oath}} end
module:Update()
assert(module.frame.oathIcons[1]:IsShown() and module.frame.oathIcons[1].count.text=="2")
assert(module.frame.oathIcons[2]:IsShown() and not module.frame.oathIcons[3]:IsShown())
assert(module.frame.resourceRows[1].detail.text=="4 Oaths  8s")
print("WoWX Oath icons show individual stacks and combined count: PASS")

local souls={id="reaper_souls",label="Souls",displayType="fragments",maxValue=3,auraID=500363,fragmentSpellID=805077,fragmentDivideBy=3,filter="HELPFUL",useCount=true}
function GamePadX:GetActiveClassProfile() return {classToken="REAPER",resources={souls}} end
CoAResourceSegmentBar=CreateFrame("Frame", "CoAResourceSegmentBar", UIParent)
CoAResourceSegmentBar.HookScript=function(self,event,fn) self.scripts[event]=fn end
module.oathVisibilityHooked=nil
module:Update()
assert(not CoAResourceSegmentBar:IsShown() and module.frame.resourceRows[1].label.text=='Souls')
assert(module:SetResourceDisplayMode('REAPER','client'))
assert(CoAResourceSegmentBar:IsShown() and module.frame.resourceRows[1].label.text=='')
assert(module:SetResourceDisplayMode('REAPER','wowx'))
assert(not CoAResourceSegmentBar:IsShown() and module.frame.resourceRows[1].label.text=='Souls')
assert(module:SetEnabled(false) and CoAResourceSegmentBar:IsShown())
print('Reaper client artwork and WoWX Souls display switch and restore: PASS')

local solar={id='suncleric_solar',label='Solar Power',displayType='bar',maxValue=20,auraID=500149,filter='HELPFUL',useCount=true}
function GamePadX:GetActiveClassProfile() return {classToken='SUNCLERIC',resources={solar}} end
function UnitAura(_,index,filter)
 if index==1 and filter=='HELPFUL' then return 'Spell 500149',nil,'solar',7,nil,0,0,nil,nil,nil,500149 end
end
CoAResourceOrb=CreateFrame('Frame','CoAResourceOrb',UIParent)
CoAResourceOrb.HookScript=function(self,event,fn) self.scripts[event]=fn end
local otherClientBar=CoAResourceSegmentBar
assert(module:SetEnabled(true) and module:GetResourceDisplayMode('SUNCLERIC')=='wowx')
assert(not CoAResourceOrb:IsShown() and module.frame.resourceRows[1].label.text=='Solar Power')
assert(module.frame.levelBadge.lastPoint[5]==-9, 'player badge remains in its original position')
assert(module.frame.resourceRows[1].bar.lastPoint[5]==-12, 'solar row must begin below the level badge')
assert(module.frame.resourceRows[1].bar.value==7 and otherClientBar:IsShown())
CoAResourceOrb:Show(); CoAResourceOrb.scripts.OnShow(CoAResourceOrb); assert(not CoAResourceOrb:IsShown())
assert(module:SetResourceDisplayMode('SUNCLERIC','client') and CoAResourceOrb:IsShown())
assert(module:SetResourceDisplayMode('SUNCLERIC','wowx'))
assert(module:SetEnabled(false) and CoAResourceOrb:IsShown())
print('Sun Cleric stack resource and client artwork switch and restore: PASS')

local events
for _,f in ipairs(allFrames) do if f.events.PLAYER_LOGIN then events=f end end
assert(events)
local selected
function GamePadX:GetActiveClassProfileId() return selected end
function GamePadX:SetActiveClassProfileId(id) selected=id end
GamePadX.SettingsUI={EnsureDetectedResourceProfile=function() return 'REAPER' end}
local refresh=module.RefreshVisibility;module.RefreshVisibility=function() end
events.scripts.OnEvent(events,'PLAYER_LOGIN');assert(selected=='REAPER')
selected='CUSTOM';events.scripts.OnEvent(events,'PLAYER_ENTERING_WORLD');assert(selected=='CUSTOM')
module.RefreshVisibility=refresh
module:GetConfig().nativeOathChain=nil;assert(not module:IsNativeOathChainEnabled())
module:GetConfig().nativeOathChain=true;assert(module:IsNativeOathChainEnabled())
print('Detected class auto selection preserves manual choice and native artwork opt-in: PASS')
