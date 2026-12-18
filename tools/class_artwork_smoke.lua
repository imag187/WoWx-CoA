WoWXSystems={}
dofile('Systems/UnitFrames/ResourcePresets.lua')
local p=WoWXSystems.ResourcePresets
local classes={'BARBARIAN','WITCHDOCTOR','DEMONHUNTER','WITCHHUNTER','STORMBRINGER','FLESHWARDEN','GUARDIAN','MONK','SONOFARUGAL','RANGER','CHRONOMANCER','NECROMANCER','PYROMANCER','CULTIST','STARCALLER','SUNCLERIC','TINKER','PROPHET','REAPER','TEMPLAR','WILDWALKER','SPIRITMAGE','RUNEMASTER'}
for _,token in ipairs(classes) do
 local a=assert(p:GetClassArtworkInfo(token))
 assert(#a.candidates==4 and a.preserveInteractive[1]=='CoAMultiCastActionBarFrame')
end
assert(p:GetClassArtworkInfo('SUNCLERIC').match.frame=='CoAResourceOrb')
assert(p:GetClassArtworkInfo('TEMPLAR').match.frame=='CoAResourceSegmentBar')
assert(p:GetClassArtworkInfo('REAPER').match.frame=='CoAResourceSegmentBar')
assert(not p:GetClassArtworkInfo('NECROMANCER').match)
assert(#p:GetClassSuggestions('SUNCLERIC')==1)
print('All class artwork candidates recorded; verified matches and multicast exception kept distinct: PASS')
