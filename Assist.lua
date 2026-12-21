if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
local safe=ns.safe
local bombs={[1313330]=true,[1290793]=true,[1270650]=true,[1270651]=true}
local gaps={[1302987]=5,[1302131]=5,[1294592]=10,[1290729]=10,[1291019]=10,[1293537]=8}
local raidUnits,partyUnits={},{}
for i=1,40 do raidUnits[i]="raid"..i end
for i=1,4 do partyUnits[i]="party"..i end
ns.spacingBoss={[1084]=true,[3491]=true,[3486]=true,[3339]=true,[3483]=true}
local markers={[1084]={65,40},[3349]={85,65,45},[3483]={30},[3486]={30}}
ns.spacingBoss[3487]=true
ns.spacingBoss[3485]=true
ns.spacingBoss[3488]=true
-- Doom explodes on removal. Never apply this radius to Chaos or the shared cast.
local carrierGaps={[1292397]=15,[1292407]=15,[1295704]=3}
gaps[1295651]=5
local tanks={[3491]=1302609,[3348]=1315237,[3342]=1288561}
local tips={[1258572]="Stay clear of the tank side",[1304936]="Run 20 yd from the boss",[1269546]="Interrupt Shriek",[1271351]="Move away from the group",[1258971]="Move away from the group",[1285990]="Run against the wind",[1313330]="Carry bomb away from group",[1290793]="Carry mark to the side",[1286114]="Rotate together",[1322304]="Stay behind the boss"}
local hud
local function textIfChanged(label,value)
 if label.frgText~=value then label.frgText=value;label:SetText(ns.L(value)) end
end
local function label(f,y,x,w)
 local l=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
 l:SetWidth(w or 258);l:SetPoint("TOP",x or 0,y);l:SetWordWrap(false)
 l:SetShadowOffset(1,-1)
 return l
end
local function create(panel)
 local f=CreateFrame("Frame",nil,panel)
 hud=f;ns.hud=f;f:SetPoint("BOTTOM",panel,"TOP",0,95);f:SetSize(258,94)
 f.health=CreateFrame("StatusBar",nil,f)
 f.health:SetPoint("BOTTOM",0,0);f.health:SetSize(220,18)
 f.health:SetStatusBarTexture("Interface\\Buttons\\WHITE8X8")
 f.health:SetStatusBarColor(.15,.43,.33)
 f.health:SetMinMaxValues(0,1)
 local bg=f.health:CreateTexture(nil,"BACKGROUND");bg:SetAllPoints();bg:SetColorTexture(.02,.03,.04,.89)
 f.title=label(f.health,-2)
 f.ticks={}
 for i=1,3 do
    local x=f.health:CreateTexture(nil,"ARTWORK")
    x:SetSize(2,18);x:SetColorTexture(1,.75,.22,1);f.ticks[i]=x
 end
 f.hint=label(f,-5);f.hint:SetTextColor(1,.8,.33)
 f.range=label(f,-22);f.role=label(f,-39)
 f.a=label(f,-56,-62,122);f.b=label(f,-56,62,122)
end
-- Only player-to-unit distances. Never infer separation between two allies.
function ns.spacing(yards,measure)
 if not UnitDistanceSquared or not UnitIsUnit or not IsInRaid or not GetNumGroupMembers then return "CHECK" end
 local raid,n=safe(IsInRaid()),safe(GetNumGroupMembers())
 if raid==nil or not n or n<2 or n>(raid and 40 or 5) then return "CHECK" end
 local count,selves,nearest=0,0,math.huge
 local units,limit=raid and raidUnits or partyUnits,yards*yards
 for i=1,raid and n or n-1 do
    local u=units[i]
    local me=safe(UnitIsUnit("player",u))
    if me then selves=selves+1
    elseif me==false then
        local d,known=UnitDistanceSquared(u)
        d=safe(d)
        if safe(known)==true and type(d)=="number" and d>=0 and d<math.huge then
            if d<=limit and not measure then return "SPREAD" end
            if d<nearest then nearest=d end
            count=count+1
        end
    end
 end
 if yards>0 and nearest<=limit then return "SPREAD",math.floor(math.sqrt(nearest)*10)/10 end
 if count==n-1 and selves==(raid and 1 or 0) then return "SAFE",math.floor(math.sqrt(nearest)*10)/10 end
 return "CHECK"
