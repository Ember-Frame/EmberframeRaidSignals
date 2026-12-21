if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
local function safe(v)
    if not issecretvalue or not issecretvalue(v) then return v end
    return nil
end
ns.safe=safe
function ns.readableTable(v)
    v=safe(v)
    if type(v)=="table" and (not canaccesstable or canaccesstable(v)) then return v end
end
-- A denied index lookup is not an empty aura list. Stop trying that path for
-- this encounter, without turning off unit events, timers or direct ID lookups.
function ns.harmfulAt(e,unit,i)
    local api=C_UnitAuras and C_UnitAuras.GetAuraDataByIndex
    local player=unit=="player"
    if not api or (player and e.indexDisabled) or (not player and e.teamBlocked) then return nil,false end
    local ok,raw=pcall(api,unit,i,"HARMFUL")
    if not ok then
        if player then e.indexDisabled=true else e.teamBlocked=true end
        return nil,false
    end
    if issecretvalue and issecretvalue(raw) then return nil,false end
    if raw==nil then return nil,true end
    local a=ns.readableTable(raw)
    return a,a~=nil
end

local Engine={}
Engine.__index=Engine
local function nextTime(t,i)
    if t.times[i] then return t.times[i] end
    if t.period and #t.times>0 then
        local n=#t.times
        local size=t.cycleSize or 1
        if n<size then return end
        local k=i-n-1
        return t.times[n-size+1+k%size]+(math.floor(k/size)+1)*t.period
    end
end
-- Replace only the forecast. Never discard an independent Blizzard timeline event.
local function predict(row,at,lo,hi,kind)
    if not row then return end
    row.times,row.i,row.due,row.offset,row.period={at},1,at,0,nil
    row.early,row.late,row.warned,row.inferred=nil,nil,nil,nil
    row.rangeFrom,row.rangeUntil,row.heldDue=lo,hi,nil
    row.anchorKind=kind
end
-- Fresh readable applications and manual markers are timing anchors, not
-- observed spell casts. Never replace the client's live timeline or count a hit.
-- The druids and bears keep coming after Crystallize, but Debilitate
-- and Lucent Beam stopped in all three observed transitions.
local function clearPlatforms(e)
    predict(e.map[1288490])
    if e.map[1288490] then e.map[1288490].hints=nil end
    predict(e.map[1307882])
end
function ns.minderelAnchor(e,key,t,manual)
    if not e or e.profile.id~=3342 or e.demo or e.lite then return end
    local prism=key==1288558 or key==1288559 or key==1288560
    if not prism and key~=1293889 and key~=1331079 and key~=1289941 then return end
    local function seed(id,delay,period)
        local row=e.map[id]
        if not row or row.liveOnly or row.live or (row.last and t-row.last<4) then return end
        predict(row,t+delay)
        row.period=period
    end
    if prism then
        if e.prismAt and t-e.prismAt<12 then return end
        e.prismAt=t
        seed(1286043,45.45,47.45)
    elseif key==1293889 then
        if e.crystalAt and t-e.crystalAt<12 then return end
        if manual and e.crystalAt then return end
        local restarted=e.crystalAt and t-e.crystalAt>65
        e.crystalAt=t
        if not e.minderelActive or restarted then seed(1289916,10.5,23.1) end
        seed(1293889,e.minderelActive and 45 or 41.4,45)
    elseif key==1289941 then
        -- A hit can trail the launch, so only use it to start a missing cycle.
        local row=e.map[1289916]
        if not row or row.due then return end
        seed(1289916,21,23.1)
    elseif key==1331079 then
        if e.moonAt and t-e.moonAt<12 then return end
        e.moonAt=t
        local row=e.map[1289916]
        -- Moonfire can land just before a Cyclone. Retain the imminent warning.
        -- Re-align a drifting estimate after a long pause, never claim a cast.
        if row and row.due and math.abs(row.due-t)<6 then return end
        if row and row.due and row.due>t+15 and row.due<t+25 then return end
        seed(1289916,20,23.1)
    else return end
    e.minderelActive,e.wake=true,true
    clearPlatforms(e)
    if manual then
    else  end
    return true
end
local function basaltPhase(e,at,second)
    local m=e.map
    e.basaltAt,e.wave,e.curseAt,e.rockAt,e.doubleCurse=nil,nil,nil,nil,nil
    predict(m[1313152],at+(second and 32 or 19.5),at+12,at+(second and 42 or 32))
    predict(m[1291080],at+(second and 41 or 30),at+21,at+(second and 53 or 43))
    predict(m[1291107],at+(second and 50 or 39),at+30,at+(second and 62 or 52))
    predict(m[1291138])
    predict(m[1291139])
end
-- Phase changes only affect local estimates. Blizzard timeline events remain independent.
function ns.stopOrbPhase(e,at)
    if not e.orbStopped then
        e.orbStopped=true
        predict(e.map[1295752])
        predict(e.map[1296873])
        predict(e.map[1296945])
    end
    local portal=e.map[1297971]
    if at and portal and not portal.last then
        predict(portal,at+ns.portalDelay)
        portal.liveOnly=nil
    end
end
function ns.onyTimers(e,stage,t,spell)
    if stage==2 then
        predict(e.map[18500])
        predict(e.map[18435])
        if spell~=1297517 then
            -- 65% to first fireball in the Dec 16 log. A real start overrides this anchor.
            local first=spell==18392 and t or t+29.30
            if spell~=18392 then predict(e.map[18392],first) end
            for key,plan in pairs(ns.onyAir) do
                local row=e.map[key]
                if row and not row.last then
                    predict(row,first+plan.times[1])
                    for i=2,#plan.times do row.times[i]=first+plan.times[i] end
                    row.period=plan.period
                end
            end
        end
    else
        predict(e.map[18392])
        predict(e.map[1298428])
        predict(e.map[1298437])
        predict(e.map[1297517])
        if not spell and e.map[22686] and not e.map[22686].last then predict(e.map[22686],t+14.60) end
    end
