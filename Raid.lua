if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
local spells={
 ["Dreamfall"]=1269045,["Convoke the Spirits"]=1269047,["Wild Form"]=1269150,Malignancy=1269624,
 ["Multi-Shot"]=1293958,["Howling Wind"]=1285990,["Pierce Armor"]=1288908,Ruination=1272973,
 ["Emerald Lightning"]=1296416,["Dreamless Waking"]=1270648,
 Shriek=1269546,["Soul Rip"]=1269555,Hurricane=1289129,Tranquility=1280634,["Lunar Rage"]=1306794,
 ["Mass Insect Swarm"]=1289133,["Vicious Bite"]=1263129,
}
for _,p in pairs(ns.encounters) do
 for _,r in ipairs(p.rules) do
    local id=spells[r.id]
    if id then
        ns.calls[id]=ns.calls[r.id]
        r.legacy,r.id=r.id,id
    end
 end
end
local function spell(b,id,title,action,tank,heal)
 local rules=ns.encounters[b].rules
 rules[#rules+1]={id=id,title=title,action=action,TANK=tank,HEALER=heal,times={}}
end
spell(3342,1288490,"Lucent Beam","Dodge beam")
spell(3342,1307882,"Debilitate","Kill platform druids",nil,"Watch Ala'ro")
spell(3346,1289435,"Tortured Mind","Check your debuff")
ns.calls[1289435]={"alert","TORTURED MIND",6}
ns.waveIcons={["Claw wave"]=132276,["Talon wave"]=136076,["Storm Leap"]=132307,["Rain of Arrows"]=132222}
ns.calls[1289916]={"move","CYCLONE • DODGE BOTH WAYS",7}
ns.calls[1286043]={"alert","PRISMATIC AFFLICTION",8}
ns.calls[1306794]={"away","LUNAR RAGE • SWAP HUNTRESS",8,TANK="LUNAR RAGE • STEP AWAY",HEALER="AVOID LUNAR RAGE"}
ns.calls[1288490]={"move","DODGE BEAM",6}
spell(3343,1294274,"Frosted Armaments","Watch for ice")
spell(3343,1294270,"Fiery Armaments","Watch for fire")
-- Stillwind's cone lasts beyond the short opening cast. Keep the shot timer silent.
ns.calls[1293958]={"front","SIDESTEP THE CONE",6}
ns.calls[1285990]={"move","RUN AGAINST WIND",6}
spell(3346,1269404,"Shrouding Bolt","Watch tank","Check swap","Cover tank")
spell(3346,1270187,"Soul Vigor","Watch souls")
spell(3347,1289128,"Barkskin","Check target")
spell(3347,1289136,"Dire Cat Form","Watch bleeds","Check bleeds","Cover tank")
spell(3347,1289137,"Dire Bear Form","Watch tank","Check mitigation","Cover tank")
spell(3347,1289145,"Empowering Roar","Watch enemy buffs")
spell(3348,1315237,"Breath of Decay","Avoid front","Check breath stacks","Cover tank")
spell(3348,1334278,"Crushing Embrace","Free trapped allies")
spell(3348,1331365,"Crushing Embrace (execute)","Interrupt if possible")
ns.calls[1331365]={"stop","Interrupt",6}
spell(3349,1269585,"Dreadful Screech","Watch for screech")
spell(3349,1269048,"Assimilation","Avoid pools")
spell(3349,1269603,"Dire Laceration","Watch tank","Check bleed","Cover tank")
spell(3349,1269904,"Chain Lightning","Spread out")
ns.calls[1269904]={"spread","Spread out",8}
ns.calls[1315237]={"front","Avoid front",8}
-- Only offer an advisory when the engine still has a usable timeline.
ns.raidHints={
 [1302770]="SNOWBALL • Watch landing",[1304518]="WATCH CRYSTALS",["Summon Totem"]="CHECK TOTEMS",
 [1271351]="CHECK LUNAR MARK",[1313152]="CHECK YOUR DEBUFF",[1250316]="TREANTS SOON",
 [1315307]="HORROR SOON",[1271848]="WAIL • RAID DAMAGE",["Rain of Arrows"]="WATCH ARROWS",
 [1272973]="CHECK YOUR DEBUFF",[1306794]="WATCH FOR RAGE",[1293958]="WATCH CONE",
 [1263086]="SCREAM • RAID DAMAGE",[1269546]="SHRIEK SOON",[1289129]="WATCH HURRICANE",
 [1289133]="SWARM SOON",["Crushing Brambles"]="WATCH BRAMBLES",[1269047]="WATCH SPIRITS",
 [1292397]="CHECK BOMBS",[1295752]="WATCH THE ORB",[1292396]="WATCH FOR KNIVES",
 [1288490]="WATCH BEAM",[1291080]="WATCH FOR ROCKS",[1315458]="WATCH SPORES",
}
for id,label in pairs(ns.raidHints) do
    if id~=1292397 and not ns.calls[id] then ns.calls[id]={"alert",label,7} end
end
ns.calls[1293180]={"alert","PASSION NOVA • Raid damage",12,TANK="NOVA • Keep bosses apart",HEALER="PASSION NOVA • Heal both groups"}
ns.calls[1296873]={"alert","WATCH RUNES",8}
local function effect(b,id,title,action,voice,priority,ground)
 ns.encounters[b].personal[id]={title=title,action=action,voice=voice,priority=priority,ground=ground}
end
effect(1084,22686,"Bellowing Roar","FEARED • Watch lava cracks","alert",7)
effect(1084,1297589,"Engulfing Flames","FLAMES ON YOU • Move out","move",8)
effect(3337,1250381,"Entangling Roots","Debuff on you","alert",5)
-- Player auras, never inferred from a boss cast or a target snapshot.
effect(3485,1292397,"Ravus • Out With a Bang","BOMB ON YOU • Move >15 yd out","cuemybomb",8)
effect(3485,1292407,"Darlissa • Out With a Bang","BOMB ON YOU • Move >15 yd out","cuemybomb",8)
effect(3485,1292375,"Ravus • Primal Attraction","CHARMED • You need CC","cuecharmed",7)
effect(3485,1292376,"Darlissa • Primal Attraction","CHARMED • You need CC","cuecharmed",7)
effect(3485,1293696,"Demonic Brand","Brand on you","alert",5)
effect(1084,18958,"Flame Lash","Flame Lash on you","alert",5)
effect(3339,1294208,"Slow Poison","Poison on you","alert",5)
ns.encounters[3489].personal[1292328].voice="cuepoison"
effect(3485,1292412,"Wicked Discharge","LEAVE THE POOL","move",8,true)
ns.calls[1292375]={"alert","ROOT OR STUN CHARMED ALLIES",8}
effect(3487,1297966,"Time Stop","TIME STOP • Watch the portal","cuetimefreeze",6)
effect(3487,1295651,"Runic Tempest","RUNE ON YOU • Stay >5 yd away","spread",7)
effect(3487,1298674,"Arcane Vulnerability","DO NOT SOAK • Avoid the orb","alert",6)
effect(3487,1297904,"Overflowing Mana","LEAVE THE MANA POOL","move",8,true)
effect(3490,1310753,"Mark of the Raven","BEAM ON YOU • Break line of sight","alert",7)
ns.calls[1285606]={"alert","FOCUS THE AVATAR",12,TANK="OFF-TANK • Pick up Avatar",HEALER="AVATAR • HEAL MELEE"}
ns.calls[1292832]={"alert","BACK TO SONYA",8}
effect(3490,1305343,"Shadow Pool","LEAVE THE SHADOW POOL","move",8,true)
ns.calls[1295984]={"alert","PORTAL • Watch for imps",8}
ns.calls[1295719]={"move","AVOID FIRE",6}
ns.calls[1296016]={"alert","CHECK MARKS",6}
ns.calls[1295687]={"alert","Front • Assigned soak only",5}
-- Only actual player auras. Never assign a mark from the parent cast.
effect(3488,1295704,"Mark of Doom","DOOM • Move >3 yd out","away",9)
effect(3488,1295767,"Mark of Chaos","CHAOS • Take the Infernal out","away",8)
ns.calls[1295752]={"alert","ORB • Assigned group only",8}
ns.calls[1296945]={"away","CLEAR THE IMAGES • 10 yd",10}
ns.calls[1292989]={"alert","SHADOWS • Prepare to dodge",12}
ns.calls[1305053]={"move","DODGE KNIVES • Avoid pools",5}
effect(3338,1293928,"Mistrot","Debuff on you","alert",4)
effect(3341,1270650,"Lunar Fire","Take fire >20 yd out","away",7)
effect(3341,1270651,"Umbral Fire","Take fire >20 yd out","away",7)
effect(3342,1288558,"Enfeeble","Enfeeble on you","alert",7)
effect(3342,1288559,"Bloom","Poison on you","alert",4)
effect(3342,1288560,"Wither","Wither on you","alert",4)
effect(3342,1289941,"Cyclonic Winds","Stunned • Need help","alert",5)
effect(3342,1331079,"Moonfire","MOONFIRE • Watch health","alert",4)
effect(3340,1272982,"Rupture","RUPTURE • Watch health","alert",4)
effect(3340,1272962,"Storm Leap","STORM LEAP • Clear the landing","move",5)
effect(3345,1263086,"Boiling Scream","BOILING SCREAM • Watch health","alert",4)
effect(3345,1287735,"Piercing Wail","PIERCING WAIL • Watch health","alert",4)
effect(3346,1270427,"Malady","MALADY • Watch health","alert",6)
effect(3346,1289435,"Tortured Mind","Tortured Mind on you","alert",7)
effect(3346,1269555,"Soul Rip","Move out before stun","away",7)
effect(3347,1289141,"Rip","Bleed • Check health","alert",4)
effect(3347,1289133,"Mass Insect Swarm","Poison on you","alert",3)
effect(3348,1315237,"Breath of Decay","Check breath stacks","alert",4)
effect(3348,1270810,"Unstable Dream","Haste & mana boost","alert",1)
effect(3349,1327369,"Fixate","RUN AWAY","away",9)
effect(3349,1269603,"Dire Laceration","BLEED • CALL FOR SWAP","swap",8)
effect(3349,1269532,"Assimilation","Move out of pool","move",8,true)
ns.aliases={[1286298]=1269555,[1286299]=1269555}
ns.castVariants={
    ["Serrated Barb"]={1287976},
    -- Same encounter row for start and impact. Individual ground effects
    -- are still checked separately against the player's actual debuff.
    ["Rain of Arrows"]={1272591,1272606},
    ["Unstable Dream"]={1270643},
    [1296416]={1270262},
    [1292397]={1292407},[1292375]={1292376},[1296945]={1297898},
    [1285606]={1285610,1292836,1295565},
    [1295687]={1295903}, -- Cast start and impact have different IDs.
}
for b,ids in pairs({[3340]={Ruination=1272973},[3343]={["Serrated Barb"]=1287976}}) do
 local a=ns.encounters[b].personal
 for name,id in pairs(ids) do a[id],a[name]=a[name],nil end
end
function ns.enabled(db,b,key)
 local mute=db and db.muted and db.muted[b]
 return not (mute and mute[key])
end
-- Only name a learned, usable defensive with a readable, ready cooldown.
local defensives={
 MAGE={13033,13032,13031,11426}, WARRIOR={12975,871},
 PRIEST={10901,10900,10899,10898,6066,6065,3747,600,592,17},
 ROGUE={31224,5277}, DRUID={22812,22842}, PALADIN={498},
 SHAMAN={30823}, WARLOCK={7812}, HUNTER={19263},
 DEATHKNIGHT={48792,48707},MONK={115203},DEMONHUNTER={198589},EVOKER={363916}
}
ns.defenses={}
for _,ids in pairs(defensives) do for _,id in ipairs(ids) do ns.defenses[id]=true end end
local function available(custom)
 if not UnitClass or not C_Spell or not C_Spell.GetSpellCooldown or not C_Spell.GetSpellName then return end
 local _,class=UnitClass("player")
 for _,id in ipairs(custom and {custom} or defensives[ns.safe(class)] or {}) do
    if (IsPlayerSpell and ns.safe(IsPlayerSpell(id))) or (IsSpellKnown and ns.safe(IsSpellKnown(id))) then
        local cd=ns.safe(C_Spell.GetSpellCooldown(id))
        if cd and ns.safe(cd.duration)==0 and ns.safe(cd.startTime)==0 and ns.safe(cd.isEnabled)==true
           and C_Spell.IsSpellUsable and ns.safe(C_Spell.IsSpellUsable(id)) then
            local name=ns.safe(C_Spell.GetSpellName(id))
            if name then return name,id end
        end
    end
 end
end
function ns.defensive()
 local ok,name,id=pcall(available,EmberframeRaidSignalsDB and EmberframeRaidSignalsDB.defensive)
 if ok then return name,id end
end

-- Encounter-local objectives. Live unit events and observed spells only.
-- Numbers in the unit maps are creature IDs. The spell column controls muting and icons.
local function order(id,priority,group,hold,reason,dps,tank,heal)
    return {id=id,rank=priority,group=group,hold=hold,reason=reason,
        DAMAGER=dps,TANK=tank,HEALER=heal}
end
local trees=order(1250316,2,"trees",12,"Force of Nature","CLEAVE TREANTS","TREANTS TO BOSS","COVER ADD TANK")
local horror=order(1315307,3,"horror",10,"Mist-Forgotten Horror","KILL HORROR","PULL HORROR AWAY","COVER ADD TANK")
local wave=order(1294092,2,"wave",16,"Battalion reinforcements","CLEAVE ADDS","ADDS TO BOSS","COVER ADD TANK")
local souls=order(1269555,4,"souls",10,"Fragmented Souls  •  Closest first","STUN / KILL SOULS","CONTROL SOULS","COVER SOUL TARGETS")
local thorns=order(1334278,5,"brambles",9,"Crushing Bramble","KILL BRAMBLES NOW","KILL BRAMBLES NOW","HEAL TRAPPED ALLIES")
local spirits=order(1269047,4,"spirit",7,"Wild Spirit  •  Stop before contact","KILL SPIRITS","SLOW SPIRITS","COVER FIXATE")
local tears=order(1293400,2,"tears",12,"Corrupted Tears  •  Separate pools","CLEAVE TEARS","PICK UP TEARS","COVER TANK")
ns.addCaptions={[trees.id]=trees,[horror.id]=horror,[souls.id]=souls,[tears.id]=tears}
local cocoon=order(1308194,5,"trap",5,"Coiled Gallows","BREAK COCOON","FREE ALLY","COVER TRAPPED ALLY")
local totems=order(1298801,1,"totems",6,"Check the active pair","SWITCH TOTEMS","WATCH TOTEMS","WATCH TOTEMS")
local allTotems=order(1302496,2,"totems",6,"Totemic Resurgence","BURN TOTEMS","DEFENSIVE READY","RAID HEALING")
local fire=order(1298801,6,"totems",6,"Fire Totem","KILL FIRE TOTEM","WATCH FIRE","RAID HEALING")
local wind=order(1298801,5,"totems",6,"Wind Totem","KILL WIND TOTEM","USE MITIGATION","COVER TANK")
local water=order(1298801,4,"totems",6,"Water Totem","KILL WATER TOTEM","WATCH TRAPS","WATCH TRAPS")
local earth=order(1298801,3,"totems",6,"Earth Totem","KILL EARTH TOTEM","GRAB RUMBLERS","COVER ADD TANK")
local trap=order(1298801,7,"totems",4,"Crushing Waters  •  Ally trapped","BREAK WATERS","FREE ALLY","COVER TRAPPED ALLY")
local whelps=order(18392,2,"onyadds",18,"Onyxian Whelps","AOE WHELPS","GRAB WHELPS","WATCH WHELP AGGRO")
local guards=order(1298428,3,"onyadds",14,"Onyxian Lair Guard","FOCUS GUARD","GUARD AWAY","COVER ADD TANK")
local bark=order(1289128,2,"bark",8,"Barkskin  •  Hit unshielded boss","SWITCH OFF BARK")
local councilTrees=order(1289128,1,"councilTrees",12,"Council treants","CLEAVE TREANTS","GRAB TREANTS","COVER ADD TANK")
local claw=order("Claw wave",5,"claw",32,"Druid of the Claw • Slow and kite","KILL BEAR FIRST","STUN AND KITE BEAR","AVOID THE BEAR")
local doubleClaw=order("Claw wave",6,"claw",12,"Two bears alive • Stun and kite","TWO BEARS • FOCUS ONE","TWO BEARS • KITE","TWO BEARS • STAY CLEAR")
local talon=order("Talon wave",2,"talon",18,"Druid of the Talon","KILL PLATFORM DRUIDS","WATCH DRUIDS","WATCH DRUIDS")
local ghost=order("Kathris",3,"ghost",30,"Kathris  •  Center","BURST KATHRIS","PICK UP KATHRIS","COVER TANK")
local units={
 [3345]={},
 [3338]={[257495]=horror},
 [3339]={[264133]=wave,[264134]=wave,[264135]=wave,[264137]=wave,[264138]=wave},
 [3342]={[270765]=claw,[270764]=talon},[3346]={[256819]=souls},[3347]={[275929]=councilTrees},
 [3348]={[257210]=thorns},[3349]={[256654]=spirits},
 [3483]={[264891]=tears},[3489]={[264341]=cocoon},
 [3486]={[267487]=fire,[267489]=wind,[267488]=water,[267484]=earth,[268428]=trap},
 [1084]={[11262]=whelps,[267197]=guards}
}
local grace=order(1272794,3,"grace",30,"Sylvestris shielded","SWITCH TO STORMWRAITH","PICK UP STORMWRAITH","COVER NEW TANK")
local success={
 [3484]={[1322304]=order(1322304,3,"breaker",5,"Crystal Breaker landed",nil,"TANK SWAP")},
 [3340]={[1272794]=grace},
 [3337]={[1250316]=trees},[3338]={[1315307]=horror},[3347]={[1289128]=bark},
 [3483]={[1293400]=tears},[3489]={[1308194]=cocoon},
 [3486]={[1298801]=totems,[1302496]=allTotems,[1298794]=fire,[1298799]=wind,[1298797]=water,[1298785]=earth}
}
local start={
 [3342]={[1307882]=talon},
 [3348]={[1334278]=thorns,[1331365]=thorns}
}
local function queue(e,t,o)
    if not o or not o[e.role] or e.blocked[o.id] or not ns.enabled(e.db,e.profile.id,o.id) then return end
    if o==talon then
        local bear=e.map["Claw wave"]
        if (bear and bear.due and math.abs(bear.due-t)<6) or (e.bearSeen and t-e.bearSeen<9) then return end
    end
    if o==grace then
        if e.graceSeen then return end
        e.graceSeen=true
    end
    local prev=e.orders and e.orders[o.group]
    if prev and t-prev.at<prev.item.hold and prev.item.rank>=o.rank then return end
    if e.objective and e.objective.rank>=o.rank and t-e.orderTime<1 then return end
    e.objective,e.orderTime,e.wake=o,t,true
end
-- The mount's own shield (1272804) is present at pull. Only Sylvestris's
-- shield signals the switch. Ignore opaque data and avoid full aura scans.
function ns.graceAdded(e,delta,t)
    if e.graceSeen or e.profile.id~=3340 or type(delta)~="table" then return end
    local added=ns.safe(delta.addedAuras)
    if type(added)~="table" then return end
    for i=1,#added do
        local aura=ns.safe(added[i])
        if type(aura)=="table" and ns.safe(aura.spellId)==grace.id then
            queue(e,t,grace)
            return
        end
    end
end
function ns.watchAdds(e)
    e.npcOrders=units[e.profile.id]
    e.startOrders=start[e.profile.id]
    e.successOrders=success[e.profile.id]
    return e.npcOrders~=nil
end
local function twoBears(e)
    local first
    for u,guid in pairs(e.bearPlates or {}) do
        if ns.safe(UnitGUID(u))~=guid or ns.safe(UnitIsDeadOrGhost(u))~=false
            or ns.safe(UnitCanAttack("player",u))~=true then e.bearPlates[u]=nil
        elseif first and first~=guid then return true
        else first=guid end
    end
    return false
end
function ns.addSeen(e,u,t)
    if not e.npcOrders or not u or not u:match("^nameplate%d+$") then return end
    if e.bearPlates then e.bearPlates[u]=nil end
    -- Ghost phase only. Never infer it from elapsed time or the separate Kathris encounter.
    if e.profile.id==3345 then
        local name=UnitName and ns.safe(UnitName(u))
        if name~="Kathris" and name~="Kathris the Haunted" then return end
        if UnitIsPlayer and ns.safe(UnitIsPlayer(u))==false and UnitCanAttack and ns.safe(UnitCanAttack("player",u))==true
           and UnitIsDeadOrGhost and ns.safe(UnitIsDeadOrGhost(u))==false then queue(e,t,ghost) end
        return
    end
    local n=UnitCreatureID and ns.safe(UnitCreatureID(u))
    if not n and UnitGUID then
        local g=ns.safe(UnitGUID(u))
        if type(g)=="string" then n=tonumber(g:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-") or "") end
    end
    if e.profile.id==3338 and (n==265113 or n==250070) and not e.gloomLocked then
        ns.gloomUnit(e,u,t,n)
    end
    local o=e.npcOrders[n]
    if not o or not UnitCanAttack or ns.safe(UnitCanAttack("player",u))~=true then return end
    if UnitIsDeadOrGhost and ns.safe(UnitIsDeadOrGhost(u))==true then return end
    if o==claw then
        e.bearSeen=t
        -- Recheck only previously seen bear plates when a new one appears.
        -- Never count timers, lost plates, hidden values or duplicate unit tokens.
        local guid=UnitGUID and ns.safe(UnitGUID(u))
        if type(guid)=="string" and guid~="" and UnitIsDeadOrGhost and ns.safe(UnitIsDeadOrGhost(u))==false then
            e.bearPlates=e.bearPlates or {}
            e.bearPlates[u]=guid
            if twoBears(e) then o=doubleClaw end
        end
    end
    queue(e,t,o)
end
function ns.orderCast(e,u,id,completed,t)
    local map=completed and e.successOrders or (not completed and e.startOrders)
    local o=map and map[id]
    if not o or (not u:match("^boss%d+$") and (not UnitCanAttack or ns.safe(UnitCanAttack("player",u))~=true)) then return end
    queue(e,t,o)
end
function ns.showOrder(e,t,call,unsafe)
    local o=e.objective
    if unsafe or t-e.orderTime>1.25 then e.objective=nil;return end
    -- Group the plates from one wave, independent of their arrival order.
    if o.group=="totems" and o~=trap and t-e.orderTime<.12 then return end
    local old=e.call
    if old and old.expires>t then
        if old.kickCast or old.level>=5 or old.level>=4 and not old.order then e.objective=nil;return end
        if old.order and old.order.rank>=o.rank then return end
        if old.order then e.call=nil end
    end
    if o==doubleClaw then
        local ok,both=pcall(twoBears,e)
        if not ok or not both then e.objective=nil;return end
    end
    call(e,"raidping",o[e.role],4,t,0,o.id)
    if e.call and e.call.id==o.id and e.call.at==t then
        e.call.reason,e.call.order=o.reason,o
        e.orders=e.orders or {}
        e.orders[o.group]={at=t,item=o}
    end
    e.objective=nil
end

-- Each rule references a clip. Only a scheduled bar or an actual cast can trigger one.
local timerVoice={
 [1302770]="ice",[1302882]="prepare",[1304936]="away",[1302623]="strike",[1302987]="spreading",
 [1311134]="stacks",[1293569]="flood",[1293599]="bracing",[1293400]="adds",
 [1308207]="fixatesoon",[1292328]="poison",[1292327]="ravish",[1308194]="trap",
 [1305867]="pulse",[1304518]="crystals",[1322304]="breaker",[1305127]="expulsion",
 [1302131]="spreading",[1298801]="totems",[1298920]="novasoon",[1298962]="strike",
 [1299020]="totems",[1302496]="totems",
 [1292397]="bombs",[1292375]="charmincoming",[1293180]="passion",[1292465]="ravish",
 [1295752]="orb",[1296873]="runic",[1296945]="images",[1297966]="timefreeze",[1297971]="portal",
 [1292753]="kicksoon",[1292396]="knives",[1292989]="shadows",[1305053]="blade",[1308915]="cover",
 [1285606]="avatar",[1292832]="sonya",[1295984]="portal",[1296016]="marks",[1295719]="flame",[1295687]="slash",
 [18500]="wings",[18435]="breathsoon",[18392]="fireballsoon",[1298428]="novasoon",
 [1298437]="guard",[1297517]="breath",[22686]="fearsoon",[19633]="knock",
 [1250316]="adds",[1250381]="rootsoon",[1250387]="marks",[1315307]="adds",[1306438]="strike",[1271848]="wail",
 [1291019]="spreading",[1313152]="prepare",[1291080]="meteor",[1291107]="wave",[1291138]="wave",
 [1291139]="wave",[1290729]="flash",[1294592]="spreading",[1313321]="bloom",[1291148]="shieldsoon",
 [1290793]="marks",[1291146]="strike",[1294189]="spreading",[1294122]="arrows",[1289449]="blade",
 [1294092]="bear",[1313148]="flame",["Rain of Arrows"]="arrows",["Storm Leap"]="jump",[1272973]="prepare",
 [1271351]="lunar",[1286114]="starfall",[1271100]="vent",[1271047]="vent",[1271632]="shieldsoon",
 [1288388]="cascade",[1271352]="marks",[1293989]="singularity",[1270650]="flash",[1270651]="flash",
 [1271357]="star",[1271567]="collapse",[1306794]="rage",[1293889]="burstsoon",[1331079]="flash",
 [1288561]="switchnow",[1288490]="beam",["Claw wave"]="bear",["Talon wave"]="adds",
 [1289916]="wind",[1286043]="prepare",[1289435]="prepare",
 ["Serrated Barb"]="barb",[1288908]="switchnow",[1285990]="wind",[1293958]="cone",
 [1294274]="frost",[1294270]="flame",[1258572]="front",[1258747]="disease",[1258974]="togethernow",
 [1315458]="sporesoon",[1258277]="strike",[1263726]="spit",[1263086]="scream",[1263129]="bite",[1298627]="mist",
 [1269546]="shriek",[1269555]="adds",[1270498]="spirits",["Shadow Bolt"]="strike",[1269404]="strike",[1270187]="spirits",
 [1280634]="disrupt",[1289129]="hurricane",[1289133]="swarm",[1289128]="shieldsoon",
 [1289136]="primal",[1289137]="bear",[1289145]="rage",["Crushing Brambles"]="brambles",
 [1296416]="lightning",["Unstable Dream"]="dreams",[1270648]="burstsoon",[1315237]="frontsoon",
 [1334278]="brambles",[1331365]="disrupt",[1269047]="spirits",[1269045]="dream",
 [1269624]="poisonsoon",[1269150]="spreading",[1269585]="scream",[1269048]="pools",
 [1269603]="strike",[1269904]="spreading",[1269868]="away",[1268826]="spreading"
}
local supportOnly={
 [1302623]=true,[1293599]=true,[1292327]=true,[1298962]=true,[1292465]=true,[1292753]=true,
 [1306438]=true,[1291146]=true,[1288561]=true,[1288908]=true,[1258277]=true,[1263129]=true,
 ["Shadow Bolt"]=true,[1269404]=true,[1269603]=true,
}
local prompts={
 [1269904]="CHAIN LIGHTNING • SPREAD",
 ["Claw wave"]="BEAR SOON • Bear before druids",["Talon wave"]="DRUIDS SOON • Watch platforms",
 [1289916]="CYCLONE SOON • Dodge both ways",[1286043]="PRISMATIC SOON",
 [1293889]="CRYSTALLIZE SOON • Prepare burst",
 [1292397]="BOMBS SOON • Check your debuff",
 [1292375]="PRIMAL ATTRACTION • Prepare roots or stuns",
 [1293180]="PASSION NOVA • Raid damage soon",
 [1305867]="GEODE PULSE • RAID DAMAGE",[1293569]="MERCILESS FLOOD • RAID DAMAGE",
 [1292328]="RUINOUS BLIGHT • POISON WAVE",[1311134]="POWER • CHECK STACKS",
 [1302882]="SQUALL SOON • Prepare to run",[1304936]="Move 20 yd away",
 [1305127]="EXPULSION • Avoid large crystal",[1304518]="WATCH CRYSTALS",
 [1322304]="CRYSTAL BREAKER • Stay behind",[1308207]="FIXATE • Check target",
 [1258572]="Avoid front",[1296945]="WATCH THE IMAGES",
}
local leads={[1293180]=4,[1292375]=3,[1292397]=3.25,[1292328]=3.3,[1258572]=3.1,[1322304]=3.7,[1311134]=2,[1305127]=2.8}
function ns.timerSetup(row,role)
    local rule=row.rule
    local id=rule.id
    if role=="DAMAGER" and supportOnly[id] then return end
    local voices=rule.tactic and ns.tacticVoices[id]
    row.timerVoice=voices and (voices[role] or voices[1]) or timerVoice[id]
    row.triggerVoice=voices and timerVoice[id] or nil
    if not row.timerVoice then return end
    row.timerLead=leads[id] or 3
    local text=prompts[id] or ns.raidHints[id] or (rule.title.." • Soon")
    if id==1293180 then
        if role=="TANK" then text="PASSION NOVA • Keep bosses apart"
        elseif role=="HEALER" then text="PASSION NOVA • Prepare group heals" end
    end
    if id==1322304 and role=="TANK" then text="CRYSTAL BREAKER • Back to wall" end
    if rule.tactic then text=rule[role] or rule.action end
    row.timerText=text
    row.timerEstimate="~ "..text
end

-- Return a single shared pre-warning when two timers are almost simultaneous.
-- The personal path below never uses these predictions to assign an aura.
function ns.sayaadOverlap(e,row,t)
    local id=row.rule.id
    local bomb=e.map[1292397]
    if not bomb then return end
    local other=id==1292397 and e.map[1292375] or bomb
    local function close(r)
        return r and r~=row and r.when and r.when>t and not r.open and
            math.abs(r.when-row.when)<=1.8 and (not r.timerAt or t-r.timerAt>=5)
    end
    if id==1292397 and not close(other) then other=e.map[1293180] end
    if not close(other) then return end
    local otherID=other.rule.id
    local nova=id==1293180 or otherID==1293180
    local prefix=row.live and other.live and "" or "~ "
    return other,nova and "bombnova" or "bombcharm",
        prefix..(nova and "BOMBS + NOVA • Prepare for damage" or "BOMBS + CHARM • Move out or CC")
end
function ns.sayaadAdded(e,id,cue,t)
    local bomb=id==1292397 or id==1292407
    if not bomb and id~=1292375 and id~=1292376 then return end
    -- Only a freshly reported application is a timing anchor. The current
    -- aura list after a refresh does not tell us when the effect began.
    local row=e.map[bomb and 1292397 or 1292375]
    if row and not row.live and row.period and
        (not row.last or t-row.last>4) and (not row.auraSync or t-row.auraSync>10) then
        row.times,row.i,row.due,row.offset={t},2,t+row.period,0
        row.auraSync,row.warned=t,nil
        e.auraSyncs=(e.auraSyncs or 0)+1
    end
    if bomb and not cue.expiry then
        -- All complete applications lasted 5.99-6.01s. A removal always wins.
        cue.bombLimit=t+6
        cue.untilTime=cue.bombLimit
    end
end
function ns.sayaadPersonal(e,t)
    local p=e.profile.personal
    local a,b=e.cues[p[1292397].title],e.cues[p[1292407].title]
    local charm=e.cues[p[1292375].title] or e.cues[p[1292376].title]
    if a and a.untilTime<=t then a=nil end
    if b and b.untilTime<=t then b=nil end
    if charm and charm.untilTime<=t then charm=nil end
    local main=a or b
    if not main then
        if charm then charm.merged=nil end
        return
    end
    local second=a and b or charm
    local kind=a and b and "doublebomb" or charm and "dualwarning"
    if b then b.merged=a~=nil end
    if charm then charm.merged=kind=="dualwarning" end
    if not kind then
        if main.combo then
            main.combo,main.override,main.reason,main.level=nil,nil,nil,main.rule.priority
        end
        return
    end
    if main.combo==kind then return end
    main.combo,main.level,main.remindAt=kind,10,t
    main.override=kind=="doublebomb" and "DOUBLE BOMB • Move >15 yd out" or "BOMB + CHARM • Need CC"
    main.reason=kind=="doublebomb" and "Both bosses • Stay out until clear" or "Primal Attraction + Out With a Bang"
    main.spoken,main.voiceAt,second.spoken,second.voiceAt=true,nil,true,nil
    if kind=="doublebomb" then  end
        -- Native application sounds may already be playing. Do not speak over them.
        main.comboAt=t+(ns.nativeAura(main.id) and 1.05 or 0)
end
-- No roster reads. Only check newly applied bomb IDs from a single raid unit.
function ns.sayaadGroup(e,u,delta,elapsed)
    if not delta or not e.map[1292397] then return end
    local added=ns.readableTable(delta.addedAuras)
    if not added then return end
    for i=1,#added do
        local aura=ns.readableTable(added[i])
        local id=aura and ns.safe(aura.spellId)
        if id==1292397 or id==1292407 then
            if not UnitIsUnit or ns.safe(UnitIsUnit(u,"player"))~=false then return end
            local t=elapsed()
            e.bombPairs=e.bombPairs or {}
            local prev=e.bombPairs[u]
            if prev and prev.id~=id and t-prev.t<=.6 and (not e.lastDouble or t-e.lastDouble>6) then
                e.lastDouble=t

                e.doublePending,e.doubleUnit,e.wake=t,u,true
            end
            e.bombPairs[u]={id=id,t=t}
        end
    end
end
