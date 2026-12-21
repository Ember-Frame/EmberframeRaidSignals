if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
local safe=ns.safe
-- Never render player names, even if a roster token is temporarily ambiguous.
function ns.unitLabel(unit)
 if unit=="player" or (UnitIsUnit and safe(UnitIsUnit(unit,"player"))==true) then return "YOU" end
 if type(unit)=="string" then
    local n=unit:match("^raid(%d+)$")
    if n then return "Raid "..n end
    n=unit:match("^party(%d+)$")
    if n then return "Party "..n end
 end
 return "Ally"
end
-- Specialization settings stay per character. Never switch during a pull.
local keys={"rotation","opacity","face","motion","palette","snap","personalSound","raidSound","muted","alerts","scale","ax","ay","x","y","audio","role","defensive","personal","countdown","cinema","bx","by","stackX","stackY","cx","cy","ux","uy","hx","hy","ringX","ringY","recap","locked","enabled"}
local function copy(t)
 if type(t)~="table" then return t end
 local r={}
 for k,v in pairs(t) do r[k]=copy(v) end
 return r
end
local function spec()
 local api=C_SpecializationInfo
 if not api or not api.GetActiveSpecGroup then return end
 local slot=safe(api.GetActiveSpecGroup())
 if not slot then return end
 if C_Traits and api.GetCombatConfigIDForSpecGroup then
    local config=safe(api.GetCombatConfigIDForSpecGroup(slot))
    if config and C_Traits.GetConfigInfo and C_Traits.GetGroupDisplayInfoByTreeID and C_Traits.GetGroupCurrencyInfo then
        if C_Traits.ConfigHasStagedChanges and C_Traits.ConfigHasStagedChanges(config) then return end
        local info=C_Traits.GetConfigInfo(config)
        local tree=info and info.treeIDs and info.treeIDs[1]
        local groups=tree and C_Traits.GetGroupDisplayInfoByTreeID(tree)
        if groups and #groups>0 then
            local ids={}
            for _,g in ipairs(groups) do ids[#ids+1]=g.groupID end
            local winner,high=nil,0
            for _,v in ipairs(C_Traits.GetGroupCurrencyInfo(config,ids) or {}) do
                local c=v.currencyInfos and v.currencyInfos[1]
                local n=c and safe(c.spent) or 0
                if n>high then winner,high=v.traitNodeGroupID,n elseif n==high then winner=nil end
            end
            if winner then return "tree"..winner end
        end
    end
 end
 return "slot"..slot
end
function ns.syncProfile(db)
 local ok,id=pcall(spec)
 if not ok or not id or db.currentSpec==id then return end
 db.profiles=db.profiles or {}
 if db.currentSpec then
    local saved={}
    for _,k in ipairs(keys) do saved[k]=copy(db[k]) end
    db.profiles[db.currentSpec]=saved
 end
 db.currentSpec=id
 local saved=db.profiles[id]
 if saved then for _,k in ipairs(keys) do db[k]=copy(saved[k]) end end
 return true
end
local kicks={MAGE={2139},ROGUE={1769,1768,1767,1766},WARRIOR={6554,6552,1672,1671,72},SHAMAN={8042,8044,8045,8046,10412,10413,10414},DRUID={8983,6798,5211},WARLOCK={19647},PALADIN={96231},HUNTER={147362}}
local function ready(list,pet)
 if not list or not C_Spell or not C_Spell.GetSpellCooldown or not C_Spell.IsSpellUsable then return end
 for _,id in ipairs(list) do
    if (pet and IsSpellKnown and safe(IsSpellKnown(id,true))) or
       (not pet and ((IsPlayerSpell and safe(IsPlayerSpell(id))) or (IsSpellKnown and safe(IsSpellKnown(id))))) then
        local cd=safe(C_Spell.GetSpellCooldown(id))
        if cd and safe(cd.duration)==0 and safe(cd.startTime)==0 and safe(cd.isEnabled)==true and safe(C_Spell.IsSpellUsable(id)) then
            return id
        end
    end
 end
end
local function class()
 if UnitClass then local _,id=UnitClass("player");return safe(id) end
end
function ns.readyKick(unit)
 local cls=class()
 local pet=cls=="WARLOCK"
 if pet and (not UnitExists or safe(UnitExists("pet"))~=true or not UnitIsDeadOrGhost or safe(UnitIsDeadOrGhost("pet"))~=false) then return end
 local key=ready(kicks[cls],pet)
 if not key then return end
 if not C_Spell.IsSpellInRange or safe(C_Spell.IsSpellInRange(key,unit))~=true then return end
 return key
end
function ns.kick(e,c,t,call)
 if c.locked~=false or not c.unit or c.mine==false then return end
 local key=ns.readyKick(c.unit)
 local rank=ns.kickRanks[c.id] or 1
 local existing=e.call
 if existing and existing.kickCast==c then return end
 if not key then
    -- A group heads-up isn't an instruction to spend a kick on cooldown.
    if rank>=2 and not c.mine then
        if not existing or existing.expires<=t or existing.level<4 then
            call(e,"prepare",c.name:upper(),4,t,0,c.id)
        end
        local v=e.call
        if v and v.id==c.id and v.level==4 then
            v.reason="Group interrupt  •  "..c.name
            v.deadline,v.expires,v.kickCast,v.liveCast,v.castUnit=c.ends,math.min(c.ends,t+2.35),c,true,c.unit
        end
    end
    return
 end
 local name=C_Spell.GetSpellName and safe(C_Spell.GetSpellName(key))
 local finish=UnitCastingInfo and safe(select(5,UnitCastingInfo("player")))
 if not finish and UnitChannelInfo then finish=safe(select(5,UnitChannelInfo("player"))) end
 local cancel=finish and finish/1000-GetTime()>=c.ends-t-.35
 local msg=cancel and "STOP CASTING" or c.mine and "YOUR KICK" or "INTERRUPT!"
 if existing and existing.kickCast and (existing.kickCast.ends<=t or (existing.rank or 0)<rank) then e.call=nil end
 call(e,cancel and "cancel" or c.mine and "yourkick" or "kick",msg,7,t,0,c.id)
 local v=e.call
 if v and v.id==c.id and v.level==7 and v.at==t then
    v.interrupt,v.kickCast,v.rank,v.castUnit=key,c,rank,c.unit
    v.liveCast,v.deadline=true,c.ends
    v.reason=c.name.."  •  "..(name or "Kick now")
    v.expires=math.min(c.ends,t+2.35)
 end
end
local thresholds={[1315237]=2,[1302609]=10,[1288561]=1}
-- Cache per fight. A tank-stack mechanic only needs aura reads on tanks.
function ns.teamNeeds(e)
 local p=e.profile
 local tankInfo=false
 for id in pairs(p.personal) do
    if thresholds[id] then tankInfo=true end
 end
 e.teamRelevant=tankInfo
 e.teamWatch=tankInfo or (p.id==3489 and e.map[1308207]~=nil)
end
function ns.minderelDelta(e,now,added)
 if not added then return end
 for i=1,#added do
    local a=ns.readableTable(added[i])
    local id=a and safe(a.spellId)
    if id and e.profile.personal[id] and safe(a.isHelpful)~=true then
        local instance=safe(a.auraInstanceID)
        local expires=safe(a.expirationTime)
        if type(instance)=="number" and (type(expires)~="number" or expires<=0 or expires>GetTime()) then
            if e.minderelWatch then ns.minderelAnchor(e,id,now) end
        end
    end
 end
end
local teamAura=ns.harmfulAt
function ns.checkTeam(e,t,call,unitToken,observeFix)
 if not C_UnitAuras or not C_UnitAuras.GetAuraDataByIndex then return end
 if (unitToken=="player" and e.indexDisabled) or (unitToken~="player" and e.teamBlocked) then return end
 local p=e.profile
 if e.teamWatch==false then return end
 local tank=e.role=="TANK"
 if observeFix then
    if UnitIsUnit and safe(UnitIsUnit(unitToken,"player")) then return end
    for i=1,40 do
        local a,readable=teamAura(e,unitToken,i)
        if not readable then return end
        if not a then break end
        if safe(a.spellId)==1308207 then observeFix(unitToken,a,t);return end
    end
    if not e.teamBlocked then observeFix(unitToken,nil,t) end
    return
 end
 if not e.teamRelevant then return end
 local unit=unitToken
 do
    local self=unit=="player"
    if not self and UnitIsUnit and safe(UnitIsUnit(unit,"player")) then return end
    if not self and (not UnitExists or not safe(UnitExists(unit))) then return end
    local otherTank=not self and UnitGroupRolesAssigned and safe(UnitGroupRolesAssigned(unit))=="TANK"
    if not otherTank and not (self and tank) then return end
        ns.tankUnit(e,unit,t)
        if not tank then return end
    for i=1,40 do
        local a,readable=teamAura(e,unit,i)
        if not readable then return end
        if not a then
            break
        end
        local id=safe(a.spellId)
        if id and p.personal[id] and ns.enabled(e.db,p.id,"me:"..id) then
            local n=safe(a.applications)
            if thresholds[id] and tank and (self or otherTank) then
                local limit=thresholds[id]
                if (n and n>=limit) or limit==1 then
                    e.swaps=e.swaps or {}
                    local token=unit..":"..id
                    if not e.swaps[token] or t-e.swaps[token]>2 then
                        call(e,"swap",(self and "Swap out" or "Take boss").."  x"..math.max(1,n or 1),6,t,5,id)
                    end
                    e.swaps[token]=t
                end
            end
        end
    end
 end
end
local phases={
 [1269047]={"spirit","Kill Wild Spirits",2},[1269150]={"spreadnow","Wild Form • Spread",3},
 [1270648]={"burst","Burst now",1},[1293889]={"burst","CRYSTALLIZE • BURST NOW",2},
 [1271632]={"phase","Watch the shield",1},[1291019]={"spreadnow","Spread now",1},
 [1289136]={"phase","Cat • Watch bleeds",1},[1289137]={"phase","Bear • Cover tank",1}
}
function ns.phase(e,id,t,call)
 local data=phases[id]
 if not data or (e.phaseAt and e.phaseId==id and t-e.phaseAt<8) then return end
 if not e.demo and e.profile.id==3349 and (id==1269047 or id==1269150) then
    if (e.stage or 1)>=data[3] then return end
    e.stage=data[3]
    if id==1269150 and not e.wildAt then
        ns.endLizard(e)
        -- Health can confirm the phase, but does not give a cast start time.
        local m=e.map[1269624]
        if m then m.due,m.rangeFrom,m.rangeUntil,m.period,m.times=nil,nil,nil,nil,{} end
    end
 end
 if not e.demo and (e.profile.id==3349 or e.profile.id==3347) then
    for _,v in ipairs(e.rows) do
        if v.inferred and not v.live then
            v.inferred,v.due,v.times,v.i,v.offset=nil,nil,{},1,0
        end
    end
 end
 e.phaseAt,e.phaseId=t,id
 local rule=id==1269150 and e.map[id] and e.map[id].rule
 e.phaseText=rule and (rule[e.role] or rule.action) or data[2]
 e:alert("phase",e.phaseText,3,t,4)
 if id~=1291019 and not ns.calls[id] then call(e,data[1],data[2],4,t,6,id) end
end
local function onyStage(e,stage,t,call,spell)
 if stage<=(e.stage or 1) then return end
 e.stage=stage
 ns.onyTimers(e,stage,t,spell)
 local tank=e.role=="TANK"
 local heal=e.role=="HEALER"
 if stage==2 then
    -- A first Deep Breath already issues the urgent flight-path instruction.
    if spell~=1297517 then
        call(e,tank and "phase" or "spreadnow",tank and "Air • Pick up whelps" or heal and "Air • Spread and heal" or "Air • Spread and kill adds",4,t,2)
    end
 else
    e.fireball=nil
    if e.call and e.call.id==18392 then e.call=nil end
    call(e,"prepare",tank and "Landing • Secure boss" or heal and "Landing • Cover tank" or "Landing • Give tank time",4,t,2)
 end
end
function ns.onyPersonal(e,t,call,impact)
 if e.stage==3 then return end
 if not impact then
    if e.stage~=2 or not e.fireball or e.fireball.mine then return end
    e.fireball.mine=true
 end
 call(e,"fireball","FIREBALL ON YOU",8,t,1.5,18392)
 local v=e.call
 if v and v.id==18392 and v.level==8 then
    e.lastOwnFire=v.at
    v.fireball=true
    v.reason="SPREAD • 10 YD"
 end
end
function ns.onyCast(e,r,t,call,unit)
 local id=r.id
 if id==18392 or id==1297517 then
    if e.stage==2 and id==18392 and not e.onyFirst then ns.onyTimers(e,2,t,id) end
    onyStage(e,2,t,call,id)
    if id==18392 then e.onyFirst=true end
 elseif id==22686 or id==19633 then onyStage(e,3,t,call,id) end
 local msg=r[e.role] or r.action
 if id==22686 then
    local k=class()
    local key=k=="WARRIOR" and 18499 or k=="SHAMAN" and 8143 or k=="PRIEST" and 6346
    if key and ready({key}) then
        msg=k=="WARRIOR" and "FEAR • Berserker Rage" or k=="SHAMAN" and "FEAR • Tremor Totem" or "FEAR • Ward tank"
    end
 end
 if id==1297517 then call(e,"movenow","DEEP BREATH • Move off path",9,t,6,id)
 elseif id==1298428 then call(e,"away","CLEAR 12 YD",7,t,4,id)
 elseif id==1298437 and e.role~="DAMAGER" and (not e.guardIgnition or t-e.guardIgnition>5) then
    -- Both guards can start simultaneously. Leave the urgent warning channel free.
    e.guardIgnition=t
    call(e,"raidping",msg,2,t,3,id)
 elseif id==22686 then call(e,"risk",msg,8,t,5,id)
 elseif id==18435 then call(e,e.role=="DAMAGER" and "front" or "raidping",msg,5,t,5,id)
 elseif id==18500 or id==19633 then call(e,"raidping",msg,3,t,6,id)
 elseif id==18392 and e.stage==2 then
    local f=e.fireball
    if not f or t-f.at>1.5 then
        f={at=t,units={},retry=t}
        e.fireball=f
        call(e,"spread","FIREBALL • SPREAD 10 YD",3,t,12,id)
    end
    if unit then f.units[unit]=true end
 end
end
function ns.healthPhase(e,t,call)
 if not UnitHealth or not UnitHealthMax or not UnitName then return end
 local id=e.profile.id
 if id~=1084 and id~=3349 and id~=3483 and id~=3487 and id~=3486 then return end
 -- The encounter is The Wild King, the single boss unit is Valdrus Blackthorne.
 if id~=3349 and safe(UnitName("boss1"))~=e.profile.name then return end
 if id==3349 and UnitCreatureID then
    local actor=safe(UnitCreatureID("boss1"))
    if actor and actor~=250079 then return end
 end
 local hp,cap=safe(UnitHealth("boss1")),safe(UnitHealthMax("boss1"))
 if not hp or not cap or hp<=0 or cap<=0 then return end
 local pct=hp*100/cap
 if id==3486 then
    -- All four resurgences were at 29-30%. Do not apply a pull timestamp across DPS changes.
    if not e.resurgenceAt and pct<=30 then
        e.resurgenceAt=t
        local wave=e.map[1298801]
        if wave then
            wave.times,wave.i,wave.offset,wave.period={t+ns.totemDelay},1,0,nil
            wave.due,wave.early,wave.late=wave.times[1],nil,nil
        end
        local res=e.map[1302496]
        if res and not res.last and not res.live then
            call(e,"alert","~ RESURGENCE • Watch totems",4,t,10,1302496)
        end
    end
    return
 end
 if id==3487 then
    -- Health only retires stale estimates. Time Stop still needs a real signal.
    if pct<=10 then ns.stopOrbPhase(e) end
    return
 end
 if id==1084 then
    if pct<=65 then onyStage(e,pct<=40 and 3 or 2,t,call) end
    return
 end
 if id==3349 then
    if pct<=85 and not e.dreamStarted and e.map[1269045] then
        e.dreamStarted=true
        if pct>65 and not e.map[1269045].last then call(e,"alert","Dreamfall • Raid damage",3,t,10,1269045) end
    end
    local key=pct<=45 and 1269150 or pct<=65 and 1269047
    if key and e.map[key] and (e.stage or 1)<phases[key][3] then
        ns.phase(e,key,t,call)
        if key==1269150 then call(e,"spreadnow",e.phaseText,4,t,8,key)
        elseif key==1269047 then call(e,"alert","Kill Wild Spirits",4,t,8,key) end
    end
 elseif pct<=30 and not e.stage then
    e.stage=2
    call(e,"burst","Burn boss",4,t,30,1311134)
 end
end
-- A live timeline confirms a timer source, never the identity of its target.
function ns.raidTimingGuard(boss)
 return (boss>=3337 and boss<=3349) or (boss>=3483 and boss<=3491)
end
function ns.learn(old,values,kill,boss)
 -- Retain the tail after a wipe. Discount implausibly large shifts.
 local result={}
 local guard=old and boss and ns.raidTimingGuard(boss)
 for i,v in ipairs(values) do
    local prev=old and old[i]
    if guard and old.pendingIndex==i then
        -- A second comparable pull is required before accepting a shifted timer.
        if math.abs(old.pendingAt-v)>3 then
            result.pendingIndex,result.pendingAt=i,v
            return result
        end
        v=(old.pendingAt+v)/2
    elseif guard and prev and math.abs(prev-v)>8 then
        -- Discard the suspect tail, not the preceding stable casts.
        result.pendingIndex,result.pendingAt=i,v
        return result
    elseif prev and math.abs(prev-v)<=8 then v=prev*.65+v*.35
    elseif prev and not kill then v=prev end
    if i>1 and v<=result[i-1]+2 then break end
    result[i]=math.floor(v*10+.5)/10
 end
 if old and not kill then
    for i=#result+1,#old do
        if i>1 and old[i]<=result[i-1]+2 then break end
        result[i]=old[i]
    end
 end
 if guard and old.pendingIndex and old.pendingIndex>#values then
    result.pendingIndex,result.pendingAt=old.pendingIndex,old.pendingAt
 end
 return result
end

-- Raid deaths: bind a unit filter only for an explicitly assigned tank.
-- No polling, health calculations, name comparisons or threat guesses.
local tankFrames={}
local function assignedTank(unit,i)
    if UnitGroupRolesAssigned and safe(UnitGroupRolesAssigned(unit))=="TANK" then return true end
    if GetRaidRosterInfo then
        local _,_,_,_,_,_,_,_,_,assignment,_,combatRole=GetRaidRosterInfo(i)
        if safe(assignment)=="MAINTANK" or safe(combatRole)=="TANK" then return true end
    end
    if GetPartyAssignment and safe(GetPartyAssignment("MAINTANK",unit))==true then return true end
end
-- Only the assigned partner's UNIT_AURA can request a swap check. Recheck
-- both auras once on the next draw, never infer a clean tank from hidden data.
local bleed=1269603
local function bleedState(e,unit)
    local unknown=false
    for i=1,40 do
        local a,ok=ns.harmfulAt(e,unit,i)
        if not ok then return nil end
        if not a then
            if not unknown then return false end
            return nil
        end
        local id=safe(a.spellId)
        if id==bleed then return true end
        if not id then unknown=true end
    end
end
local function partnerAura(e,u,raw)
    if e.wildPartner~=u then return end
    local delta=ns.readableTable(raw)
    if not delta or safe(delta.isFullUpdate) then return end
    local added=ns.readableTable(delta.addedAuras)
    if not added then return end
    for i=1,#added do
        local a=ns.readableTable(added[i])
        if a and safe(a.spellId)==bleed and safe(a.isHelpful)~=true then
            e.checkPartner,e.wake=true,true
            return
        end
    end
end
function ns.wildSwap(e,t,call,dead)
    local u=e.wildPartner
    local cleared=e.bleedCleared
    e.checkPartner,e.bleedCleared=nil,nil
    if dead or not u or e.tankSlots~=1 or e.rosterPending or not UnitIsUnit
       or safe(UnitIsDeadOrGhost(u))~=false or safe(UnitIsDeadOrGhost("player"))~=false
       or (UnitIsConnected and safe(UnitIsConnected(u))~=true)
       or safe(UnitIsUnit("player",u))~=false then return end
    if e.bleedInstance or e.cues["Dire Laceration"] or bleedState(e,"player")~=false then return end
    local other=bleedState(e,u)
    if other==true and safe(UnitIsUnit("boss1target",u))==true then
        call(e,"swap","TAUNT NOW",7,t,4,bleed)
    elseif cleared and other==false and safe(UnitIsUnit("boss1target",u))==true then
        call(e,"raidping","BLEED CLEAR • READY TO SWAP",4,t,4,bleed)
    end
end
local function tankState(f,event,unit,delta)
    local e=f.raidEngine
    if not e or safe(unit)~=f.raidUnit then return end
    if event=="UNIT_AURA" then partnerAura(e,unit,delta);return end
    local dead=safe(UnitIsDeadOrGhost(f.raidUnit))
    if dead==nil then e.tankOpaque=true;return end
    if dead==f.dead then return end
    local previous=f.dead
    f.dead=dead
    if previous~=false or dead~=true then return end
    if UnitIsConnected and safe(UnitIsConnected(f.raidUnit))==false then return end
    if UnitIsFeignDeath and safe(UnitIsFeignDeath(f.raidUnit)) then return end
    if safe(UnitIsDeadOrGhost("player"))~=false then return end

    e.tankPending,e.wake=true,true
end
function ns.clearTankWatch()
    for _,f in pairs(tankFrames) do
        if f.raidEngine then
            f:UnregisterEvent("UNIT_HEALTH")
            f:UnregisterEvent("UNIT_FLAGS")
            f:UnregisterEvent("UNIT_AURA")
            f.raidEngine,f.dead=nil,nil
        end
    end
end
function ns.watchRaidTanks(e)
    if e.lite or e.demo or not UnitIsDeadOrGhost or
        not IsInRaid or not safe(IsInRaid()) or not GetNumGroupMembers then
        ns.clearTankWatch()
        return
    end
    local n=math.min(40,safe(GetNumGroupMembers()) or 0)
    local roles={}
    -- Reuse the assigned tanks from this roster event for short Chain windows.
    e.chainTanks=e.profile.id==3349 and e.map[1269904] and roles or nil
    e.chainNear,e.chainReadAt=nil,nil
    e.wildPartner,e.checkPartner,e.bleedCleared=nil,nil,nil
    e.tankSlots=0
    e.tankTargets={}
    for i=1,n do
        local u="raid"..i
        if assignedTank(u,i) and not (UnitIsUnit and safe(UnitIsUnit(u,"player"))) then
            roles[u]=true
            e.tankSlots=e.tankSlots+1
            if e.tankSlots<=2 then e.tankTargets[e.tankSlots]=u.."target" end
            local f=tankFrames[u]
            if not f then
                f=CreateFrame("Frame")
                f.raidUnit=u
                f:SetScript("OnEvent",tankState)
                tankFrames[u]=f
            end
            if f.raidEngine~=e then
                f.raidEngine=e
                f:RegisterUnitEvent("UNIT_HEALTH",u)
                f:RegisterUnitEvent("UNIT_FLAGS",u)
            end
            -- A new occupant of a slot may already be dead. Establish a baseline.
            f.dead=safe(UnitIsDeadOrGhost(u))
        end
    end
    if e.profile.id==3349 and e.role=="TANK" and e.tankSlots==1 and e.map[bleed]
       and ns.enabled(e.db,3349,"me:1269603") then
        e.wildPartner=next(roles)
    end
    for u,f in pairs(tankFrames) do
        if roles[u] and e.profile.id==3349 then
            if u==e.wildPartner then f:RegisterUnitEvent("UNIT_AURA",u)
            else f:UnregisterEvent("UNIT_AURA") end
        end
        if f.raidEngine and not roles[u] then
            f:UnregisterEvent("UNIT_HEALTH")
            f:UnregisterEvent("UNIT_FLAGS")
            f:UnregisterEvent("UNIT_AURA")
            f.raidEngine,f.dead=nil,nil
        end
    end
end
local function bindTanks(e)
    local ok=pcall(ns.watchRaidTanks,e)
    if not ok then
        ns.clearTankWatch()
        e.tankWatchFailed=true
    end
end
function ns.tankRoster(e)
    -- Join a burst of roster notifications. Only one deferred check can exist
    -- per encounter. A finished fight must never register its units again.
    if e.rosterPending or e.tankWatchFailed then return end
    if e.rosterSeen and C_Timer and C_Timer.After then
        e.rosterPending=true
        C_Timer.After(.25,function()
            e.rosterPending=nil
            if not e.tankWatchClosed then bindTanks(e) end
        end)
    else
        e.rosterSeen=true
        bindTanks(e)
    end
end
function ns.showTankDeath(e,t,active,dead)
    if dead then e.tankPending,e.tankAlert=nil,nil;return end
    if e.tankPending then
        e.tankPending=nil
        local text=e.role=="TANK" and "TANK DOWN • Cover the boss"
            or e.role=="HEALER" and "TANK DOWN • Cover the next target"
            or "TANK DOWN • Stop damage"
        e.tankAlert={text=text,reason="Watch threat",level=9,at=t,expires=t+3}
    end
    local v=e.tankAlert
    if not v then return end
    if t>=v.expires then e.tankAlert=nil;return end
    if not v.spoken and (not v.retry or t>=v.retry) then
        local delay=ns.sound(e.db,"raidping",9,nil,nil,nil,"tankdown")
        if delay then v.retry=t+delay+.01 else v.spoken=true end
    end
    if active[1] and active[1].level>=8 then active[#active+1]=v else table.insert(active,1,v) end
end
