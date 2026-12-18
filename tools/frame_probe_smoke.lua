local file=assert(io.open('Systems/Base/GamePadX.lua','r'))
local source=file:read('*a'); file:close()
local start=assert(source:find('-- Read%-only mouseover inspection'))
local loader=loadstring or load
local methods={}
function methods:SetScript(name,fn) self.scripts[name]=fn end
function methods:Show() self.shown=true end
function methods:Hide() self.shown=false end
function methods:GetName() return self.name end
function methods:GetObjectType() return 'Frame' end
function methods:IsShown() return self.shown end
function methods:IsVisible() return self.shown end
function methods:IsMouseEnabled() return self.mouse end
function methods:GetParent() return self.parent end
function methods:GetRect() return self.left,self.bottom,self.width,self.height end
function methods:GetEffectiveScale() return self.scale end
function CreateFrame() return setmetatable({scripts={},shown=true}, {__index=methods}) end
local parent=CreateFrame(); parent.name='CoASolarBar'; parent.left=50; parent.bottom=25; parent.width=100; parent.height=30; parent.scale=2
local child=CreateFrame(); child.parent=parent; child.mouse=true
GamePadX={}
function GamePadX:Print(text) self.printed=text end
function GamePadX:SetOutputWindowLines(lines,title) self.lines=table.concat(lines,'\n'); self.title=title end
function GetMouseFocus() return child end
function GetCursorPosition() return 120,70 end
function EnumerateFrames(previous) if not previous then return parent end end
assert(loader(source:sub(start)))()
GamePadX:StartFrameProbe()
local timer=GamePadX.frameProbeTimer
timer.scripts.OnUpdate(timer,4); assert(not GamePadX.lines)
timer.scripts.OnUpdate(timer,1); assert(not timer.shown)
assert(GamePadX.lines:find('CoASolarBar',1,true) and GamePadX.lines:find('mouse off',1,true))
assert(GamePadX.title=='Mouseover Frame Probe')
print('Delayed mouse focus, parent chain and mouse-disabled scaled frame detection: PASS')
