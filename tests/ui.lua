-- Headless interaction smoke test. This is not a live client/layout test.
unpack=unpack or table.unpack
local objects,byName={},{}
local Methods={}
local function object(kind,parent)
    local o=setmetatable({kind=kind,parent=parent,shown=true,enabled=true,text="",scripts={},hooks={},width=0,height=0,scale=1},{__index=Methods})
    objects[#objects+1]=o;return o
end
function Methods:SetScript(e,f) self.scripts[e]=f end
function Methods:HookScript(e,f) self.hooks[e]=self.hooks[e] or {}; table.insert(self.hooks[e],f) end
function Methods:Fire(e,...) if self.scripts[e] then self.scripts[e](self,...) end;for _,f in ipairs(self.hooks[e] or {}) do f(self,...) end end
function Methods:SetText(t) self.text=t;if self.kind=="EditBox" then self:Fire("OnTextChanged") end end
function Methods:GetText() return self.text end
function Methods:SetSize(w,h) self.width=w;self.height=h end
function Methods:SetWidth(w) self.width=w end
function Methods:SetHeight(h) self.height=h end
function Methods:GetWidth() return self.width end
function Methods:GetHeight() return self.height end
function Methods:SetScale(s) self.scale=s end
function Methods:GetEffectiveScale() return self.scale end
function Methods:GetCenter() return 500,400 end
function Methods:GetFrameLevel() return 1 end
function Methods:CreateTexture() return object("Texture",self) end
function Methods:CreateFontString() return object("FontString",self) end
function Methods:IsShown() return self.shown end
function Methods:Show() if not self.shown then self.shown=true;self:Fire("OnShow") end end
function Methods:Hide() if self.shown then self.shown=false;self:Fire("OnHide") end end
function Methods:SetShown(v) if v then self:Show() else self:Hide() end end
function Methods:IsEnabled() return self.enabled end
function Methods:SetEnabled(v) if self.enabled~=v then self.enabled=v;self:Fire(v and "OnEnable" or "OnDisable") end end
function Methods:Enable() self:SetEnabled(true) end
function Methods:Disable() self:SetEnabled(false) end
function Methods:SetNormalTexture(v) self.normalTexture=v end
function Methods:GetNormalTexture() return self.normalTexture end
function Methods:SetChecked(v) self.checked=v end
function Methods:GetChecked() return self.checked end
function Methods:Click() if self.enabled then if self.kind=="CheckButton" then self.checked=not self.checked end;self:Fire("OnClick","LeftButton") end end
for _,k in ipairs({"SetPoint","ClearAllPoints","SetColorTexture","SetAllPoints","SetJustifyH","SetTextColor","SetFrameStrata","SetClampedToScreen","SetMovable","EnableMouse","RegisterForDrag","StartMoving","StopMovingOrSizing","SetWordWrap","SetHighlightTexture","EnableMouseWheel","SetAutoFocus","SetMaxLetters","SetFontObject","ClearFocus","SetFrameLevel","SetMaxLines","RegisterForClicks","SetTexture","RegisterEvent","Raise","UnregisterAllEvents","SetTextInsets","SetCursorPosition","SetTexCoord","SetVertexColor","SetShadowColor","SetShadowOffset","SetAlpha","SetAtlas","SetBlendMode"}) do Methods[k]=function() end end
UIParent=object("Root");UIParent:SetSize(1280,720);Minimap=object("Frame");Minimap:SetSize(140,140)
function CreateFrame(kind,name,parent) local o=object(kind,parent);if name then byName[name]=o;_G[name]=o end;return o end
SlashCmdList={};UnitClass=function() return "Hunter","HUNTER" end
UnitExists=function() return true end;UnitIsDeadOrGhost=function() return false end
IsResting=function() return true end;InCombatLockdown=function() return false end
local time=100;GetTime=function() return time end
local enabled=true
C_UnitAuras={GetAuraDataByIndex=function(_,i,filter) if enabled and i==1 and filter=="HELPFUL" then return {name="Rallying Cry of the Dragonslayer",spellId=22888,expirationTime=200,icon=123} end end}
Enum={SpellBookSpellBank={Player=0},SpellBookItemType={Spell=1,Flyout=4}}
C_SpellBook={
    GetNumSpellBookSkillLines=function() return 1 end,
    GetSpellBookSkillLineInfo=function() return {name="Hunter",itemIndexOffset=0,numSpellBookItems=3,shouldHide=false} end,
    GetSpellBookItemInfo=function(slot,bank)
        if bank~=0 then return nil end
        if slot==1 then return {name="Aspect of the Hawk",spellID=13165,itemType=1,iconID=456,isPassive=false}
        elseif slot==2 then return {name="Aimed Shot",spellID=19434,itemType=1,isPassive=true}
        elseif slot==3 then return {name="Pet Flyout",actionID=99,itemType=4} end
    end}
C_Spell={GetSpellInfo=function(v) if v=="Aspect of the Hawk" or v==13165 then return {iconID=456} end end}
local usingLibrary=arg and arg[1]~=nil
if usingLibrary then
    local root=arg[1]
    local libns={}
    for _,f in ipairs({"Core","Skin","Widgets","Controls","Window","List","Layout","Table","Feedback","HostPanel","Composition"}) do
        assert(loadfile(root.."/"..f..".lua"))("LibForeverUI",libns)
    end
end
local ns={}
for _,f in ipairs({"Model","Auras","Core","UI"}) do assert(loadfile("ForeverNotices/"..f..".lua"))("ForeverNotices",ns) end
ns.Initialize();assert(#ns.active==1)
local mini=assert(byName.ForeverNoticesMinimapButton)
assert(mini.normalTexture=="Interface\\AddOns\\ForeverNotices\\ForeverNoticesIcon")
mini:Click();assert(ForeverNoticesSettings:IsShown())
if usingLibrary then assert(ForeverNoticesSettings.Content and ForeverNoticesSettings.FitToScreen) end
local function find(text,kind)
    local function visible(o) return o.shown and (not o.parent or visible(o.parent)) end
    for _,o in ipairs(objects) do
        if o.text==text and o.kind==(kind or "Button") and visible(o) then return o end
        if o.text==text and o.kind=="FontString" and o.parent and o.parent.kind==(kind or "Button") and visible(o) then return o.parent end
    end
    error("Missing control "..text)
end
local function findLast(text,kind)
    local found
    local function visible(o) return o.shown and (not o.parent or visible(o.parent)) end
    for _,o in ipairs(objects) do
        if o.text==text and o.kind==(kind or "Button") and visible(o) then found=o end
        if o.text==text and o.kind=="FontString" and o.parent and o.parent.kind==(kind or "Button") and visible(o) then found=o.parent end
    end
    if not found then error("Missing control "..text) end
    return found
end
local function click(text) find(text):Click() end
click("Save rule");assert(#ns.db.rules==12)
click("+ New rule")
local name,threshold,repeatField,message
for _,o in ipairs(objects) do
    if o.kind=="EditBox" then
        if o.width==253 then name=o elseif o.width==234 then threshold=o elseif o.width==263 then repeatField=o elseif o.width==521 then message=o end
    end
end
assert(name and threshold and repeatField and message)
name:SetText("My Test Aura");threshold:SetText("60");repeatField:SetText("0");message:SetText("Test")
if usingLibrary then click("Missing");click("Expiring") end
click("Save rule");assert(#ns.db.rules==13 and ns.db.rules[13].name=="My Test Aura")
if usingLibrary then assert(ns.db.rules[13].mode=="Expiring") end
click("Delete rule");assert(#ns.db.rules==13);click("Delete rule");assert(#ns.db.rules==12)
ns.Acknowledge(ns.db.rules[1].id);assert(#ns.active==0)
enabled=false;ns.Refresh(true);enabled=true;ns.Refresh(true);assert(#ns.active==1)
click("Preview");click("Reset HUD")
if usingLibrary then mini:Click() else click("Close") end
assert(not ForeverNoticesSettings:IsShown())
mini:Click();assert(ForeverNoticesSettings:IsShown())
-- Drag must save angle and not toggle the window on release.
GetCursorPosition=function() return 600,400 end
mini:Fire("OnMouseDown");mini:Fire("OnDragStart");mini:Fire("OnDragStop")
assert(ns.db.minimapAngle==0)
mini:Click();assert(ForeverNoticesSettings:IsShown())
ns.db.minimap=false;ns.UpdateMinimap();assert(not mini:IsShown())
ns.db.minimap=true;ns.UpdateMinimap();assert(mini:IsShown())
click("+ New rule");click("Active auras");find("Choose an active aura","FontString");findLast("Rallying Cry of the Dragonslayer"):Click();assert(name:GetText()=="Rallying Cry of the Dragonslayer")
-- Spellbook picker selects a known spell, enables a new rule and fires a fading center notice.
click("+ New rule");click("Spellbook");find("Choose a known spell","FontString")
local pickerSearch
for _,o in ipairs(objects) do if o.kind=="EditBox" and o.width==526 then pickerSearch=o end end
assert(pickerSearch)
pickerSearch:SetText("hawk");findLast("Aspect of the Hawk")
pickerSearch:SetText("zzz");find("No matching spells","FontString")
pickerSearch:SetText("aspect");findLast("Aspect of the Hawk"):Click()
assert(name:GetText()=="Aspect of the Hawk")
click("Save rule")
local saved=ns.db.rules[#ns.db.rules]
assert(saved.name=="Aspect of the Hawk" and saved.class=="HUNTER" and saved.enabled and saved.mode=="Missing")
local noticed=false
for _,n in ipairs(ns.notices) do if n.rule.name=="Aspect of the Hawk" then noticed=true end end
assert(noticed,"missing-buff notice was not queued")
find("Aspect of the Hawk is missing","FontString")
time=time+5;ns.RenderHUD();assert(#ns.notices==0,"notices did not expire")
-- Reset HUD returns notices to the center default.
ns.db.position.x=50;ns.db.position.y=120;click("Reset HUD");assert(ns.db.position.x==0 and ns.db.position.y==40)
-- Expiring notice carries the remaining seconds and also fades.
local hudObj,coreFrame
for _,o in ipairs(objects) do
    if o.kind=="Frame" and o.parent==UIParent and o.scripts.OnDragStart and o.scripts.OnDragStop then hudObj=o end
    if o.kind=="Frame" and o.scripts.OnEvent and o.scripts.OnUpdate then coreFrame=o end
end
time=time+10;ns.RenderHUD();assert(#ns.notices==0,"prior notices did not expire")
assert(hudObj and coreFrame and hudObj.scripts.OnUpdate==nil)
ns.Notify({{rule={id=99,name="Demon Armor",mode="Expiring",message=""},aura={expiry=time+20,icon=321}}})
assert(type(hudObj.scripts.OnUpdate)=="function")
find("EXPIRING SOON","FontString");find("20s left. Refresh this buff soon.","FontString")
time=time+5;ns.RenderHUD();assert(#ns.notices==0,"expiring notice did not expire")
assert(hudObj.scripts.OnUpdate==nil)
-- Core refresh loop is idle while monitoring is paused.
local refreshCalls=0
local realRefresh=ns.Refresh
ns.Refresh=function(...) refreshCalls=refreshCalls+1;return realRefresh(...) end
ns.db.enabled=false;coreFrame.scripts.OnUpdate(coreFrame,5);assert(refreshCalls==0)
ns.db.enabled=true;ns.Refresh=realRefresh
-- Unavailable rules show the reason in the list and diagnostics.
local realGet=C_UnitAuras.GetAuraDataByIndex
C_UnitAuras.GetAuraDataByIndex=function() error("restricted") end
local rule1=ns.db.rules[1]
ns.Changed(rule1.id)
assert(ns.results[rule1.id].status=="Unavailable" and ns.results[rule1.id].reason=="Restricted data")
find(rule1.mode.."  /  "..rule1.class.."  /  Unavailable - Restricted data","FontString")
C_UnitAuras.GetAuraDataByIndex=realGet
ns.Changed(rule1.id)
print("PASS: "..(usingLibrary and "real LibForeverUI" or "native fallback").." login, alert, minimap click/drag/hide, settings open/close, editor, active-aura and spellbook pickers, notices, fade, reset and unavailable reasons")

