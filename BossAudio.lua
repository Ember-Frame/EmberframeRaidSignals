if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
local safe=ns.safe
local owned,cache,writeBlocked={},nil,false
local state={status="not prepared"}
local function unlocked()
    if InCombatLockdown() then return false end
    local k=Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Encounter
    local f=C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive
    return not (k and f) or safe(f(k))==false
end

-- A slot is global to the UI. Never replace another addon's choice, including
-- changes made after we registered. Only count files that WoW returns to us.
local function current(api,id,trigger)
    local ok,v=pcall(api.GetEventSound,id,trigger)
    if not ok or (issecretvalue and issecretvalue(v)) then return false end
    if v==nil then return true end
    local info=ns.readableTable(v)
    local file=info and safe(info.file)
    return type(file)=="string" or type(file)=="number",file
end
local function release(api,id,slot)
    local ok,file=current(api,id,slot.trigger)
    if not ok then return false end
    if file==slot.file then
        if not pcall(api.SetEventSound,id,slot.trigger,nil) then return false end
        ok,file=current(api,id,slot.trigger)
        if not ok or file==slot.file then return false end
    end
    owned[id]=nil
    return true
end
local function attach(api,id,slot)
    local old=owned[id]
    if old and (old.trigger~=slot.trigger or old.file~=slot.file) then
        if not release(api,id,old) then return "failed" end
    end
    local ok,file=current(api,id,slot.trigger)
    if not ok then return "unreadable" end
    if owned[id] and file==slot.file then return "ready" end
    owned[id]=nil
    if file then return "occupied" end
    if writeBlocked then return "blocked" end
    if not pcall(api.SetEventSound,id,slot.trigger,{file=slot.file,channel="Master"}) then
        writeBlocked=true
        return "blocked"
    end
    owned[id]=slot
    ok,file=current(api,id,slot.trigger)
    if ok and file==slot.file then return "ready" end
    return "unverified"
end
local function selectTrigger(voice)
    local t=Enum.EncounterEventSoundTrigger
    -- One phase per event. Never infer a personal target from a raid warning.
    if voice=="adds" or voice=="switchnow" then return t.OnTimelineEventFinished,"finish" end
    if voice:sub(-4)=="soon" or voice=="away" or voice=="front" then
        return t.OnTimelineEventHighlight,"highlight"
    end
    return t.OnTextWarningShown,"text"
end
local function configure(s,api)
    local desired={}
    for spell,r in pairs(s.rules) do
        if cache[spell] and r.file and r.trigger then
            local verified=true
            for _,id in ipairs(cache[spell]) do
                desired[id]=r
                local result=attach(api,id,r)
                if result=="ready" then s.ready=s.ready+1
                else
                    verified=false
                    if result=="occupied" then s.busy=s.busy+1 else s.failed=s.failed+1 end
                end
            end
            -- One spell can have several records. A single success does
            -- not allow silencing the local fallback for the other records.
            if verified then s.registered[spell]=r.phase end
        end
    end
    for id,slot in pairs(owned) do
        if not desired[id] and not release(api,id,slot) then s.failed=s.failed+1 end
    end
    s.status=writeBlocked and "writes blocked" or s.failed>0 and "partial" or s.ready>0 and "configured" or "no free matches"
