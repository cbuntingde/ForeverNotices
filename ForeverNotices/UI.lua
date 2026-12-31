local _, ns=...
local M=ns.Model
local unpack=unpack or table.unpack
local colors={bg={.065,.071,.08,.98},panel={.105,.115,.13,.98},edge={.37,.30,.21,1},text={.94,.91,.85},muted={.72,.72,.69},gold={.91,.73,.40},red={1,.53,.45},green={.57,.85,.63}}
local ctx
local ICON="Interface\\AddOns\\ForeverNotices\\ForeverNoticesIcon"
local roles={gold="accent",red="danger",green="success"}
local function paintLabel(f,role)
    if ctx and ctx.ColorText then ctx:ColorText(f,roles[role] or role) else f:SetTextColor(unpack(colors[role] or colors.text)) end
end
local function surface(f,color)
    if ctx and type(ctx.PanelSurface)=="function" then ctx:PanelSurface(f,color=="inset" and "inset" or nil); return end
    local t=f:CreateTexture(nil,"BACKGROUND"); t:SetAllPoints(); t:SetColorTexture(unpack(colors[color or "bg"]))
    for _,p in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
        local l=f:CreateTexture(nil,"BORDER"); l:SetColorTexture(unpack(colors.edge))
        if p=="TOP" or p=="BOTTOM" then l:SetPoint(p.."LEFT");l:SetPoint(p.."RIGHT");l:SetHeight(1)
        else l:SetPoint("TOP"..p);l:SetPoint("BOTTOM"..p);l:SetWidth(1) end
    end
end
local function pos(f,parent,x,y,w,h)
    f:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-y); if w and h then f:SetSize(w,h) end; return f
end
local function label(parent,text,x,y,w,role,font)
    local f=ctx and ctx.Label and ctx:Label(parent,text,roles[role] or role or "text",font) or parent:CreateFontString(nil,"ARTWORK",font or "GameFontHighlight")
    pos(f,parent,x,y); f:SetWidth(w); f:SetJustifyH("LEFT"); paintLabel(f,role or "text"); f:SetText(text); return f
end
local function button(parent,text,x,y,w,h,fn)
    local b
    if ctx and type(ctx.Button)=="function" then b=ctx:Button(parent,{text=text,width=w,height=h,primary=text=="Save rule" or text=="+ New rule",onClick=fn})
    else b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate"); b:SetText(text); b:SetScript("OnClick",fn) end
    return pos(b,parent,x,y,w,h)
end
local function setButton(b,t) if b.SetLabel then b:SetLabel(t) else b:SetText(t) end end
local function edit(parent,x,y,w,limit)
    if ctx and ctx.Input then return pos(ctx:Input(parent,{width=w,maxLetters=limit}),parent,x,y,w,28) end
    local e=CreateFrame("EditBox",nil,parent,"InputBoxTemplate");pos(e,parent,x,y,w,28)
    e:SetAutoFocus(false);e:SetMaxLetters(limit);e:SetFontObject(GameFontHighlight);e:SetScript("OnEscapePressed",function(s) s:ClearFocus() end)
    e:SetScript("OnEnterPressed",function(s) s:ClearFocus() end);return e
end
local function check(parent,text,x,y,w,fn)
    if ctx and ctx.Checkbox then return pos(ctx:Checkbox(parent,{text=text,width=w,onChange=fn}),parent,x,y,w,28) end
    local c=CreateFrame("CheckButton",nil,parent,"UICheckButtonTemplate");pos(c,parent,x,y,24,24)
    label(parent,text,x+28,y+4,w-28)
    c:SetScript("OnClick",function(s) fn(not not s:GetChecked()) end)
    return c
end
local function setCheck(c,v) if c.SetValue then c:SetValue(v) else c:SetChecked(v) end end
local function tooltip(f,title,body)
    local hook=f.HookScript or f.SetScript
    hook(f,"OnEnter",function(s) if GameTooltip then GameTooltip:SetOwner(s,"ANCHOR_TOP");GameTooltip:AddLine(title);GameTooltip:AddLine(body,1,1,1,true);GameTooltip:Show() end end)
    hook(f,"OnLeave",function(s) if GameTooltip and GameTooltip:IsOwned(s) then GameTooltip:Hide() end end)
