local ns={}
local function loadfileNS(name) assert(loadfile("ForeverNotices/"..name..".lua"))("ForeverNotices",ns) end
loadfileNS("Model");loadfileNS("Auras")
local M,A=ns.Model,ns.Auras
local d=M.Normalize()
assert(d.minimapAngle==45 and M.Normalize({rules={},minimapAngle=135}).minimapAngle==135 and M.Normalize({rules={},minimapAngle=999}).minimapAngle==359)
assert(#d.rules==12 and d.rules[1].enabled and not d.rules[2].enabled)
assert(d.rules[2].class=="HUNTER" and d.rules[3].class=="WARLOCK")
assert(#M.Normalize({rules={}}).rules==0)
GetLocale=function() return "deDE" end
local de=M.Normalize()
assert(#de.rules==12 and not de.rules[1].enabled and not de.rules[2].enabled)
assert(M.Normalize({rules={{id=1,name="Aspect of the Hawk",enabled=true}}}).rules[1].enabled)
assert(M.IsPresetName("Aspect of the Hawk") and not M.IsPresetName("Custom"))
GetLocale=function() return "enUS" end
assert(M.Normalize().rules[1].enabled)
GetLocale=function() error("no locale") end
assert(M.IsEnglishLocale())
GetLocale=nil
assert(M.Normalize({rules={{id=1,name="A"},{id=1,name="B"}}}).rules[2].id~=1)
assert(not M.Save(d,{name=" "}))
assert(not M.Save(d,{name="Example",repeatSeconds=3}))
local r=assert(M.Save(d,{name="Aspect of the Hawk",class="HUNTER",mode="Missing"}))
local c={class="HUNTER",dead=false,resting=true,combat=false}
local empty={auras={},complete=true,available=true}
local partial={auras={},complete=false,available=true}
local hawk={auras={{name="Aspect of the Hawk",id=13165,expiry=0}},complete=true,available=true}
assert(M.Evaluate(r,c,empty,100)=="Alert")
assert(M.Evaluate(r,c,partial,100)=="Unavailable")
local st,m,why=M.Evaluate(r,c,partial,100);assert(st=="Unavailable" and why=="Restricted data")
st,m,why=M.Evaluate(r,c,nil,100);assert(st=="Unavailable" and why=="No aura data")
assert(M.Evaluate(r,c,hawk,100)=="OK")
c.class="WARLOCK";assert(M.Evaluate(r,c,empty,100)=="Other class")
c.class="HUNTER";r.scope="Not resting";assert(M.Evaluate(r,c,empty,100)~="Alert")
r.scope="Anywhere";r.mode="Present";r.name="13165"
assert(M.Evaluate(r,c,hawk,100)=="Alert")
r.mode="Expiring";assert(M.Evaluate(r,c,hawk,100)=="OK")
hawk.auras[1].expiry=145;assert(M.Evaluate(r,c,hawk,100)=="Alert")
hawk.auras[1].expiry=170;assert(M.Evaluate(r,c,hawk,100)=="OK")
hawk.auras[1].expiry=nil;assert(M.Evaluate(r,c,hawk,100)=="Unavailable")
st,m,why=M.Evaluate(r,c,hawk,100);assert(st=="Unavailable" and why=="Duration hidden")
assert(M.Evaluate(r,c,empty,100)=="Not active")
local state,fire=M.Transition(nil,"Alert",100,60);assert(fire)
state,fire=M.Transition(state,"Alert",120,60);assert(not fire)
state,fire=M.Transition(state,"Alert",160,60);assert(fire)
state.ack=true;state,fire=M.Transition(state,"Unavailable",180,60);assert(state.ack and not fire)
state,fire=M.Transition(state,"Alert",250,60);assert(state.ack and not fire)
state=M.Transition(state,"OK",251,60);state,fire=M.Transition(state,"Alert",252,60);assert(fire and not state.ack)
assert(M.Delete(d,r.id));assert(not M.Delete(d,r.id))
local secret={}
issecretvalue=function(v) return v==secret end
UnitExists=function() return true end
UnitClass=function() return "Hunter","HUNTER" end
UnitIsDeadOrGhost=function() return nil end
IsResting=function() return true end
InCombatLockdown=function() return nil end
assert(A.Context().dead==false and A.Context().combat==false)
C_UnitAuras={GetAuraDataByIndex=function(_,i) if i==1 then return {name="Hawk",spellId=123,icon=1,expirationTime=0} end end}
local snap=A.Scan("player","HELPFUL")
assert(snap.complete and #snap.auras==1 and snap.auras[1].id==123)
C_UnitAuras.GetAuraDataByIndex=function() return secret end
snap=A.Scan("player","HELPFUL");assert(not snap.complete and #snap.auras==0)
C_UnitAuras.GetAuraDataByIndex=function() error("restricted") end
assert(not A.Scan("player","HELPFUL").complete)
C_UnitAuras.GetAuraDataByIndex=function(_,i) if i==1 then return {name=secret,spellId=99,expirationTime=secret} end end
snap=A.Scan("player","HELPFUL");assert(not snap.complete and snap.auras[1].name==nil and snap.auras[1].expiry==nil)
UnitExists=function() return false end
assert(not A.Scan("pet","HELPFUL").available)
assert(M.Normalize({rules={}}).version==2 and M.Normalize({rules={}}).position.y==40)
assert(M.Normalize({rules={},version=1,position={x=0,y=180}}).position.y==40)
assert(M.Normalize({rules={},version=2,position={x=0,y=180}}).position.y==180)
assert(M.Normalize({rules={},version=1,position={x=10,y=25}}).position.y==25)
Enum={SpellBookSpellBank={Player=0},SpellBookItemType={Spell=1,Flyout=4}}
C_SpellBook={
    GetNumSpellBookSkillLines=function() return 2 end,
    GetSpellBookSkillLineInfo=function(i)
        if i==1 then return {name="Hunter",itemIndexOffset=0,numSpellBookItems=4,shouldHide=false,isGuild=false}
        elseif i==2 then return {name="Guild",itemIndexOffset=4,numSpellBookItems=1,isGuild=true} end
    end,
    GetSpellBookItemInfo=function(slot,bank)
        if bank~=0 then return nil end
        if slot==1 then return {name="Aspect of the Hawk",spellID=13165,itemType=1,iconID=500,isPassive=false,isOffSpec=false}
        elseif slot==2 then return {name="Aimed Shot",spellID=19434,itemType=1,isPassive=true}
        elseif slot==3 then return {name="Pet Flyout",actionID=99,itemType=4}
        elseif slot==4 then return {name="Off Spec Shot",spellID=999,itemType=1,isOffSpec=true}
        elseif slot==5 then return {name="Guild Spell",spellID=1,itemType=1} end
    end}
local spells=A.Spellbook()
assert(#spells==1 and spells[1].name=="Aspect of the Hawk" and spells[1].id==13165 and spells[1].icon==500)
C_SpellBook.GetSpellBookItemInfo=function() error("denied") end
assert(#A.Spellbook()==0)
C_SpellBook=nil
assert(#A.Spellbook()==0)
C_Spell={GetSpellInfo=function(id)
    if id=="Aspect of the Hawk" or id==13165 then return {iconID=500} end
end}
assert(A.Icon("Aspect of the Hawk")==500 and A.Icon(13165)==500 and A.Icon("Unknown")==nil)
C_Spell.GetSpellTexture=function() return 777 end
assert(A.Icon("Unknown")==777)
C_Spell.GetSpellInfo=function() return {iconID=secret} end
C_Spell.GetSpellTexture=nil
assert(A.Icon("Hidden")==nil)
C_Spell=nil
assert(A.Icon("Aspect of the Hawk")==nil)
print("PASS: defaults, migration, locale presets, validation, class/scope, aura modes, unavailable reasons, acknowledgement, repeat, restricted API, absent pet, spellbook and icons")

