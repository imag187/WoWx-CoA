local frameMethods={}
function frameMethods:SetScript() end
function frameMethods:RegisterEvent() end
local frameMeta={__index=function(_,key) return frameMethods[key] or function() end end}
function CreateFrame() return setmetatable({},frameMeta) end
UIParent=CreateFrame()
local fighting=false
function InCombatLockdown() return fighting end
local point={anchor='BOTTOM',relativePoint='BOTTOM',x=0,y=0}
local defaults={point=point,progressPoint=point,bagPoint=point,microPoint=point,modifierPoint=point,stancePoint=point,petPoint=point,vehiclePoint=point}
GamePadX={defaults={ui={visualBar=defaults}},db={ui={visualBar={layout={},point={x=15},progressPoint={x=25},stancePoint={x=35},scale=1.2},minimapButton={angle=75}}}}
function GamePadX:DeepCopy(t) if type(t)~='table' then return t end local c={} for k,v in pairs(t) do c[k]=self:DeepCopy(v) end return c end
function GamePadX:IsControllerEnabled() return false end
local profiles={}
function GamePadX:GetLayoutProfilesStore() return profiles end
function GamePadX:Print() end
local unit={position=77,enabled=true}
GamePadX.UnitFrames={GetLayoutSnapshot=function() return {player={position=unit.position}} end,ApplyLayoutSnapshot=function(_,s) unit.position=s.player.position end}
local bag={position=42}
GamePadX.ActionButtons={GetLayoutSnapshot=function() return {position=bag.position} end,ApplyLayoutSnapshot=function(_,s) bag.position=s.position end}
local meter={position=345,enabled=true}
GamePadX.DamageMeter={GetLayoutSnapshot=function() return {position=meter.position,enabled=meter.enabled} end,ApplyLayoutSnapshot=function(_,v) meter.position=v.position; meter.enabled=v.enabled end}
local mapUpdates=0
GamePadX.MinimapButton={UpdatePosition=function() mapUpdates=mapUpdates+1 end}
dofile('Systems/Transport/VisualBar.lua')
local bar=GamePadX.VisualBar
local calls={}
for _,name in ipairs({'CreateFrame','CreateProgressFrame','ApplyStoredPosition','ApplyStoredProgressPosition','ApplyStoredBagPosition','UpdateAll'}) do
 bar[name]=function() calls[name]=(calls[name] or 0)+1 end
end
cfg=GamePadX.db.ui.visualBar
cfg.petPoint={anchor='BOTTOM',relativePoint='BOTTOM',x=41,y=42}; cfg.vehiclePoint={anchor='BOTTOM',relativePoint='BOTTOM',x=51,y=52}
bar:SaveLayoutProfile('test')
local cfg=GamePadX.db.ui.visualBar
cfg.point.x=100; cfg.progressPoint.x=101; cfg.stancePoint.x=102; cfg.petPoint={x=601}; cfg.vehiclePoint={x=602}; cfg.scale=1.8; cfg.stanceScale=2
unit.position=10; bag.position=11; meter.position=20; meter.enabled=false; GamePadX.db.ui.minimapButton.angle=12
assert(bar:ApplyLayoutProfile('test'))
assert(cfg.point.x==15 and cfg.progressPoint.x==25 and cfg.stancePoint.x==35 and cfg.scale==1.2 and cfg.stanceScale==nil)
assert(cfg.petPoint.x==41 and cfg.vehiclePoint.x==51)
assert(meter.position==345 and meter.enabled)
assert(unit.position==77 and unit.enabled and bag.position==42 and GamePadX.db.ui.minimapButton.angle==75 and mapUpdates==1)
assert(calls.ApplyStoredPosition==1 and calls.ApplyStoredProgressPosition==1 and calls.ApplyStoredBagPosition==1 and calls.UpdateAll==1)
fighting=true; cfg.point.x=999
assert(not bar:ApplyLayoutProfile('test') and cfg.point.x==999)
print('Layout profile round trip, anchors, scale defaults, unit and utility frames, and combat guard: PASS')