end
local function prepare(db,s)
    local api=C_EncounterEvents
    if not (api and api.GetEventList and api.GetEventInfo and api.GetEventSound and api.SetEventSound
        and Enum and Enum.EncounterEventSoundTrigger) then s.status="API unavailable";return end
    if not unlocked() then s.status="restricted";return end
    local instance=db and GetInstanceInfo and safe(select(8,GetInstanceInfo()))
    if not db or not db.enabled or db.bossEvents==false or db.raids==false or db.audio=="off"
        or db.guideMode=="lite" or (instance~=249 and instance~=2981 and instance~=3052) then
        s.status=db and db.bossEvents==false and "disabled" or "inactive"
        for id,slot in pairs(owned) do if not release(api,id,slot) then s.failed=s.failed+1 end end
        return
    end
    s.instance=instance
    local role=ns.audioRole()
    for enc,p in pairs(ns.encounters) do
        if ns.raidInstance(enc)==instance then
            for _,rule in ipairs(p.rules) do
                if ns.enabled(db,enc,rule.id) then
                    local row={rule=rule}
                    ns.timerSetup(row,role)
                    if row.timerVoice then
                        local trigger,phase=selectTrigger(row.triggerVoice or row.timerVoice)
                        local slot={trigger=trigger,phase=phase,file=ns.raidClip(db,row.timerVoice)}
                        if type(rule.id)=="number" then s.rules[rule.id]=slot end
                        for _,id in ipairs(ns.castVariants[rule.id] or {}) do s.rules[id]=slot end
                    end
                end
            end
        end
    end
    if cache then configure(s,api);return end
    local ids=ns.readableTable(api.GetEventList())
    if not ids or #ids==0 then s.status="no event list";return end
    local i,records=1,{}
    local function scan()
        if s~=state then return end
        if not unlocked() then s.status="deferred";return end
        local last=math.min(i+47,#ids)
        while i<=last do
            local id=safe(ids[i])
            i=i+1
            if type(id)=="number" and id>0 then
                local info=ns.readableTable(api.GetEventInfo(id))
                local spell=info and safe(info.spellID)
                if type(spell)=="number" and spell>0 and safe(info.enabled)==true then
                    local list=records[spell] or {}
                    list[#list+1]=id
                    records[spell]=list
                end
            end
        end
        if i<=#ids then
            if not (C_Timer and C_Timer.After) then s.status="incomplete";return end
            C_Timer.After(.04,function()
                if not pcall(scan) then s.status="scan failed" end
            end)
        elseif next(records) then
            cache=records
            configure(s,api)
        else s.status="no enabled events" end
    end
    scan()
end
function ns.refreshBossAudio(db)
    if not db or db.bossEvents==false then cache=nil;writeBlocked=false end
    state={status="preparing",rules={},registered={},ready=0,busy=0,failed=0}
    if not pcall(prepare,db,state) then state.status="unavailable" end
end
function ns.startBossAudio(e)
    e.bossAudio={}
    e.eventSlots={}
    for _,row in ipairs(e.rows) do
        if row.timerVoice then

            local id=row.rule.id
            if state.instance==ns.raidInstance(e.profile.id) then
                local phase=state.registered[id]
                e.eventSlots[id]=phase
                for _,other in ipairs(ns.castVariants[id] or {}) do
                    e.eventSlots[other]=state.registered[other]
                    phase=phase or state.registered[other]
                end

            end
        end
    end
end

-- Use the same rule as the sound. A raid event alone never identifies the
-- player. Keep the existing personal, ground and interrupt priorities.
local function caption(e,row,t,phase,eventID)
    local rule=row.rule
    local id=rule.id
    local old=e.call
    if old and old.expires>t and (old.level>3 or old.kickCast or
        (old.caption and old.id==id and (old.phase==phase or old.phase=="finish"))) then return end
    local action=rule[e.role] or rule.action
    local title=rule.title
    if phase=="highlight" then
        title=(row.approx and "~ " or "")..title.." • SOON"
    elseif phase=="finish" then
        local order=ns.addCaptions[id]
        if order then action=order[e.role] or action end
    elseif ns.addCaptions[id] and not rule.tactic then
        action="Watch for adds"
    end
    e.call={text=action,reason=title,id=id,level=3,at=t,expires=t+2.1,
        caption=true,phase=phase,eventID=eventID}
    e.wake=true
end
function ns.bossHighlight(e,row,t)
    row.highlightAt=t
    caption(e,row,t,"highlight",row.event)
end
-- The bar may expire a frame before its final state arrives. Keep the
-- event ID on its existing row. Removal alone does not mean success.
function ns.timelineState(id)
    local read=C_EncounterTimeline and C_EncounterTimeline.GetEventState
    if not read or not (Enum and Enum.EncounterTimelineEventState) then return end
    local ok,value=pcall(read,id)
    if ok then return safe(value) end
end

function ns.bossState(e,row,id,t,removed,state)
    local states=Enum and Enum.EncounterTimelineEventState
    local finished=state~=nil and state==states.Finished
    local paused=state~=nil and state==states.Paused
    local terminal=removed or finished or (state~=nil and state==states.Canceled)
    if not terminal and not paused then return end
    local notify=row.finishEvent==id and finished
    if terminal and row.finishEvent==id then row.finishEvent=nil end
    if row.event==id then
        -- Preserve the event identity on pause, suppress its matching estimate
        -- on cancellation, and leave the next occurrence alone.
        local due=row.live or row.pausedDue
        if terminal and due and row.due and math.abs(row.due-due)<=4 then row.canceledDue=row.due end
        row.paused,row.pausedDue=paused or nil,paused and due or nil
        row.live,row.when,row.deadline,row.number,row.command=nil,nil,nil,nil,nil
        if terminal then row.event=nil end
        if e.call and ((e.call.timer and e.call.id==row.rule.id) or
            (e.call.phase=="highlight" and e.call.eventID==id)) then e.call=nil end
    end
    if notify then
        caption(e,row,t,"finish",id)
    end
end

-- Blizzard may send a readable public tooltip ID even when cast details
-- are unavailable. Do not read names, GUIDs or warning text, or retime casts.
function ns.bossWarning(e,info,t)
    info=ns.readableTable(info)
    local id=info and safe(info.tooltipSpellID)
    if type(id)~="number" or id<=0 then return end
    if safe(info.shouldShowWarning)==false then return end
    local row=e.map[id]
    if not row or not row.timerVoice then return end
    local key=row.rule.id
    if row.warningAt and t-row.warningAt<2.5 then return end
    row.warningAt=t
    caption(e,row,t,"text")
    if safe(info.shouldPlaySound)==false then return end
    if e.eventSlots[id]=="text" then
        return
    end
    if (row.lastNotice and t-row.lastNotice<3) or (e.call and e.call.level>3 and e.call.expires>t)
        or (row.live and row.highlightAt and t-row.highlightAt<6) then return end
    local voice=row.timerVoice
    local direct=voice=="prepare" or voice=="away" or voice=="front"
    ns.sound(e.db,direct and voice or "prepare",3,nil,false,nil,not direct and voice or nil)
end