end
local amethraxLengths={[1305867]=1.91,[1322304]=1,[1304518]=3,[1305127]=3}
-- A fresh personal Geode Pulse application matched cast completion in the logs.
-- It may align the next forecast, but must never count as a cast or replay the hit.
function ns.pulseApplied(e,t)
    local r=e.map[1305867]
    if not r or r.live or not r.period or (r.last and t-r.last<5) or (r.auraSync and t-r.auraSync<7) then return end
    local at=t-amethraxLengths[1305867]
    for j=math.max(1,r.i-1),r.i+1 do
        local ref=nextTime(r,j)
        if ref and math.abs(at-ref)<=3 then
            local following=nextTime(r,j+1)
            if not following then return end
            r.i,r.offset,r.auraSync=j+1,at-ref,t
            r.due=following+r.offset
            e.auraSyncs=(e.auraSyncs or 0)+1
            return
        end
    end
end
local castDurations={
    [3338]={[1315307]=3},[3343]={["Serrated Barb"]=.5,[1285990]=3,[1293958]=.5},
    [3347]={[1289129]=3,[1280634]=1.5},[3490]={[1292989]=3},
    [3340]={["Rain of Arrows"]=3},[3348]={[1296416]=2,["Unstable Dream"]=5},
    [3339]={[1291019]=3,[1291080]=2,[1291107]=4,[1291138]=4,[1291139]=4},
    [3485]={[1293180]=2},[3487]={[1295752]=3.5},[3345]={[1263086]=2},[3349]={[1269150]=15},
    [3489]={[1308207]=1,[1292327]=2},[3486]={[1302131]=3},
}

-- Separate repeat windows are learned for each phase. A hit never predicts a player's identity.
local function repeatWindow(row,now,phase)
    if row.live then return end
    local prev=row.repeatLast
    if row.repeatPhase~=phase then
        row.repeatPhase=phase
        row.repeatGap,row.repeatOlder,prev=nil,nil,nil
    end
    row.repeatLast=now
    local gap=prev and now-prev
    if not gap or gap<3 then return end
    local recent=row.repeatGap
    local earlier=row.repeatOlder
    row.repeatOlder,row.repeatGap=recent,gap
    if recent and math.abs(gap-recent)<=math.max(1,gap*.12) then
        local eta=now+(gap+recent)*.5
        predict(row,eta,eta-2,eta+2)
    elseif earlier and math.abs(gap-earlier)<=math.max(1,gap*.1) and recent then
        local eta=now+recent
        predict(row,eta,eta-3,eta+3)
    end
end
local function battalion(e,id,now,completion)
    local m=e.map
    local at=now-(completion or 0)
    if id==1291019 then
        basaltPhase(e,at,e.metaSeen or e.basaltSeen)
        e.metaSeen=true
        -- A return depends on phase progress. Wait for the next observed transition.
        predict(m[id])
        return true
    end
    if id~=1313152 and id~=1291080 and id~=1291107 and id~=1291138 and id~=1291139 then return end
    local fresh=not e.basaltAt or now-e.basaltAt>60
    if fresh then
        e.wave,e.rockAt,e.curseAt,e.doubleCurse=nil,nil,nil,nil
        predict(m[1291138])
        predict(m[1291139])
        if id==1313152 then
            e.curseAt=at
            predict(m[1291080],at+10.2,at+5,at+16)
            predict(m[1291107],at+19.5,at+14,at+26)
        else
            predict(m[1313152])
        end
    end
    e.basaltAt,e.basaltSeen=now,true
    if id==1313152 then
        -- Two early curses before the first throw identify a different opening.
        -- Update only an existing estimate. A missing throw must not reopen it.
        local gap=e.curseAt and at-e.curseAt
        if gap and gap>=10 and gap<=16 and not e.wave and not e.rockAt and not e.doubleCurse then
            e.doubleCurse=true
            local rock=m[1291080]
            if rock and rock.due and rock.rangeUntil and at<=rock.rangeUntil then
                predict(rock,at+2,rock.rangeFrom,math.max(rock.rangeUntil,at+4.5))
            end
        elseif e.doubleCurse and e.rockAt and not e.wave and gap>=20 and gap<=27 then
            -- A third curse can delay the first wave. Keep the end of the
            -- window intact for clients that only report cast completion.
            local wave=m[1291107]
            if wave and wave.due and at>=wave.due+1.5 and wave.rangeUntil and at+2.5<=wave.rangeUntil then
                predict(wave,at+1.5,wave.rangeFrom,wave.rangeUntil)
            end
        end
        predict(m[id],at+14.5,at+10,at+25)
    elseif id==1291080 then
        if not e.wave and not e.rockAt then
            local afterRock=at+9.2
            local expected=e.curseAt and (e.curseAt+20+afterRock)/2 or afterRock
            predict(m[1291107],math.max(afterRock-4,math.min(afterRock+2,expected)),at+4,at+17)
        end
        e.rockAt=at
        predict(m[id],at+17,at+15,at+27)
    else
        e.wave=id
        predict(m[1291107])
        predict(m[1291138])
        predict(m[1291139])
        if id==1291107 then predict(m[1291138],at+28,at+25,at+33)
        elseif id==1291138 then predict(m[1291139],at+27,at+25,at+31) end
        -- Allow for both the last throw's recovery and the wave finishing.
        local rock=e.rockAt or at-10
        local nextRock=math.max(at+7.3,rock+17.6)
        predict(m[1291080],nextRock,math.max(at+6,rock+15),nextRock+6)
    end
    return true
