local all={}
local methods={}
local meta={__index=function(_,k) return methods[k] or function() end end}
function CreateFrame(_,name,parent) local f=setmetatable({name=name,parent=parent,shown=true,scripts={},events={}},meta);if name then _G[name]=f end;all[#all+1]=f;return f end
function methods:RegisterEvent(e) self.events[e]=true end
function methods:SetScript(k,f) self.scripts[k]=f end
function methods:CreateFontString() return CreateFrame('FontString',nil,self) end
function methods:SetText(t) self.text=t end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:IsShown() return self.shown end
function methods:SetValue(v) self.value=v end
function methods:SetStatusBarColor(r,g,b) self.color={r,g,b} end
function methods:SetPoint(...) self.point={...} end
UIParent=CreateFrame('Frame','UIParent')
local units={player={'P','You','Necromancer','NECROMANCER'},pet={'PET'},party1={'A','Friend','Reaper','REAPER'},partypet1={'APET'}}
function UnitGUID(unit) return units[unit] and units[unit][1] end
function UnitName(unit) return units[unit] and units[unit][2] end
function UnitClass(unit) local u=units[unit];if u then return u[3],u[4] end end
RAID_CLASS_COLORS={NECROMANCER={r=.2,g=.3,b=.4},REAPER={r=.6,g=.7,b=.8}}
GamePadX={db={enabled=true,ui={}},VisualBar={IsLocked=function() return false end}}
function GamePadX:DeepCopy(t) if type(t)~='table' then return t end local out={} for k,v in pairs(t) do out[k]=self:DeepCopy(v) end return out end
function GamePadX:Print() end
local root=os.getenv('WOWX_METER_TEST_ROOT') or '.';dofile(root..'/Systems/Meter/DamageMeter.lua')
local m=GamePadX.DamageMeter;m:SetEnabled(true)
local eventFrame;for _,f in ipairs(all) do if f.events.COMBAT_LOG_EVENT_UNFILTERED then eventFrame=f end end
assert(eventFrame)
local function emit(...) eventFrame.scripts.OnEvent(eventFrame,'COMBAT_LOG_EVENT_UNFILTERED',...) end
emit(1,'SWING_DAMAGE','P','You',0,'TARGET','Dummy',0,100,0)
emit(2,'SPELL_DAMAGE','PET','Pet',0,'TARGET','Dummy',0,77,'Spell',1,50,0)
emit(3,'SPELL_HEAL','A','Friend',0,'TARGET','Ally',0,88,'Heal',1,100,30)
emit(4,'SPELL_DAMAGE','OUTSIDE','Stranger',0,'TARGET','Dummy',0,77,'Spell',1,999,0)
assert(m.totals.P.damage==150 and m.totals.A.healing==70 and not m.totals.OUTSIDE)
m:Render();assert(m.frame.rows[1].left.text=='1. You' and m.frame.rows[1].right.text=='150' and m.frame.rows[1].color[1]==.2)
m:ToggleMode();assert(m.frame.rows[1].left.text=='1. Friend' and m.frame.rows[1].right.text=='70')
local snap=m:GetLayoutSnapshot();m:SetEnabled(false);m:ApplyLayoutSnapshot(snap);assert(m:IsEnabled() and m.frame.shown)
m:Reset();assert(not next(m.totals))
print('Meter combat event formats, pet credit, effective healing, colors and profile: PASS')
