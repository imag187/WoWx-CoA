local methods={}
function methods:CreateFontString() return CreateFrame('FontString',nil,self) end
function methods:CreateTexture() return CreateFrame('Texture',nil,self) end
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:RegisterEvent(e) self.events[e]=true end
function methods:SetAttribute(k,v) self.attrs[k]=v end
function methods:SetText(v) self.text=v end
function methods:SetValue(v) self.value=v end
function methods:SetWidth(v) self.width=v end
function methods:GetWidth() return rawget(self,'width') or 167 end
function methods:SetTexture(v) self.texture=v end
function methods:SetVertexColor(...) self.vertex={...} end
function methods:SetTexCoord(...) self.coords={...} end
function methods:SetStatusBarColor(r,g,b) self.color={r,g,b} end
function methods:SetAlpha(v) self.alpha=v end
function methods:GetAlpha() return self.alpha end
function methods:EnableMouse(v) self.mouse=v end
function methods:IsMouseEnabled() return self.mouse end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsVisible() return self.shown end
function methods:SetPoint(...) self.point={...} end
function methods:GetPoint() return 'TOPLEFT',UIParent,'TOPLEFT',7,-9 end
local meta={__index=function(_,k) if k=='dispelColor' or k=='overflow' or k=='remaining' then return nil end return methods[k] or function() end end}
local frames={}
function CreateFrame(_,name,parent) local f=setmetatable({scripts={},events={},attrs={},alpha=1,mouse=true,parent=parent},meta); frames[#frames+1]=f; if name then _G[name]=f end; return f end
UIParent=CreateFrame('Frame'); PartyMemberFrame1=CreateFrame('Frame'); PartyMemberBackground=CreateFrame('Frame'); PartyMemberBackground:SetAlpha(.6)
local cfg={}; local locked=true; local fighting=false; local range=true; local debuff='Poison'; local incoming=0; local ready=nil; local leader=false; local role='NONE'; local roster={}; local threat=nil; local away=false; local online=true
GamePadX={db={enabled=true},VisualBar={IsLocked=function() return locked end},UnitFrames={GetConfig=function() return cfg end}}
function GamePadX:DeepCopy(t) if type(t)~='table' then return t end local out={} for k,v in pairs(t) do out[k]=self:DeepCopy(v) end return out end
function GamePadX:Print(s) error(s) end
function GamePadX.UnitFrames:InstallUnitMenu(f,u) f.menu=u end
function GamePadX.UnitFrames:UpdateRaidMarker() end
function GamePadX.UnitFrames:UpdateHealthColor(f,v,m) f.fraction=v/m end
function GamePadX.UnitFrames:UpdateDebuffShade() return debuff end
function InCombatLockdown() return fighting end
function RegisterStateDriver(f,k,v) f.driver=v end
function UnregisterStateDriver(f) f.driver=nil end
function RegisterUnitWatch(f) f.watch=true end
function UnitExists(u) return u=='party1' end
function UnitGUID(u) if u=='party1' or u=='player' then return 'same-player' end end
function UnitName(u) return u end
function UnitLevel() return 20 end
function UnitHealth() return 40 end
function UnitHealthMax() return 100 end
function UnitMana() return 20 end
function UnitManaMax() return 100 end
function UnitIsConnected() return online end
function UnitInRange() return range end
function GetTime() return 10 end
function UnitGetIncomingHeals() return incoming end
function GetReadyCheckStatus() return ready end
function UnitPowerType() return 1,'RAGE' end
function UnitIsPartyLeader() return leader end
function UnitGroupRolesAssigned() return role end
function UnitThreatSituation() return threat end
function UnitIsAFK() return away end
function GetNumRaidMembers() return #roster end
function GetRaidRosterInfo(i) local group=roster[i]; if group then return 'Member'..i,0,group end end
function UnitBuff(_,i)
 if i==1 then return 'Permanent',nil,'permanent',1,nil,0,0,'player'
 elseif i==2 then return 'Other healer',nil,'other',1,nil,30,40,'party2'
 elseif i==3 then return 'My heal',nil,'heal',2,nil,12,22,'player' end
end
PowerBarColor={RAGE={r=1,g=0,b=0}}
READY_CHECK_READY_TEXTURE='ready-icon'; READY_CHECK_NOT_READY_TEXTURE='not-ready-icon'; READY_CHECK_WAITING_TEXTURE='waiting-icon'
function UnitDebuff(_,i) if i==1 and debuff then return 'Test',nil,'icon',2,debuff elseif i==2 and debuff then return 'Other',nil,'icon2',1,'Magic' elseif i==3 and debuff then return 'Bleed',nil,'icon3',1,nil elseif i==4 and debuff then return 'Extra Bleed',nil,'icon4',1,nil end end
dofile('Systems/UnitFrames/GroupFrames.lua')
local group=GamePadX.UnitFrames.Group
local eventFrame=frames[#frames]
local savedDB=GamePadX.db; GamePadX.db=nil; eventFrame.scripts.OnEvent(eventFrame,'ADDON_LOADED','WoWX'); eventFrame.scripts.OnUpdate(eventFrame,.5); GamePadX.db=savedDB
assert(not group:IsEnabled() and PartyMemberFrame1.alpha==1)
assert(group:SetEnabled(true)); assert(#group.buttons==44 and PartyMemberFrame1.alpha==0)
assert(PartyMemberBackground.alpha==0)
CompactRaidFrameContainer=CreateFrame('Frame'); CompactRaidFrameContainer:SetAlpha(.8)
eventFrame.scripts.OnEvent(eventFrame,'ADDON_LOADED','Blizzard_CompactRaidFrame')
assert(CompactRaidFrameContainer.alpha==0)
PartyMemberFrame1:SetAlpha(1); eventFrame.scripts.OnEvent(eventFrame,'PARTY_MEMBERS_CHANGED')
assert(PartyMemberFrame1.alpha==0)
assert(WoWXGroup_party1.attrs.type1=='target' and WoWXGroup_party1.watch and WoWXGroup_party1.menu=='party1')
assert(WoWXGroup_party1.health.fraction==.4 and WoWXGroup_party1.debuffs[1].count.text=='2' and WoWXGroup_party1.dispelColor)
assert(WoWXGroup_party1.debuffs[2].shown and WoWXGroup_party1.debuffs[3].shown and WoWXGroup_party1.debuffs[3].index==3)
assert(WoWXGroup_party1.debuffs[3].overflow.text=='+1' and WoWXGroup_party1.debuffs[3].remaining[1]=='Extra Bleed')
assert(WoWXGroup_party1.buffs[1].index==3 and WoWXGroup_party1.buffs[1].count.text=='2' and WoWXGroup_party1.buffs[2].index==1)
group:SetShowOwnBuffs(false); assert(not WoWXGroup_party1.buffs[1].shown)
group:SetShowOwnBuffs(true); assert(WoWXGroup_party1.buffs[1].shown)
local tooltipLines={}
GameTooltip={SetOwner=function() end,SetUnitDebuff=function(_,unit,index) assert(unit=='party1' and index==3) end,AddLine=function(_,line) tooltipLines[#tooltipLines+1]=line end,Show=function() end,Hide=function() end}
WoWXGroup_party1.debuffs[3].scripts.OnEnter(WoWXGroup_party1.debuffs[3]); assert(tooltipLines[2]=='Extra Bleed')
GameTooltip=nil
assert(WoWXGroup_party1.power.color[1]==1 and not WoWXGroup_party1.incoming.shown)
away=true; eventFrame.scripts.OnEvent(eventFrame,'UNIT_FLAGS','party1'); assert(WoWXGroup_party1.healthText.text=='AFK')
online=false; eventFrame.scripts.OnEvent(eventFrame,'UNIT_CONNECTION','party1'); assert(WoWXGroup_party1.healthText.text=='Offline')
online=true
away=false; threat=3; eventFrame.scripts.OnEvent(eventFrame,'UNIT_THREAT_SITUATION_UPDATE','party1')
assert(WoWXGroup_party1.threat.shown and WoWXGroup_party1.threat.vertex[1]==1 and WoWXGroup_party1.threat.vertex[2]==.1)
threat=nil; eventFrame.scripts.OnEvent(eventFrame,'UNIT_THREAT_LIST_UPDATE','party1'); assert(not WoWXGroup_party1.threat.shown)
assert(not WoWXGroup_party1.leader.shown and not WoWXGroup_party1.role.shown)
leader=true; role='HEALER'; eventFrame.scripts.OnEvent(eventFrame,'PARTY_LEADER_CHANGED')
assert(WoWXGroup_party1.leader.shown and WoWXGroup_party1.role.shown and WoWXGroup_party1.role.texture:match('Healer$'))
function UnitGroupRolesAssigned() return true,false,false end
eventFrame.scripts.OnEvent(eventFrame,'PLAYER_ROLES_ASSIGNED'); assert(WoWXGroup_party1.role.texture:match('Tank$'))
function UnitGroupRolesAssigned() return 'DAMAGER' end
eventFrame.scripts.OnEvent(eventFrame,'ROLE_CHANGED_INFORM'); assert(WoWXGroup_party1.role.shown and WoWXGroup_party1.role.texture:match('Damage$'))
function UnitGroupRolesAssigned() return 'NONE' end
eventFrame.scripts.OnEvent(eventFrame,'LFG_ROLE_CHECK_UPDATE'); assert(not WoWXGroup_party1.role.shown)
incoming=30; ready='ready'; group.readyCheckActive=true; group:UpdateButton(WoWXGroup_party1,false)
assert(WoWXGroup_party1.incoming.shown and math.abs(WoWXGroup_party1.incoming.width-50.1)<.01 and WoWXGroup_party1.ready.texture=='ready-icon')
incoming=1000; group:UpdateButton(WoWXGroup_party1,false); assert(math.abs(WoWXGroup_party1.incoming.width-100.2)<.01)
group.readyCheckActive=nil; group:UpdateButton(WoWXGroup_party1,false); assert(not WoWXGroup_party1.ready.shown)
WoWXGroup_party1.ready:Show(); WoWXGroup_party1.scripts.OnShow(WoWXGroup_party1); assert(not WoWXGroup_party1.ready.shown)
assert(WoWXPartyFrames.driver:find('@party1',1,true) and WoWXRaidFrames.driver:find('@raid1',1,true))
roster={2,1,2}; eventFrame.scripts.OnEvent(eventFrame,'RAID_ROSTER_UPDATE')
assert(WoWXGroup_raid1.gridSlot==6 and WoWXGroup_raid2.gridSlot==1 and WoWXGroup_raid3.gridSlot==7)
assert(WoWXGroup_raid1.point[2]==group.raidGroups[2] and WoWXGroup_raid2.point[2]==group.raidGroups[1] and WoWXGroup_raid3.point[5]==-37)
local assigned={}; for i=1,40 do local slot=_G['WoWXGroup_raid'..i].gridSlot; assert(not assigned[slot]); assigned[slot]=true end
fighting=true; roster={1,2,2}; eventFrame.scripts.OnEvent(eventFrame,'RAID_ROSTER_UPDATE'); assert(group.pendingRaidLayout and WoWXGroup_raid1.gridSlot==6)
fighting=false; eventFrame.scripts.OnEvent(eventFrame,'PLAYER_REGEN_ENABLED'); assert(not group.pendingRaidLayout and WoWXGroup_raid1.gridSlot==1 and WoWXGroup_raid2.gridSlot==6)
range=false; group:UpdateButton(WoWXGroup_party1,true); assert(WoWXGroup_party1.alpha==.45)
assert(group:SetRangeStyle('red') and WoWXGroup_party1.alpha==1 and WoWXGroup_party1.rangeTint.shown)
assert(group:SetRangeStyle('fade') and WoWXGroup_party1.alpha==.45 and not WoWXGroup_party1.rangeTint.shown)
assert(not group:SetRangeStyle('unknown'))
WoWXGroup_party1:Show(); range=true; incoming=5; eventFrame.elapsed=0
eventFrame.scripts.OnUpdate(eventFrame,.5)
assert(WoWXGroup_party1.alpha==1 and math.abs(WoWXGroup_party1.incoming.width-100.2)<.01)
eventFrame.scripts.OnEvent(eventFrame,'UNIT_HEAL_PREDICTION','party1')
assert(math.abs(WoWXGroup_party1.incoming.width-8.35)<.01)
incoming=10; eventFrame.scripts.OnEvent(eventFrame,'UNIT_HEAL_PREDICTION','player')
assert(math.abs(WoWXGroup_party1.incoming.width-16.7)<.01)
locked=false; group:UpdateEditMode(); assert(WoWXPartyFrames.driver=='show' and WoWXPartyFrames.handle.shown)
assert(not WoWXGroup_party1.preview.shown and WoWXGroup_party2.preview.shown and WoWXGroup_party4.preview.shown)
for i=1,40 do assert(_G['WoWXGroup_raid'..i].preview.shown) end
assert(WoWXGroup_raid1.preview.title.text=='Group 1 / 1')
assert(group:SetRaidDirection('down'))
assert(WoWXGroup_raid2.preview.point[2]==group.raidGroups[2] and group.raidGroups[2].point[5]==-37)
assert(group:SetRaidDirection('across'))
assert(group:SetRaidLinked(false) and cfg.groupFrames.raidLinked==false)
cfg.groupFrames.raidGroups={[2]={x=25,y=-210}}
local savedGroups=group:GetLayoutSnapshot(); cfg.groupFrames.raidGroups[2].x=77
group:ApplyLayoutSnapshot(savedGroups); assert(cfg.groupFrames.raidGroups[2].x==25)
assert(group:SetRaidLinked(true) and cfg.groupFrames.raidLinked==true)
locked=true; group:UpdateEditMode(); assert(not WoWXGroup_party2.preview.shown and not WoWXGroup_raid1.preview.shown)
locked=false; group:UpdateEditMode()
WoWXPartyFrames.handle.scripts.OnDragStart(); WoWXPartyFrames.handle.scripts.OnDragStop(); assert(cfg.groupFrames.partyPosition.x==7)
WoWXPartyFrames.handle.scripts.OnMouseWheel(nil,1); assert(math.abs(cfg.groupFrames.partyScale-1.05)<.001)
local snapshot=group:GetLayoutSnapshot(); cfg.groupFrames.partyPosition.x=99; group:ApplyLayoutSnapshot(snapshot); assert(cfg.groupFrames.partyPosition.x==7)
fighting=true; assert(not group:ApplyLayoutSnapshot(snapshot) and not group:SetScale('party',1.5)); fighting=false
assert(group:SetEnabled(false)); assert(PartyMemberFrame1.alpha==1 and PartyMemberFrame1.mouse and not rawget(WoWXPartyFrames,'driver'))
assert(PartyMemberBackground.alpha==.6 and CompactRaidFrameContainer.alpha==.8)
print('Group frame secure setup, range, debuff, profiles and native restore: PASS')