end
function ns.new(id,role,history,db)
    local profile=ns.encounters[id]
    if not profile then return end
    id=profile.id
    -- The fresh local plans must not merge with old absolute timers for variable phases.
    if profile.liveOnly or id==3338 or id==3343 or id==3347 or id==3348 or id==3349 or id==3488 or id==3490 then history=nil end
    local e=setmetatable({profile=profile,db=db,role=role,blocked={},map={},rows={},record={},notices={},cues={},lastCall={}},Engine)
    for _,r in ipairs(profile.rules) do
        if ns.enabled(db,id,r.id) then
        -- Health transitions vary with raid DPS. Retain the actual cast and
        -- Blizzard timeline, but never schedule them by elapsed pull time.
        local liveOnly=profile.liveOnly or (id==3487 and (r.id==1297966 or r.id==1297971))
            or id==3488
            or (id==3490 and (r.id==1285606 or r.id==1292832))
        local plan=not liveOnly and ns.localPlan(id,r.id)
        local prior=not liveOnly and id~=1084 and history and (history[r.id] or history[r.legacy]) or nil
        -- Older Nova samples sometimes counted the other boss as a new wave.
        if id==3485 and plan or id==3342 then prior=nil end
        local times,early,late=ns.schedule(r,prior,plan)

        local row={rule=r,times=times,early=early,late=late,i=1,period=r.period,offset=0,liveOnly=liveOnly or nil}
        if not e.demo then
            ns.timerSetup(row,role)
            if plan then row.period,row.cycleSize=plan.period,plan.size end
        end
        row.due=nextTime(row,1)
        if id==3349 and (r.id==1269904 or r.id==1269603 or r.id==1269045 or r.id==1269047 or r.id==1269150) then predict(row) end
        -- Ravus and Darlissa attack independently. Only the opening pair
        -- has a common window. Do not mix their later intervals or history.
        if r.id==1292465 then
            if role=="TANK" or role=="HEALER" then predict(row,12,10.5,15)
            else predict(row);row.hints={opener={due=13}} end
        end
        -- Phase mechanics never use absolute pull timestamps from older attempts.
        if id==3490 and (r.id==1305053 or r.id==1308915) or id==3486 and r.id==1302496 then predict(row) end
        if not e.demo then
            local at=({[1306794]=33,[1292989]=42,[1331365]=35,[1291019]=32,[1272771]=15,[1288850]=56,[1270498]=40})[r.id]
            if at then row.hints={opener={due=at}} end
        end
        e.map[r.id],e.map[r.title]=row,row
        local variants=ns.castVariants and ns.castVariants[r.id]
        if variants then for _,key in ipairs(variants) do e.map[key]=row end end
        e.rows[#e.rows+1]=row
        else
            e.blocked[r.id],e.blocked[r.title]=true,true
            local variants=ns.castVariants and ns.castVariants[r.id]
            if variants then for _,key in ipairs(variants) do e.blocked[key]=true end end
        end
    end
    for key in pairs(history or {}) do
        if type(key)=="string" and not e.blocked[key] and not e.map[key] and #e.rows<30 then e:learn(key,key,history) end
    end
    return e
end
function Engine:gloomStart(offset,confirmed)
    if self.profile.id~=3338 or self.gloomLocked or self.demo then return end
    if not confirmed then
        if self.gloomWaiting then return end
        self.gloomWaiting=true
        for _,row in ipairs(self.rows) do
            if not row.last then row.due=nil end
        end
        return
    end
    self.gloomWaiting,self.gloomLocked=nil,true
    for _,row in ipairs(self.rows) do
        if not row.last and row.times[1] then
            row.i,row.offset,row.due=1,offset,row.times[1]+offset
            row.missed,row.heldDue=nil,nil
        end
    end
end
function Engine:learn(key,name,history)
    local times=history and history[name] or {}
    local r={id=name,title=name,action="Watch cast"}
    local row={rule=r,times=times,i=1,offset=0,due=times[1]}
    self.rows[#self.rows+1]=row
    self.map[key],self.map[name]=row,row
    return row
end
function Engine:alert(key,msg,priority,now,duration)
    self.notices[key]={text=msg,rank=priority,untilTime=now+duration,at=now}
end
-- A queued aura update from the former target can follow a replacement.
-- Remember at most one retired aura per unit until removal or roster change.
function Engine:retireFix(t,removed)
    local old=self.fixAura
    if not old then return end
    if not removed and old.untilTime>t then
        self.fixRetired=self.fixRetired or {}
        self.fixRetired[old.unit]=old
    end
    if old.unit=="player" then
        local cue=self.cues.Fixate
        self.cues.Fixate=nil
    end
    self.fix,self.fixAura=nil,nil
end
-- Post-transformation casts vary. Forecast only the next interval following
-- a real signal, retaining the native timeline when present.
local function nextChain(e,at,first)
    local row=e.map[1269904]
    if not row or row.liveOnly or row.live and row.live>at+.5 then return end
    local window=first and ns.chainFirst or ns.chainNext
    predict(row,at+window[1],at+window[1],at+window[2])
end
-- The next form invalidates local windows, never a native timeline.
function ns.endLizard(e)
    e.lizard,e.slamUntil=nil,nil
    e.chainNear,e.chainReadAt,e.chainWarned=nil,nil,nil
    predict(e.map[1269904])
    predict(e.map[1269868])
    if e.map[1269868] then e.map[1269868].hints=nil end
    e.slamHintUsed=nil
    if e.call and (e.call.id==1269868 or e.call.id==1268826 or e.call.id==1269904) then e.call=nil end
end
local function wildSignal(e,id,t,success)
    if id==1269150 then
        ns.endLizard(e)
    elseif id==1268774 or id==1268815 or id==1268826 then
        ns.endLizard(e)
        if id==1268826 then
            -- 13 first hits, 6.68–10.37 s after the completed transformation.
            -- We observed no Chain Lightning cast start. Show a window, once.
            local at=success and t or t+3
            e.lizard=at
            if at<130 and e.map[1269868] then e.map[1269868].hints={[1]={at=at,due=at+11}} end
            local chain=e.map[1269904]
            if chain and not chain.live then predict(chain,at+6.5,at+6.5,at+10.55) end
        end
    elseif id==1269868 and not success then
        e.slamUntil=t+3
    elseif id==1269904 then
        e.chainNear,e.chainReadAt=nil,nil
        if e.lizard then predict(e.map[1269904]) end
    end
end
-- Single-use visual hints. Never feed audio, learning or the normal schedule.
local hintSpells={[1292753]=true,[1292989]=true,[1331365]=true,[1291019]=true,[1288850]=true,[1270498]=true,
 [1295752]=true,[1263086]=true,[1290729]=true,[1308915]=true,[1292396]=true,[1288490]=true,[1292465]=true,[1293180]=true,[1294122]=true,[1294189]=true,
 [1269868]=true,[1272758]=true,[1272771]=true,[1306794]=true}
local function hintStart(e,row,id,t,source)
    if not hintSpells[id] or e.demo then return end
    local paired=id==1292465 or id==1293180 or id==1288490
    local key=paired and source or 1
    if paired and not source then row.hints=nil;return end
    if paired then
        local slot=source:match("^boss%d+$")~=nil
        if row.slotSource~=slot then row.hints=nil;row.slotSource=slot end
    end
    local hints=row.hints or {}
    row.hints=hints
    local old=hints[key]
    if old and t-old.at<(id==1294122 and 3 or .5) then return end
    local gap=old and t-old.at or 999
    local h={at=t}
    hints[key]=h
    hints.opener=nil
    if hints.nextWave and hints.nextWave.due<=t+8 then hints.nextWave=nil end
    if paired then
        if id==1288490 and t>40 and t<105 and not e.minderelActive then h.due=t+32.5
            for other,x in pairs(hints) do
                if other~=key and x.due and math.abs(x.due-h.due)<7 then x.due=nil end
            end
        elseif id==1292465 and not (t>=90 and t<108) and (t<50 or gap<16 or gap>22) then
            -- Suppress the common interruption and merge near-simultaneous tank hits.
            h.due=t+12.8
            for other,x in pairs(hints) do
                if other~=key and x.due and math.abs(x.due-h.due)<3 then h.due=nil;break end
            end
        elseif id==1293180 and (t<35 or gap<24) and not (t>=94 and t<105) then h.due=t+20
            for other,x in pairs(hints) do
                if other~=key and x.due and math.abs(x.due-h.due)<2 then h.due=nil;break end
            end
        end
    elseif id==1292753 and t>70 and gap<24 then h.due=t+21
    elseif id==1292989 and t>60 and t<120 then h.due=t+65

    elseif id==1331365 then h.due=t+51.5
    elseif id==1288850 and (gap>40 or gap<19 and not old.second) then
        h.due=t+17.5;h.second=gap<19
    elseif id==1270498 and t<50 then h.due=t+51
    elseif id==1295752 and t>140 and not e.orbStopped then
        if gap>=19 and gap<=24 then h.due=t+34.5
        elseif gap>=30 and gap<=40 then h.due=t+21.5 end
    elseif id==1263086 then
        if t>105 and t<130 then h.due=t+33
        elseif t>40 and t<55 then h.due=118
        elseif t>145 and t<160 then h.due=t+32 end
    elseif id==1290729 and t>230 and t<290 then
        local meta=e.map[1291019]
        if meta then meta.hints={opener={due=t+19}} end
    elseif id==1308915 and gap>22 and gap<29 then h.due=t+25.5
    elseif id==1292396 and t>75 then h.due=t+30.5
    elseif id==1294122 then
        if gap>18 then
            h.due=t+5;h.wave=t;h.shot=1
        elseif old.wave and gap<=8 and t-old.wave<12 and (t>45 or old.shot<2) then
            h.due=t+5;h.wave=old.wave;h.shot=old.shot+1
        end
    elseif id==1294189 and gap>22 then
        h.due=t+14.6
        if t>135 and t<215 then
            hints.nextWave=t<180 and {due=t+60} or nil
            local arrow=e.map[1294122]
            if arrow then
                arrow.hints=arrow.hints or {}
                arrow.hints.nextWave={due=t+60}
            end
        else hints.nextWave=nil end
    elseif id==1269868 and e.lizard and not e.slamHintUsed then
        e.slamHintUsed=true;h.due=t+10
    elseif id==1272758 and (t<40 or t>100) then h.due=t+11
    elseif id==1272771 and (t<25 or t>100) then h.due=t+18
    elseif id==1306794 and t<50 then h.due=t+34
    end
end
local function nextHint(e,row,t)
    if not row.hints or row.paused or row.canceledDue or row.heldDue then return end
    if row.rule.id==1295752 and e.orbStopped then row.hints=nil;return end
    local best
    for _,h in pairs(row.hints) do
        if h.due and h.due>=t and h.due-t<=5 and (not best or h.due<best) then best=h.due end
    end
    return best
end
function Engine:observe(id,name,now,success,distinct,source)
    id,name=safe(id),safe(name)
    local row=self.map[id] or self.map[name]
    if not row then return end
    local r=row.rule
    -- These instant variants report an effect, never a new cast start.
    if (self.profile.id==3348 and id==1270262) or (self.profile.id==3340 and id==1272606) then success=true end
    if self.profile.id==3348 and r.id=="Unstable Dream" and success and row.last and now-row.last<5.7 then return end
    if not success and id==r.id then hintStart(self,row,id,now,source) end
    -- The second Nova starts up to 8.94s later. The paired completion can
    -- lag by almost 11s, the earliest new wave was more than 17s later.
    if r.id==1293180 and self.profile.id==3485 and row.last and now-row.last<12 then return end
    -- Advance echoes continue for 8.3s. Keep the first visible signal
    -- even when the primary cast is hidden. Do not shift the wave on echoes.
    if r.id==1296945 and row.last and now-row.last<10 then return end
    -- Open Portal lasts five seconds even when the client hides the end time.
    if r.id==1297971 and success and row.last and now-row.last<5.7 then return end
    -- Ancient of Decay: overlapping mushrooms finish five seconds after
    -- their starts. A completion must not advance the next explosion timer.
    if success and r.id==1315458 and self.profile.id==3344 then return end
    -- Each observed Squall anchors its own Smash, even after a delayed opener.
    if r.id==1302882 and self.map[1304936] and (not row.anchor or now-row.anchor>20) then
        row.anchor=now
        local smash=self.map[1304936]
        predict(smash,now+10)
        smash.period,smash.linked,smash.linkUntil=ns.raidLogTimes[1304936].period,true,now+11
    end
    if self.profile.id==3349 and not self.demo then
        if r.id==1269047 and self.stage==3 then return end
        if r.id==1269150 and self.wildAt then return end
        if (self.stage==3 or self.wildAt) and (r.id==1268774 or r.id==1268815 or r.id==1268826 or r.id==1269868) then return end
        -- A completion on its own cannot give advance notice of a stun.
        if r.id==1269868 and success then return end
    end
    local durations=success and castDurations[self.profile.id]
    local completion=durations and durations[r.id]
    if self.profile.id==3338 and not self.gloomLocked and row.times[1] then
        local shift=now-(completion or 0)-row.times[1]
        if math.abs(shift)<5 then self:gloomStart(0,true)
        elseif self.gloomWaiting and shift>=20 and shift<=60 then
            self:gloomStart(shift,true)
        end
    end
    -- A four-second wave can finish just outside the usual duplicate guard
    -- when the client hid its original end time.
    if r.id==1308207 then
        -- Separate duplicate unit tokens from a distinct, rapid recast. A
        -- completion after a seen start belongs to that cast even if delayed.
        local guard=success and row.fixStart and not distinct and 1.6 or .35
        if row.last and now-row.last<guard then return end
        row.fixStart=not success
    elseif r.id==18392 and self.profile.id==1084 then
        if row.last and now-row.last<(success and 3.8 or 1.5) then return end
    elseif row.last and now-row.last<(completion==4 and 5 or 4) then return end
    local quietRepeat=success and r.tactic and ns.startAdvice[r.id] or false
    if self.profile.id==3349 and not self.demo then wildSignal(self,r.id,now,success) end
    if r.id==1315458 and self.profile.id==3344 then
        -- Keep real starts for timing, but only prompt once per mushroom wave.
        quietRepeat=row.promptAt and now-row.promptAt<14
        if not quietRepeat then row.promptAt=now end
    end
    self.lastRead=now
    if self.profile.id==3489 and r.id==1292327 and not success and self.role~="DAMAGER" and not self.demo then
        self.pierceAt=now
    end
    ns.logCast(self,row,now)
    local previous=row.last
    row.missed,row.heldDue=nil,nil
    row.last=now
    row.tell=nil
    if r.id==1292465 then
        local hits=self.record[r.id] or {}
        self.record[r.id]=hits
        if #hits<64 then hits[#hits+1]=math.floor(now*10+.5)/10 end
        if row.live and row.live<=now+3 then row.live,row.event=nil,nil end
        predict(row)
        return
    end
    -- Do not call a frontal after the actual damage has landed.
    -- A completion alone cannot give useful warning for Infernal Slash.
    -- Keep it in the pull record without prompting movement after the hit.
    if success and (r.id==1289916 or r.id==1288490 or r.id==1295687 or (completion and (r.id==1292327 or r.id==1302131 or
        r.id==1296416 or r.id=="Rain of Arrows" or r.id=="Unstable Dream"))) then quietRepeat=true end
    if not quietRepeat and ns.calls[r.id] and not (r.id==1293180 and success) and not (r.id==1269150 and (success or self.stage==3))
        and not (success and (r.id==1315237 or r.id==1258572 or r.id==1322304 or ns.calls[r.id][1]=="stop")) then
        if not self.pending or self.pending.id~=1269868 or now-self.pending.at>=1 then
            self.pending={id=r.id,at=now}
        end
    end
    if not self.demo and self.profile.id~=1084 and row.timerVoice
        and not quietRepeat and not ns.calls[r.id] and (not success or r.id==1297966 or r.id==1298801 or r.id==1302496 or r.id==1293400)
        and (not row.timerAt or now-row.timerAt>5) and (not row.lastNotice or now-row.lastNotice>5) then
        self.castVoice=row
    end
    if row.live and row.live<=now+3 then row.live,row.event=nil,nil end
    if self.profile.id==3342 then
        -- Phase two has no fixed pull time. Seed only after a readable phase event.
        local function repeatAfter(id,delay,period)
            local nextRow=self.map[id]
            if not nextRow then return end
            predict(nextRow,now+delay)
            nextRow.period=period
        end
        if r.id==1293889 then
            if not self.minderelActive then
                repeatAfter(1331079,10,23)
                repeatAfter(1289916,10.5,23)
            end
            repeatAfter(1293889,45,45)
        elseif r.id==1289916 then
            repeatAfter(1289916,success and 21 or 23,23)
        elseif r.id==1286043 then
            repeatAfter(1286043,success and 45.6 or 47.6,47.6)
        elseif r.id==1331079 then
            repeatAfter(1331079,23,23)
        end
        if r.id==1293889 or r.id==1289916 or r.id==1286043 or r.id==1331079 or r.id==1288561 then
            clearPlatforms(self)
            -- Once restored, Ala'ro no longer needs the heal-up reminders.
            if self.role=="HEALER" then
                for _,wave in ipairs({"Claw wave","Talon wave"}) do
                    local w=self.map[wave]
                    if w then
                        w.timerVoice=ns.tacticVoices[wave][1]
                        w.timerText=w.rule.action
                        w.timerEstimate="~ "..w.timerText
                    end
                end
            end
            self.minderelActive=true
        end
    end
    if #row.times==0 and row.period then row.times={now} end
    local rec=self.record[r.id] or {}
    -- Bounded live inference only for otherwise unscheduled casts with a stable rhythm.
    if not self.profile.liveOnly and not row.liveOnly and self.profile.id~=1084 and r.id~=1305053 and r.id~=1308915 and not self.demo and not row.period and (#row.times==0 or row.inferred or
            (not row.rangeFrom and row.i>=#row.times and self.profile.id~=3490
            and self.profile.id~=3339 and self.profile.id~=3349 and self.profile.id~=3487)) and #rec>=3 and #rec<64
        and self.profile.id~=3349 and r.id~=1292989 and not row.live and not self.basaltAt and r.id~=1308207 and r.id~=1291107 and r.id~=1291138 and r.id~=1291139 then
        local n=#rec
        local a,b,c=now-rec[n],rec[n]-rec[n-1],rec[n-1]-rec[n-2]
        local lo,hi=math.min(a,b,c),math.max(a,b,c)
        local stable=lo>=6 and hi<=90 and hi-lo<=math.min(1.5,lo*.08)
        if stable or row.inferred or #row.times==0 then
            row.due,row.times,row.i,row.offset,row.inferred=nil,{},1,0,nil
        end
        if stable then
            row.due=now+a+b+c-lo-hi
            row.times[1],row.inferred,row.warned=row.due,true,nil
        end
    end
    self.record[r.id]=rec
    if #rec<64 then rec[#rec+1]=math.floor(now*10+.5)/10 end
    local msg=r[self.role] or r.action
    if success and r.id==1258572 then msg="Breath landed" end
    if not quietRepeat then self:alert(r.id,r.title.."  /  "..msg,2,now,2.4) end
    if self.profile.id==3342 then
        if r.id==1288490 and not self.minderelActive then
            -- The two huntresses can fire together. Keep the next pair scheduled.
            while row.due and row.due<=now+8 do
                row.i=row.i+1;row.due=nextTime(row,row.i)
            end
        end
        return
    end
    if self.profile.id==3485 and (r.id==1292397 or r.id==1292375) then
        local bomb,charm=self.map[1292397],self.map[1292375]
        if bomb and charm and bomb.last and charm.last and math.abs(bomb.last-charm.last)<=1 then
            -- Merge the raid instruction only. Personal aura cues remain independent.
            local text="BOMBS OUT • ROOT OR STUN CHARMED ALLIES"
            if self.call and self.call.id==1292375 and self.call.at>=charm.last then
                self.call.text=text
            elseif self.pending and self.pending.id==1292375 then
                self.pending.combined=text
            end
        end
    end
    if self.profile.id==3485 and r.id==1293180 then
        -- end of a two second cast, not the beginning of the next timer.
        if completion then now=now-completion end
        if row.due and math.abs(now-row.due)>9 and row.i>1 then
            local prev=nextTime(row,row.i-1)
            if prev and math.abs(now-prev-row.offset)>9 then
                -- Only the trailing boss may have been readable. Keep the forecast.
                return
            end
        end
    end
    if self.profile.id==3487 and (r.id==1297966 or r.id==1297971) then
        ns.stopOrbPhase(self,r.id==1297966 and now or nil)
    end
    if r.id==1295752 and not success and self.profile.id==3487 then
        -- Reuse the player's aura. Never infer vulnerability from a previous orb.
        local vulnerability=self.profile.personal[1298674]
        local cue=vulnerability and self.cues[vulnerability.title]
        if cue and cue.untilTime>now and now-cue.at>=ns.popupSeconds then
            cue.remindAt,cue.spoken=now,nil
        end
    end
    if self.profile.id==3487 then
        if r.id==1297966 or r.id==1297971 then predict(row);return end
        if self.orbStopped then return end
        -- A finish-only signal still belongs to the original pair.
        if completion then now=now-completion end
    end
    if self.profile.id==3486 and r.id==1302496 then
        -- Three logged post-resurgence summons occurred 60.8, 60.8 and 60.5s later.
        self.resurgenceAt=now
        predict(self.map[1298801],now+ns.totemDelay)
    end

    if self.profile.id==3348 and r.id==1296416 and not self.demo and not success then
        predict(row,now+16.5,now+14,now+19)
        return
    end
    if self.profile.id==3490 then
        if r.id==1285606 or r.id==1292832 then
            self.barrageCount=nil
            self.shadowStage=r.id
            for _,key in ipairs({1305053,1308915,1292753,1292396}) do predict(self.map[key]);if self.map[key] then self.map[key].hints=nil end end
        elseif r.id==1292989 and self.shadowStage~=1285606 and self.shadowStage~=1292832 then
            local at=now-(completion or 0)
            self.barrageCount=0
            self.shadowStage=at
            predict(row)
            for spell,window in pairs(ns.shadowWindows) do
                local follow=self.map[spell]
                if follow and not follow.live then
                    predict(follow,at+window[1],at+window[2],at+window[3])
                end
            end
        end
        if r.id==1305053 then
            if not self.demo and not success and self.barrageCount then
                self.barrageCount=self.barrageCount+1
                if self.barrageCount==1 or (self.barrageCount==2 and previous and now-previous<8) then
                    predict(row,now+6.05)
                    return
                end
            end
            predict(row)
            return
        elseif r.id==1308915 then
            if not self.demo and not success and (not previous or now-previous>32) then
                predict(row,now+25.5,now+24,now+28)
            else
                repeatWindow(row,now,self.shadowStage or 0)
            end
            return
        elseif r.id==1292753 and not self.demo and not success and now>60
            and (not previous or now-previous>30) then
            predict(row,now+21,now+20,now+22)
            return
        end
    end
    if row.inferred then return end

    -- Shift the remaining opening casts by the observed difference, never by a preset from another raid.
    if self.profile.id==3341 and not self.opener and not success and now<16 and (r.id==1271351 or r.id==1270650) then
        self.opener=r.id
        local drift=row.times[1] and now-row.times[1]
        if drift and math.abs(drift)<8 then
            for _,key in ipairs({1271351,1270650,1286114}) do
                local v=self.map[key]
                if v and not v.last and not v.live and v.times[1] and v.times[1]+drift>now then
                    v.offset=drift;v.due=v.times[1]+drift
                end
            end
        end
    end
    if not self.demo then
        if r.id==1308207 then
            -- A readable aura can precede a completion-only event in the same frame.
            local f=self.fixAura
            if success and f and now-f.received<=.3 and (not f.ends or math.abs(f.ends-now-20)<.5) then
                predict(row,f.ends or now+20)
            else
                self:retireFix(now)
                predict(row,now+(success and 20 or 21))
            end
            row.period=ns.raidLogTimes[1308207].period
            return
        end
        if self.profile.id==3339 and self.db and battalion(self,r.id,now,completion) then return end

        if self.profile.id==3349 and r.id==1269904 and (self.wildAt or self.stage==3) then
            nextChain(self,now,false)
            return
        end
        if self.profile.id==3349 and r.id==1269150 then
            self.wildAt=now-(completion or 0)
            nextChain(self,self.wildAt+15,true)
            predict(self.map[1269624]);predict(row)
            return
        end
        if r.id==1269624 or r.id==1315237 then
            repeatWindow(row,now-(completion or 0),self.wildAt or 0)
            if row.rangeFrom and row.due and row.due>now then return end
        end
    end
    if self.profile.id==3484 and success and not self.demo and row.period then
        -- Only a completion was available. Re-anchor the next forecast at
        -- the logged start time, never add the cast time to every cycle.
        now=now-(amethraxLengths[r.id] or 0)
    end
    -- After a readable start, re-anchor at that cast, not the ordinal in a
    -- different kill. A success-only event includes the cast duration.
    if not self.demo and ((r.id==1292327 and self.profile.id==3489) or (r.id==1302131 and self.profile.id==3486)) then
        local at=now-(completion or 0)
        local interval=ns.raidLogTimes[r.id].period
        row.times,row.period,row.i,row.offset={at},interval,2,0
        row.due,row.warned,row.early,row.late=at+interval,nil,nil,nil
        return
    end
    if r.id==1292328 and self.profile.id==3489 and not self.demo then
        row.times,row.period,row.i,row.offset={now},ns.raidLogTimes[1292328].period,2,0
        row.due,row.warned=now+row.period,nil
        row.early,row.late=nil,nil
        return
    end
    if r.id==1258572 or r.id==1302882 or r.id==1304936 then
        -- Anchor the next interval to the observed cast, not the pull clock.
        local interval=r.id==1258572 and 18.2 or ns.raidLogTimes[r.id].period
        row.times,row.period,row.i,row.offset={now},interval,2,0
        row.due,row.warned,row.linked=now+interval,nil,nil
        if r.id==1304936 and success then row.times[1],row.due=now-1,now+interval-1 end
        row.lateWindow=nil
        return
    end
    if completion and (self.profile.id==3340 or self.profile.id==3348 or self.profile.id==3338
        or self.profile.id==3343 or self.profile.id==3347) then now=now-completion end
    -- Match the closest expected occurrence even after a skipped or late cast.
    local j=math.max(1,row.i-1)
    while j<200 and nextTime(row,j+1) and math.abs(nextTime(row,j+1)+row.offset-now)<math.abs(nextTime(row,j)+row.offset-now) do j=j+1 end
    local ref=nextTime(row,j)
    if ref then
        if self.profile.id==3485 and r.id==1293180 then
            -- Do not let a lone signal from the second caster shift all later warnings.
            row.offset=math.max(-2,math.min(2,now-ref))
        else row.offset=now-ref end
        row.i=j+1
        local t=nextTime(row,row.i)
        row.due=t and t+row.offset
    end
end
ns.popupSeconds=2.5
function Engine:personal(id,name,now,left,icon,instance)
    instance=safe(instance)
    id,name=safe(id),safe(name)
    local p=self.profile.personal
    id=ns.aliases[id] or id
    local key=p[id] and id or name
    local rule=p[key]
    if rule and not ns.enabled(self.db,self.profile.id,"me:"..key) then return end
    if not rule then return end
    local v=self.cues[rule.title]
    if not v or (instance and v.instance and instance~=v.instance and v.seen~=now) then
        v={at=now}
        if rule.ground then self.hazards=(self.hazards or 0)+1 end
        self.cues[rule.title]=v
    end
    v.instance,v.seen=instance or v.instance,now
    v.rule,v.id,v.icon,v.untilTime=rule,key,safe(icon),now+(left or 1)
    v.level=v.doubleBleed and 10 or rule.priority or (rule.ground and 8 or 5)
    return v
end
function Engine:personalView(now)
    local active={}
    for title,v in pairs(self.cues) do
        if v.untilTime<=now then self.cues[title]=nil
        elseif not v.merged and (v.rule.ground or now-(v.remindAt or v.at)<ns.popupSeconds) then active[#active+1]=v end
    end
    table.sort(active,function(a,b)
        if a.level~=b.level then return a.level>b.level end
        if a.at==b.at then return a.rule.title<b.rule.title end
        return a.at<b.at
    end)
    return active
end
function Engine:view(now)
    local upcoming={}
    local window
    for _,row in ipairs(self.rows) do
        local span=0
        if row.heldDue and not row.live and row.period then
            row.due,row.heldDue,row.missed=row.heldDue,nil,nil
        end
        if row.linkUntil and now>row.linkUntil then row.linked,row.linkUntil=nil,nil end
        if row.rule.id==1258572 and row.last and not row.live and not row.lateWindow
            and now-row.last>=24 and now-row.last<30 then
            row.lateWindow=true
            row.times,row.i,row.due,row.warned={row.last+30},1,row.last+30,nil
        end
        if row.rangeUntil and row.due then
            span=row.rangeUntil-row.due
        elseif not row.last and not row.linked and row.due then
            local latest=row.late and row.late[row.i]
            span=latest and math.max(0,latest-row.due) or row.rule.window or 0
        end
        -- A broad uncertainty window must never cover the next scheduled cast.
        if span>0 and row.timerVoice and not row.rangeFrom and row.due then
            local following=nextTime(row,row.i+1)
            if following then span=math.max(0,math.min(span,following+row.offset-row.due-row.timerLead-.5)) end
        end
        while row.due and row.due<now-math.max(1,span) do
            -- A live timeline supersedes stale estimates. Hidden unit events alone
            -- do not cancel the recurring schedule. Phase resets still clear it.
            if row.live and row.period and not row.rangeFrom and not self.demo and ns.raidTimingGuard(self.profile.id) then
                row.missed=(row.missed or 0)+1
                if row.missed>=2 then row.heldDue,row.due=row.due,nil;break end
            end
            row.i=row.i+1
            local t=nextTime(row,row.i)
            row.due=t and t+row.offset
            if row.rangeFrom and row.due and row.rule.id==1269624 then
                span=row.period and 3.4 or row.due<80 and 4 or 8
                row.rangeFrom,row.rangeUntil=row.due-(row.period and 3.1 or span),row.due+span
            end
        end
        if row.live and row.live<now then row.live,row.event=nil,nil end
        local tell=row.tell and row.tell>=now and row.tell
        local predicted=not row.paused and row.due~=row.canceledDue and row.due or nil
        if not self.demo and self.profile.id==1084 and row.rule.id==1297517 and self.stage~=2 then
            predicted=nil
        end
        row.hint=not (row.live or tell or predicted) and nextHint(self,row,now) or nil
        row.when=row.live or tell or predicted or row.hint
        row.open=nil
        row.windowed=row.rangeFrom and predicted and not row.live and not tell
        if row.windowed then
            row.open=now>=row.rangeFrom
            row.when=row.open and row.rangeUntil or row.rangeFrom
            if row.open and (not window or window.due<row.due) then window=row end
        elseif not row.live and row.when and row.when<now and row.when+span>=now then
            row.open=true
            row.when=row.when+span
            if not window or window.due<row.due then window=row end
        end
        if row.when and row.when>=now then upcoming[#upcoming+1]=row end
    end
    table.sort(upcoming,function(a,b) return a.when<b.when end)
    local best
    for k,v in pairs(self.notices) do
        if v.untilTime<=now then self.notices[k]=nil
        elseif not best or v.rank>best.rank or (v.rank==best.rank and v.at>best.at) then best=v end
    end
    local rank=best and best.rank or 0
    local text=best and best.text
    local first
    for _,v in ipairs(upcoming) do if not v.hint then first=v;break end end
    if rank==0 and first and not first.open and not first.windowed and first.when-now<=4 then
        local r=first.rule
        text=(first.live and not first.approx and "" or "~ ")..r.title.."  /  "..(r[self.role] or r.action)
        rank=1
    elseif rank==0 and window and now-(window.rangeFrom or window.due)<3 then
        text="~ Watch for "..window.rule.title
        rank=1
    end
    return upcoming,text or self.profile.role[self.role] or self.profile.role.DAMAGER,rank
end

ns.kickRanks={[1269546]=3,[1280634]=3,[1331365]=3}
function ns.bossName(id)
    local p=ns.encounters[id]
    return p and p.name
end
