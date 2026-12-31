local _, ns = ...
local M = {}
ns.Model = M
M.MAX_RULES = 100
M.modes = {"Present", "Missing", "Expiring"}
M.scopes = {"Anywhere", "Resting", "Not resting", "In combat", "Out of combat"}
M.classes = {"ALL","WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","SHAMAN","MAGE","WARLOCK","DRUID"}
M.presets = {
    {name="Rallying Cry of the Dragonslayer", mode="Present", enabled=true, class="ALL", message="Remove the city world buff if you prefer playing without it."},
    {name="Aspect of the Hawk", mode="Missing", class="HUNTER", message="Your attack power aspect is missing."},
    {name="Demon Armor", mode="Missing", class="WARLOCK", message="Your defensive armor buff is missing."},
    {name="Demon Skin", mode="Missing", class="WARLOCK"},
    {name="Frost Armor", mode="Missing", class="MAGE"},
    {name="Arcane Intellect", mode="Missing", class="MAGE"},
    {name="Power Word: Fortitude", mode="Missing", class="PRIEST"},
    {name="Inner Fire", mode="Missing", class="PRIEST"},
    {name="Mark of the Wild", mode="Missing", class="DRUID"},
    {name="Lightning Shield", mode="Missing", class="SHAMAN"},
    {name="Battle Shout", mode="Missing", class="WARRIOR"},
    {name="Blessing of Might", mode="Missing", class="PALADIN"},
}
function M.IsEnglishLocale()
    if type(GetLocale)~="function" then return true end
    local ok,loc=pcall(GetLocale)
    if not ok or type(loc)~="string" or loc=="" then return true end
    return loc:sub(1,2):lower()=="en"
end
function M.IsPresetName(name)
    for _,p in ipairs(M.presets) do if p.name==name then return true end end
    return false
end
local function str(v, limit, default)
    if type(v) ~= "string" then return default or "" end
    -- Prevent user-entered UI markup from turning into links or textures.
    return (v:gsub("[%c|]", ""):match("^%s*(.-)%s*$")):sub(1,limit)
end
local function num(v, lo, hi, default)
    v=tonumber(v)
    if not v or v~=v or v==math.huge or v==-math.huge then return default end
    return math.max(lo,math.min(hi,math.floor(v)))
end
local function choice(v, list, default)
    for _,x in ipairs(list) do if v==x then return x end end
    return default
end
function M.Rule(r,id)
    r=type(r)=="table" and r or {}
    return {id=id, name=str(r.name,100), message=str(r.message,160),
        mode=choice(r.mode,M.modes,"Missing"), scope=choice(r.scope,M.scopes,"Anywhere"),
        class=choice(r.class,M.classes,"ALL"), unit=choice(r.unit,{"player","pet"},"player"),
        filter=choice(r.filter,{"HELPFUL","HARMFUL"},"HELPFUL"),
        seconds=num(r.seconds,5,3600,60), repeatSeconds=num(r.repeatSeconds,0,3600,0),
        enabled=r.enabled~=false, sound=r.sound~=false, chat=r.chat==true}