end
local function spacing(e,f,gap,t,preview,betweenShots)
 if not gap then
    e.rangeGap,e.rangeState,e.rangeAt,e.rangeText=nil,nil,nil,nil
    textIfChanged(f.range,"")
    return
 end
 if gap==e.rangeGap and t<(e.rangeAt or 0) and (betweenShots or t<(e.rangeLast or 0)+.5) then return end
 local state="CHECK"
 if preview then

 else
    local ok,result=pcall(ns.spacing,gap)
    if ok then state=result end
 end
 if state=="SAFE" and e.rangeState=="SPREAD" and gap==e.rangeGap and t>=(e.safePing or 0)
    and not (e.call and e.call.expires>t and (e.call.kickCast or e.call.level>=7)) then
    e.safePing=t+4
    ns.sound(e.db,"raidping",1,nil,preview)
 end
 e.rangeAt,e.rangeLast=t+(betweenShots and 1 or .5),t
 if gap==e.rangeGap and state==e.rangeState then return end
 e.rangeGap,e.rangeState=gap,state
 local color=state=="SAFE" and "|cff72da9e" or state=="SPREAD" and "|cffff785e" or "|cffffcc68"
 e.rangeText=color..state.."  •  "..gap.." yd|r"
 textIfChanged(f.range,e.rangeText)
