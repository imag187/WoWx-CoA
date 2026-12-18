local frames={}
local methods={}
function methods:RegisterEvent(event) self.events[event]=true end
function methods:SetScript(event,fn) self.scripts[event]=fn end
function methods:SetPoint(...) self.point={...} end
function methods:ClearAllPoints() end
function methods:CreateTexture() return CreateFrame('Texture') end
function methods:SetTexture(v) self.texture=v end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsShown() return self.shown end
function methods:GetFrameLevel() return 1 end
function methods:GetWidth() return 1000 end
function methods:GetHeight() return 500 end
local meta={__index=function(_,key) return methods[key] or function() end end}
function CreateFrame() local f=setmetatable({scripts={},events={}},meta); frames[#frames+1]=f; return f end
GamePadX={db={enabled=true,ui={}}}
function GamePadX:Print(message) self.message=message end
local realm='Grimfall'; function GetRealmName() return realm end
local x,y=.4,.5
function GetPlayerMapPosition() return x,y end
function GetCurrentMapAreaID() return 42 end
function GetCurrentMapDungeonLevel() return 0 end
function SetMapToCurrentZone() end
function GetSpellInfo(id) local spells={[2575]='Mining',[2366]='Herb Gathering',[3365]='Opening',[22810]='Opening',[1804]='Pick Lock'}; return spells[id] end
local clock=100; function GetTime() return clock end; function time() return 1700000000 end
WorldMapFrame=CreateFrame(); WorldMapFrame:Hide()
WorldMapButton=CreateFrame()
GameTooltip={IsShown=function() return true end}
GameTooltipTextLeft1={GetText=function() return 'Copper Vein' end}
dofile('Systems/Map/Discoveries.lua')
local map=GamePadX.DiscoveryMap
map:CaptureTooltip(); map:OnEvent('UNIT_SPELLCAST_SENT','player','Mining','','Copper Vein'); map:OnEvent('LOOT_OPENED')
local data=map:GetRealmData(); assert(#data.nodes==1 and data.nodes[1].kind=='mine' and data.nodes[1].firstSeen==1700000000)
map:CaptureTooltip(); map:OnEvent('UNIT_SPELLCAST_SENT','player','Mining','','Copper Vein'); map:OnEvent('LOOT_OPENED'); assert(#data.nodes==1 and data.nodes[1].count==2)
map:OnEvent('UNIT_SPELLCAST_SENT','player','Mining','','Strange Custom Deposit'); map:OnEvent('UNIT_SPELLCAST_FAILED','player'); map:OnEvent('LOOT_OPENED'); assert(#data.nodes==1)
map:OnEvent('LOOT_CLOSED'); map:CaptureTooltip(); map:OnEvent('LOOT_OPENED'); assert(#data.nodes==1, 'unrelated loot must not record a stale mining tooltip')
map:OnEvent('UNIT_SPELLCAST_SENT','player','Mining','','Strange Custom Deposit'); map:OnEvent('LOOT_OPENED')
assert(#data.nodes==2 and data.nodes[2].name=='Strange Custom Deposit')
WorldMapFrame:Show(); map:Refresh(); assert(map.pins[1].shown and map.pins[1].point[4]==400 and map.pins[1].point[5]==-250)
assert(not map:Record('note','Should not change the map view'))
WorldMapFrame:Hide(); realm='Other Realm'; assert(#map:GetRealmData().nodes==0)
map:Slash('mark Favorite spot'); assert(#map:GetRealmData().nodes==1 and #data.nodes==2)
local cfg=map:GetConfig(); cfg.record=false; map:OnEvent('LOOT_OPENED'); assert(#map:GetRealmData().nodes==1)
print('Realm-isolated observed nodes, duplicate handling, map pins, manual notes and recording toggle: PASS')
