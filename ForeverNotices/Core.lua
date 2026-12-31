local addon, ns = ...
local M,A=ns.Model,ns.Auras
local frame=CreateFrame("Frame")
ns.states={}; ns.results={}; ns.active={}; ns.snapshots={}
local dirty=true
local elapsed=0
local function say(s) print("|cffe3bc72ForeverNotices:|r "..s) end
ns.Say=say
function ns.Refresh(rescan)
    if rescan then dirty=true end
    if not ns.db then return end
    local c=A.Context()
    local now=A.Read(GetTime) or 0
    local d=ns.db
    if dirty then
        ns.snapshots={}
        if d.enabled and not (d.hideCombat and c.combat~=false) then
            for _,r in ipairs(d.rules) do
                local applicable=M.Applicable(r,c)
                if applicable then
                    local key=r.unit..r.filter
                    if not ns.snapshots[key] then ns.snapshots[key]=A.Scan(r.unit,r.filter) end
                end
            end
        end
        dirty=false
    end
    local active,results,fired={},{},{}
    local play=false
    local globalPaused=not d.enabled or (d.hideCombat and c.combat~=false)
    for _,r in ipairs(d.rules) do
        local status,a,why
        if globalPaused then status="Paused"
        else status,a,why=M.Evaluate(r,c,ns.snapshots[r.unit..r.filter],now) end
        local state,fire=M.Transition(ns.states[r.id],status,now,r.repeatSeconds)
        ns.states[r.id]=state
        results[r.id]={status=status,aura=a,ack=state.ack,reason=why}
        if status=="Alert" and not state.ack then
            active[#active+1]={rule=r,aura=a}
        end
        if fire then
            fired[#fired+1]={rule=r,aura=a}
            if r.chat then say(r.name.." - "..r.mode..(r.message~="" and (": "..r.message) or "")) end
            if d.sound and r.sound then play=true end
        end
    end
    if play and type(PlaySound)=="function" then
        local kit=SOUNDKIT and SOUNDKIT.RAID_WARNING
        if kit then pcall(PlaySound,kit,"Master") end
    end
    ns.active,ns.results=active,results
    if #fired>0 and ns.Notify then ns.Notify(fired) end
    if ns.RenderHUD then ns.RenderHUD() end
    if ns.RenderStatus then ns.RenderStatus() end
end
function ns.Acknowledge(id)
    if ns.states[id] and ns.states[id].active then ns.states[id].ack=true; ns.Refresh() end
end
function ns.Changed(id)
    if id then ns.states[id]=nil end
    ns.Refresh(true)
end
function ns.Initialize()
    if ns.db then return end
    ns.db=M.Normalize(ForeverNoticesDB); ForeverNoticesDB=ns.db
    if ns.InitializeUI then ns.InitializeUI() end
    ns.Refresh(true)
end
local events={"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","UNIT_AURA","UNIT_PET","PLAYER_REGEN_DISABLED","PLAYER_REGEN_ENABLED","PLAYER_UPDATE_RESTING","ZONE_CHANGED","ZONE_CHANGED_NEW_AREA","PLAYER_DEAD","PLAYER_ALIVE","PLAYER_UNGHOST","PLAYER_SPECIALIZATION_CHANGED"}
ns.eventFailures={}
for _,e in ipairs(events) do
    if not pcall(frame.RegisterEvent,frame,e) then ns.eventFailures[#ns.eventFailures+1]=e end
end
frame:SetScript("OnEvent",function(_,event,unit)
    if event=="PLAYER_LOGIN" then ns.Initialize(); return end
    if not ns.db then return end
    if event=="UNIT_AURA" and unit~="player" and unit~="pet" then return end
    dirty=true
end)
-- Coalesce aura bursts; use cached snapshots for elapsed-time checks. Re-scan
-- periodically to recover from missed events and restricted-state transitions.
local recovery=0
frame:SetScript("OnUpdate",function(_,dt)
    if not ns.db or not ns.db.enabled then return end
    elapsed=elapsed+dt; recovery=recovery+dt
    if recovery>=10 then dirty=true; recovery=0 end
    if elapsed>=(dirty and .2 or 1) then elapsed=0; ns.Refresh() end
end)
SLASH_FOREVERNOTICES1="/fn"
SLASH_FOREVERNOTICES2="/forevernotices"
SlashCmdList.FOREVERNOTICES=function(msg)
    msg=(msg or ""):lower():match("^%s*(.-)%s*$")
    if not ns.db then return end
    if msg=="status" then
        say(#ns.db.rules.." rules; "..#ns.active.." active reminders; aura API "..(C_UnitAuras and C_UnitAuras.GetAuraDataByIndex and "present" or "unavailable"))
        if #ns.eventFailures>0 then say("Unavailable events: "..table.concat(ns.eventFailures,", ")) end
        for _,r in ipairs(ns.db.rules) do
            if r.enabled then
                local s=ns.results[r.id]
                say(r.name..": "..((s and s.status) or "Pending")..(s and s.reason and (" ("..s.reason..")") or ""))
            end
        end
    elseif msg=="test" then ns.TestHUD()
    elseif msg=="reset" then ns.ResetHUD()
    elseif msg=="minimap" then ns.db.minimap=not ns.db.minimap; ns.UpdateMinimap(); say("Minimap icon "..(ns.db.minimap and "shown" or "hidden"))
    else ns.OpenSettings() end
end

