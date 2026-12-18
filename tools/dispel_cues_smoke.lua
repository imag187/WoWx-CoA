local frames={}
function CreateFrame(_,name)
 local f={scripts={}}
 function f:RegisterEvent() end
 function f:SetScript(k,v) self.scripts[k]=v end
 frames[name]=f; return f
end
GamePadX={}
local class='PRIEST'; local learned={}; local book={}
function UnitClass() return 'Priest',class end
function GetSpellInfo(id) return ({[527]='Dispel Magic',[528]='Cure Disease',[552]='Abolish Disease',[1152]='Purify',[4987]='Cleanse',[8946]='Cure Poison',[2893]='Abolish Poison',[2782]='Remove Curse',[526]='Cure Toxins',[51886]='Cleanse Spirit'})[id],nil,'icon' end
function IsSpellKnown(id) return learned[id] or false end
function GetSpellName(index) return book[index] end
function UnitDebuff(_,i) if i==1 then return 'Curse',nil,'icon',1,'Curse' elseif i==2 then return 'Magic',nil,'icon',1,'Magic' end end
dofile('Systems/Cues/DispelPrompt.lua')
dofile('Systems/Cues/UnitFrameCues.lua')
local prompt,cues=GamePadX.DispelPrompt,GamePadX.UnitFrameCues
assert(#prompt:GetPlayerDispelSpells()==0 and not next(cues:GetPlayerDispelTypes()))
learned[527]=true; prompt.spells=nil; cues.dispelTypes=nil
assert(#prompt:GetPlayerDispelSpells()==1 and cues:GetPlayerDispelTypes().Magic)
assert(cues:GetDispellableAura('party1').name=='Magic')
learned[527]=false; book[1]='Dispel Magic'; prompt.spells=nil; cues.dispelTypes=nil
assert(#prompt:GetPlayerDispelSpells()==1)
book[1]=nil; cues.UpdateAll=function() end
frames.GamePadXUnitFrameCueEvents.scripts.OnEvent(nil,'SPELLS_CHANGED')
assert(not next(cues:GetPlayerDispelTypes()))
class='CUSTOM'; prompt.spells=nil; cues.dispelTypes=nil
assert(#prompt:GetPlayerDispelSpells()==0 and not next(cues:GetPlayerDispelTypes()))
class='PALADIN'; learned[1152]=true; prompt.spells=nil; cues.dispelTypes=nil
local types=cues:GetPlayerDispelTypes(); assert(types.Poison and types.Disease and not types.Magic)
class='DRUID'; learned[8946]=true; prompt.spells=nil; cues.dispelTypes=nil
types=cues:GetPlayerDispelTypes(); assert(types.Poison and not types.Curse)
class='SHAMAN'; learned[526]=true; prompt.spells=nil; cues.dispelTypes=nil
types=cues:GetPlayerDispelTypes(); assert(types.Poison and types.Disease and not types.Curse)
learned[526]=false; GetSpellName=nil; book[1]='Cure Toxins'; GetSpellBookItemName=function(i) return book[i] end; prompt.spells=nil; cues.dispelTypes=nil
types=cues:GetPlayerDispelTypes(); assert(types.Poison and types.Disease)
print('Dispel cues require a learned spell and invalidate on spellbook changes: PASS')