end
local function savePosition(f,p)
    local x,y=f:GetCenter(); local rx,ry=UIParent:GetCenter()
    if x and y and rx and ry then
        local ratio=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
        p.x=x*ratio-rx; p.y=y*ratio-ry
    end
end
local function place(f,p)
    local ratio=f:GetEffectiveScale()/UIParent:GetEffectiveScale()
    f:ClearAllPoints();f:SetPoint("CENTER",UIParent,"CENTER",p.x/ratio,p.y/ratio)
end
local wnd,hud,minimap,picker,canvas,content
local CANVAS_W,CANVAS_H=900,580
local selected,draft,offset,filter=nil,nil,0,""
local rows,inputs,choices,checks={},{},{},{}
local statusText,listCount,summary,deleteBtn,pager,search
local globalChecks={}
local function refreshRows()
    if not wnd then return end
    local list={}
    for _,r in ipairs(ns.db.rules) do if filter=="" or (r.name.." "..r.mode.." "..r.class):lower():find(filter,1,true) then list[#list+1]=r end end
    offset=math.max(0,math.min(offset,math.max(0,#list-9)))
    for i,row in ipairs(rows) do
        local r=list[offset+i]; row.rule=r
        if r then
            local s=ns.results[r.id] or {}
            local state=s.status or "Pending"; if s.ack and state=="Alert" then state="Acknowledged" end
            local shown=state; if state=="Unavailable" and s.reason then shown=state.." - "..s.reason end
            row.name:SetText(r.name);row.detail:SetText(r.mode.."  /  "..r.class.."  /  "..shown)
            paintLabel(row.detail,state=="Alert" and "red" or state=="OK" and "green" or "muted")
            if ctx and ctx.ColorTexture then ctx:ColorTexture(row.bg,r.id==selected and "selected" or "surface") else row.bg:SetColorTexture(unpack(r.id==selected and {.29,.23,.15,1} or {.13,.145,.16,1})) end
            row:Show()
        else row:Hide() end
    end
    listCount:SetText(#list.." of "..#ns.db.rules.." rules")
    pager:SetText(#list>0 and ((offset+1).."-"..math.min(offset+9,#list)) or "No matches")
end
local function choiceText(key,v)
    v=v or draft[key]
    if key=="unit" then return v=="player" and "Player" or "Pet" end
    if key=="filter" then return v=="HELPFUL" and "Buff" or "Debuff" end
    if key=="class" and v=="ALL" then return "All classes" end
    return v
end
local function syncEditor()
    inputs.name:SetText(draft.name);inputs.message:SetText(draft.message)
    inputs.seconds:SetText(tostring(draft.seconds));inputs.repeatSeconds:SetText(tostring(draft.repeatSeconds))
    for k,b in pairs(choices) do
        if b.CloseMenu then b:CloseMenu() end
        if b.GetValue and b.SetValue then b:SetValue(choiceText(k)) else setButton(b,choiceText(k)) end
    end
    for k,c in pairs(checks) do setCheck(c,draft[k]) end
    deleteBtn:SetEnabled(selected~=nil)
    if selected then
        if draft.enabled then statusText:SetText("Editing saved rule. Save to apply changes.")
        elseif not M.IsEnglishLocale() and M.IsPresetName(draft.name) then
            statusText:SetText("Presets use English aura names and are disabled on this client. Use Spellbook or Active auras to pick spells in your language.")
        else statusText:SetText("This rule is disabled. Tick Enabled, then Save rule.") end
    else
        statusText:SetText("New rule. Choose a spell or enter an aura name, then Save rule.")
    end
end
local function selectRule(r)
    selected=r and r.id or nil; draft=r and M.Copy(r) or M.Rule({enabled=true},nil)
    if picker then picker:Hide() end
    syncEditor();refreshRows()
end
local function globalRefresh()
    for k,c in pairs(globalChecks) do setCheck(c,ns.db[k]) end
end
function ns.RenderStatus()
    if not wnd or not wnd:IsShown() then return end
    refreshRows()
    local unavailable=0
    for _,s in pairs(ns.results) do if s.status=="Unavailable" then unavailable=unavailable+1 end end
    summary:SetText(#ns.active.." active  |  "..unavailable.." unavailable"..(not ns.db.enabled and "  |  Paused" or ""))
end
local function fitCanvas()
    if not canvas or not content then return end
    local w,h=content:GetWidth(),content:GetHeight()
    if w<=0 or h<=0 then return end
    canvas:SetScale(math.min(1,w/CANVAS_W,h/CANVAS_H))
    canvas:ClearAllPoints();canvas:SetPoint("CENTER",content,"CENTER")
end
local function fit()
    if not wnd then return end
    if wnd.FitToScreen then wnd:FitToScreen()
    else
        wnd:SetSize(math.max(1,math.min(936,UIParent:GetWidth()-24)),math.max(1,math.min(660,UIParent:GetHeight()-24)))
        place(wnd,ns.db.window)
    end
    fitCanvas()
end
local function buildPicker(parent)
    picker=CreateFrame("Frame",nil,parent);pos(picker,parent,325,72,557,450);picker:SetFrameLevel(parent:GetFrameLevel()+15);surface(picker)
    picker:EnableMouse(true)
    local title=label(picker,"Choose a known spell",14,15,420,"gold","GameFontNormalLarge")
    local pool,items,shown,at,mode,query={}, {}, {}, 0, "spells", ""
    local page=label(picker,"",420,78,120,"muted","GameFontHighlightSmall")
    local function paint()
        shown={}
        if query=="" then
            for i,item in ipairs(items) do shown[i]=item end
        else
            for _,item in ipairs(items) do
                local name=(item.name or ""):lower()
                if name:find(query,1,true) or (item.id and tostring(item.id):find(query,1,true)) then shown[#shown+1]=item end
            end
        end
        at=math.max(0,math.min(at,math.max(0,#shown-10)))
        for i,b in ipairs(pool) do
            b.item=shown[at+i]
            if b.item then setButton(b,b.item.name or tostring(b.item.id));b:Show() else b:Hide() end
        end
        page:SetText(#shown==0 and (mode=="spells" and "No matching spells" or "No readable auras") or ((at+1).."-"..math.min(at+10,#shown).." of "..#shown))
    end
    button(picker,"Close",450,10,90,25,function() picker:Hide() end)
    local searchBox=edit(picker,14,44,526,60)
    searchBox:SetScript("OnTextChanged",function(s) query=(s:GetText() or ""):lower():match("^%s*(.-)%s*$") or "";at=0;paint() end)
    tooltip(searchBox,"Search","Filter the list by name or spell ID.")
    for i=1,10 do
        local b=button(picker,"",14,78+(i-1)*33,526,29,function(s)
            local a=s.item;if not a then return end
            if mode=="spells" then
                draft.name=a.name; inputs.name:SetText(draft.name)
                if draft.class=="ALL" then
                    local class=ns.Auras.Context().class
                    if class then draft.class=class end
                end
                draft.enabled=true
                syncEditor()
                statusText:SetText("Spell selected. Click Save rule to start watching it.")
            else
                draft.name=a.name or tostring(a.id);inputs.name:SetText(draft.name)
            end
            picker:Hide()
        end)
        pool[i]=b
    end
    button(picker,"Previous",14,408,110,27,function() at=at-10;paint() end)
    button(picker,"Next",428,408,110,27,function() at=at+10;paint() end)
    picker:EnableMouseWheel(true);picker:SetScript("OnMouseWheel",function(_,d) at=at-d;paint() end)
    picker:SetScript("OnHide",function() searchBox:ClearFocus() end)
    picker:Hide()
    picker.Open=function(kind)
        mode=kind=="spells" and "spells" or "auras"
        title:SetText(mode=="spells" and "Choose a known spell" or "Choose an active aura")
        query="";searchBox:SetText("")
        if inputs.name.ClearFocus then inputs.name:ClearFocus() end
        items=mode=="spells" and ns.Auras.Spellbook() or ns.Auras.Scan(draft.unit,draft.filter).auras
        at=0;paint();picker:Show()
    end
end
local function buildWindow()
    if wnd then return end
    if ctx and ctx.Window then
        wnd=ctx:Window({title="ForeverNotices",subtitle="Personal aura reminders",width=936,height=696,position=ns.db.window})
        content=wnd.Content
        _G.ForeverNoticesSettings=wnd -- named consumer alias for Escape handling
    else
        wnd=CreateFrame("Frame","ForeverNoticesSettings",UIParent);wnd:SetSize(936,660);wnd:SetFrameStrata("DIALOG");wnd:SetClampedToScreen(true);wnd:SetMovable(true);wnd:EnableMouse(true);surface(wnd)
        local head=CreateFrame("Frame",nil,wnd);head:SetPoint("TOPLEFT",wnd,"TOPLEFT",8,-8);head:SetPoint("TOPRIGHT",wnd,"TOPRIGHT",-8,-8);head:SetHeight(46)
        head:EnableMouse(true);head:RegisterForDrag("LeftButton")
        head:SetScript("OnDragStart",function() wnd:StartMoving() end)
        head:SetScript("OnDragStop",function() wnd:StopMovingOrSizing();savePosition(wnd,ns.db.window) end)
        label(head,"ForeverNotices",12,5,460,"gold","GameFontNormalLarge")
        label(head,"Personal aura reminders",12,27,400,"muted","GameFontHighlightSmall")
        local close=button(head,"Close",0,0,84,30,function() wnd:Hide() end)
        close:ClearAllPoints();close:SetPoint("RIGHT",head,"RIGHT",-4,0)
        content=CreateFrame("Frame",nil,wnd);content:SetPoint("TOPLEFT",wnd,"TOPLEFT",12,-60);content:SetPoint("BOTTOMRIGHT",wnd,"BOTTOMRIGHT",-12,12)
    end
    canvas=CreateFrame("Frame",nil,content);canvas:SetSize(CANVAS_W,CANVAS_H);canvas:SetPoint("CENTER",content,"CENTER")
    if content.HookScript then content:HookScript("OnSizeChanged",fitCanvas) end
    summary=label(canvas,"",16,4,868,"muted")
    local bar=CreateFrame("Frame",nil,canvas);pos(bar,canvas,12,24,876,42);surface(bar,"panel")
    globalChecks.enabled=check(bar,"Monitoring",8,8,132,function(v) ns.db.enabled=v;ns.Refresh(true) end)
    globalChecks.sound=check(bar,"Sound",147,8,100,function(v) ns.db.sound=v end)
    globalChecks.hideCombat=check(bar,"Quiet in combat",254,8,151,function(v) ns.db.hideCombat=v;ns.Refresh(true) end)
    globalChecks.minimap=check(bar,"Minimap",414,8,113,function(v) ns.db.minimap=v;ns.UpdateMinimap() end)
    globalChecks.locked=check(bar,"Lock alerts",536,8,130,function(v) ns.db.locked=v;ns.UpdateHUDMouse() end)
    button(bar,"Preview",679,7,90,28,function() ns.TestHUD() end)
    button(bar,"Reset HUD",776,7,94,28,function() ns.ResetHUD() end)
    local left=CreateFrame("Frame",nil,canvas);pos(left,canvas,12,72,306,450);surface(left,"panel")
    label(left,"Alert rules",12,12,150,"gold")
    button(left,"+ New rule",191,7,103,28,function() selectRule(nil) end)
    search=edit(left,15,39,275,80);search:SetScript("OnTextChanged",function(s) filter=s:GetText():lower();offset=0;refreshRows() end)
    tooltip(search,"Search rules","Filter by aura name, class or condition.")
    listCount=label(left,"",12,71,275,"muted","GameFontHighlightSmall")
    for i=1,9 do
        local row=CreateFrame("Button",nil,left);pos(row,left,9,90+(i-1)*35,288,33)
        row.bg=row:CreateTexture(nil,"BACKGROUND");row.bg:SetAllPoints()
        row.name=label(row,"",8,3,269,"text");row.name:SetWordWrap(false)
        row.detail=label(row,"",8,19,269,"muted","GameFontHighlightSmall");row.detail:SetWordWrap(false)
        row:SetHighlightTexture("Interface\\Buttons\\UI-Listbox-Highlight2","ADD")
        row:SetScript("OnClick",function(s) if s.rule then selectRule(s.rule) end end)
        row:EnableMouseWheel(true);row:SetScript("OnMouseWheel",function(_,d) offset=offset-d;refreshRows() end)
        rows[i]=row
    end
    left:EnableMouseWheel(true);left:SetScript("OnMouseWheel",function(_,d) offset=offset-d;refreshRows() end)
    button(left,"Prev",12,414,76,27,function() offset=offset-9;refreshRows() end)
    pager=label(left,"",99,420,100,"muted")
    button(left,"Next",215,414,76,27,function() offset=offset+9;refreshRows() end)
    local right=CreateFrame("Frame",nil,canvas);pos(right,canvas,325,72,557,450);surface(right,"panel")
    label(right,"Rule configuration",14,12,360,"gold","GameFontNormalLarge")
    label(right,"Aura name or spell ID",14,49,330,"muted")
    inputs.name=edit(right,18,68,253,100)
    button(right,"Spellbook",275,68,126,28,function() for _,b in pairs(choices) do if b.CloseMenu then b:CloseMenu() end end;picker.Open("spells") end)
    button(right,"Active auras",405,68,138,28,function() for _,b in pairs(choices) do if b.CloseMenu then b:CloseMenu() end end;picker.Open("auras") end)
    local function selector(key,title,values,x,y,w)
        label(right,title,x,y,w,"muted","GameFontHighlightSmall")
        if ctx and ctx.Dropdown and #values<=8 then
            local items,byLabel={},{}
            for _,v in ipairs(values) do local text=choiceText(key,v);items[#items+1]=text;byLabel[text]=v end
            local b=ctx:Dropdown(right,{items=items,width=w,onChange=function(v) draft[key]=byLabel[v] end})
            pos(b,right,x,y+17,w,28)
            if b.HookScript then b:HookScript("OnClick",function()
                for _,other in pairs(choices) do if other~=b and other.CloseMenu then other:CloseMenu() end end
            end) end
            choices[key]=b;return
        end
        local b=button(right,"",x,y+17,w,28,function()
            local idx=1;for i,v in ipairs(values) do if v==draft[key] then idx=i;break end end
            draft[key]=values[idx%#values+1];setButton(choices[key],choiceText(key))
        end)
        choices[key]=b;tooltip(b,title,"Click to cycle choices.")
    end
    selector("mode","Alert when",M.modes,14,109,167)
    selector("unit","Monitor",{"player","pet"},195,109,144)
    selector("filter","Aura type",{"HELPFUL","HARMFUL"},353,109,190)
    selector("class","Character class",M.classes,14,163,244)
    selector("scope","When to monitor",M.scopes,272,163,271)
    label(right,"Expiring threshold (seconds)",14,218,245,"muted","GameFontHighlightSmall")
    inputs.seconds=edit(right,18,236,234,8)
    label(right,"Repeat interval (0 = once)",272,218,271,"muted","GameFontHighlightSmall")
    inputs.repeatSeconds=edit(right,276,236,263,8)
    label(right,"Reminder message (optional)",14,275,529,"muted")
    inputs.message=edit(right,18,293,521,160)
    checks.enabled=check(right,"Enabled",14,333,135,function(v) draft.enabled=v end)
    checks.sound=check(right,"Sound",166,333,135,function(v) draft.sound=v end)
    checks.chat=check(right,"Chat message",320,333,190,function(v) draft.chat=v end)
    statusText=label(right,"",14,365,529,"muted","GameFontHighlightSmall")
    statusText:SetWordWrap(true)
    deleteBtn=button(right,"Delete rule",14,410,112,28,function()
        if not selected then return end
        if not draft.confirmDelete then draft.confirmDelete=true;statusText:SetText("Click Delete rule again to confirm.");return end
        local id=selected;M.Delete(ns.db,id);ns.Changed(id);selectRule(nil)
    end)
    button(right,"Revert",296,410,105,28,function()
        for _,r in ipairs(ns.db.rules) do if r.id==selected then selectRule(r);return end end
        selectRule(nil)
    end)
    button(right,"Save rule",415,410,128,28,function()
        draft.name=inputs.name:GetText();draft.message=inputs.message:GetText()
        local a,b=tonumber(inputs.seconds:GetText()),tonumber(inputs.repeatSeconds:GetText())
        if not a or a<5 or a>3600 or a~=math.floor(a) or not b or b<0 or b>3600 or b~=math.floor(b) or (b>0 and b<10) then
            statusText:SetText("Threshold: 5-3600. Repeat: 0 or 10-3600 whole seconds.");return
        end
        draft.seconds=a;draft.repeatSeconds=b
        local r,err=M.Save(ns.db,draft,selected)
        if not r then statusText:SetText(err);return end
        ns.Changed(r.id);selectRule(r);statusText:SetText("Saved. Changes are active.")
    end)
    buildPicker(canvas)
    label(canvas,"Notices appear near the center of the screen and fade automatically. Unlock alerts to right-drag them.",16,532,660,"muted","GameFontHighlightSmall")
    local scale=label(canvas,"",706,538,80,"muted")
    local function updateScale() scale:SetText(ns.db.scale.."%");hud:SetScale(ns.db.scale/100);place(hud,ns.db.position) end
    button(canvas,"-",670,530,30,28,function() ns.db.scale=math.max(70,ns.db.scale-10);updateScale() end)
    button(canvas,"+",801,530,30,28,function() ns.db.scale=math.min(150,ns.db.scale+10);updateScale() end)
    label(canvas,"HUD size",706,559,110,"muted","GameFontHighlightSmall")
    scale:SetText(ns.db.scale.."%")
    local hook=wnd.HookScript or wnd.SetScript
    hook(wnd,"OnHide",function() picker:Hide();for _,b in pairs(choices) do if b.CloseMenu then b:CloseMenu() end end;for _,e in pairs(inputs) do e:ClearFocus() end;search:ClearFocus() end)
    hook(wnd,"OnShow",fitCanvas)
    wnd:Hide();UISpecialFrames=UISpecialFrames or {};table.insert(UISpecialFrames,"ForeverNoticesSettings")
    fit();globalRefresh();selectRule(ns.db.rules[1])
end
function ns.OpenSettings()
    buildWindow();if wnd:IsShown() then wnd:Hide() else fit();globalRefresh();wnd:Show();ns.RenderStatus() end
end
local hudRows={}
local NOTICE_W,NOTICE_H,NOTICE_STEP,NOTICE_GAP=430,66,72,6
local NOTICE_HOLD,NOTICE_FADE_IN,NOTICE_FADE_OUT=4.0,0.12,0.6
local notices={}
local noticeIcons={}
local lastPaint=0
local dragging=false
ns.notices=notices
local function noticeIcon(r,aura)
    if aura and aura.icon then return aura.icon end
    local key=(r.name or ""):lower()
    local icon=noticeIcons[key]
    if not icon then
        icon=ns.Auras.Icon and ns.Auras.Icon(r.name) or nil
        if icon then noticeIcons[key]=icon end
    end
    return icon or ICON
end
local function noticeAlpha(t)
    if t<0 then return 0 end
    if t<NOTICE_FADE_IN then return t/NOTICE_FADE_IN end
    if t<=NOTICE_HOLD then return 1 end
    return math.max(0,1-(t-NOTICE_HOLD)/NOTICE_FADE_OUT)
end
local function text(v,fallback)
    if type(v)=="string" and v~="" then return v end
    return fallback
end
local function paintNotices()
    if not hud then return end
    local now=ns.Auras.Read(GetTime) or 0
    lastPaint=now
    local n=math.min(#notices,5)
    for i,row in ipairs(hudRows) do
        local item=notices[i]
        if item then
            local r=item.rule
            local kicker,role,title,body
            if r.mode=="Missing" then
                kicker,role="MISSING","red"
                title=r.name.." is missing"
                body=text(r.message,"This buff is missing.")
            elseif r.mode=="Expiring" then
                kicker,role="EXPIRING SOON","gold"
                title=r.name
                local left=item.aura and item.aura.expiry
                local secs=left and math.max(0,math.ceil(left-now)) or nil
                body=(secs and (secs.."s left. ") or "")..text(r.message,"Refresh this buff soon.")
            else
                kicker,role="ACTIVE","green"
                title=r.name
                body=text(r.message,"This aura is active.")
            end
            row.icon:SetTexture(item.icon or ICON)
            row.kicker:SetText(kicker);paintLabel(row.kicker,role)
            row.title:SetText(title)
            row.body:SetText(body)
            if ctx and ctx.ColorTexture then ctx:ColorTexture(row.accent,roles[role] or role) else row.accent:SetColorTexture(unpack(colors[role] or colors.gold)) end
            row:ClearAllPoints();row:SetPoint("TOPLEFT",hud,"TOPLEFT",0,-(i-1)*NOTICE_STEP)
            row:SetAlpha(noticeAlpha(now-item.shown))
            row:Show()
        else row:Hide() end
    end
    hud:SetSize(NOTICE_W,n>0 and (n*NOTICE_STEP-NOTICE_GAP) or NOTICE_H)
    if n>0 then hud:Show()
    else
        if hud:IsShown() then hud:Hide() end
        if hud.SetScript then hud:SetScript("OnUpdate",nil) end
    end
end
local function tickNotices()
    if not hud then return end
    if #notices==0 then
        if hud:IsShown() then hud:Hide() end
        if hud.SetScript then hud:SetScript("OnUpdate",nil) end
        return
    end
    local now=ns.Auras.Read(GetTime) or 0
    local changed=false
    for i=#notices,1,-1 do
        if now-notices[i].shown>=NOTICE_HOLD+NOTICE_FADE_OUT then table.remove(notices,i);changed=true end
    end
    if #notices==0 then
        if hud:IsShown() then hud:Hide() end
        if hud.SetScript then hud:SetScript("OnUpdate",nil) end
        return
    end
    if changed or now-lastPaint>=0.5 then paintNotices();return end
    for i,row in ipairs(hudRows) do
        local item=notices[i]
        if item then row:SetAlpha(noticeAlpha(now-item.shown)) end
    end
end
function ns.Notify(list)
    if not hud or not list or #list==0 then return end
    local now=ns.Auras.Read(GetTime) or 0
    local wasEmpty=#notices==0
    for _,entry in ipairs(list) do
        local r=entry.rule
        if r then
            local found
            for _,item in ipairs(notices) do
                if item.rule==r or (r.id and item.rule.id==r.id) or (not r.id and not item.rule.id and item.rule.name==r.name and item.rule.mode==r.mode) then found=item;break end
            end
            if found then
                found.rule=r;found.aura=entry.aura;found.shown=now;found.icon=noticeIcon(r,entry.aura)
            else
                if #notices>=5 then table.remove(notices,1) end
                notices[#notices+1]={rule=r,aura=entry.aura,shown=now,icon=noticeIcon(r,entry.aura)}
            end
        end
    end
    if #notices>0 then
        if wasEmpty and not dragging then place(hud,ns.db.position) end
        if hud.SetScript then hud:SetScript("OnUpdate",tickNotices) end
        paintNotices();tickNotices()
    end
end
function ns.RenderHUD() tickNotices() end
function ns.TestHUD()
    ns.Notify({{rule={name="Rallying Cry of the Dragonslayer",mode="Present",message="Preview: notices appear near the center and fade automatically."}}})
end
function ns.ResetHUD() ns.db.position.x=0;ns.db.position.y=40;place(hud,ns.db.position);ns.TestHUD() end
function ns.UpdateHUDMouse()
    if not hud then return end
    hud:EnableMouse(not ns.db.locked)
end
local function setupHUD()
    hud=CreateFrame("Frame",nil,UIParent);hud:SetFrameStrata("DIALOG");hud:SetFrameLevel(100);hud:SetSize(NOTICE_W,NOTICE_H);hud:SetClampedToScreen(true);hud:SetMovable(true)
    hud:SetScale(ns.db.scale/100);place(hud,ns.db.position)
    for i=1,5 do
        local row=CreateFrame("Frame",nil,hud);pos(row,hud,0,(i-1)*NOTICE_STEP,NOTICE_W,NOTICE_H);surface(row,"panel")
        row.accent=row:CreateTexture(nil,"OVERLAY");pos(row.accent,row,0,0,2,NOTICE_H)
        row.icon=row:CreateTexture(nil,"ARTWORK");pos(row.icon,row,12,13,40,40)
        row.kicker=label(row,"",62,5,356,"muted","GameFontHighlightSmall")
        row.title=label(row,"",62,19,356,"gold","GameFontNormal");row.title:SetWordWrap(false)
        row.body=label(row,"",62,40,356,"text","GameFontHighlightSmall");row.body:SetMaxLines(2)
        row:Hide();hudRows[i]=row
    end
    hud:RegisterForDrag("RightButton")
    hud:SetScript("OnDragStart",function() if not ns.db.locked then dragging=true;hud:StartMoving() end end)
    hud:SetScript("OnDragStop",function() dragging=false;hud:StopMovingOrSizing();savePosition(hud,ns.db.position) end)
    tooltip(hud,"ForeverNotices","Right-drag to move the notices when alerts are unlocked. No spells are cast or cancelled.")
    hud:Hide();ns.UpdateHUDMouse()
end
function ns.UpdateMinimap() if minimap then minimap:SetShown(ns.db.minimap) end end
local function placeMinimap()
    if not minimap or not Minimap then return end
    local a=math.rad(ns.db.minimapAngle or 45)
    local x,y=math.cos(a),math.sin(a)
    local shape=ns.Auras.Read(GetMinimapShape)
    if shape=="SQUARE" then local factor=math.max(math.abs(x),math.abs(y));x,y=x/factor,y/factor end
    minimap:ClearAllPoints()
    minimap:SetPoint("CENTER",Minimap,"CENTER",x*(Minimap:GetWidth()/2+4),y*(Minimap:GetHeight()/2+4))
end
local function cursorAngle()
    if type(GetCursorPosition)~="function" then return end
    local cx,cy=GetCursorPosition()
    local x,y=Minimap:GetCenter()
    local scale=Minimap:GetEffectiveScale()
    if not cx or not cy or not x or not y or not scale or scale<=0 then return end
    local dx,dy=cx/scale-x,cy/scale-y
    if dx==0 and dy==0 then return end
    local a
    if math.atan2 then a=math.atan2(dy,dx)
    elseif dx>0 then a=math.atan(dy/dx)
    elseif dx<0 then a=math.atan(dy/dx)+(dy>=0 and math.pi or -math.pi)
    else a=dy>0 and math.pi/2 or -math.pi/2 end
    ns.db.minimapAngle=math.floor(math.deg(a)%360)
    placeMinimap()
end
local function setupMinimap()
    if not Minimap or minimap then return end
    minimap=CreateFrame("Button","ForeverNoticesMinimapButton",Minimap);minimap:SetSize(32,32);minimap:SetFrameLevel(Minimap:GetFrameLevel()+10)
    minimap:SetNormalTexture(ICON);local normal=minimap:GetNormalTexture();if type(normal)=="table" and normal.SetAllPoints then normal:SetAllPoints(minimap) end;minimap:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight","ADD")
    minimap:RegisterForClicks("LeftButtonUp","RightButtonUp");minimap:RegisterForDrag("LeftButton")
    minimap:SetScript("OnMouseDown",function(s) s.dragged=nil end)
    minimap:SetScript("OnDragStart",function(s) s.dragged=true;s:SetScript("OnUpdate",cursorAngle) end)
    minimap:SetScript("OnDragStop",function(s) cursorAngle();s:SetScript("OnUpdate",nil) end)
    minimap:SetScript("OnHide",function(s) s:SetScript("OnUpdate",nil);if GameTooltip and GameTooltip:IsOwned(s) then GameTooltip:Hide() end end)
    minimap:SetScript("OnClick",function(s,mouse)
        if s.dragged then s.dragged=nil;return end
        if mouse=="RightButton" then ns.TestHUD() else ns.OpenSettings() end
    end)
    tooltip(minimap,"ForeverNotices","Left-click: settings. Right-click: preview alert. Left-drag: move icon.")
    if Minimap.HookScript then Minimap:HookScript("OnSizeChanged",placeMinimap) end
    placeMinimap();ns.UpdateMinimap()
end
local function registerSettings()
    if not Settings or type(Settings.RegisterCanvasLayoutCategory)~="function" or type(Settings.RegisterAddOnCategory)~="function" then return end
    local p=CreateFrame("Frame",nil,UIParent);p:Hide()
    label(p,"ForeverNotices",20,20,450,"gold","GameFontNormalLarge")
    label(p,"Configure aura reminders, class presets and HUD preferences.",20,55,450,"text")
    button(p,"Open ForeverNotices",20,90,220,32,function() if wnd and wnd:IsShown() then wnd:Raise() else ns.OpenSettings() end end)
    local ok,category=pcall(Settings.RegisterCanvasLayoutCategory,p,"ForeverNotices")
    if ok and category then pcall(Settings.RegisterAddOnCategory,category) end
end
function ns.InitializeUI()
    if LibForeverUI and LibForeverUI.API_VERSION==1 and type(LibForeverUI.NewContext)=="function" then
        local ok,v=pcall(LibForeverUI.NewContext,LibForeverUI,{style="signature"})
        if ok and type(v)=="table" then
            local ready=true
            for _,method in ipairs({"Window","PanelSurface","Label","ColorText","Button","Checkbox","Input","Dropdown"}) do if type(v[method])~="function" then ready=false end end
            if ready then ctx=v end
        end
    end
    setupHUD();setupMinimap();registerSettings()
    local resize=CreateFrame("Frame"); if pcall(resize.RegisterEvent,resize,"DISPLAY_SIZE_CHANGED") then resize:SetScript("OnEvent",function() if wnd then fit() end;place(hud,ns.db.position) end) end
end


