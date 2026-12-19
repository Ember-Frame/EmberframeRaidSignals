if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
-- Each entry adds a mechanic to the encounter. Timing samples are separate.
local function add(enc,id,name,action,tank,heal)
    local p=ns.encounters[enc]
    p.rules[#p.rules+1]={id=id,title=name,action=action,TANK=tank,HEALER=heal,times={}}
end
add(3491,1302623,"Rime Slam","Stay off the tank","Use mitigation","Cover tank")
add(3491,1302987,"Stalagmite Upheaval","Spread out")
add(3483,1293400,"Summon Tears","Separate pools","Pick up adds")
add(3486,1298962,"Furious Assault","Watch tank","Use mitigation","Cover tank")
add(3486,1299020,"Call of the Earth","Check Earth Totem")
add(3486,1302496,"Totemic Resurgence","Kill Fire Totem first")
add(3341,1270650,"Lunar Fire","Watch tank","Check swap","Cover tank")
add(3341,1270651,"Umbral Fire","Watch tank","Check swap","Cover tank")
add(3341,1271357,"Collapsing Star","Avoid stars")
add(3341,1271567,"Umbral Collapse","Avoid void zones")
add(3344,1258277,"Putrid Strike","Watch tank","Use mitigation","Cover tank")
add(3339,1290793,"Chaos Brand","Marked player out")
add(3339,1291146,"Phasic Rend","Watch tank","Use mitigation","Cover tank")
add(3339,1294189,"Poison Spear","Spread out")
add(3339,1294122,"Time-Lost Arrow","Watch arrows")
add(3339,1289449,"Glaive","Watch glaives")
add(3339,1294092,"Bear Form","Check adds")
add(3339,1313148,"Fel Fire","Avoid fire pools")
local numeric={["Summon Totem"]=1298801,Mycosis=1258747,["Arcane Bloom"]=1313321,
    ["Prismatic Aegis"]=1291148,["Chaotic Attack"]=1294592,["Umbral Venting"]=1271047}
local floorEffects={
    {3491,1311628,"Blizzard"},{3491,1305338,"Snowdrift"},{3484,1306262,"Unstable Amethyst"},
    {3339,1313148,"Fel Fire"},{3339,1291383,"Arcane Bloom pool"},{3340,1272606,"Rain of Arrows"},
    {3341,1294914,"Umbral Collapse"},{3341,1271414,"Collapsing Star"},{3342,1300821,"Lucent Beam"},
    {3343,1294444,"Freezing Trap"},{3345,1263738,"Rotting Spit"},{3345,1328846,"Boiling Water"},
    {3346,1289433,"Shadow Vent"},{3347,1289130,"Hurricane"}
}
for _,a in ipairs(floorEffects) do
    ns.encounters[a[1]].personal[a[2]]={title=a[3],action="Move out!",voice="move",ground=true}
end
-- Blizzard lasts through the pull. Avoid suppressing the subsequent Smash cue.
ns.encounters[3491].personal[1311628]={title="Blizzard",action="SQUALL • RUN 20 YD OUT",voice="away",priority=8}
ns.encounters[3343].personal["Serrated Barb"].action="BIG DAMAGE INCOMING"
ns.encounters[3489].personal[1308207].priority=7
local personalVoice={
    ["Serrated Barb"]="personal",
    [1271351]="edge",[1271352]="away",[1258971]="away",[1293537]="spread",
    [1308207]="kite",[1313330]="bomb",[1290793]="away",[1290729]="spread",
    [1250387]="away",[1298627]="away",[1313152]="alert",[1313153]="alert",Ruination="alert"
}
for id,p in pairs(ns.encounters) do
    for key,v in pairs(p.personal) do v.voice=v.voice or personalVoice[key] or "alert" end
    for _,r in ipairs(p.rules) do
        r.id=numeric[r.id] or r.id
        r.raidHit=r.action=="Raid damage"
        r.samples=ns.samples[id] and ns.samples[id][r.id]
    end
end
-- Voice, text, cooldown. Only mechanics that require immediate movement or a response.
ns.calls={
    ["Lunar Rage"]={"away","LEAVE ENRAGED HUNTRESS",8},
    [1293989]={"away","RUN FROM CENTER",8},
    [1302987]={"spread","Spread out",9},[1302131]={"spread","Spread 5 yd",10},
    [1291019]={"spread","Spread out",12},[1294592]={"spread","Spread 10 yd",12},
    -- Nythus groups use either assigned bait positions or a raid spread.
    [1294189]={"spread","Spread out",12},["Emerald Lightning"]={"alert","LIGHTNING - ASSIGNED SPOTS",4},
    ["Wild Form"]={"spread","Spread out",10},[1302882]={"away","Run out",15},
    [1304936]={"away","Move 20 yd away",15},[1286114]={"together","Move together",10},
    [1258974]={"together","Move together",14},[1291080]={"rock","Dodge the rock",8},
    [1315458]={"spores","Avoid mushrooms",14},[1258572]={"front","Avoid the front",10},
    [1322304]={"front","Stay behind",7},["Shriek"]={"stop","Interrupt",6},
    ["Tranquility"]={"stop","Interrupt",6}
}
-- Calibrate by occurrence. Discard out-of-order samples and keep late phases separate.
function ns.schedule(r,history,plan)
    local a,early,late={},{},{}
    if plan then
        for i,t in ipairs(plan.times) do a[i]=t end
    else
        for i,t in ipairs(r.times) do a[i]=t end
        for i,b in ipairs(r.samples or {}) do
            if not a[i] and #r.times>0 and not r.period and r.id~=1291019 and r.id~=1291107 and r.id~=1291138 then break end
            if i>1 and (not a[i-1] or b[1]<=a[i-1]+2) then break end
            if a[i] and math.abs(a[i]-b[1])>25 then break end
            early[i]=math.min(b[3],a[i] or b[3])
            late[i]=math.max(b[4],(a[i] or b[1])+(i==1 and (r.window or 0) or 0))
            a[i]=b[1]
        end
    end
    if history then
        for i,v in ipairs(history) do
            if type(v)~="number" or v<0 or v>3600 or (i>1 and (not a[i-1] or v<=a[i-1]+2)) then break end
            if not plan and not a[i] and #r.times==0 and not r.samples then a[i]=v
            elseif a[i] and math.abs(v-a[i])<=6 then
                local n=plan and 4 or r.samples and r.samples[i] and r.samples[i][2] or 1
                a[i]=(a[i]*n+v)/(n+1)
            end
        end
    end
    return a,early,late
end