end
function ns.watch(e,t,panel,preview,call)
 if not hud then create(panel);ns.layoutBars() end
 local f=hud
 if e.lite then
    if not f.compact or not f:IsShown() then
        f.health:Hide();f.role:Hide();f.hint:Hide();f.a:Hide();f.b:Hide()
        f.lastPct=false;f:Show()
    end
 elseif not f:IsShown() or f.compact then
    f.role:Show();f.hint:Show();f.a:Show();f.b:Show();f:Show()
 end
 f.compact=e.lite
 local id=e.profile.id
 local pct=e.healthValue
 if not e.lite and not preview and e.hpDirty and UnitExists and safe(UnitExists("boss1")) and UnitHealth and UnitHealthMax then
    e.hpDirty=nil; pct=nil
    local hp,cap=safe(UnitHealth("boss1")),safe(UnitHealthMax("boss1"))
    if hp and cap and cap>0 then pct=math.min(1,math.max(0,hp/cap)) end
    e.healthValue=pct
 end
 if pct then
    if f.lastPct~=pct then
        f.lastPct=pct
        f.health:SetValue(pct);f.health:Show()
        textIfChanged(f.title,("Boss 1   %.1f%%"):format(100*pct))
    end
    if f.boss~=id then
        f.boss=id
        for i,v in ipairs(f.ticks) do
            local at=markers[id] and markers[id][i]
            if at then v:ClearAllPoints();v:SetPoint("CENTER",f.health,"LEFT",at*2.2,0);v:Show() else v:Hide() end
        end
    end
 elseif f.lastPct~=false then f.lastPct=false;f.health:Hide() end
 if id==3349 and not preview then ns.chainDistance(e,t,call) end
 local c=e.call and e.call.expires>t and e.call
 -- Onyxia: keep the existing 10 yd safety margin throughout the air phase.
 local air=id==1084 and e.stage==2
 local fire=air and e.fireball and t-e.fireball.at<3.6 and e.fireball
 if e.lite and e.pending and gaps[e.pending.id] then
    e.spreadGap,e.spreadUntil=gaps[e.pending.id],t+2.35
 end
 local gap=air and 10 or c and gaps[c.id] or (e.spreadUntil and t<e.spreadUntil and e.spreadGap)
 local hint=ns.wildHint(e,t) or (c and tips[c.id])
 for _,v in pairs(e.cues) do
    if v.untilTime>t then
        hint=tips[v.id] or hint
        local needed=carrierGaps[v.id] or gaps[v.id]
        if needed and (not gap or needed>gap) then gap=needed end
        if bombs[v.id] and v.expiry and v.expiry>t and v.expiry-t<=2.1 and not v.endWarn then
            v.endWarn=true
            call(e,"expiry","EXPIRING • Stay out",7,t,1.8,v.id)
            if e.call and e.call.id==v.id then e.call.deadline=v.expiry;e.call.expires=v.expiry end
        end
    end
 end
 if fire and not fire.mine and (not c or c.level<7) then
    hint=fire.high and "HIGH THREAT • SPREAD" or "FIREBALL • SPREAD"
 end
 textIfChanged(f.hint,hint or "")
 spacing(e,f,gap,t,preview,air and not fire)
 if e.lite then return end
 local live=e.liveLabel
 if e.fix and e.fix.untilTime>t then
    local fxt=e.fix
    live="Fixate  >  "..fxt.name..(fxt.ends and ("  %.1fs"):format(math.max(0,fxt.ends-t)) or "")
 end
 textIfChanged(f.role,e.nextKick and e.nextKick>t and "NEXT KICK   •   Stand by" or live or "")
 if not tanks[id] or not e.raidTanks then
    textIfChanged(f.a,"");textIfChanged(f.b,"")
    return
 end
 local names={}
 for _,v in pairs(e.raidTanks) do
    if v.name then names[#names+1]=v.name.."   "..v.value end
 end
 table.sort(names)
 textIfChanged(f.a,names[1] or "");textIfChanged(f.b,names[2] or "")
end
function ns.tankUnit(e,unit,t)
 local spell=tanks[e.profile.id]
 if not spell or not UnitName then return end
 local name=ns.unitLabel(unit)
 if not name then return end
 local value="–"
 for i=1,40 do
    local a,readable=ns.harmfulAt(e,unit,i)
    if not readable then value="?";break end
    if not a then break end
    if safe(a.spellId)==spell then
        local n=safe(a.applications)
        value=n and ("x"..math.max(1,n)) or "?"
        break
    end
 end
 e.raidTanks=e.raidTanks or {}
 e.raidTanks[unit]={name=name,value=value,at=t}
end
function ns.note() end
function ns.defensiveCast(e,id)
 if not id then return end
 if ns.defenses[id] or id==e.db.defensive then e.used=(e.used or 0)+1 end
end
function ns.logCast(e,row,t)
 if e.demo then return end

 local id=row.rule.id
 local rule=ns.calls[id]
 if rule and rule[1]~="stop" and not (rule[1]=="front" and e.role=="TANK") then
    row.lastNotice=nil
 end
end
function ns.kickTurn(e,c,t,call)
 if c.locked~=false or not ns.calls[c.id] or ns.calls[c.id][1]~="stop" then return end
 if e.turnAt and t-e.turnAt<.5 then return end
 e.turnAt=t
 local k=e.db.rotation
 if not k then return end
 e.turn=(e.turn or 0)%k.total+1
 c.mine=e.turn==k.slot
 e.nextKick=nil
 if not c.mine and (e.turn%k.total+1)==k.slot then
    e.nextKick=t+5
    call(e,"nextkick","NEXT KICK",3,t,2,c.id)
 end
end
function ns.kickOutcome(e,id,t)
 local c=e.casting
 if c and c.mine and c.id==id and not c.escaped and t<=c.ends+.8 then
    c.escaped=true
    e.missed=(e.missed or 0)+1
    ns.note(e,t,"Assigned cast completed",id)
 end
end

