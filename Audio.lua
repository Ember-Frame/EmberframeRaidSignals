if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
local native={}
function ns.nativeAura(id) return native[id]~=nil end
function ns.countAuraSounds(e,db)
    local registered,eligible=0,0
    if db.personal~="off" and db.audio~="off" then
        for id in pairs(e.profile.personal) do
            if type(id)=="number" and ns.enabled(db,e.profile.id,"me:"..id) then
                eligible=eligible+1
                if native[id] then registered=registered+1 end
            end
        end
    end
    e.voiceHooks,e.voiceEligible=registered,eligible
end
local base="Interface\\AddOns\\EmberframeRaidSignals\\Voice\\"
local function path(db,key)
    local level="100"
    if key=="siren" then
        return base.."siren"..((db.audio=="tone" or db.personalSound=="ping") and "Ping" or level)..".ogg"
    end
    local folder=""
    if key~="alert" and key~="raidping" and key~="personalping" then
        folder=ns.de and "DeutschCalm\\" or "Calm100\\"
    end
    return base..folder..key..".ogg"
end
local sample
function ns.testVoice(db)
    if not PlaySoundFile or InCombatLockdown() then return end
    if not db.enabled or db.audio=="off" or db.audio=="tone" then
        print(ns.de and "Aktiviere die Sprachausgabe." or "Enable voice to hear spoken calls.")
        return
    end
    if sample and StopSound then pcall(StopSound,sample,50) end
    local ok,played,handle=pcall(PlaySoundFile,path(db,"cuebombs"),"Master")
    sample=ok and played and handle or nil
end
local function mode(db,key,own)
    if not db.enabled or db.audio=="off" then return end
    if key=="siren" then return key end
    if db.audio=="tone" then return "alert" end
    if own and db.personalSound=="ping" then return "personalping" end
    if not own and db.raidSound=="ping" and key~="one" and key~="two" and key~="three" and key~="four" and key~="five" and key~="spreadfive" then return "raidping" end
    return ({move="movenow",personal="defend",spread="spreadnow",fireball="spreadnow"})[key] or key
end
function ns.raidClip(db,voice)
    if not voice then return end
    local direct=voice=="prepare" or voice=="away" or voice=="front"
    local file=mode(db,direct and voice or "cue"..voice)
    if file then return path(db,file) end
end
function ns.raidInstance(enc)
    if enc==1084 then return 249 end
    if enc>=3337 and enc<=3349 then return 2981 end
    if enc>=3483 and enc<=3491 then return 3052 end
end
-- Optional client-rendered private auras. Empty anchors follow the user's
-- movable stack point. No event handlers, icon scraping or per-frame updates.
local privateSlots={}
local function anchorPrivate(db)
    local api=C_UnitAuras
    if not api or not api.AddPrivateAuraAnchor or not api.RemovePrivateAuraAnchor or not ns.stackPoint then return end
    local zone=GetInstanceInfo and ns.safe(select(8,GetInstanceInfo()))
    local on=db.enabled and db.raids~=false and db.personal~="off"
        and (zone==249 or zone==2981 or zone==3052)
    ns.privateCount=0
    for i=1,2 do
        local slot=privateSlots[i]
        if on and not slot then
            local f=CreateFrame("Frame",nil,ns.stackPoint)
            f:SetSize(38,38)
            f:EnableMouse(false)
            f:SetPoint("CENTER",ns.stackPoint,"CENTER",119,9-(i-1)*46)
            slot={frame=f};privateSlots[i]=slot
        end
        if on and not slot.handle and slot.tried~=zone then
            slot.tried=zone
            local f=slot.frame
            local ok,h=pcall(api.AddPrivateAuraAnchor,{
                unitToken="player",auraIndex=i,parent=f,showCooldownFrame=true,
                showCooldownEdge=false,showCountdownNumbers=true,showDispelIcon=false,isContainer=false,
                iconInfo={iconWidth=38,iconHeight=38,borderScale=1,iconAnchor={
                    point="CENTER",relativeTo=f,relativePoint="CENTER",offsetX=0,offsetY=0}}})
            if ok and ns.safe(h) and h~=0 then slot.handle=h end
        elseif not on and slot then
            if slot.handle and pcall(api.RemovePrivateAuraAnchor,slot.handle) then slot.handle=nil end
            slot.tried=nil
        end
        if slot and slot.handle then ns.privateCount=ns.privateCount+1 end
    end