end
function M.Normalize(saved)
    local fresh=type(saved)~="table" or type(saved.rules)~="table"
    local s=type(saved)=="table" and saved or {}
    local d={version=2,enabled=s.enabled~=false, sound=s.sound~=false, hideCombat=s.hideCombat==true,
        minimap=s.minimap~=false, minimapAngle=num(s.minimapAngle,0,359,45), locked=s.locked~=false, scale=num(s.scale,70,150,100),
        position={}, window={}, rules={}, nextID=1}
    for _,k in ipairs({"position","window"}) do
        local p=type(s[k])=="table" and s[k] or {}
        d[k].x=num(p.x,-4000,4000,0)
        d[k].y=num(p.y,-4000,4000,k=="position" and 40 or 0)
    end
    if num(s.version,1,100,1)<2 and d.position.x==0 and d.position.y==180 then d.position.y=40 end
    local english=M.IsEnglishLocale()
    local initial=fresh and M.presets or s.rules
    local seen={}
    local nextID=num(s.nextID,1,1000000000,1)
    for i=1,math.min(#initial,M.MAX_RULES) do
        local r=initial[i]
        if type(r)=="table" then
            local id=num(r.id,1,1000000000,nil)
            if not id or seen[id] then
                id=nextID
                while seen[id] do id=id+1 end
            end
            seen[id]=true; nextID=math.max(nextID,id+1)
            local rule=M.Rule(r,id)
            if fresh then rule.enabled=english and r.enabled==true end
            if rule.name~="" then d.rules[#d.rules+1]=rule end
        end
    end
    d.nextID=nextID
    return d
end
function M.Save(d,draft,id)
    local rule=M.Rule(draft,id or d.nextID)
    if rule.name=="" then return nil,"Enter an exact aura name or spell ID." end
    if rule.repeatSeconds>0 and rule.repeatSeconds<10 then return nil,"Repeat must be 0 or at least 10 seconds." end
    if id then
        for i,r in ipairs(d.rules) do if r.id==id then d.rules[i]=rule; return rule end end
        return nil,"Rule not found."
    end
    if #d.rules>=M.MAX_RULES then return nil,"Maximum of 100 rules reached." end
    d.nextID=d.nextID+1; d.rules[#d.rules+1]=rule
    return rule
end
function M.Delete(d,id)
    for i,r in ipairs(d.rules) do if r.id==id then table.remove(d.rules,i); return true end end
end
function M.Applicable(r,c)
    if not r.enabled then return false,"Disabled" end
    if r.class~="ALL" and not c.class then return false,"Unavailable" end
    if r.class~="ALL" and r.class~=c.class then return false,"Other class" end
    if c.dead==true then return false,"Dead" elseif c.dead==nil then return false,"Player state unknown" end
    if r.scope=="Resting" and c.resting~=true or r.scope=="Not resting" and c.resting~=false
      or r.scope=="In combat" and c.combat~=true or r.scope=="Out of combat" and c.combat~=false then
        return false,"Outside scope / unknown"
    end
    return true
end
function M.Evaluate(r,c,snapshot,now)
    local ok,status=M.Applicable(r,c)
    if not ok then return status end
    if not snapshot or snapshot.available==false then return "Unavailable",nil,"No aura data" end
    local wantedID=tonumber(r.name)
    local wanted=r.name:lower()
    local match,unknownExpiry
    local longest=-1
    for _,a in ipairs(snapshot.auras) do
        if (wantedID and wantedID==a.id) or (not wantedID and a.name and a.name:lower()==wanted) then
            if a.expiry==nil then unknownExpiry=true; match=match or a
            elseif a.expiry==0 then longest=math.huge; match=a
            elseif math.max(0,a.expiry-now)>longest then longest=math.max(0,a.expiry-now); match=a
            end
        end
    end
    if r.mode=="Present" then
        if match then return "Alert",match end
        if snapshot.complete then return "OK" end
        return "Unavailable",nil,"Restricted data"
    elseif r.mode=="Missing" then
        if match then return "OK",match end
        if snapshot.complete then return "Alert" end
        return "Unavailable",nil,"Restricted data"
    else
        if longest==math.huge or longest>r.seconds then return "OK",match end
        if unknownExpiry then return "Unavailable",match,"Duration hidden" end
        if not snapshot.complete then return "Unavailable",match,"Restricted data" end
        if longest>=0 then return "Alert",match end
        return "Not active"
    end
end
-- Acknowledgment lasts until a confirmed condition change; unknown is not a reset.
function M.Transition(state,status,now,repeatSeconds)
    state=state or {}
    if status=="Alert" then
        local fire=not state.active or (not state.ack and repeatSeconds>0 and now-(state.last or now)>=repeatSeconds)
        state.active=true
        if fire then state.last=now end
        return state,fire and not state.ack
    elseif status~="Unavailable" and status~="Paused" and status~="Player state unknown" then
        return {},false
    end
    return state,false
end
function M.Copy(t)
    local out={}; for k,v in pairs(t or {}) do out[k]=v end; return out
end


