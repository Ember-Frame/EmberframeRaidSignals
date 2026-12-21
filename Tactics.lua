if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
-- Original action text. Rules are bound once, never by polling units in combat.
-- Neither the spell cast nor a forecast assigns an effect to the player.
local de=not ns.L and GetLocale and GetLocale()=="deDE"
local words={}
ns.tacticDE=words
local function phrase(en,german)
    words[en]=german
    return de and german or en
end
local function add(boss,id,title,translation)
    local list=ns.encounters[boss].rules
    list[#list+1]={id=id,title=phrase(title,translation),times={},action="Watch cast"}
end
add(3340,1272758,"Ricochet","Querschläger")
add(3340,1272771,"Charged Shot","Aufgeladener Schuss")
add(3343,1288850,"Freezing Arrow","Eispfeil")
add(3349,1268826,"Thunder Lizard Form","Donnerechsengestalt")
add(3349,1268774,"Dread Raven Form","Schreckensrabengestalt")
add(3349,1268815,"Spider Form","Spinnengestalt")
add(3349,1269868,"Savage Slam","Wilder Schmetterschlag")

-- A nil voice preserves the mechanic's existing event handler, including
-- interrupt, add, phase and Onyxia logic. Timer captions use the same action.
local function tactic(boss,id,voice,all,tank,heal)
    local profile=ns.encounters[boss]
    for _,r in ipairs(profile.rules) do
        if r.id==id then
            r.tactic,r.action,r.TANK,r.HEALER=true,all,tank,heal
            if voice then
                local old=ns.calls[id]
                ns.calls[id]={voice,all,old and old[3] or 6,TANK=tank,HEALER=heal,tactic=true}
            end
            return
        end
    end
end
-- Keys refer to local, bilingual recordings. The old timer key still sets
-- the native event phase, independent of which role-specific phrase plays.
ns.tacticVoices={
    [18435]={"actflank",TANK="actwall",HEALER="actsideheal"},
    [18500]={"actstayside",TANK="actwall"},
    [1297517]={"actflight"},
    [1250316]={"acttrees",TANK="actgather",HEALER="actneartanks"},
    [1250387]={"actmarks"},
    [1258572]={"actbreathside",TANK="actturnbreath"},
    [1258974]={"actmovegroup"},
    [1263726]={"actacid",TANK="actpullacid"},
    [1268774]={"actfearpools",TANK="actbleedswap",HEALER="actbleedheal"},
    [1268815]={"actcocoons",HEALER="actpoison"},
    [1268826]={"actwide",TANK="actalone"},
    [1269150]={"actspreadtank",TANK="actalone"},
    [1269555]={"actstunsouls",TANK="actoffsouls",HEALER="acthealsouls"},
    [1269868]={"actfifteen"},
    [1269904]={"actcleartank",TANK="actcleargroup"},
    [1270498]={"actfearaway",TANK="actavoidsouls"},
    [1271351]={"actmoonedge",HEALER="actmoonwait"},
    [1271352]={"actcenter"},
    [1272758]={"actricochet"},
    [1272771]={"actcleartank",TANK="actdefend",HEALER="acthealtank"},
    [1272973]={"actshield",TANK="actmount",HEALER="actbothtanks"},
    [1285990]={"actwind"},
    [1286114]={"actouttogether",TANK="actleadout"},
    [1288850]={"acticearrow"},
    [1289129]={"actstorm",TANK="actdruid"},
    [1289133]={"actpoisonwave",HEALER="actgroupheal"},
    [1289916]={"actcyclones"},
    [1290729]={"actten"},
    [1291019]={"actlanding",TANK="actfaceaway"},
    [1291080]={"actrock"},
    [1292375]={"actcharmed"},
    [1292396]={"actknives"},
    [1293180]={"actnovadefend",TANK="actapart",HEALER="actbothgroups"},
    [1293400]={"acttears"},
    [1293958]={"actside"},
    [1295687]={"actassigned",TANK="actfacegroup",HEALER="acthealsoak"},
    [1295752]={"actrotate"},
    [1296016]={"actmarks"},
    [1296416]={"actmarkers"},
    [1296945]={"actcross"},
    [1298627]={"actwater",HEALER="actwaterheal"},
    [1298801]={"actfirewind",TANK="actneartotem",HEALER="actcheckheals"},
    [1302131]={"actfive"},
    [1302882]={"acttwenty"},
    [1302987]={"actfive"},
    [1305127]={"actcrystal",TANK="actalongwall"},
    [1308194]={"actfreecocoons"},
    [1308207]={"acttargetruns",TANK="actclearpath",HEALER="acthealchase"},
    [1308915]={"actbeam"},
    [1311134]={"actcarriers"},
    [1315237]={"actside",TANK="actswaptwo",HEALER="actsideheal"},
    [1315307]={"actkillaway",TANK="actpullaway",HEALER="actyourtank"},
    [1315458]={"actmushrooms"},
    [1322304]={"actbehind",TANK="actwall",HEALER="actstayback"},
    [1334278]={"actvines",HEALER="acttrapped"},
    ["Crushing Brambles"]={"actvines"},
    ["Claw wave"]={"actbearfirst",TANK="actbearaway",HEALER="actalaro"},
    ["Talon wave"]={"actplatforms",TANK="acthuntresses",HEALER="acttopalaro"},
    ["Rain of Arrows"]={"actarrows"},
}
local p=phrase
p("Kill spirits. Stay clear of tank.","Geister töten. Abstand zum Tank.")
p("Tank away from raid. Watch bleed.","Abseits tanken. Blutung beachten.")
p("Only the assigned group soaks.","Nur die eingeteilte Gruppe fängt ab.")
-- Hyjal Summit
tactic(3337,1250316,"alert",p("Treants to tanks • Cleave","Bäume zum Tank • Flächenschaden"),p("Gather treants","Bäume einsammeln"),p("Stay near the add tanks","Bei den Add-Tanks bleiben"))
tactic(3337,1250387,"away",p("Marked players out • Give room","Markierte raus • Platz lassen"))
tactic(3338,1315307,"alert",p("Kill horror away from boss","Horror abseits töten"),p("Keep horror away from boss","Horror vom Boss wegziehen"),p("Cover your side's tank","Tank deiner Seite heilen"))
tactic(3339,1291019,"spread",p("Spread • Leave landing clear","Verteilen • Landung freihalten"),p("Face away • Clear landing","Wegdrehen • Landung meiden"))
tactic(3339,1291080,"rock",p("Dodge rock • Avoid front","Stein ausweichen • Seitlich"),p("Face away • Dodge rock","Wegdrehen • Stein ausweichen"))
tactic(3339,1290729,"spread",p("Spread • 10 yd apart","Verteilen • 10 m Abstand"))
tactic(3340,1272758,"spread",p("Ricochet • Spread out","Querschläger • Verteilen"))
tactic(3340,1272771,"alert",p("Charged shot • Clear tank","Schuss • Abstand zum Tank"),p("Charged shot • Mitigate","Schuss • Defensiv nutzen"),p("Charged shot • Cover tank","Schuss • Tank heilen"))
tactic(3340,"Rain of Arrows","move",p("Leave the arrow zone","Raus aus dem Pfeilhagel"))
tactic(3340,1272973,"alert",p("Curse • Switch on shield","Fluch • Bei Schild wechseln"),p("Pick up the landed mount","Gelandetes Reittier übernehmen"),p("Curse • Cover both tanks","Fluch • Beide Tanks heilen"))
tactic(3341,1286114,"together",p("Rotate together out of stars","Gemeinsam aus den Sternen"),p("Lead the group out of stars","Gruppe aus den Sternen führen"))
tactic(3341,1271351,"alert",p("Lunar mark to edge • Give room","Mondmal zum Rand • Platz lassen"),nil,p("Wait for mark at the edge","Mondmal am Rand abwarten"))
tactic(3341,1271352,"move",p("Resist pull • Avoid center","Gegenlaufen • Mitte meiden"))
tactic(3342,"Claw wave",nil,p("Stun bear • Kill it first","Bär betäuben • Zuerst töten"),p("Kite the bear","Bären kiten"),p("Avoid bear • Heal Ala'ro","Bär meiden • Ala'ro heilen"))
tactic(3342,"Talon wave",nil,p("Ranged • Clear platforms","Fernkampf • Plattformen räumen"),p("Keep huntresses apart","Jägerinnen trennen"),p("Heal Ala'ro to full","Ala'ro vollheilen"))
tactic(3342,1289916,"move",p("Dodge both cyclone paths","Beiden Wirbeln ausweichen"))
tactic(3343,1288850,"move",p("Sidestep • Avoid ice trap","Seitlich raus • Eisfalle meiden"))
tactic(3343,1293958,"move",p("Stay close • Sidestep cone","Nah bleiben • Seitlich raus"))
tactic(3343,1285990,"move",p("Run into wind • Avoid traps","Gegenwind • Fallen meiden"))
tactic(3344,1315458,"spores",p("Move clear of mushrooms","Weg von den Pilzen"))
tactic(3344,1258974,"together",p("Move as a group • Save space","Gemeinsam laufen • Platz sparen"))
tactic(3344,1258572,"front",p("To the flank • Avoid breath","Seitlich raus • Atem meiden"),p("Face breath away from raid","Atem vom Raid wegdrehen"))
tactic(3345,1263726,"move",p("Dodge spit • Leave acid","Spucke meiden • Raus aus Säure"),p("Move boss out of acid","Boss aus der Säure ziehen"))
tactic(3345,1298627,"alert",p("Miasma carriers • Dip in water","Mit Miasma kurz ins Wasser"),nil,p("Cover players at the water","Spieler am Wasser heilen"))
tactic(3346,1270498,"away",p("Back away • Fear near boss","Weg vom Boss • Furcht"),p("Keep boss away from souls","Boss von Seelen fernhalten"))
tactic(3346,1269555,nil,p("Stun souls • Kill closest first","Seelen betäuben • Nahe zuerst"),p("Keep souls off boss","Seelen vom Boss fernhalten"),p("Cover soul targets","Seelenziele heilen"))
tactic(3347,1289129,"move",p("Leave Hurricane • Get clear","Raus aus dem Hurrikan"),p("Pull your druid clear","Druiden herausziehen"))
tactic(3347,1289133,"alert",p("Poison wave • Watch health","Giftwelle • Leben prüfen"),nil,p("Poison wave • Heal raid","Giftwelle • Raid heilen"))
tactic(3348,1296416,"spread",p("Lightning • Spread at markers","Blitz • An Markern verteilen"))
tactic(3348,1315237,"front",p("Side of boss • Avoid breath","Seitlich stehen • Atem meiden"),p("Face away • Swap at 2 stacks","Wegdrehen • Wechsel bei 2"),p("Avoid front • Cover tank","Front meiden • Tank heilen"))
p("Kill brambles. Follow lightning assignments.","Ranken töten. Blitzplätze einhalten.")
p("Swap at two breath stacks.","Bei zwei Atemstapeln wechseln.")
p("KILL BRAMBLES NOW","RANKEN SOFORT TÖTEN")
tactic(3348,"Crushing Brambles","alert",p("Kill brambles now","Ranken sofort töten"))
tactic(3348,1334278,"alert",p("Kill brambles • Free allies","Ranken töten • Befreien"),nil,p("Heal trapped allies","Gefangene heilen"))
tactic(3349,1268826,"spread",p("Spread • Stay off tank","Verteilen • Weg vom Tank"),p("Stay apart from raid","Abstand zum Raid halten"))
tactic(3349,1268774,"alert",p("Fear incoming • Clear pools","Furcht • Pfützen meiden"),p("Bleed • Prepare swap","Blutung • Wechsel bereit"),p("Watch bleed on tanks","Tankblutung beachten"))
tactic(3349,1268815,"alert",p("Spider • Watch for poison","Spinne • Auf Gift achten"),nil,p("Prepare for poison damage","Giftschaden vorbereiten"))
tactic(3349,1269868,"away",p("STUN • Get 15+ yd from boss","STUN • Über 15 m vom Boss weg"))
tactic(3349,1269150,"spread",p("Wild Form • Spread off tank","Wildform • Weg vom Tank"),p("Wild Form • Tank apart","Wildform • Abseits tanken"))
tactic(3349,1269904,"spread",p("CHAIN • Spread away from tank","KETTE • Verteilen, weg vom Tank"),p("CHAIN • Keep clear of raid","KETTE • Abstand zum Raid"))
-- Onyxia retains the existing class-specific fear and personal fireball paths.
tactic(1084,1297517,nil,p("Deep Breath • Leave the flight path","Tiefer Atem • Flugbahn verlassen"))
tactic(1084,18435,nil,p("Stand at flank • Avoid tail","An die Flanke • Schwanz meiden"),p("Face away • Back to wall","Wegdrehen • Rücken zur Wand"),p("Stand at flank • Cover tank","Seitlich stehen • Tank heilen"))
tactic(1084,18500,nil,p("Stay at flank • Watch threat","Flanke halten • Aggro prüfen"),p("Back to wall • Hold facing","Rücken zur Wand • Richtung halten"))
-- The Barrow Deeps
tactic(3483,1293400,"alert",p("Separate tears • Save pools","Tränen trennen • Pfützen sparen"),p("Separate tears before kills","Tränen vor dem Töten trennen"))
tactic(3483,1311134,"alert",p("Carriers • Stay 8 yd apart","Betroffene • 8 m Abstand"))
tactic(3484,1322304,"front",p("Stay behind • Avoid cleave","Hinter den Boss • Front meiden"),p("Back to wall • Plan swap","Rücken zur Wand • Wechsel bereit"),p("Stay behind • Cover swap","Hinten bleiben • Wechsel heilen"))
tactic(3484,1305127,"away",p("Run from the large crystal","Weg vom großen Kristall"),p("Move boss along the wall","Boss an der Wand weiterziehen"))
tactic(3485,1293180,"alert",p("Nova • Use a defensive","Nova • Defensiv nutzen"),p("Nova • Bosses over 30 yd apart","Nova • Bosse über 30 m trennen"),p("Nova • Top both groups","Nova • Gruppen hochheilen"))
tactic(3485,1292375,"alert",p("Root or stun charmed allies","Verführte festsetzen"))
tactic(3486,1302131,"spread",p("Chain • Spread over 5 yd","Kette • Über 5 m Abstand"))
tactic(3486,1298801,"alert",p("Totems • Fire before Wind","Totems • Feuer vor Wind"),p("Keep totems in reach","Totems in Reichweite halten"),p("Watch trapped healers","Gefangene Heiler beachten"))
tactic(3487,1295752,"alert",p("Soak in turns • Never twice","Abwechselnd abfangen • Nie doppelt"))
tactic(3487,1296945,"away",p("Cross room • Avoid images","Seite wechseln • Bilder meiden"))
tactic(3488,1295687,"alert",p("Front • Assigned soak only","Vorne • Nur eingeteilte Gruppe"),p("Face assigned soak group","Zur eingeteilten Gruppe drehen"),p("Cover assigned soak group","Eingeteilte Gruppe heilen"))
tactic(3488,1296016,"alert",p("Marks out • Give them room","Markierte raus • Platz lassen"))
tactic(3489,1308207,"alert",p("Slow Khalith • Target kites","Khalith bremsen • Ziel läuft"),p("Hold Arrax • Leave kite lane","Arrax halten • Laufweg frei"),p("Cover the chase target","Verfolgtes Ziel heilen"))
tactic(3489,1308194,"alert",p("Break cocoons • Free allies","Kokons zerstören • Befreien"))
tactic(3490,1292396,"spread",p("Spread • Dodge knives","Verteilen • Messern ausweichen"))
tactic(3490,1308915,"move",p("Beam out • Keep raid clear","Strahl raus • Raid freihalten"))
tactic(3491,1302882,"away",p("Run out • 20 yd before smash","Raus • 20 m vor dem Schlag"))
tactic(3491,1302987,"spread",p("Spread • Over 5 yd apart","Verteilen • Über 5 m Abstand"))
-- Starts only. A late successful cast cannot warn about an impact in the past.
ns.startAdvice={[1269868]=true,[1270498]=true,[1263726]=true,[1292396]=true,
    [1302131]=true,[1289129]=true,[1302987]=true,[1296416]=true,[1322304]=true,
    [1269904]=true,[1293958]=true,[1295687]=true,[1291080]=true,[1305127]=true,
    [1272758]=true,[1272771]=true,[1288850]=true}
-- Reminders stay visible on the existing HUD through a form. No range
-- estimate is implied: the client need not expose the active tank's position.
local offTank=p("Chain • Away from tank","Kette • Weg vom Tank")
local offRaid=p("Chain • Tank apart","Kette • Abseits tanken")
local slam=p("Stun • Over 15 yd away","Stun • Über 15 m weg")
local nearTank=p("Too close • 10 yd off tank","Zu nah • 10 m vom Tank weg")
-- Ten yards is a spacing recommendation. Do not claim a safe radius or
-- infer the target from threat. Only measure one verified, living tank.
local function closeToTank(e)
    if not UnitIsUnit or not UnitDistanceSquared or not UnitIsDeadOrGhost then return end
    if ns.safe(UnitIsDeadOrGhost("player"))~=false then return end
    for u in pairs(e.chainTanks) do
        if ns.safe(UnitIsUnit("boss1target",u))==true then
            if ns.safe(UnitIsUnit("player",u))~=false or ns.safe(UnitIsDeadOrGhost(u))~=false
                or (UnitIsConnected and ns.safe(UnitIsConnected(u))~=true) then return end
            local d,known=UnitDistanceSquared(u)
            d=ns.safe(d)
            return ns.safe(known)==true and type(d)=="number" and d>=0 and d<100
        end
    end
end
function ns.chainDistance(e,t,call)
    local row=e.map[1269904]
    local at=row and not row.paused and (row.live or (row.due~=row.canceledDue and row.due))
    if not at or t<at-5 or t>(row.live or row.rangeUntil or at) or e.rosterPending
        or not e.chainTanks or e.lite or e.demo or e.distanceDenied then
        e.chainNear,e.chainReadAt=nil,nil
        return
    end
    if e.chainReadAt and t<e.chainReadAt then return end
    e.chainReadAt=t+.5
    local ok,near=pcall(closeToTank,e)
    if not ok then e.distanceDenied=true;near=nil end
    e.chainNear=near
    if near and not (e.slamUntil and t<e.slamUntil) and e.chainWarned~=at
        and not next(e.cues) and not (e.call and e.call.expires>t and e.call.level>=4) then
        call(e,"spread",nearTank,4,t,5,1269904,nil,"actclosetank")
        if e.call and e.call.at==t and e.call.id==1269904 then
            e.chainWarned,row.calledDue=at,at
        end
    end
end
function ns.wildHint(e,t)
    if e.profile.id~=3349 then return end
    if e.slamUntil and t<e.slamUntil then return slam end
    if e.chainNear then return nearTank end
    if e.map[1269904] and (e.stage==3 or e.wildAt or e.lizard) then
        return e.role=="TANK" and offRaid or offTank
    end
end
