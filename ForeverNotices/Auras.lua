local _, ns = ...
local A={}
ns.Auras=A
local function public(v)
    return not (type(issecretvalue)=="function" and issecretvalue(v))
end
function A.Read(fn,...)
    if type(fn)~="function" then return nil end
    local ok,v=pcall(fn,...)
    if ok and public(v) then return v end
end
local function field(a,k,kind)
    local v=A.Read(function() return a[k] end)
    if type(v)==kind then return v end
end
local function number(a,k)
    local v=field(a,k,"number")
    if v and v==v and v>=0 and v<math.huge then return v end
end
function A.Scan(unit,filter)
    local out={auras={},available=false,complete=false}
    local exists=A.Read(UnitExists,unit)
    if exists~=true and exists~=1 then return out end
    local fn=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    if type(fn)~="function" then return out end
    out.available=true; out.complete=true
    for i=1,255 do
        local ok,a=pcall(fn,unit,i,filter)
        if not ok or not public(a) then out.complete=false; break end
        if a==nil then return out end
        if type(a)~="table" then out.complete=false; break end
        local name,id=field(a,"name","string"),number(a,"spellId")
        local icon=number(a,"icon") or field(a,"icon","string")
        if not name or not id then out.complete=false end
        if name or id then
            out.auras[#out.auras+1]={name=name,id=id,icon=icon,expiry=number(a,"expirationTime")}
        end
    end
    out.complete=false
    return out
end
local function flag(fn,...)
    if type(fn)~="function" then return nil end
    local ok,v=pcall(fn,...)
    if not ok or not public(v) then return nil end
    if v==true or v==1 then return true end
    if v==false or v==nil or v==0 then return false end
end
function A.Context()
    local class
    if type(UnitClass)=="function" then
        local ok,_,token=pcall(UnitClass,"player")
        if ok and public(token) and type(token)=="string" then class=token end
    end
    return {class=class,dead=flag(UnitIsDeadOrGhost,"player"),resting=flag(IsResting),combat=flag(InCombatLockdown)}
end
function A.Icon(value)
    if type(C_Spell)~="table" then return nil end
    local key
    if type(value)=="number" then key=value
    elseif type(value)=="string" and value~="" then key=value
    else return nil end
    if type(C_Spell.GetSpellInfo)=="function" then
        local info=A.Read(C_Spell.GetSpellInfo,key)
        if type(info)=="table" then
            local icon=number(info,"iconID") or number(info,"icon")
            if icon then return icon end
        end
    end
    if type(C_Spell.GetSpellTexture)=="function" then
        local texture=A.Read(C_Spell.GetSpellTexture,key)
        if type(texture)=="number" then return texture end
    end
end
function A.Spellbook()
    local out,seen={},{}
    local sb=C_SpellBook
    if type(sb)~="table" then return out end
    local count=A.Read(sb.GetNumSpellBookSkillLines)
    if type(count)~="number" or count~=count or count<0 or count>math.huge then return out end
    local bank=0
    if type(Enum)=="table" and type(Enum.SpellBookSpellBank)=="table" and type(Enum.SpellBookSpellBank.Player)=="number" then bank=Enum.SpellBookSpellBank.Player end
    local spellType=1
    if type(Enum)=="table" and type(Enum.SpellBookItemType)=="table" and type(Enum.SpellBookItemType.Spell)=="number" then spellType=Enum.SpellBookItemType.Spell end
    for i=1,math.min(count,64) do
        local line=A.Read(sb.GetSpellBookSkillLineInfo,i)
        if type(line)=="table" then
            local hidden=field(line,"shouldHide","boolean")
            local guild=field(line,"isGuild","boolean")
            local offset=number(line,"itemIndexOffset") or 0
            local items=number(line,"numSpellBookItems") or 0
            if not hidden and not guild then
                for j=1,math.min(items,200) do
                    local info=A.Read(sb.GetSpellBookItemInfo,offset+j,bank)
                    if type(info)=="table" then
                        local kind=number(info,"itemType")
                        local id=number(info,"spellID")
                        local name=field(info,"name","string")
                        local passive=field(info,"isPassive","boolean")
                        local offSpec=field(info,"isOffSpec","boolean")
                        if id and name and name~="" and not passive and not offSpec and (kind==nil or kind==spellType) then
                            local key=name:lower()
                            if not seen[key] then
                                seen[key]=true
                                out[#out+1]={name=name,id=id,icon=number(info,"iconID")}
                            end
                        end
                    end
                end
            end
        end
    end
    return out
end

