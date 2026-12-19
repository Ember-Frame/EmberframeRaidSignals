if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
-- Only confirmed personal impacts. Never infer a hazard from an arbitrary DoT.
local areas={
}
for _,p in pairs(ns.encounters) do
    for id,rule in pairs(p.personal or {}) do
        if type(id)=="number" and rule.ground then areas[id]=rule.title end
    end
end
local f,db,player,watching,logAPI
local safe=ns.safe
local function clear()
    if f and ns.personalDisplay then ns.personalDisplay(f) end
    if f then f:Hide();f.hit=nil;f.nextVoice=nil;f.lastImpact=nil end
end
local function show(id,label,action,test,fromAura)
    local now=GetTime()
    local same=f.hit==id and now<f.untilTime and f.test==test
    f.test=test
    f.untilTime=now+2.35
    f:SetAlpha(1)
    if not same then
        f.hit=id
        f.started=now
        f:ClearAllPoints()
        f:SetScale(db.alerts)
        f:SetPoint("CENTER",UIParent,"CENTER",db.ax,db.ay)
        f.command:SetText(ns.L(action))
        f.label=label
        f.reason:SetText(ns.L(label))
        f.icon:SetTexture(C_Spell and C_Spell.GetSpellTexture and ns.safe(C_Spell.GetSpellTexture(id)) or 134400)
        f.content:SetScale(1)
        f:Show()
        if ns.personalDisplay then ns.personalDisplay(f,not test and id) end
    end
    if not f.nextVoice or now>=f.nextVoice then
        ns.sound(db,"siren",8,id,test,fromAura)
        f.nextVoice=now+3.5
    end
end
local function impact(id)
    if not db.enabled or db.personal=="off" or db.hazards==false then return end
    local now=GetTime()
    if UnitIsDeadOrGhost and safe(UnitIsDeadOrGhost("player")) then return end
    local e=ns.hazardEngine()
    if e and not e.demo then
        local p=e.profile
        if not ns.enabled(db,p.id,"me:"..id) then return end
        local rule=p.personal[id]
        if rule and e.cues[rule.title] and f.hit~=id then return end
    end
    if f.lastImpact==id and f.lastTime and now-f.lastTime<.1 then return end
    if f.test then clear() end
    f.lastImpact,f.lastTime=id,now

    show(id,areas[id],"MOVE OUT!")
end
local function read(_,kind,_,source,name,sf,_,dest,_,df,_,id,title,_,miss)
    kind=ns.safe(kind)
    if kind=="SPELL_CAST_START" or kind=="SPELL_CAST_SUCCESS" then
        local e=ns.hazardEngine()
        if e and e.profile.id==1084 and not e.demo then
            local spell=ns.safe(id)
            if spell and e.map[spell] and not pcall(ns.onyLogCast,e,ns.safe(source),spell,kind=="SPELL_CAST_SUCCESS",player and ns.safe(dest)==player) then
                e.unitErrors=(e.unitErrors or 0)+1
            end
        elseif e and not e.demo and not e.lite then
            local spell=ns.safe(id)
            if spell and e.map[spell] and not pcall(ns.raidLogCast,e,ns.safe(source),spell,kind=="SPELL_CAST_SUCCESS") then
                e.unitErrors=(e.unitErrors or 0)+1
            end
        end
        return
    end
    if not player or db.hazards==false or ns.safe(dest)~=player then return end
    id=ns.safe(id)
    if not id or not db.enabled or db.personal=="off" then return end
    if not areas[id] then return end
    if kind=="SPELL_ABSORBED" or kind=="SPELL_DAMAGE" or kind=="SPELL_PERIODIC_DAMAGE" or
       ((kind=="SPELL_MISSED" or kind=="SPELL_PERIODIC_MISSED") and safe(miss)=="ABSORB") then impact(id) end
end

local function readCurrentEvent()
    read(logAPI())
end
local function onLog(_,ev,unit,info)
    if not watching or not logAPI then return end
    if not pcall(readCurrentEvent) then
        f:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED")
        watching=false
        db.lastLiveError="Combat log unavailable. Unit alerts remain active."
    end
end
local function tick(self)
    local now=GetTime()
    if now>=self.untilTime or not db.enabled then clear();return end
    local age=now-self.started
    if age<.25 then
        if db.motion~=false then self.content:SetScale(1+.12*(1-age/.25));self.pulsing=true end
    elseif self.pulsing then self.content:SetScale(1);self.pulsing=nil end
    if self.untilTime-now<.25 then self:SetAlpha((self.untilTime-now)*4) end
end
function ns.watchHazards(settings,active,create,role,boss)
    db=settings
    local kind
    if active and db.enabled and IsInInstance then kind=safe(select(2,IsInInstance())) end
    local personal=db.personal~="off" and db.hazards~=false
    local enabled=kind=="raid" and db.raids~=false and (personal or boss)
    if not enabled then
        if watching then f:UnregisterEvent("COMBAT_LOG_EVENT_UNFILTERED");watching=false end
        clear()
        return
    end
    player=UnitGUID and safe(UnitGUID("player"))
    if watching then return end
    if C_CombatLog and C_CombatLog.IsCombatLogRestricted then
        local ok,blocked=pcall(C_CombatLog.IsCombatLogRestricted)
        if not ok or ns.safe(blocked)~=false then return end
    end
    logAPI=CombatLogGetCurrentEventInfo or (C_CombatLog and C_CombatLog.GetCurrentEventInfo)
    if type(logAPI)~="function" or not player and not boss then return end
    ns.initHazard(create)
    local ok,result=pcall(f.RegisterEvent,f,"COMBAT_LOG_EVENT_UNFILTERED")
    watching=ok and result~=false
    if watching then db.lastLiveError=nil else db.lastLiveError="Combat log registration failed." end
end
function ns.groundMode()
    return watching and "combat log" or "idle"
end
function ns.initHazard(create)
    if f then return end
    f=create(1,true)
    f:SetScript("OnEvent",onLog)
    f:SetScript("OnUpdate",tick)
    f.command:SetTextColor(1,.23,.12)
    f.reason:SetTextColor(1,.9,.65)
    f.content:SetWidth(80+260)
    f.reason:SetWidth(300)
end
function ns.hazardVisible()
    return f and f.hit
end