end
-- Blizzard plays registered aura sounds directly. No addon access to hidden values.
function ns.registerSounds(db)
    if InCombatLockdown() then return end
    local restriction=Enum and Enum.AddOnRestrictionType and Enum.AddOnRestrictionType.Encounter
    if restriction and C_RestrictedActions and C_RestrictedActions.IsAddOnRestrictionActive and C_RestrictedActions.IsAddOnRestrictionActive(restriction) then return end
    pcall(anchorPrivate,db)
    ns.refreshBossAudio(db)
    if not C_UnitAuras then return end
    local api=C_UnitAuras
    local trigger=Enum and Enum.UnitAuraSoundTrigger and Enum.UnitAuraSoundTrigger.Added
    local modern=trigger and api.AddAuraSound and api.RemoveAuraSound
    for id,handle in pairs(native) do
        local remove=modern and api.RemoveAuraSound or api.RemovePrivateAuraAppliedSound
        if remove then pcall(remove,handle) end
        native[id]=nil
    end
    if db.raids==false or not GetInstanceInfo or not mode(db,"alert") then return end
    local instance=select(8,GetInstanceInfo())
    if not ns.safe(instance) or (instance~=249 and instance~=2981 and instance~=3052) then return end
    for enc,p in pairs(ns.encounters) do
        if ns.raidInstance(enc)==instance then
            for id,rule in pairs(p.personal) do
                if type(id)=="number" and ns.enabled(db,enc,"me:"..id) and not (rule.voice=="personal" and db.personal=="off") and not native[id] then
                    local info={spellID=id,unitToken="player",outputChannel="Master",soundFileName=path(db,mode(db,rule.ground and "siren" or rule.voice,true))}
                    local ok,value
                    if modern then
                        info.throttleSeconds=rule.ground and 3 or 1
                        ok,value=pcall(api.AddAuraSound,trigger,info)
                    elseif api.AddPrivateAuraAppliedSound and api.RemovePrivateAuraAppliedSound and api.AuraIsPrivate then
                        local check,priv=pcall(api.AuraIsPrivate,id)
                        if check and ns.safe(priv) then ok,value=pcall(api.AddPrivateAuraAppliedSound,info) end
                    end
                    if ok and ns.safe(value) and value~=0 then native[id]=value end
                end
            end
        end
    end
end
local last,playing,priority,previous=-100,nil,0,{}
local ownPrevious={}
local function stopClip()
    if playing and StopSound then pcall(StopSound,playing,80) end
    playing=nil
end
function ns.endSpeech()
    if GetTime()-last<1.45 then stopClip() end
    last,playing,priority,previous,ownPrevious=-100,nil,0,{},{}
end
function ns.sound(db,key,level,id,test,fromAura,cue)
    if test and key~="siren" and not db.locked then return end
    local file=mode(db,key,id~=nil or key=="boulder")
    if not file or not PlaySoundFile then return end
    local now=GetTime()
    -- Personal effects may preempt group timers, including a timer with the same clip.
    local own=id~=nil or key=="boulder" or (level>=7 and (key=="move" or key=="kick" or key=="yourkick" or key=="cancel"))
    if own and key~="siren" then level=level+12 end
    local gap=priority==0 and .68 or 1.45
    local age=now-last
    if not test and id and native[id] then
        -- Blizzard owns this sound. Never play a second copy, and never
        -- weaken a more urgent call that is already in progress.
        if key~="siren" and (age>=gap or level>priority) then
            if age<1.45 then stopClip() end
            last,priority,playing=now,level,nil
        end
        return
    end
    -- Short independent effect. Do not cut off a higher priority personal instruction.
    if key=="siren" then
        if not test and previous.siren and now-previous.siren<3 then return end
        local ok,played=pcall(PlaySoundFile,path(db,file),"Master")
        if ok and played then previous.siren=now end
        return
    end
    local stamp=cue or key
    local seen=own and ownPrevious or previous
    if level>0 and seen[stamp] and now-seen[stamp]<2.5 then return end
    if age<gap and level<=priority then
        return gap-age
    end
    if age<1.45 then
        stopClip()
    end
    local custom=cue and db.audio~="tone" and db.raidSound~="ping"
    local ok,played,handle=pcall(PlaySoundFile,path(db,custom and ("cue"..cue) or file),"Master")
    if custom and not (ok and played) then
        ok,played,handle=pcall(PlaySoundFile,path(db,file),"Master")
    end
    if ok and played then
        if own then ownPrevious[stamp]=now end
        playing=handle
        last,priority,previous[stamp]=now,level,now
    end
end
