if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local addon,ns=...
local safe=ns.safe
local driver=CreateFrame("Frame")
local db,engine,start,preview
local function elapsed()
    return (start and GetTime()-start or 0)
end
ns.now=elapsed
local function snap(v)
    return db.snap==false and v or math.floor(v/10+.5)*10
end
local panel=CreateFrame("Frame","EmberframeRaidSignalsPanel",UIParent)
-- Compatibility for the optional personal status bar.
if not ForeverRaidGuidePanel then ForeverRaidGuidePanel=panel end
panel:SetSize(220,126)
panel:SetFrameStrata("MEDIUM")
panel:SetClampedToScreen(true)
panel:SetMovable(true)
panel:RegisterForDrag("LeftButton")
panel:Hide()
-- A visible personal indicator owns only its current spell.
local displayed={}
function panel:CopyPersonalSpells(out)
    for _,id in pairs(displayed) do out[id]=true end
end
function ns.personalDisplay(frame,id)
    id=safe(id)
    if preview or type(id)~="number" or id<=0 then id=nil end
    if displayed[frame]==id then return end
    displayed[frame]=id
    local bar=ForeverCDMBar
    if bar and type(bar.PersonalSpellsChanged)=="function" then pcall(bar.PersonalSpellsChanged,bar) end
end
local function rect(f,y,h,r,g,b,a)
    local tx=f:CreateTexture(nil,"BACKGROUND")
    tx:SetPoint("TOPLEFT",0,y)
    tx:SetPoint("TOPRIGHT",0,y)
    tx:SetHeight(h)
    tx:SetColorTexture(r,g,b,a)
    return tx
end
local function label(f,x,y,w,font,right)
    local t=f:CreateFontString(nil,"OVERLAY",font or "GameFontHighlightSmall")
    t:SetPoint(right and "TOPRIGHT" or "TOPLEFT",x,y)
    t:SetWidth(w)
    t:SetJustifyH(right and "RIGHT" or "LEFT")
    t:SetWordWrap(false)
    t:SetShadowOffset(1,-1)
    return t
end
-- Resolve shared media when the encounter opens, after optional addons load.
local fallback=STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF"
local face,fill=fallback,"Interface\\Buttons\\WHITE8X8"
local icePath="Interface\\AddOns\\EmberframeRaidSignals\\"
local function media()
    face=UNIT_NAME_FONT or fallback
end
local function font(t,size)
    if not t:SetFont(face,size,"OUTLINE") and face~=fallback then t:SetFont(fallback,size,"OUTLINE") end
    t:SetShadowOffset(1,-1)
end
local function border(parent,anchor,pad)
    local bg=parent:CreateTexture(nil,"BACKGROUND")
    bg:SetPoint("TOPLEFT",anchor,"TOPLEFT",-pad,pad)
    bg:SetPoint("BOTTOMRIGHT",anchor,"BOTTOMRIGHT",pad,-pad)
    bg:SetColorTexture(0,0,0,.94)
    return bg
end
local function setupBar(f,w,h)
    f:SetSize(w,h)
    f:SetStatusBarTexture(fill)
    f:SetMinMaxValues(0,30)
    f.trim=border(f,f,1)
    local base=f:CreateTexture(nil,"BORDER")
    f.track=base
    base:SetAllPoints(f)
    base:SetColorTexture(.025,.034,.045,.87)
    f.spell=f:CreateTexture(nil,"ARTWORK")
    f.spell:SetPoint("LEFT",f,"LEFT",0,0)
    f.spell:SetSize(h,h)
    f.spell:SetTexCoord(.07,.93,.07,.93)
    f.name=label(f,h+4,-3,w-h-54)
    f.left=label(f,-4,-3,49,nil,true)
    font(f.name,14)
    font(f.left,14)
    f.name:SetTextColor(1,1,1)
end
local title=label(panel,1,-1,167,"GameFontNormal")
local clock=label(panel,-1,-1,48,nil,true)
local cap=rect(panel,1,19,1,1,1,1)
cap:SetTexture(icePath.."IcePlate.tga")
cap:Hide()
local bars={}
for i=1,3 do
    local f=CreateFrame("StatusBar",nil,panel)
    setupBar(f,220,20)
    bars[i]=f
end
-- Each new personal effect gets one animated cue, independent of the timer panel.
local warnings={}
local function animate(f,age)
    local scale=1
    if age<.13 then scale=.72+.40*(1-(1-age/.13)^2)
    elseif age<.30 then scale=1+.12*(1-(age-.13)/.17)^2 end
    f.content:SetScale(db.motion==false and 1 or scale)
    if f.cue and f.cue.rule and f.cue.rule.ground then f:SetAlpha(1);return end
    f:SetAlpha(math.max(0,math.min(1,(ns.popupSeconds-age)/.36)))
end
local function makeWarning(i,standalone)
    local f=CreateFrame("Frame",nil,UIParent)
    f:SetFrameStrata("HIGH")
    f:SetSize(1,1)
    f:EnableMouse(false)
    f:SetPoint("CENTER",UIParent,"CENTER",0,110+(i-1)*76)
    local body=CreateFrame("Frame",nil,f)
    f.content=body
    body:SetPoint("CENTER",f,"CENTER")
    body:EnableMouse(false)
    body:SetSize(350,54)
    f.reason=label(body,72,-1,245,"GameFontHighlightSmall")
    f.bracket=body:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    f.bracket:SetPoint("RIGHT",body,"LEFT",-8,0)
    f.bracket:SetText(ns.L("»"))
    f.endBracket=body:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    f.endBracket:SetPoint("LEFT",body,"RIGHT",4,0)
    f.endBracket:SetText(ns.L("«"))
    f.icon=body:CreateTexture(nil,"ARTWORK")
    f.icon:SetSize(44,44)
    f.icon:SetPoint("LEFT",body,"LEFT",9,0)
    f.iceRim=body:CreateTexture(nil,"BORDER")
    f.iceRim:SetPoint("TOPLEFT",f.icon,"TOPLEFT",-2,2)
    f.iceRim:SetPoint("BOTTOMRIGHT",f.icon,"BOTTOMRIGHT",2,-2)
    f.iceRim:SetTexture(icePath.."IceFrame.tga")
    f.iceRim:Hide()
    f.arc=ns.arc(body,f.icon,33)
    f.seconds=body:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    f.seconds:SetPoint("CENTER",f.icon,"CENTER")
    f.seconds:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",20,"THICKOUTLINE")
    f.seconds:SetTextColor(1,1,1)
    f.icon:SetTexCoord(.07,.93,.07,.93)
    local s=body:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    f.command=s
    s:SetPoint("LEFT",body,"LEFT",72,-9)
    s:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF",26,"OUTLINE")
    s:SetShadowOffset(2,-2)
    s:SetShadowColor(0,0,0,1)
    s:SetTextColor(1,.84,.29)
    s:SetWordWrap(false)
    f:SetScript("OnUpdate",function(self)
        if self.cue and start then
            local age=elapsed()-(self.cue.remindAt or self.cue.at)
            local deadline=self.cue.expiry or self.cue.deadline
            if deadline then ns.paint(self.arc,(deadline-elapsed())/math.max(.1,deadline-self.cue.at)) end
            if age<.32 or age>ns.popupSeconds-.4 then animate(self,age) end
        end
    end)
    f:Hide()
    if standalone then return f end
    warnings[i]=f
end
for i=1,5 do makeWarning(i) end
local spoken={
 [1269045]="dream",
 [1311134]="stacks",[1293569]="flood",[1292328]="poison",[1305867]="pulse",
 [1292397]="bombs",[1292375]="charm",[1295752]="orb",[1292396]="knives",
 [1285606]="avatar",[1292832]="sonya",[1292989]="shadows",[1295984]="portal",
 [1296016]="marks",[1295687]="slash",[1298801]="totems",[1302496]="totems",
 [1308194]="trap",[22686]="fear",[1297517]="breath",["Rain of Arrows"]="arrows",
 [1306794]="rage",[1293958]="cone",[1263086]="scream",[1269546]="shriek",
 [1289129]="hurricane",["Crushing Brambles"]="brambles",[1269047]="spirits",
 [1296416]="lightning",[1285990]="wind",[1271848]="wail",[1271351]="lunar",
 [1302770]="ice",[1292465]="ravish",[1292327]="ravish",[1291080]="meteor",[1315458]="sporesoon",
 [1288490]="beam",[1304518]="crystals",[1289133]="swarm",[1293180]="nova",
 [1296873]="runic",[1305053]="blade",
 [1250316]="adds",[1315307]="adds",[1294092]="adds",[1269555]="adds",[1334278]="brambles",
 [1293400]="adds",["Claw wave"]="bear",["Talon wave"]="adds",["Summon Totem"]="totems",
}
local function call(e,key,text,level,now,delay,id,timer,combinedClip)
    if (e.lite and key~="fireball" and key~="boulder" and key~="expiry" and key~="safe" and key~="fixate") then return end
    -- Different mechanics can share the generic alert sound.
    local tactical=id and ns.calls[id] and ns.calls[id].tactic
    local throttle=(timer or tactical) and id or key=="alert" and id and (id==1292327 or ns.calls[id] or ns.raidHints[id]) and id or key
    if e.lastCall[throttle] and now-e.lastCall[throttle]<delay then return end
    if e.call and e.call.expires>now and e.call.level>=level then return end
    if timer then
        local clip=combinedClip or timer.timerVoice
        local direct=clip=="prepare" or clip=="away" or clip=="front"
        -- Only hand off a matching, live timeline highlight. Never drop an
        -- estimated warning or a combined call because a hook exists.
        local delegated=timer.live and timer.highlightAt and now-timer.highlightAt<6 and not combinedClip
        local wait
        if not delegated then wait=ns.sound(db,direct and clip or "prepare",level,nil,preview,nil,not direct and clip or nil) end
        if wait then timer.retryAt=now+wait+.01;return end
        timer.timerAt,timer.retryAt,timer.lastNotice=now,nil,now
        timer.calledDue=timer.when or timer.live or timer.due

        e.timerCounts=e.timerCounts or {}
        e.timerCounts[id]=(e.timerCounts[id] or 0)+1
        if timer.live then  end
        e.lastCall[throttle]=now
        e.call={text=text,level=level,at=now,expires=now+1.55,id=id,timer=true}
        return
    end
    e.lastCall[throttle]=now
    e.call={text=text,level=level,at=now,expires=now+2.35,id=id}
    if id and e.map[id] then e.map[id].lastNotice=now end
    local sound=key
    if key=="personal" then
        local _,spell=ns.defensive()
        if spell==11426 or spell==13031 or spell==13032 or spell==13033 then sound="barrier" end
    end
    local cue
    if not e.demo then
        if key=="raidping" and (id==18392 or id==1298428) then cue="adds"
        elseif key=="alert" or key=="raidping" or key=="soon" or key=="risk"
            or (key=="prepare" and id==1311134) or (key=="movenow" and id==1297517) then cue=spoken[id] end
    end
    local row=id and e.map[id]
    if row and row.rule.tactic and not e.demo then
        -- Keep personal instructions, kicks, countdowns and combined warnings separate.
        if combinedClip=="actclosetank" then cue=combinedClip
        elseif key=="raidping" or ns.calls[id] and key==ns.calls[id][1] or id==18435 and key=="front"
            or id==1297517 and key=="movenow" then
            cue=row.timerVoice
            if row.timerAt and now-row.timerAt<5 or row.warningAt and now-row.warningAt<2.5
                or row.highlightAt and now-row.highlightAt<4 then return end
        end
    end
    if not (e.silent and (level<5 or id==1269868)) then ns.sound(db,sound,level,key=="fireball" and id or nil,preview,nil,cue) end
end
local mover=CreateFrame("Frame",nil,UIParent)
mover:SetSize(350,54)
mover:SetFrameStrata("DIALOG")
mover:SetMovable(true)
mover:SetClampedToScreen(true)
mover:EnableMouse(true)
mover:RegisterForDrag("LeftButton")
mover:Hide()
-- An independent cast lane and persistent player effects leave the centre clear.
local cast=CreateFrame("StatusBar",nil,panel)
setupBar(cast,220,27)
cast:SetPoint("BOTTOM",panel,"BOTTOM",0,0)
cast:SetFrameStrata("HIGH")
cast:SetMinMaxValues(0,1)
cast:EnableMouse(false)
cast:Hide()
local badges={}
for i=1,4 do
    local f=CreateFrame("Frame",nil,UIParent)
    badges[i]=f
    f:SetFrameStrata("HIGH")
    f:EnableMouse(false)
    f:SetSize(56,56)
    f.outline=border(f,f,2)
    f.icon=f:CreateTexture(nil,"ARTWORK")
    f.icon:SetAllPoints(f)
    f.icon:SetTexCoord(.07,.93,.07,.93)
    f.time=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    f.time:SetPoint("CENTER",0,0)
    f.stacks=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
    f.stacks:SetPoint("BOTTOMRIGHT",1,0)
    f.stacks:SetTextColor(1,.82,.16)
    f.caption=f:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    f.caption:SetPoint("TOP",f,"BOTTOM",0,-3)
    f.caption:SetWidth(70)
    f.caption:SetWordWrap(false)
    f:Hide()
end
-- Imminent mechanics move above the ordinary timer stack.
local urgentBars={}
for i=1,3 do
    local f=CreateFrame("StatusBar",nil,panel)
    setupBar(f,220,23)
    f:SetPoint("BOTTOMLEFT",panel,"TOPLEFT",0,10+(i-1)*26)
    f:SetMinMaxValues(0,5)
    f:Hide()
    urgentBars[i]=f
end
local function confidence(f,row)
    local mode=row.hint and 2 or row.live and not row.approx and 1 or (row.last or row.linked or row.inferred) and 2 or 3
    if f.confidenceMode==mode then return end
    f.confidenceMode=mode
    if mode==1 then f.left:SetTextColor(.43,.92,.62)
    elseif mode==2 then f.left:SetTextColor(1,.83,.36)
    else f.left:SetTextColor(.8,.82,.86) end
end
local function imminent(rows,t)
    -- Only reorder this temporary display list. Keep the model chronological.
    local front=0
    for pass=1,2 do
        for i=front+1,#rows do
            local row=rows[i]
            if front==3 or row.when>t+5 then break end
            if not row.hint and not row.open and not row.windowed and (pass==2 or row.live) then
                front=front+1
                if i~=front then table.insert(rows,front,table.remove(rows,i)) end
            end
        end
    end
    local count=0
    for i,f in ipairs(urgentBars) do
        local row=rows[i]
        if row and not row.hint and row.when-t<=5 and not row.open and not row.windowed then
            local left=row.when-t
            count=i
            if f.current~=row.rule then
                f.current=row.rule
                local icon
                if not ns.waveIcons[row.rule.id] and C_Spell and C_Spell.GetSpellTexture then
                    local ok,value=pcall(C_Spell.GetSpellTexture,row.rule.id)
                    if ok then icon=safe(value) end
                end
                f.spell:SetTexture(ns.waveIcons[row.rule.id] or icon or 134400)
                f.name:SetText(ns.L(row.rule.title))
            end
            confidence(f,row)
            f:SetValue(left)
            f.left:SetText((row.live and not row.approx and "%.1f" or "~%.1f"):format(left))
            if db.iceDesign and left>=2 then f:SetStatusBarColor(.21,.89,1)
            else f:SetStatusBarColor(.86,left<2 and .13 or .39,.09) end
            f:Show()
        else f:Hide() end
    end
    return count
end
local function configure(look)
    local ice=look=="ice" or (look==nil and db.iceDesign==true)
    face=fallback
    pcall(media)
    if db.face=="WoW" then face=fallback end
    panel:SetAlpha(db.opacity or 1)
    local function skin(f,size,num,isCast)
        if ice then
            f:SetStatusBarTexture(icePath..(isCast and "IceFill.tga" or "IceTimer.tga"))
            f.trim:SetColorTexture(.15,.43,.65,.95)
            f.track:SetColorTexture(.026,.052,.11,.99)
        else
            f:SetStatusBarTexture(fill)
            f.trim:SetColorTexture(0,0,0,.94)
            f.track:SetColorTexture(.025,.034,.045,.87)
        end
        font(f.name,size);font(f.left,num)
        f.height=nil
    end
    ns.ringStyle(ice)
    cap:SetShown(ice)
    title:ClearAllPoints();clock:ClearAllPoints()
    title:SetPoint("TOPLEFT",ice and 6 or 1,-1)
    clock:SetPoint("TOPRIGHT",ice and -6 or -1,-1)
    for _,f in ipairs(urgentBars) do skin(f,15,16) end
    font(title,14);font(clock,14)
    for _,f in ipairs(bars) do skin(f,14,14) end
    skin(cast,15,15,true)
    for _,f in ipairs(badges) do font(f.time,23);font(f.stacks,21);font(f.caption,11) end
    for _,f in ipairs(warnings) do
        font(f.reason,15);font(f.seconds,22)
        f.iceRim:SetShown(ice)
        f.bracket:SetShown(not ice);f.endBracket:SetShown(not ice)
        f.reason:ClearAllPoints();f.command:ClearAllPoints()
        f.reason:SetPoint("TOPLEFT",f.content,"TOPLEFT",72,-1)
        f.command:SetPoint("LEFT",f.content,"LEFT",72,-9)
    end
end
-- Swap the visual hierarchy only for a confirmed personal Fireball.
-- The original model, voice, targeting checks and countdown are untouched.
local function iceNotice(f,fireball)
    f.command:ClearAllPoints();f.reason:ClearAllPoints()
    if fireball then
        f.command:SetPoint("LEFT",f.content,"LEFT",72,13)
        f.reason:SetPoint("TOPLEFT",f.content,"TOPLEFT",72,-31)
        font(f.command,30);font(f.reason,22)
        f.command:SetText(ns.L(ns.de and "FEUERBALL AUF DIR" or "FIREBALL ON YOU"))
        f.reason:SetText(ns.L(ns.de and "ABSTAND • 10 M" or "SPREAD NOW • 10 YD"))
        f.command:SetTextColor(1,1,1)
        f.reason:SetTextColor(1,.73,.19)
        ns.tint(f.arc,.38,.84,1)
    else
        f.reason:SetPoint("TOPLEFT",f.content,"TOPLEFT",72,-1)
        f.command:SetPoint("LEFT",f.content,"LEFT",72,-9)
        font(f.reason,16)
    end
end
-- Well of Sorrow: raw aura data goes only to display widgets. Opaque
-- applications are never compared, counted, stored or used for decisions.
local wellIcons={}
local function wellIcon(slot,a,confirmed)
    local f=wellIcons[slot]
    if not f then
        f=CreateFrame("Frame",nil,ns.stackPoint)
        f:SetFrameStrata("HIGH")
        f:SetSize(48,48)
        f:SetPoint("TOPLEFT",ns.stackPoint,"CENTER",-30,28-(slot-1)*54)
        f:EnableMouse(false)
        border(f,f,2)
        f.icon=f:CreateTexture(nil,"ARTWORK")
        f.icon:SetAllPoints(f)
        f.count=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
        f.count:SetPoint("CENTER",0,0)
        font(f.count,28)
        f.count:SetTextColor(1,.87,.24)
        wellIcons[slot]=f
    end
    f:Hide()
    f.icon:SetTexture(a.icon)
    f.count:SetText("")
    local count=safe(a.applications)
    if type(count)=="number" then
        f.count:SetText(ns.L(tostring(math.max(1,count))))
    elseif issecretvalue and issecretvalue(a.applications) then
        pcall(f.count.SetText,f.count,a.applications)
    end
    f:Show()
    ns.personalDisplay(f,confirmed and 1293537 or safe(a.spellId))
end
local function wellAuras(e)
    for _,f in ipairs(wellIcons) do f:Hide();ns.personalDisplay(f) end
    if not ns.enabled(e.db,3483,"me:1293537") or not C_UnitAuras or (UnitIsDeadOrGhost and safe(UnitIsDeadOrGhost("player"))) then return end
    local api=C_UnitAuras
    local matched
    if api.GetPlayerAuraBySpellID and not e.lookupDisabled then
        local ok,a=pcall(api.GetPlayerAuraBySpellID,1293537)
        if not ok then e.lookupDisabled=true
        elseif ns.readableTable(a) then matched=a;e.wellData=a end
    end
    local n=0
    if not matched and api.GetAuraDataByIndex and not e.indexDisabled then
        for i=1,40 do
            local a=ns.harmfulAt(e,"player",i)
            if not a then break end
            local id=safe(a.spellId)
            if id==1293537 then matched=a;break end
            if not id and n<3 then
                n=n+1
                wellIcon(n,a)
            end
        end
    end
    if matched then
        for i=2,n do wellIcons[i]:Hide() end
        wellIcon(1,matched,true)
        e.wellSeen=true
    end
end
-- Both debuff groups are independent of the boss timer panel. The Well's
-- display-only stack column occupies the left lane during that encounter.
function ns.placeBadge(f,i,slot)
    f:ClearAllPoints()
    if slot then
        local x=engine and engine.profile.id==3483 and 36 or -28
        f:SetPoint("TOPLEFT",ns.stackPoint,"CENTER",x,28-(slot-1)*82)
    else
        f:SetPoint("CENTER",ns.badgePoint,"CENTER",111-(i-1)*74,0)
    end
end
local function drawBadges(t)
    if not next(engine.cues) and not engine.hadBadges then return end
    engine.hadBadges=next(engine.cues)~=nil
    local visible=engine.badgeRows or {}
    engine.badgeRows=visible
    for i=#visible,1,-1 do visible[i]=nil end
    if not (UnitIsDeadOrGhost and safe(UnitIsDeadOrGhost("player"))) then
        for _,v in pairs(engine.cues) do
            if v.untilTime>t and (not v.expiry or v.expiry>t) and not (v.id==1293537 and wellIcons[1] and wellIcons[1]:IsShown())
                and (not engine.lite or (v.stacks and v.stacks>0)) then visible[#visible+1]=v end
        end
    end
    if #visible>1 then table.sort(visible,function(a,b)
        if a.level==b.level then return a.rule.title<b.rule.title end
        return a.level>b.level
    end) end
    local stackSlot=0
    for i,f in ipairs(badges) do
        local v=visible[i]
        if v then
            local slot
            if v.stacks and v.stacks>0 then
                stackSlot=stackSlot+1
                slot=stackSlot
            end
            if f.stackSlot~=slot then
                f.stackSlot=slot
                ns.placeBadge(f,i,slot)
            end
            if f.current~=v then
                f.current=v
                local icon=v.icon
                if not icon and C_Spell and C_Spell.GetSpellTexture then
                    local ok,value=pcall(C_Spell.GetSpellTexture,v.id)
                    if ok then icon=safe(value) end
                end
                f.icon:SetTexture(icon or 134400)
                f.caption:SetText(ns.L(v.rule.title))
                local size=v.level>=7 and 60 or 56
                f:SetSize(size,size)
                if v.level>=7 then f.outline:SetColorTexture(1,.25,.13,1)
                else f.outline:SetColorTexture(.2,.62,1,1) end
                f:Show()
            end
            local left=v.expiry and v.expiry-t
            f.time:SetText(left and (left<3 and ("%.1f"):format(left) or tostring(math.ceil(left))) or "")
            if left and left<=3 then f.time:SetTextColor(1,.37,.22) else f.time:SetTextColor(1,1,1) end
            f.stacks:SetText(slot and tostring(v.stacks) or "")
            ns.personalDisplay(f,v.displaySpell or v.id)
        elseif f.current then f.current=nil;f:Hide();ns.personalDisplay(f) end
    end
end
-- Display only. The client handles spell text, texture and duration directly.
-- No comparisons, formatting, storage or decisions based on protected values.
local function actorID(unit)
    local n=UnitCreatureID and safe(UnitCreatureID(unit))
    if type(n)=="number" then return n end
    local guid=UnitGUID and safe(UnitGUID(unit))
    if type(guid)=="string" then return tonumber(guid:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-") or "") end
end
function ns.gloomUnit(e,unit,t,npc)
    if not unit or e.gloomLocked or t>65 or e.demo or e.lite then return end
    npc=npc or actorID(unit)
    if npc==265113 and t<16 and not e.gloomWaiting then
        if UnitAffectingCombat and safe(UnitAffectingCombat(unit))==false then return end
        e:gloomStart(nil,false)
    elseif npc==250070 and UnitAffectingCombat and safe(UnitAffectingCombat(unit)) then
        if t<6 then e:gloomStart(0,true)
        elseif e.gloomWaiting and t>=6 then e:gloomStart(t,true) end
    end
end
local raidActors={
    [3337]={[249790]=true},[3344]={[250076]=true},
    [3339]={[250080]=true,[250081]=true},[3340]={[257638]=true,[250071]=true},
    [3338]={[250070]=true},[3345]={[250075]=true,[254472]=true},
    [3346]={[250077]=true},[3341]={[249787]=true},
    [3342]={[253861]=true,[254160]=true,[254161]=true},
    [1084]={[10184]=true}, [3491]={[259867]=true}, [3483]={[259866]=true},
    [3489]={[259902]=true,[271308]=true}, [3484]={[259907]=true},
    [3486]={[259904]=true}, [3487]={[259911]=true}, [3485]={[259905]=true,[259906]=true},
}
local bossUnits={"boss1","boss2","boss3","boss4","boss5"}
local mirror
local function mirrorUnit(u,bar)
    if (u=="target" or u=="focus") and (not UnitCanAttack or not safe(UnitCanAttack("player",u))) then return end
    if u~="target" and UnitExists and not safe(UnitExists(u)) then return end
    local duration=UnitCastingDuration(u)
    local read=UnitCastingInfo
    if not (issecretvalue and issecretvalue(duration)) and not duration and UnitChannelDuration then
        duration=UnitChannelDuration(u)
        read=UnitChannelInfo
    end
    if not read or (not (issecretvalue and issecretvalue(duration)) and not duration) then return end
    local n,_,tex=read(u)
    bar=bar or mirror
    bar.name:SetText(n)
    bar.spell:SetTexture(tex)
    bar.left:SetText(ns.L(u=="target" and "Target" or u=="focus" and "Focus" or u=="boss2" and "Boss 2" or u=="boss1" and "Boss 1" or "Boss"))
    bar:SetTimerDuration(duration)
    bar:Show()
    return true
end
local function hideMirrors()
    mirror:Hide()
    if mirror.extra then mirror.extra:Hide() end
end
local function refreshMirror()
    hideMirrors()
    if not engine then
        if UnitAffectingCombat and safe(UnitAffectingCombat("target")) and UnitThreatSituation and type(safe(UnitThreatSituation("player","target")))=="number" then mirrorUnit("target") end
        return
    end
    local active=engine.casting
    local second=mirror.extra
    local primary=active and active.unit
    local paired=false
    local function consider(u)
        if not u or u==primary or paired then return end
        if not primary then
            if mirrorUnit(u) then primary=u end
        elseif second and ((primary:match("^boss%d$") and u:match("^boss%d$")) or
            (UnitIsUnit and safe(UnitIsUnit(primary,u))==false)) then
            paired=mirrorUnit(u,second)
        end
    end
    for i=1,5 do
        if paired then break end
        consider(bossUnits[i])
    end
    if engine.tankCastUnits then
        for i=1,2 do
            local u=engine.tankCastUnits[i]
            if u and engine.tankTargets and engine.tankTargets[i]==u then
                local npc=actorID(u)
                local actors=raidActors[engine.profile.id]
                if (actors and actors[npc]) or ((not actors or not npc) and UnitClassification and safe(UnitClassification(u))=="worldboss") then
                    consider(u)
                end
            end
        end
    end
    consider("target")
    consider("focus")
    if second and not paired and engine.plateCasts then
        -- Encounter allowlist only. Validate again because unit tokens can be reused.
        for npc,unit in pairs(engine.plateCasts) do
            if actorID(unit)~=npc then engine.plateCasts[npc]=nil
            elseif not primary then
                if mirrorUnit(unit) then primary=unit;engine.plateBars=(engine.plateBars or 0)+1 end
            elseif unit~=primary and UnitIsUnit and safe(UnitIsUnit(primary,unit))==false then
                paired=mirrorUnit(unit,second)
                if paired then engine.plateBars=(engine.plateBars or 0)+1;break end
            end
        end
    end
    if not primary or active and not paired then return end
    engine.mirrorUpdates=(engine.mirrorUpdates or 0)+1
    if second and second:IsShown() then  end
end
local mirrorEvents={"UNIT_SPELLCAST_START","UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_STOP",
    "UNIT_SPELLCAST_CHANNEL_STOP","UNIT_SPELLCAST_INTERRUPTED","UNIT_SPELLCAST_DELAYED","UNIT_SPELLCAST_CHANNEL_UPDATE"}
local function watchMirror(on)
    if not on then
        if mirror and mirror.listening then
            for _,ev in ipairs(mirrorEvents) do mirror:UnregisterEvent(ev) end
            mirror:UnregisterEvent("PLAYER_TARGET_CHANGED")
            hideMirrors()
            mirror.listening=false
        end
        return
    end
    if not UnitCastingDuration or not cast.SetTimerDuration or mirror and mirror.listening then return end
    if not mirror then
        mirror=CreateFrame("StatusBar",nil,UIParent)
        setupBar(mirror,220,27)
        mirror:SetClampedToScreen(true)
        mirror:SetFrameStrata("HIGH")
        mirror:SetStatusBarColor(.68,.35,.08)
        mirror:EnableMouse(false)
        mirror:Hide()
        mirror:SetScript("OnEvent",function()
            if engine then engine.mirrorDirty=true
            elseif not pcall(refreshMirror) then mirror:Hide() end
        end)
    end
    if engine and not mirror.extra then
        local f=CreateFrame("StatusBar",nil,UIParent)
        setupBar(f,220,27)
        f:SetClampedToScreen(true)
        f:SetFrameStrata("HIGH")
        f:SetStatusBarColor(.48,.32,.69)
        f:EnableMouse(false)
        f:Hide()
        f:SetPoint("TOP",mirror,"BOTTOM",0,-3)
        mirror.extra=f
    end
    if mirror.extra then mirror.extra:SetScale(db.scale) end
    mirror:SetScale(db.scale)
    mirror:ClearAllPoints()
    mirror:SetPoint("CENTER",UIParent,"CENTER",db.cx or 0,db.cy or 0)
    for _,ev in ipairs(mirrorEvents) do pcall(mirror.RegisterUnitEvent,mirror,ev,"boss1","boss2","target","focus") end
    mirror:RegisterEvent("PLAYER_TARGET_CHANGED")
    mirror.listening=true
    if engine then engine.mirrorDirty=true else pcall(refreshMirror) end
end
local function drawCast(t)
    if mirror and mirror.listening and engine.mirrorDirty then
        engine.mirrorDirty=nil
        if not pcall(refreshMirror) then hideMirrors();engine.mirrorFailed=true end
    end
    local c=engine.casting
    if not c or t>=c.ends then
        if cast.current then cast:Hide();cast.current=nil end
        engine.casting=nil
        return
    end
    if cast.current~=c or cast.lastLocked~=c.locked then
        if mirror and mirror.listening then mirror:Hide() end
        cast.current,cast.lastLocked=c,c.locked
        cast.spell:SetTexture(c.icon or 134400)
        if c.locked==true then
            cast:SetStatusBarColor(.42,.42,.49)
            cast.name:SetText(ns.L("Locked • "..c.name))
        elseif c.locked==false then
            cast:SetStatusBarColor(.1,.64,.48)
            cast.name:SetText(ns.L("Interruptible • "..c.name))
        else
            cast.name:SetText(ns.L(c.name))
            if c.channel then cast:SetStatusBarColor(.19,.62,.7)
            elseif db.iceDesign then cast:SetStatusBarColor(.22,.77,1)
            else cast:SetStatusBarColor(.88,.47,.12) end
        end
        cast:Show()
    end
    local progress=math.min(1,math.max(0,(c.ends-t)/(c.ends-c.from)))
    cast:SetValue(c.channel and progress or 1-progress)
    cast.left:SetText(("%.1f"):format(c.ends-t))
end
local function positionAlerts()
    for i,f in ipairs(badges) do
        f:SetScale(db.alerts)
        ns.placeBadge(f,i,f.stackSlot)
    end
    mover:ClearAllPoints()
    mover:SetScale(db.alerts)
    mover:SetPoint("CENTER",UIParent,"CENTER",db.ax,db.ay)
    for i,f in ipairs(warnings) do
        f:ClearAllPoints()
        f:SetScale(db.alerts)
        f.hazardShift=nil
        f:SetPoint("CENTER",UIParent,"CENTER",db.ax,db.ay+(i-1)*76)
    end
end
mover:SetScript("OnDragStart",function(self)
    if not db.locked and not InCombatLockdown() then
        self.dragging=true
        if self.extra then self.extra:Show() end
        self:StartMoving()
    end
end)
mover:SetScript("OnDragStop",function(self)
    if not self.dragging then return end
    self.dragging=nil
    if self.extra then self.extra:Hide() end
    self:StopMovingOrSizing()
    if db.locked or InCombatLockdown() then return end
    local x,y=self:GetCenter()
    local u,v=UIParent:GetCenter()
    db.ax,db.ay=snap(x-u/db.alerts),snap(y-v/db.alerts)
    positionAlerts()
end)
local function sweep(f,v,t)
    local endAt=v.expiry or v.deadline
    local left=endAt and endAt-t
    ns.paint(f.arc,left and left/math.max(.1,endAt-v.at) or 1)
    f.seconds:SetText(left and left>0 and tostring(math.ceil(left)) or "")
end
local words={"one","two","three","four","five"}
local function countdown(t,busy)
    local best,due
    for _,r in ipairs(engine.rows) do
        local key=r.rule.id
        local time=r.live or (r.linked and r.due)
        local spec=ns.calls[key]
        if spec and spec[1]~="stop" and key~=1322304 and time and time>t and time-t<=5 and (not due or time<due)
           and not (spec[1]=="front" and engine.role=="TANK") then
            best,due=r,time
        end
    end
    engine.ringDue=due
    if not best then return end
    local left=math.ceil(due-t-0.00001)
    if left<1 then return end
    if not best.deadline or math.abs(best.deadline-due)>1 then
        best.deadline,best.number,best.command=due,nil,nil
    end
    if busy then return end
    local id=best.rule.id
    local spec=ns.calls[id]
    local handoff=best.live and best.highlightAt and t-best.highlightAt<6
    engine.silent=handoff or (id~=1304936 and (left>2 or spec[1]=="spread") and db.countdown and (db.audio or 'voice')=='voice')
    if left<=2 and not best.command then
        local command=spec[engine.role] or spec[2]
        if not spec.tactic and spec[1]=="spread" then command="SPREAD NOW"..(command:match(" (%d+ yd)") and "  "..command:match(" (%d+ yd)") or "") end
        if not engine.demo and best.timerVoice and spec[1]=="alert" then
            if not best.timerAt or t-best.timerAt>5 then
                call(engine,"alert",best.approx and best.timerEstimate or best.timerText,4,t,0,id,best)
            end
        else
            call(engine,spec[1],command,4,t,4,id)
        end
        best.command=engine.call and engine.call.id==id and engine.call.level==4
    elseif left>=4 and not best.number then
        call(engine,"prepare",spec[1]=="spread" and "Spread soon" or "Get ready",1,t,4,id)
        if engine.call and engine.call.id==id then engine.call.expires=due-2 end
    end
    engine.silent=nil
    if engine.call and engine.call.id==id then engine.call.deadline=due end
    if best.number~=left then
        best.number=left
        if not (handoff and t-best.highlightAt<1.6) and id~=1304936 and (spec[1]=="spread" or not (left<=2 and best.command)) and db.countdown and (db.audio or "voice")=="voice" then
            local word=words[left]
            if spec[1]=="spread" and left==5 then word="spreadfive" end
            ns.sound(db,word,0,nil,preview)
        end
    end
end

local function lowHealth()
    if not UnitHealth or not UnitHealthMax then return false end
    local hp,cap=safe(UnitHealth("player")),safe(UnitHealthMax("player"))
    return hp and cap and cap>0 and hp>0 and hp<=cap*.70
end
-- Prefer a real cast. Forecast only an established narrow window.
-- Use the very same sorted rows as the timer panel. No second clock,
-- recurring ticker, extra unit query or poll of the raid roster.
local function timerAdvice(e,rows,t)
    if not rows or e.demo or e.ringDue or (e.call and e.call.expires>t and e.call.level>=3) then return end
    for _,row in ipairs(rows) do
        local at=row.when
        local left=at-t
        if left>4 then break end
        local id=row.rule.id
        if not row.hint and row.timerVoice and not row.open and left>.12 and left<=row.timerLead
            and not (e.orbStopped and not row.live and (id==1295752 or id==1296873 or id==1296945))
            and not (e.profile.id==1084 and not row.live and
                ((e.stage==2 and (id==18500 or id==18435)) or
                 (e.stage==3 and (id==18392 or id==1298428 or id==1298437))))
            and (not row.liveOnly or row.live) and (not e.profile.liveOnly or row.live)
            and (not row.retryAt or t>=row.retryAt)
            and (not row.timerAt or t-row.timerAt>=5)
            and (not row.warningAt or t-row.warningAt>=3)
            and (not row.calledDue or math.abs(at-row.calledDue)>1.5)
            and (not row.last or t-row.last>2)
            and not (row.deadline and row.deadline>=t-1)
            and not (id==1308207 and e.fix and e.fix.unit=="player" and e.cues.Fixate)
            and not (row.linked and ns.calls[id]) then
            local level=(id==1258572 or id==1304936) and 4 or 3
            local other,clip,text
            if e.profile.id==3485 and (id==1292397 or id==1292375 or id==1293180) then
                other,clip,text=ns.sayaadOverlap(e,row,t)
            end
            if id==1269546 and not row.live and row.i>=3 then text="~ SHRIEK WINDOW • Watch cast bar" end
            call(e,"alert",text or (row.live and not row.approx and row.timerText or row.timerEstimate),level,t,0,id,row,clip)
            if other and row.timerAt==t then
                other.timerAt,other.lastNotice,other.calledDue=t,t,other.when
                e.lastCall[other.rule.id]=t

            end
            return
        end
    end
end
local function instructions(t,personal,rows)
    local e=engine
    -- A short, confirmed stun cast can share the screen with a personal
    -- effect. Ground hazards, fixates and tank swaps retain their priority.
    if e.pending and e.pending.id==1269868 then
        local at=e.pending.at
        e.pending=nil
        local row=e.map[1269868]
        if row and t-at<1 and e.slamUntil and t<e.slamUntil then
            local recent=row.timerAt and t-row.timerAt<4 or row.warningAt and t-row.warningAt<3
                or row.highlightAt and t-row.highlightAt<4 or e.lastCall[1269868] and t-e.lastCall[1269868]<4
            local silent=e.silent
            if recent then e.silent=true end
            call(e,"away",row.rule.action,5,t,0,1269868)
            e.silent=silent
            if e.call and e.call.id==1269868 then
                e.call.deadline,e.call.expires=e.slamUntil,e.slamUntil
            end
        end
    end
    if personal then
        e.castVoice=nil
        if e.pending and ns.calls[e.pending.id][1]=="stop" and e.casting and e.casting.id==e.pending.id and e.casting.ends>t then
            pcall(ns.kick,e,e.casting,t,call)
        end
        e.pending=nil
        -- Keep a frontal visible alongside a personal debuff.
        local b=e.map[1258572]
        if not b or e.role=="TANK" then return end
        local due=b.live or b.due
        if due and due>t and due-t<=3.1 then
            call(e,"front",b.live and "Avoid front" or "~ Avoid front",4,t,10,1258572)
        end
        return
    end
    local pending,observed=e.pending,e.castVoice
    e.pending,e.castVoice=nil,nil
    -- A confirmed start with no special instruction gets the spell's own clip.
    if observed and not pending and not e.ringDue and observed.last and t-observed.last<.8
        and (not e.call or e.call.expires<=t) and not (e.stopAura and observed.rule.id==1297966) then
        local rule=observed.rule
        local voice=observed.timerVoice
        local direct=voice=="prepare" or voice=="away" or voice=="front"
        local wait=ns.sound(db,direct and voice or "prepare",3,nil,preview,nil,not direct and voice or nil)
        if not wait then
            e.call={text=rule.title.." • "..(rule[e.role] or rule.action),level=3,at=t,expires=t+1.55,id=rule.id}
            observed.lastNotice=t

        end
    end
    if not pending then timerAdvice(e,rows,t) end
    if e.pierceAt and t-e.pierceAt<1.6 and not pending then
        e.pierceAt=nil
        local prior=e.map[1292327].timerAt
        if (not prior or t-prior>9) and (not e.call or e.call.expires<=t or e.call.level<3) then
            call(e,"alert",e.role=="TANK" and "DREADFUL PIERCE • Mitigate" or "DREADFUL PIERCE • Cover tank",3,t,6,1292327)
            if e.call and e.call.id==1292327 then e.call.expires=t+1.55 end
        end
    end
    if pending and t-pending.at<1 then
        local spec=ns.calls[pending.id]
        local key=spec[1]
        if key=="stop" then
            if e.casting and e.casting.id==pending.id and e.casting.ends>t then pcall(ns.kick,e,e.casting,t,call) end
            return
        end
        if e.role=="TANK" and key=="front" and not (spec.tactic and spec.TANK) then return end
        local message=pending.combined or spec[e.role] or spec[2]
        local row=e.map[pending.id]
        local duplicate=row and row.timerAt and t-row.timerAt<5 and not pending.combined
            and (key=="alert" or spec.tactic or key=="front" and pending.id==1322304)
        if not duplicate then
            call(e,key,key=="spread" and message:gsub("Spread out","SPREAD NOW") or message,pending.id==1270498 and 4 or 3,t,spec[3],pending.id)
        end
    end
    if not e.demo then return end
    for _,row in ipairs(e.rows) do
        local spec=ns.calls[row.rule.id]
        local exact=row.live and not row.approx
        local enabled=not row.paused and (row.live or (row.due and row.due~=row.canceledDue and not row.rangeFrom))
        if row.rule.raidHit and db.personal~="off" and enabled then
            local remaining=(row.live or row.due)-t
            if remaining>0 and remaining<=3 and (not e.lastCall.personal or t-e.lastCall.personal>=25) then
                local ok,low=pcall(lowHealth)
                if db.personal=="all" or (ok and low) then
                    call(e,"personal",exact and "BIG DAMAGE INCOMING" or "~ BIG DAMAGE INCOMING",2,t,25,row.rule.id)
                end
            end
        end
        if spec and enabled and (not row.deadline or row.deadline<t-1) then
            local due=row.live or (not row.last and row.early and row.early[row.i]) or row.due
            local left=due-t
            local token=row.event and ("live"..row.event) or row.i
            local lead=row.rule.id==1258572 and 3.1 or 3
            if left>0 and left<=lead and row.warned~=token then
                row.warned=token
                local key=spec[1]
                if key=="spread" and not exact then
                    if not e.lastCall.spread or t-e.lastCall.spread>=8 then
                        call(e,"soon","~ Spread soon",1,t,10,row.rule.id)
                    end
                elseif key=="front" and e.role~="TANK" and row.rule.id==1258572 then
                    call(e,key,exact and "Avoid front" or "~ Avoid front",4,t,10,row.rule.id)
                elseif row.rule.id==1302882 and not exact then
                    call(e,"prepare","~ SQUALL SOON • Prepare to run",3,t,10,row.rule.id)
                elseif row.rule.id==1304936 then
                    call(e,key,exact and "Move 20 yd away" or "~ Move 20 yd away",4,t,6,row.rule.id)
                elseif exact and key~="stop" and not (key=="front" and e.role=="TANK") then
                    call(e,key,spec[e.role] or spec[2],2,t,spec[3],row.rule.id)
                end
            end
        end
    end
end
local function rockAlert(t)
    call(engine,"boulder","BOULDER ON YOU",10,t,5,1291080)
    local v=engine.call
    if v and v.level==10 and v.id==1291080 then
        v.boulder=true
        v.reason="MOVE SIDEWAYS"
        engine.lastCall.rock=t
        if engine.pending and engine.pending.id==1291080 then engine.pending=nil end
    end
end
-- Never substitute the boss's threat target for the actual spell target.
local function spellOnMe(unit,expected)
    if not UnitSpellTargetName or not UnitCastingInfo or not UnitName then return end
    local _,_,_,a,b,_,_,_,id=UnitCastingInfo(unit)
    a,b=safe(a),safe(b)
    if safe(id)~=expected or not a or not b or a>GetTime()*1000 or b<=GetTime()*1000 then return end
    if UnitShouldDisplaySpellTargetName and safe(UnitShouldDisplaySpellTargetName(unit))~=true then return end
    local target=safe(UnitSpellTargetName(unit))
    local me=safe(UnitName("player"))
    if type(target)~="string" or target=="" or type(me)~="string" then return end
    if target:find("-",1,true) then
        local realm=GetNormalizedRealmName and safe(GetNormalizedRealmName())
        if realm and realm~="" then return target==me.."-"..realm end
        return
    end
    if target~=me then return false end
    if IsInRaid and safe(IsInRaid()) then
        local total=GetNumGroupMembers and safe(GetNumGroupMembers())
        if not total or total<1 then return end
        local matches=0
        for i=1,total do
            local name=safe(UnitName("raid"..i))
            if not name then return end
            if name==me then matches=matches+1 end
        end
        if matches~=1 then return end
    end
    return true
end
-- Check explicit spell targeting twice at most per cast. A threat lead
-- alone is never confirmation, and completion cannot identify the next cast.
local function checkFire(t)
    local f=engine.fireball
    if not f or not f.retry or t<f.retry then return end
    if engine.stage~=2 or t-f.at>1.3 then f.retry=nil;return end
    f.retry=not f.checked and t+.35 or nil
    f.checked=true
    for u in pairs(f.units) do
        local ok,own=pcall(spellOnMe,u,18392)
        if ok and own~=nil then
            f.retry=nil
            f.high=nil
            if own then ns.onyPersonal(engine,t,call) end
            return
        end
    end
    if f.retry and UnitThreatSituation and f.units.boss1 then
        local ok,status=pcall(UnitThreatSituation,"player","boss1")
        if ok and safe(status)==3 then f.high=true end
    end
end
local function checkRock(t)
    local r=engine.rock
    if not r or r.resolved or t-r.at>2.5 then return end
    for unit in pairs(r.units) do
        local ok,own=pcall(spellOnMe,unit,r.snow and 1302770 or 1291080)
        if ok and own~=nil then
            r.resolved=true
            if r.snow then
                if own and not (engine.call and engine.call.expires>t and engine.call.kickCast) then
                    call(engine,"move","SNOWBALL ON YOU",7,t,0,1302770)
                    local v=engine.call
                    if v and v.id==1302770 and v.at==t then v.reason="MOVE 5+ YD" end
                end
                return
            end
            local key=own and "own" or "other"
            db.rockStats[key]=db.rockStats[key]+1
            if own then rockAlert(t) end
            return
        end
    end
end
function ns.hazardEngine() return engine end
local function updateWarnings(t,rows)
    local active=engine:personalView(t)
    local hazard=ns.hazardVisible()
    local ground,expires
    for _,v in ipairs(active) do
        if v.rule.ground then ground=true end
    end
    for _,v in pairs(engine.cues) do
        if v.expiry and v.expiry>t and v.level>=5 and (not expires or v.expiry<expires) then expires=v.expiry end
    end
    local dead=not preview and UnitIsDeadOrGhost and safe(UnitIsDeadOrGhost("player"))
    if dead then
        -- A queued action cannot be used while dead. Never let it wake every frame.
        engine.pending,engine.objective=nil,nil
    else
        if not preview and engine.healthDirty then
            engine.healthDirty=nil
            pcall(ns.healthPhase,engine,t,call)
        end
        if not preview and engine.fireball then checkFire(t) end
        local rock=engine.rock
        if not preview and rock and not rock.resolved and rock.retry and t>=rock.retry then
            rock.retry=not rock.checked and t+.55 or nil
            rock.checked=true
            checkRock(t)
        end
        if engine.lite then
            engine.pending,engine.objective=nil,nil
        else
            countdown(t,#active>0)
            instructions(t,#active>0,rows)
            -- Allow the existing deferred cast read and higher-priority signals to win.
            local blind=engine.blindPending
            if blind and t-blind>=.22 then
                engine.blindPending,engine.blindUnit=nil,nil
                if t-blind<1 and #active==0 and not ground and not hazard and not engine.casting and not engine.objective and not (engine.lastRead and t-engine.lastRead<.7)
                    and not (engine.call and engine.call.expires>t) and not engine.ringDue then
                    engine.blindAt=t
                    call(engine,"prepare","BOSS CAST • Check cast bar",1,t,0)
                    if engine.call and engine.call.at==t then engine.call.expires=t+1.15 end
                end
            end
            if engine.objective then ns.showOrder(engine,t,call,#active>0 or hazard) end
        end
        if engine.doublePending then
            if not dead and t-engine.doublePending<2 then
                call(engine,"cuetwobombs",engine.role=="HEALER" and "DOUBLE BOMB • Heal carrier" or "DOUBLE BOMB • Keep clear",7,t,6)
                if engine.call and engine.call.at==t then engine.call.reason=ns.unitLabel(engine.doubleUnit).." • Both bombs" end
            end
            engine.doublePending=nil
        end
        if engine.call and t<engine.call.expires and (#active==0 or engine.call.level>=4) and not (ground and engine.call.level<7) and
           (db.cinema==false or engine.call.level>=2 or preview) then
            local duplicate=false
            for _,v in ipairs(active) do
                if v.id==engine.call.id and not v.rule.ground then
                    duplicate=true
                    v.override=engine.call.text
                end
            end
            if engine.call.boulder or engine.call.fireball or
                (engine.call.kickCast and active[1] and active[1].id==1289133) then
                table.insert(active,1,engine.call)
            elseif not duplicate then active[#active+1]=engine.call end
        end
    end
    if engine.checkPartner or engine.bleedCleared then ns.wildSwap(engine,t,call,dead) end
    if engine.tankPending or engine.tankAlert then ns.showTankDeath(engine,t,active,dead) end
    ns.fx(engine,t,dead,ground,expires and expires-t<=5 and expires or engine.ringDue)
    local shift=(hazard and 76 or 0)
    for i,f in ipairs(warnings) do
        local v=i<=3 and active[i] or nil
        if (f.hazardShift or 0)~=shift then
            f.hazardShift=shift
            f:ClearAllPoints()
            f:SetPoint("CENTER",UIParent,"CENTER",db.ax,db.ay+(i-1)*76+shift)
        end
        if v and hazard and v.id==hazard and v.rule and v.rule.ground then v.spoken=true;v=nil end
        if v and not dead then
            -- One retry on the existing display update, only while the same
            -- urgent personal cue remains visible and the instruction is useful.
            if v.comboAt and v.combo and t>=v.comboAt then
                local wait=ns.sound(db,"cue"..v.combo,v.level,0,preview)
                v.comboAt=wait and t+wait+.01 or nil
            end
            if v.voiceAt and t>=v.voiceAt then
                v.voiceAt=nil
                if not ground and not v.override and v.untilTime>t+.3 and t-v.at<2 then
                    ns.sound(db,v.rule.voice or "alert",v.level,v.id,preview)
                end
            end
            sweep(f,v,t)
            if f.cue~=v or f.lastOverride~=v.override then
                f.lastOverride=v.override
                f.cue=v
                local texture=v.icon or ns.waveIcons[v.id]
                if not texture and v.id and C_Spell and C_Spell.GetSpellTexture then
                    local ok,result=pcall(C_Spell.GetSpellTexture,v.id)
                    if ok then texture=safe(result) end
                end
                local rule=v.rule or (v.id and engine.map[v.id] and engine.map[v.id].rule)
                local defense=v.text and v.text:find("BIG DAMAGE INCOMING") or v.rule and v.rule.voice=="personal" and db.personal~="off"
                local urgent=v.rule and v.rule.ground or v.level and v.level>=4
                local r,g,b=1,.81,.34
                if db.palette=="Ice" then r,g,b=.53,.92,1 end
                if v.boulder or v.fireball or v==engine.tankAlert then r,g,b=1,.24,.14
                elseif defense then r,g,b=.43,.91,1
                elseif urgent then r,g,b=1,.38,.26;if db.palette=="Ice" then r,g,b=1,.74,.18 end
                elseif not v.rule then r,g,b=.76,.86,1 end
                f.reason:SetText(ns.L(v.reason or rule and rule.title or (defense and "Raid damage" or "Raid warning")))
                local size=(v.boulder or v.fireball) and 40 or urgent and 31 or (v.level and v.level<=1 and 23 or 27)
                font(f.command,size)
                font(f.bracket,size);font(f.endBracket,size)
                f.bracket:SetTextColor(r,g,b)
                f.endBracket:SetTextColor(r,g,b)
                f.reason:SetTextColor(1,1,1)
                ns.tint(f.arc,r,g,b)
                if defense then
                    local name,id=ns.defensive()
                    if name then
                        if C_Spell.GetSpellTexture then texture=safe(C_Spell.GetSpellTexture(id)) or texture end
                    end
                end
                if v.rule then
                    if not v.spoken and not v.doubleBleed and not (v.rule.voice=="personal" and db.personal=="off") then
                        v.spoken=true
                        -- A removal is distinct from the original native aura sound.
                        local soundID=v.id
                        if not preview and (soundID==1292397 or soundID==1292407) and not ns.nativeAura(soundID) then
                            v.voiceAt=t+.10
                        else
                            local sound=v.rule.ground and "siren" or v.rule.voice or "alert"
                            local delay=ns.sound(db,sound,v.level,soundID,preview)
                            if delay and v.level>=7 and not v.rule.ground and not preview then
                                v.voiceAt=t+delay+.01
                            end
                        end
                    end
                    f.icon:SetTexture(texture or 134400)
                    f.command:SetText(ns.L(v.override or v.rule.voice=="personal" and db.personal=="off" and v.rule.title or v.rule.action))
                else
                    f.icon:SetTexture(texture or "Interface\\Icons\\Ability_Warrior_Challange")
                    f.command:SetText(ns.L(v.text))
                end
                f.command:SetTextColor(r,g,b)
                if db.iceDesign then iceNotice(f,v.fireball) end
                local width=math.max(155,f.command:GetStringWidth() or 270)
                if v.caption then
                    f.reason:SetWidth(0)
                    width=math.max(width,f.reason:GetStringWidth() or 0)
                end
                f.content:SetWidth(80+width)
                f.reason:SetWidth(width)
                animate(f,t-(v.remindAt or v.at))
                f:Show()
            end
            ns.personalDisplay(f,v.rule and (v.displaySpell or v.id))
        elseif f.cue then
            f.cue=nil
            f:Hide()
            ns.personalDisplay(f)
        end
    end
end
-- Freeze defaults before the first drag so the other groups stay put.
local handles,done,snapButton={}
-- Editor only. Draw the same footprint the encounter uses, leaving the world
-- visible. Variable-length rows appear as guides while dragging the first slot.
local function outline(f,w,h,x,y,alpha)
    for _,side in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
        local t=f:CreateTexture(nil,"BORDER")
        local horizontal=side=="TOP" or side=="BOTTOM"
        if horizontal then t:SetSize(w,1) else t:SetSize(1,h) end
        t:SetPoint("CENTER",f,"CENTER",
            x+(side=="LEFT" and -w/2 or side=="RIGHT" and w/2 or 0),
            y+(side=="BOTTOM" and -h/2 or side=="TOP" and h/2 or 0))
        t:SetColorTexture(.41,.86,1,alpha)
    end
end
local function editorShape(h,title,w,height)
    h:SetSize(w,height)
    h.caption=h:CreateFontString(nil,"OVERLAY","GameFontHighlightSmall")
    font(h.caption,12)
    h.caption:SetPoint("CENTER",0,0)
    h.caption:SetTextColor(.82,.96,1)
    h.caption:SetText(title)
    if h.xKey=="ringX" then
        local circle=ns.arc(h,h,91)
        ns.tint(circle,.35,.87,1)
        ns.paint(circle,1)
        return
    end
    local tint=h:CreateTexture(nil,"BACKGROUND")
    tint:SetAllPoints(h)
    tint:SetColorTexture(.08,.38,.53,.12)
    for _,side in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
        local t=h:CreateTexture(nil,"BORDER")
        if side=="TOP" or side=="BOTTOM" then
            t:SetPoint(side.."LEFT");t:SetPoint(side.."RIGHT");t:SetHeight(1)
        else
            t:SetPoint("TOP"..side);t:SetPoint("BOTTOM"..side);t:SetWidth(1)
        end
        t:SetColorTexture(.45,.87,1,.97)
    end
    if h.xKey=="x" or h.xKey=="ux" then
        for i=0,2 do
            outline(h,220,23,0,h.xKey=="x" and (15.5-25*i) or (26-26*i),.38)
        end
    elseif h.xKey=="bx" then
        for i=0,3 do outline(h,56,56,111-i*74,0,.52) end
    elseif h.xKey=="stackX" or h==mover or h.xKey=="cx" then
        local extra=CreateFrame("Frame",nil,h)
        extra:SetAllPoints(h);extra:EnableMouse(false);extra:Hide()
        h.extra=extra
        if h.xKey=="stackX" then
            for i=1,3 do outline(extra,56,56,0,-82*i,.55) end
        elseif h==mover then
            for i=1,2 do outline(extra,350,54,0,76*i,.52) end
        else outline(extra,220,27,0,-30,.52) end
    end
end
-- These two fixed-size points follow the editor handles during a drag.
-- They never receive mouse input and need no update script.
local function setDebuffPoint(point,x,y)
    if not point then
        point=CreateFrame("Frame",nil,UIParent)
        point:SetSize(1,1)
        point:EnableMouse(false)
    end
    point:ClearAllPoints()
    point:SetScale(db.alerts)
    point:SetPoint("CENTER",UIParent,"CENTER",x,y)
    return point
end
function ns.layoutBars()
    db.bx,db.by=db.bx or db.ax-286,db.by or db.ay-132
    -- Migrate existing layouts once, preserving the old first stack position.
    db.stackX=db.stackX or (db.x+110)*db.scale/db.alerts+42
    db.stackY=db.stackY or (db.y+63)*db.scale/db.alerts-28
    ns.badgePoint=setDebuffPoint(ns.badgePoint,db.bx,db.by)
    ns.stackPoint=setDebuffPoint(ns.stackPoint,db.stackX,db.stackY)
    db.cx,db.cy=db.cx or db.x,db.cy or db.y-49.5
    db.ux,db.uy=db.ux or db.x,db.uy or db.y+110.5
    db.hx,db.hy=db.hx or db.x,db.hy or db.y+205
    db.ringX,db.ringY=db.ringX or 0,db.ringY or 0
    cast:ClearAllPoints()
    cast:SetPoint("CENTER",UIParent,"CENTER",db.cx,db.cy)
    for i,f in ipairs(urgentBars) do
        f:ClearAllPoints()
        f:SetPoint("CENTER",UIParent,"CENTER",db.ux,db.uy+(i-2)*26)
    end
    if ns.hud then
        ns.hud:ClearAllPoints()
        ns.hud:SetPoint("CENTER",UIParent,"CENTER",db.hx,db.hy)
    end
    for _,h in ipairs(handles) do
        h:ClearAllPoints()
        h:SetScale(db[h.scaleKey] or 1)
        h:SetPoint("CENTER",UIParent,"CENTER",db[h.xKey],db[h.yKey]+h.offsetY)
    end
end
local function editLayout(show)
    if show and not done then
        editorShape(mover,ns.de and "WARNUNGEN" or "ALERTS",350,54)
        for _,v in ipairs({
            -- Three 23px timer bars and the title start at the top of a 126px panel.
            {"TIMERS","x","y","scale",220,92,17},
            {ns.de and "NÄCHSTE 5 SEK." or "NEXT 5 SEC","ux","uy","scale",220,75},
            {ns.de and "BOSSZAUBER" or "BOSS CAST","cx","cy","scale",220,27},
            {"BOSS INFO","hx","hy","scale",258,94},
            {"DEBUFFS","bx","by","alerts",292,60,0,ns.badgePoint},
            {ns.de and "STAPEL" or "STACKS","stackX","stackY","alerts",56,56,0,ns.stackPoint},
            {"RING","ringX","ringY","unitScale",180,180},
        }) do
            local h=CreateFrame("Frame",nil,UIParent)
            handles[#handles+1]=h
            h.xKey,h.yKey,h.scaleKey,h.dragPoint=v[2],v[3],v[4],v[8]
            h.offsetY=v[7] or 0
            h:SetFrameStrata("DIALOG")
            h:SetMovable(true);h:SetClampedToScreen(true);h:EnableMouse(true)
            h:RegisterForDrag("LeftButton")
            h.key=v[1];editorShape(h,v[1],v[5],v[6])
            h:SetScript("OnDragStart",function(self)
                if db.locked or InCombatLockdown() then return end
                self.dragging=true
                if self.extra then self.extra:Show() end
                if self.dragPoint then
                    self.dragPoint:ClearAllPoints()
                    self.dragPoint:SetPoint("CENTER",self,"CENTER",0,0)
                end
                self:StartMoving()
            end)
            h:SetScript("OnDragStop",function(self)
                if not self.dragging then return end
                self.dragging=nil
                if self.extra then self.extra:Hide() end
                self:StopMovingOrSizing()
                if db.locked or InCombatLockdown() then ns.layoutBars();return end
                local x,y=self:GetCenter()
                local u,w=UIParent:GetCenter()
                local scale=db[self.scaleKey] or 1
                db[self.xKey],db[self.yKey]=snap(x-u/scale),snap(y-w/scale-self.offsetY)
                ns.applyLayout()
            end)
        end
        done=CreateFrame("Button",nil,UIParent,"UIPanelButtonTemplate")
        done:SetSize(185,30);done:SetPoint("TOP",0,-36);done:SetFrameStrata("FULLSCREEN_DIALOG")
        done:SetText(ns.de and "Fertig / Sperren" or "Done  /  Lock windows")
        ns.tip(done,"Save all window positions and exit layout mode.")
        done:SetScript("OnClick",function() SlashCmdList.EMBERFRAMERAIDSIGNALS("lock") end)
        snapButton=CreateFrame("Button",nil,UIParent,"UIPanelButtonTemplate")
        snapButton:SetSize(128,30);snapButton:SetPoint("LEFT",done,"RIGHT",5,0)
        snapButton:SetFrameStrata("FULLSCREEN_DIALOG")
        function snapButton:refresh()
            self:SetText(ns.L(db.snap==false and (ns.de and "Raster aus" or "Snap off")                 or (ns.de and "Raster an" or "Snap on")))
        end
        snapButton:SetScript("OnClick",function(self) db.snap=db.snap==false;self:refresh() end)
    end
    if show then
        ns.layoutBars()
        for _,h in ipairs(handles) do h.caption:SetText(ns.L(h.key)..(ns.de and " • Ziehen" or " • Drag")) end
        mover.caption:SetText(ns.de and "WARNUNGEN • Ziehen" or "ALERTS • Drag")
        done:SetText(ns.de and "Fertig • Sperren" or "Done • Lock windows")
    end
    for _,h in ipairs(handles) do
        if show then h:Show() else
            if h.extra then h.extra:Hide() end
            if h.dragging then
                h.dragging=nil
                h:StopMovingOrSizing()
                ns.layoutBars()
            end
            h:Hide()
        end
    end
    if done then
        done:SetShown(show)
        snapButton:SetShown(show)
        if show then snapButton:refresh() end
    end
    if not show and mover.dragging then
        mover.dragging=nil;mover:StopMovingOrSizing();mover.extra:Hide();positionAlerts()
    end
    if show then mover:Show() else mover:Hide() end
end
local function anchor()
    ns.centerRing(db)
    ns.layoutBars()
    positionAlerts()
    panel:ClearAllPoints()
    panel:SetScale(db.scale)
    panel:SetPoint("CENTER",UIParent,"CENTER",db.x,db.y)
    panel:EnableMouse(not db.locked and preview==true)
end
ns.applyLayout=anchor
panel:SetScript("OnDragStart",function(self)
    if not db.locked and not InCombatLockdown() then self:StartMoving() end
end)
panel:SetScript("OnDragStop",function(self)
    self:StopMovingOrSizing()
    if db.locked or InCombatLockdown() then return end
    local x,y=self:GetCenter()
    local u,v=UIParent:GetCenter()
    db.x,db.y=snap(x-u/db.scale),snap(y-v/db.scale)
    anchor()
end)
local function role()
    if db.role then return db.role end
    local r=UnitGroupRolesAssigned and safe(UnitGroupRolesAssigned("player"))
    return (r=="HEALER" or r=="TANK") and r or "DAMAGER"
end
ns.audioRole=role

local function draw(t,alertsOnly)
    if not engine.watchAt or t>=engine.watchAt then
        engine.watchAt=t+.19
        pcall(ns.watch,engine,t,panel,preview,call)
    end
    local rows
    if not alertsOnly and not engine.lite then rows=engine:view(t) end
    updateWarnings(t,rows)
    drawBadges(t)
    if engine.lite then
        if engine.pullBadge and t>=4 then
            title:Hide();clock:Hide();engine.pullBadge=nil
        end
        return
    end
    drawCast(t)
    -- Cast and aura events can wake the alerts without rebuilding the timer stack.
    if alertsOnly then return end

    if not engine.headerSet then
        title:SetText(ns.L(engine.profile.name))
        title:SetTextColor(.82,.92,1)
        clock:SetTextColor(1,1,1)
        engine.headerSet=true
    end
    local second=math.floor(t)
    if second~=engine.clockSecond then
        engine.clockSecond=second
        clock:SetText(("%d:%02d"):format(math.floor(t/60),math.floor(t%60)))
    end
    -- Only a phase hint, never a countdown from pull or a synthetic cast.
    local hint
    if #rows==0 and not preview then
        if engine.profile.id==3349 then
            local phase=engine.stage or 1
            if phase>=3 then
                hint=ns.wildHint(engine,t)
            elseif phase==2 then
                if engine.map[1269150] then hint="Wild Form ~45%" end
            elseif not engine.dreamStarted and engine.map[1269045] and not engine.map[1269045].last then
                hint="Dreamfall ~85%"
            elseif engine.map[1269047] then hint="Spirits ~65%" end
        elseif engine.profile.id==3348 and engine.map[1315237] then hint="Dodge breath"
        elseif engine.profile.id==3488 then hint="Live events only" end
    end
    if #rows==0 and engine.emptyBars and engine.barHint==hint then return end
    engine.barHint=hint
    engine.emptyBars=#rows==0
    title:Show();clock:Show()
    cap:SetShown(db.iceDesign==true)
    local y=-19
    local skip=imminent(rows,t)
    for i,f in ipairs(bars) do
        local row=rows[i+skip]
        if row then
            local left=row.when-t
            local hot=not row.hint and not row.open and not row.windowed and left<=5
            local h=(hot or db.iceDesign) and 23 or 20
            if f.height~=h or f.y~=y then
                f.height,f.y=h,y
                f:ClearAllPoints()
                f:SetPoint("TOPLEFT",0,y)
                f:SetHeight(h)
                f.spell:SetSize(h,h)
                f.name:ClearAllPoints()
                f.name:SetPoint("LEFT",f,"LEFT",h+4,db.iceDesign and 2 or 0)
                f.left:ClearAllPoints()
                f.left:SetPoint("RIGHT",f,"RIGHT",-4,db.iceDesign and 2 or 0)
                font(f.name,hot and 15 or 14)
                font(f.left,hot and 16 or 14)
            end
            y=y-h-2
            if f.current~=row.rule then
                f.current=row.rule
                local icon
                if not ns.waveIcons[row.rule.id] and C_Spell and C_Spell.GetSpellTexture then
                    local ok,value=pcall(C_Spell.GetSpellTexture,row.rule.id)
                    if ok then icon=safe(value) end
                end
                f.spell:SetTexture(ns.waveIcons[row.rule.id] or icon or 134400)
            end
            local count=engine.record[row.rule.id]
            local index=count and #count+1 or 0
            if f.labelRule~=row.rule or f.labelIndex~=index then
                f.labelRule,f.labelIndex=row.rule,index
                f.name:SetText(ns.L(ns.L(row.rule.title)..(count and (" ("..index..")") or "")))
            end
            confidence(f,row)
            local wide=row.windowed or row.open or false
            if f.wide~=wide then
                f.wide=wide
                f.left:SetWidth(wide and 72 or 49)
                f.name:SetWidth(wide and 118 or 146)
            end
            if row.open then f.left:SetText(ns.L("WINDOW"))
            elseif row.windowed then f.left:SetText(("%d-%ds"):format(math.floor(left),math.ceil(row.rangeUntil-t)))
            else f.left:SetText((row.live and not row.approx and "%.1fs" or "~%.1fs"):format(left)) end
            f:SetValue(math.min(30,left*((hot or row.hint) and 6 or 1)))
            if row.hint then f:SetStatusBarColor(.68,.46,.07)
            elseif row.open or row.windowed then f:SetStatusBarColor(.47,.31,.11)
            elseif hot then f:SetStatusBarColor(.83,.17,.12)
            elseif db.iceDesign then f:SetStatusBarColor(.22,.79,1)
            elseif left<=9 then f:SetStatusBarColor(.56,.36,.1)
            else f:SetStatusBarColor(.35,.52,.62) end
            f:Show()
        else f:Hide() end
    end
    if #rows==0 then
        local f=bars[1]
        f:ClearAllPoints()
        f:SetPoint("TOPLEFT",0,-19)
        f.y=nil
        f:SetValue(0)
        f.current,f.labelRule=nil,nil;f.spell:SetTexture(nil)
        f.name:SetText(ns.L(hint or "Watching casts"))
        f.left:SetText("")
        f:Show()
    end
end
local function queueRoster()
    engine.raidTanks=nil
    engine.bombPairs=nil
    if not engine.demo and not engine.lite then
        ns.tankRoster(engine)
    end
    -- Invalidate the result immediately. Keep the sampling deadline for
    -- the same radius so repeated roster events cannot force extra scans.
    engine.rangeState,engine.rangeText=nil,nil
    if ns.hud and ns.hud.range.frgText~="" then
        ns.hud.range.frgText=""
        ns.hud.range:SetText("")
    end
    engine.dirty={player=true}
    engine.queue={}
    engine.head=1
    if not engine.teamWatch or engine.teamBlocked then return end
    local raid=IsInRaid and safe(IsInRaid())
    local n=GetNumGroupMembers and safe(GetNumGroupMembers()) or 0
    for i=1,math.min(raid and 40 or 4,raid and n or n-1) do
        local token=(raid and "raid" or "party")..i
        engine.dirty[token]=i
        engine.queue[i]=token
    end
end
-- Keep the high-volume unit stream disconnected between encounters.
local casts={"UNIT_SPELLCAST_START","UNIT_SPELLCAST_CHANNEL_START","UNIT_SPELLCAST_SUCCEEDED",
    "UNIT_SPELLCAST_STOP","UNIT_SPELLCAST_CHANNEL_STOP","UNIT_SPELLCAST_INTERRUPTED"}
local bossUpdates={"UNIT_SPELLCAST_DELAYED","UNIT_SPELLCAST_CHANNEL_UPDATE",
    "UNIT_SPELLCAST_INTERRUPTIBLE","UNIT_SPELLCAST_NOT_INTERRUPTIBLE"}
local function watchCasts(active)
    for _,ev in ipairs({"PLAYER_TARGET_CHANGED","PLAYER_FOCUS_CHANGED","INSTANCE_ENCOUNTER_ENGAGE_UNIT"}) do
        if active then pcall(driver.RegisterEvent,driver,ev) else driver:UnregisterEvent(ev) end
    end
    for _,k in ipairs(casts) do
        if active then driver:RegisterEvent(k) else driver:UnregisterEvent(k) end
    end
    for _,k in ipairs(bossUpdates) do
        if active then pcall(driver.RegisterUnitEvent,driver,k,"boss1","boss2","boss3","boss4","boss5")
        else pcall(driver.UnregisterEvent,driver,k) end
    end
end
local function finish(save)
    if engine then ns.endSpeech() end
    if engine and not preview then
        engine.tankWatchClosed=true
        ns.clearTankWatch()
        watchCasts(false)
        if engine.warningListener then pcall(driver.UnregisterEvent,driver,"ENCOUNTER_WARNING") end
        if engine.npcOrders then driver:UnregisterEvent("NAME_PLATE_UNIT_ADDED") end
        if engine.watchesPlates then driver:UnregisterEvent("NAME_PLATE_UNIT_REMOVED") end
        driver:UnregisterEvent("UNIT_AURA")
        driver:UnregisterEvent("UNIT_HEALTH")
        driver:UnregisterEvent("GROUP_ROSTER_UPDATE")
        driver:UnregisterEvent("PLAYER_DEAD")
    end
    ns.clearViews()
    if engine and save and not preview and not engine.lite then
        local key=engine.profile.id
            local old=db.history[key] or {}
            for id,times in pairs(engine.record) do
                if #times>0 then old[id]=ns.learn(old[id],times,save==1,key) end
            end
            db.history[key]=old
    end
    for _,f in ipairs(warnings) do f.cue=nil;f:Hide();ns.personalDisplay(f) end
    editLayout(false)
    watchMirror(false)
    cast:Hide()
    cast.current=nil
    for _,f in ipairs(urgentBars) do f:Hide() end
    for _,f in ipairs(badges) do f.current=nil;f.stackSlot=false;f:Hide();ns.personalDisplay(f) end
    for _,f in ipairs(wellIcons) do f:Hide();ns.personalDisplay(f) end
    engine,preview=nil,nil
    panel:Hide()
end
local function begin(id,test)
    finish()
    db.locked=true;editLayout(false);ns.closeMenu()
    if not db.enabled and not test then return end
    local selectedDB=db

    engine=ns.new(id,role(),db.history[id],selectedDB)
    if not engine then return end
    configure()
    start,preview=GetTime(),test
    engine.demo=test
    engine.lite=not test and db.guideMode=="lite"
    if engine.lite then
        engine.emptyBars=true
        title:Hide();clock:Hide();cap:Hide()
        if engine.lite then
            engine.pullBadge=true
            title:SetText(ns.L(engine.profile.name))
            title:SetTextColor(.82,.92,1)
            clock:SetText("Lite")
            title:Show();clock:Show()
        end
        for _,bar in ipairs(bars) do bar:Hide() end
        if ns.hud then ns.hud:Hide() end
    end
    if not test then
        watchCasts(true)
        ns.teamNeeds(engine)
        if engine.lite then engine.teamWatch=id==3489 and engine.map[1308207]~=nil
        else
            watchMirror(true)
            if id==3338 then
                pcall(ns.gloomUnit,engine,"target",0)
                pcall(ns.gloomUnit,engine,"boss1",0)
            end
            if mirror and mirror.listening and raidActors[id] then
                engine.plateActors=raidActors[id]
            end
            if ns.watchAdds(engine) then driver:RegisterEvent("NAME_PLATE_UNIT_ADDED") end
                engine.watchesPlates=true
                driver:RegisterEvent("NAME_PLATE_UNIT_REMOVED")
        end
            if not engine.lite then
                ns.countAuraSounds(engine,db)
                if db.bossEvents~=false then
                    ns.startBossAudio(engine)
                    engine.warningListener=pcall(driver.RegisterEvent,driver,"ENCOUNTER_WARNING")

                end
                engine.tankCastUnits={}
                engine.castKeys={};engine.tankReadable={}
            end
            engine.castDirty={boss1=true,boss2=true,boss3=true,boss4=true,boss5=true,target=true,focus=true}
        driver:RegisterEvent("PLAYER_DEAD")
        queueRoster()
        engine.healthDirty=true;engine.hpDirty=true
        engine.sayaadWatch=id==3485 and not engine.lite and engine.map[1292397]~=nil
        engine.minderelWatch=id==3342 and not engine.lite
        if not engine.teamWatch and id==3340 then driver:RegisterUnitEvent("UNIT_AURA","player","boss1","boss2")
        elseif not engine.teamWatch and not engine.sayaadWatch and not engine.minderelWatch then driver:RegisterUnitEvent("UNIT_AURA","player")
        else driver:RegisterEvent("UNIT_AURA") end
        driver:RegisterUnitEvent("UNIT_HEALTH","boss1")
        if engine.teamWatch or ns.spacingBoss[id] or
                not engine.lite then driver:RegisterEvent("GROUP_ROSTER_UPDATE") end
    end
    for _,row in ipairs(engine.rows) do
        local key=row.rule.id
        if type(key)=="number" and C_Spell and C_Spell.GetSpellName then
            local n=safe(C_Spell.GetSpellName(key))
            if n then engine.map[n]=row end
        end
    end
    if C_Spell and C_Spell.GetSpellName then
        for key in pairs(engine.blocked) do
            if type(key)=="number" then
                local n=safe(C_Spell.GetSpellName(key))
                if n then engine.blockedNames=engine.blockedNames or {};engine.blockedNames[n]=true end
            end
        end
    end
    draw(0)
    engine.lastDraw=0
    engine.nextDraw=.125
    panel:EnableMouse(test and not db.locked or false)
    panel:Show()
end
local function fixate(unit,a,t)
    local row=engine.map[1308207]
    if not row then return true end
    local old=engine.fixAura
    local retired=engine.fixRetired
    local expiry=a and safe(a.expirationTime)
    local ends=expiry and expiry>0 and expiry-start or nil
    if not a or (ends and ends<=t) then
        if retired then retired[unit]=nil end
        if old and old.unit==unit then
            engine:retireFix(t,true)
            -- Retire the target, but keep the independent raid-wide cadence.
        end
        return false
    end
    if ends and ends-t>21.5 then ends=nil end
    local instance=safe(a.auraInstanceID)
    local prior=retired and retired[unit]
    if prior then
        local changed=instance and prior.instance and instance~=prior.instance
        local later=ends and prior.ends and ends>prior.ends+.1
        if t<prior.untilTime and not changed and not later then return false end
        retired[unit]=nil
    end
    if old and old.unit~=unit then
        if ends and old.ends and ends<=old.ends then return false end
        engine:retireFix(t)
        old=nil
    end
    local name=ns.unitLabel(unit)
    if unit=="player" and not ns.enabled(db,3489,"me:1308207") then name=nil end
    if ends and row.due~=ends then row.times,row.i,row.offset,row.period,row.due={ends},1,0,ns.raidLogTimes[1308207].period,ends end
    if not old or old.name~=name or old.ends~=ends or (instance and old.instance~=instance) then
        local limit=ends or (old and old.untilTime) or (row.due and row.due>t and row.due) or (t+21)
        engine.fixAura={unit=unit,name=name,ends=ends,untilTime=limit,received=t,instance=instance}
        engine.fix=name and engine.fixAura or nil
    end
    return true
end
local function auraFault(e,stage,reason)

    if e.auraFault then return end
    -- Store no player data or arbitrary error strings.
    local where=type(safe(reason))=="string" and reason:match("(%a+%.lua:%d+)") or nil
    e.auraFault=stage..(where and " "..where or "")
end
-- A readable, unambiguous localized name can identify a player debuff.
-- Never choose one caster for a shared name (e.g. dual bombs).
local function playerKey(e,a)
    local id=safe(a.spellId)
    if id or safe(a.isHarmful)~=true then return id end
    local name=safe(a.name)
    if type(name)~="string" or name=="" or not C_Spell or not C_Spell.GetSpellName then return end
    if not e.auraNames then
        local names={}
        for key in pairs(e.profile.personal) do
            if type(key)=="number" then
                local ok,v=pcall(C_Spell.GetSpellName,key)
                if ok and type(safe(v))=="string" and v~="" then
                    if names[v]==nil then names[v]=key else names[v]=false end
                end
            end
        end
        e.auraNames=names
    end
    return e.auraNames[name] or nil
end
local function playerAura(e,a,t,tracking)
        local id=playerKey(e,a)
        local name=safe(a.name)
        if not id and not name then
            e.maskedAuras=(e.maskedAuras or 0)+1
            return
        end
        if not e.profile.personal[id] and not e.profile.personal[name] and not ns.aliases[id] then return end
        local expires=safe(a.expirationTime)
        if type(expires)~="number" then expires=nil end
        local eligible=not expires or expires<=0 or expires>start+t
        if tracking and id==1308207 then
            eligible=fixate("player",a,t)
        elseif id==1292328 and e.profile.id==3489 and eligible and (not e.blightAt or t-e.blightAt>10) then
            e.blightAt=t
            local wave=e.map[1292328]
            if wave and not wave.live and (not wave.last or t-wave.last>5) then
                -- The aura landed about 0.8 seconds after the cast on this pull.
                local anchor=t-.8
                wave.times,wave.i,wave.period,wave.offset={anchor},2,ns.raidLogTimes[1292328].period,0
                wave.due,wave.early,wave.late=anchor+wave.period,nil,nil
            end
        end
        -- Time Stop also appears as a player aura in the kill. The first
        -- confirmed application cancels extrapolation even without boss casts.
        if eligible and id==1297966 and e.profile.id==3487 and not e.stopAura then
            e.stopAura=t
            ns.stopOrbPhase(e,t)
        end
        local cue=eligible and e:personal(id,name,t,.4,safe(a.icon),safe(a.auraInstanceID))
        if cue then
            cue.displaySpell=safe(a.spellId) or id
            if not cue.readAt then  end
            if engine.profile.id==3491 and cue.id==1311628 and not cue.readAt then
                local smash=engine.map[1304936]
                local left=expires and expires-start-t
                if smash and not smash.live and left and left>0 and left<=10.5 then
                    local due=expires-start
                    smash.due,smash.times,smash.i,smash.offset=due,{due},1,0
                    smash.period,smash.linked,smash.missed,smash.warned=ns.raidLogTimes[1304936].period,true,nil,nil
                    smash.linkUntil=due+1
                end
            end
            local count=safe(a.applications)
            if cue.id==1269603 and cue.instance then e.bleedInstance=cue.instance end
            if cue.id==1269603 and type(count)=="number" and count>=2 and not cue.doubleBleed then
                cue.doubleBleed=true
                cue.override="2 STACKS • DEFENSIVE NOW"
                cue.remindAt, cue.level=t,10
                cue.voiceAt=nil
                ns.sound(e.db,"defend",10,-1269603)
            end
            cue.stacks=type(count)=="number" and count or nil
            cue.expiry=expires and expires>0 and expires-start or nil
            cue.untilTime=cue.expiry or math.huge
            cue.readAt=t
        end
        return tracking and id==1308207
end
function ns.notePlayerDelta(e,delta,added)
    if not delta or safe(delta.isFullUpdate) then
        e.playerDelta=nil
        e.fullPlayer=true
    end
    if not delta then return end
    local gone=ns.readableTable(delta.removedAuraInstanceIDs)
    if gone then
        for i=1,#gone do
            local instance=safe(gone[i])
            if instance then
                if e.bleedInstance==instance then
                    e.bleedInstance=nil
                    if e.wildPartner then e.bleedCleared=true;e.wake=true end
                end
                for _,cue in pairs(e.cues) do
                    if cue.instance==instance then cue.removed=true end
                end
                if e.playerDelta then
                    for key,a in pairs(e.playerDelta) do
                        if safe(a.auraInstanceID)==instance then e.playerDelta[key]=nil end
                    end
                end
            end
        end
    end
    if added then
        for i=1,#added do
            local aura=ns.readableTable(added[i])
            local key=aura and playerKey(e,aura)
            if e.profile.id==3484 and key==1305867 and safe(aura.isHelpful)~=true
                and not safe(delta.isFullUpdate) and not e.lite then
                ns.pulseApplied(e,elapsed())
            end
            if not key then

                if not aura or safe(aura.isHelpful)~=true then e.checkHarmful=true end
            end
            key=ns.aliases[key] or key
            if key and e.profile.personal[key] and safe(aura.isHelpful)~=true then
                e.playerDelta=e.playerDelta or {}
                e.playerDelta[key]=aura
            end
        end
    end
    local changed=ns.readableTable(delta.updatedAuraInstanceIDs)
    if changed and not e.instanceBlocked and C_UnitAuras and C_UnitAuras.GetAuraDataByAuraInstanceID then
        -- Only re-fetch an already identified effect, never every changed aura.
        for _,cue in pairs(e.cues) do
            if cue.instance and not cue.removed then
                for i=1,#changed do
                    if safe(changed[i])==cue.instance then
                        e.updatedPlayer=e.updatedPlayer or {}
                        e.updatedPlayer[cue.id]=cue.instance
                        break
                    end
                end
            end
        end
    end
end
local function readPlayer(e,raw,t,tracking,source,key,instance)
    local a=ns.readableTable(raw)
    if not a then
        if issecretvalue and issecretvalue(raw) or safe(raw)~=nil then
            e.maskedAuras=(e.maskedAuras or 0)+1
        end
        return
    end
    local id=playerKey(e,a)
    if key and (ns.aliases[id] or id)~=key then
        if not id then e.maskedAuras=(e.maskedAuras or 0)+1 end
        return
    end
    if instance and safe(a.auraInstanceID)~=instance then return end
    local ok,match=pcall(playerAura,e,a,t,tracking)
    if not ok then auraFault(e,source,match);return end
    local rule=key and e.profile.personal[key]
    local cue=rule and e.cues[rule.title]
    if cue and cue.readAt==t then
        cue.removed=nil
        if source=="delta" or source=="instance" then
                if source=="delta" and e.minderelWatch then ns.minderelAnchor(e,key,t) end

            if not cue.expiry then cue.untilTime=cue.bombLimit or t+3 end
            if source=="delta" and e.profile.id==3485 then ns.sayaadAdded(e,key,cue,t) end
        elseif source=="lookup" then  end
    end
    return match
end
local function auras(t)
    local api,e=C_UnitAuras,engine
    local tracking=e.profile.id==3489 and e.map[1308207]
    local found,complete=false,false
    local added,updated=e.playerDelta,e.updatedPlayer
    if added or updated then
        if updated and not e.instanceBlocked and api and api.GetAuraDataByAuraInstanceID then
            for key,instance in pairs(updated) do
                local rule=e.profile.personal[key]
                local prior=rule and e.cues[rule.title]
                if prior and not prior.removed and not (added and added[key]) then
                    local ok,raw=pcall(api.GetAuraDataByAuraInstanceID,"player",instance)
                    if not ok then e.instanceBlocked=true;break end
                    if readPlayer(e,raw,t,tracking,"instance",key,instance) then found=true end
                end
            end
        end
        if added then
            for key,a in pairs(added) do
                if readPlayer(e,a,t,tracking,"delta",key) then found=true end
            end
        end
        e.playerDelta,e.updatedPlayer=nil,nil
    end
    -- Coalesced player events. Limit ID lookups to this encounter.
    if api and api.GetPlayerAuraBySpellID and not e.lookupDisabled then
        for key,rule in pairs(e.profile.personal) do
            local cue=e.cues[rule.title]
            if type(key)=="number" and not (cue and cue.readAt==t) then
                local ok,v=true,key==1293537 and e.wellData or nil
                if not v then ok,v=pcall(api.GetPlayerAuraBySpellID,key) end
                if not ok then e.lookupDisabled=true;break end
                if readPlayer(e,v,t,tracking,"lookup",key) then found=true end
            end
        end
    end
    local regular=e.lookupDisabled or not api or not api.GetPlayerAuraBySpellID or e.profile.id==3346
    local extra=not regular and (e.fullPlayer or e.checkHarmful) and not e.lite
        and (not e.lastHarmful or t-e.lastHarmful>=.5)
    e.checkHarmful=nil
    if api and api.GetAuraDataByIndex and not e.indexDisabled and (regular or extra) then
        complete=regular
        if extra then e.lastHarmful=t end
        for i=1,regular and 40 or 8 do
            local raw,readable=ns.harmfulAt(e,"player",i)
            if not raw then
                if not readable then
                    e.maskedAuras=(e.maskedAuras or 0)+1
                    complete=false
                end
                break
            end
            if readPlayer(e,raw,t,tracking,"index") then found=true end
        end
    end
    for title,v in pairs(e.cues) do
        if v.readAt and v.readAt~=t then
            if v.removed or complete or (e.fullPlayer and not e.indexDisabled and not regular) or v.untilTime<=t then
                e.cues[title]=nil
            elseif v.untilTime==math.huge then
                v.untilTime=t+3
            end
        end
    end
    if e.profile.id==3485 then ns.sayaadPersonal(e,t) end
    e.fullPlayer,e.wellData=nil,nil
    if tracking and not found and e.fixAura and e.fixAura.unit=="player" and not e.cues.Fixate then fixate("player",nil,t) end
end
-- A numeric match survives language changes. Keep strict checks on known single-boss pulls.
-- Only accept readable spell identities. A matching name is useful even
-- when the millisecond timestamps themselves may only be displayed by WoW.
local function visibleRaidRow(e,id,name)
    local row=e.map[id] or e.map[name]
    if row or id or not name or not C_Spell or not C_Spell.GetSpellName then return row end
    if not e.localized then
        e.localized={}
        for _,r in ipairs(e.rows) do
            local variants=ns.castVariants and ns.castVariants[r.rule.id]
            local numeric=type(r.rule.id)=="number" and r.rule.id or variants and variants[1]
            if numeric then
                local ok,v=pcall(C_Spell.GetSpellName,numeric)
                if ok and type(safe(v))=="string" and v~="" then
                    if e.localized[v]==nil then e.localized[v]=r else e.localized[v]=false end
                end
            end
        end
    end
    return e.localized[name] or nil
end
local function raidSignal(e,unit,knownActor)
    if unit:match("^boss%d+$") then return true end
    local actors=raidActors[e.profile.id]
    if knownActor then return true end
    if actors and knownActor==nil then
        local ok,id=pcall(actorID,unit)
        if ok and actors[id] then return true end
    end
    if unit~="target" and unit~="focus" and not unit:match("^nameplate%d+$") then return false end
    if UnitIsUnit and (safe(UnitIsUnit(unit,"boss1")) or safe(UnitIsUnit(unit,"boss2"))) then return true end
    return UnitClassification and safe(UnitClassification(unit))=="worldboss"
        and UnitCanAttack and safe(UnitCanAttack("player",unit))==true
end
function ns.raidLogCast(e,source,id,success)
    if not e or e~=engine or e.demo or e.lite or e.profile.id==1084
        or type(id)~="number" or type(source)~="string" or not e.map[id] then return end
    local npc=tonumber(source:match("^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)%-") or "")
    if not npc then return end
    if e.profile.id==3489 then
        if id==1308207 and npc~=259902 then return end
        if (id==1292327 or id==1292328) and npc~=271308 then return end
    end
    local row,now=e.map[id],elapsed()
    if success and row.finishAt and now<=row.finishAt+.7 then return end
    local before=row.last
    e:observe(id,nil,now,success)
    if before~=row.last then
        e.logFallbacks=(e.logFallbacks or 0)+1
        e.wake=true
        ns.phase(e,row.rule.id,now,call)
    end
end
local function forgetPlate(unit)
    if engine and unit and unit:match("^nameplate%d+$") then
        if engine.blindUnit==unit then engine.blindPending,engine.blindUnit=nil,nil end
        if engine.castRetry then engine.castRetry[unit]=nil end
        if engine.castDirty then engine.castDirty[unit]=nil end
    end
    if engine and engine.bearPlates and unit then engine.bearPlates[unit]=nil end
    if not engine or not engine.plateCasts then return end
    for npc,u in pairs(engine.plateCasts) do
        if u==unit then
            engine.plateCasts[npc]=nil
            engine.mirrorDirty=true
        end
    end
end
local function observe(ev,unit,id,castID,barID,reread)
    if unit=="player" and ev=="UNIT_SPELLCAST_SUCCEEDED" then
        if engine.call and engine.call.interrupt and engine.call.interrupt==safe(id) then engine.call=nil;engine.wake=true end
        ns.defensiveCast(engine,safe(id));return
    end
    if not unit or unit=="player" or unit:find("^party") then return end
    local tankSource=reread and engine.tankCastUnits and (unit==engine.tankCastUnits[1] or unit==engine.tankCastUnits[2])
    if not tankSource and not unit:match("^boss%d+$") and unit~="target" and unit~="focus" and not unit:match("^nameplate%d+$") then return end
    if engine.castRetry and not reread and ev~="UNIT_SPELLCAST_SUCCEEDED" then
        engine.castRetry[unit]=nil
    end
    if ev=="UNIT_SPELLCAST_STOP" or ev=="UNIT_SPELLCAST_CHANNEL_STOP" or ev=="UNIT_SPELLCAST_INTERRUPTED" then
        if engine.plateCasts then forgetPlate(unit) end
        local current=engine.activeCasts and engine.activeCasts[unit]
        local token=safe(castID)
        if current and current.token and token and current.token~=token then return end
        if engine.blindUnit==unit then engine.blindPending,engine.blindUnit=nil,nil end
        if engine.castDirty then engine.castDirty[unit]=nil end
        if engine.rock then engine.rock.units[unit]=nil end
        local active=engine.activeCasts and engine.activeCasts[unit]
        if ev=="UNIT_SPELLCAST_INTERRUPTED" then
            local row=engine.map[safe(id)]
            if row and row.lastCastID then
                local token=safe(castID)
                if token and token~=row.lastCastID and token==row.priorCastID then return end
                if token==row.lastCastID or (not token and unit==row.castUnit) then
                    row.lastCastID,row.finishAt=nil,nil
                end
            end
        end
        if ev=="UNIT_SPELLCAST_INTERRUPTED" and safe(id)==1308207 and active and active.id==1308207 then
            local row=engine.map[1308207]
            if row and row.fixStart and not engine.fixAura and math.abs(row.last-active.from)<.35 then
                -- A stopped cast has no chase to time. Preserve independent client events.
                row.fixStart,row.finishAt,row.due,row.times=nil,nil,nil,{}
            end
        end
        if active and (not safe(id) or safe(id)==active.id) then
            engine.wake=true
            engine.activeCasts[unit]=nil
            engine.stopped=engine.stopped or {}
            engine.stopped[unit]=active.from
            -- A boss and its plate can expose the same cast. Stop its second
            -- copy only on matching readable identity, never on spell/time alone.
                local key=active.castKey or active.token
                for other,v in pairs(engine.activeCasts) do
                    if v.id==active.id and v.from==active.from and
                       ((type(key)=="string" and key~="" and key~="0" and key==(v.castKey or v.token))
                        or (UnitIsUnit and safe(UnitIsUnit(unit,other))==true)) then
                        engine.activeCasts[other]=nil
                        engine.stopped[other]=v.from
                        if engine.call and engine.call.kickCast==v then engine.call=nil end
                        if engine.casting==v then engine.casting=nil end
                    end
                end
            if engine.call and engine.call.kickCast==active then engine.call=nil end
        end
        local c=engine.casting
        if engine.call and engine.call.liveCast and (engine.call.kickCast) and safe(id)==engine.call.id and
           (unit==engine.call.castUnit or c and c.unit==unit) then engine.call=nil;engine.wake=true end
        if c and c.unit==unit and (not safe(id) or safe(id)==c.id) then
            if engine.call and engine.call.id==c.id and engine.call.level==7 then engine.call=nil end
            engine.casting=nil
        end
        return
    end
    local success=ev=="UNIT_SPELLCAST_SUCCEEDED"
    local spell=safe(id)
    if type(spell)~="number" or spell<=0 then spell=nil end
    local name,icon,from,ends,locked
    if not success then
        local read=ev=="UNIT_SPELLCAST_CHANNEL_START" and UnitChannelInfo or UnitCastingInfo
        if read then
            local n,_,tex,a,b,_,seventh,eighth,ninth=read(unit)
            -- The ninth channel value is isEmpowered, never a spell ID.
            if ev=="UNIT_SPELLCAST_CHANNEL_START" then
                spell=spell or safe(eighth)
                locked=safe(seventh)
            else
                spell=spell or safe(ninth)
                locked=safe(eighth)
            end
            name,icon,from,ends=safe(n),safe(tex),safe(a),safe(b)
        end
    end
    if type(spell)~="number" or spell<=0 then spell=nil end
    if type(name)~="string" or name=="" then name=nil end
    if not success and not reread and not engine.lite then
        if engine.plateActors and unit:match("^nameplate%d+$") then
            local ok,npc=pcall(actorID,unit)
            knownActor=ok and engine.plateActors[npc] or false
            if knownActor then
                engine.plateCasts=engine.plateCasts or {}
                engine.plateCasts[npc]=unit
                engine.mirrorDirty=true
            end
        end
    end
    if spell and (engine.startOrders or engine.successOrders) then
        ns.orderCast(engine,unit,spell,success,elapsed())
    end
    if spell and not name and C_Spell and C_Spell.GetSpellName then name=safe(C_Spell.GetSpellName(spell)) end
    if not spell and not name and not success then
        if reread then return end

            local eligible=not engine.lite and not engine.blindPending
                and (not engine.blindAt or elapsed()-engine.blindAt>=12)
            local boss=eligible and raidSignal(engine,unit,knownActor)
            if boss or unit=="target" or unit=="focus" or unit:match("^boss%d+$") then
                engine.castDirty=engine.castDirty or {}
                engine.castDirty[unit]=true
                engine.wake=true
                if boss then engine.blindPending,engine.blindUnit=elapsed(),unit end
                -- Only fixed tokens. One extra read on the existing update path,
                -- never guess a spell from a secret value or a timer.
                if not engine.lite and (unit:match("^boss[1-5]$") or boss) then
                    engine.castRetry=engine.castRetry or {}
                    engine.castRetry[unit]=elapsed()+.13
                end
            end
            return
    end
    -- Secondary Boulder effects share the name and precede the real cast.
    if engine.profile.id==3339 and (spell==1291082 or spell==1291084) then
        local rock=engine.map[1291080]
        if rock and not rock.live then rock.tell=elapsed()+.5 end
        return
    end
    local row=visibleRaidRow(engine,spell,name)
    if row and not spell and type(row.rule.id)=="number" then spell=row.rule.id end
    if engine.profile.id==1084 then
        if not spell and name=="Breath" and unit:match("^boss%d+$") then row=engine.map[1297517];spell=1297517 end
        if not row or (spell and row.rule.id~=spell) then return end
    end
    if engine.blocked[spell] or engine.blocked[name] or (engine.blockedNames and engine.blockedNames[name]) then return end
    if not row and unit:match("^boss%d+$") and name and not success and #engine.rows<30 then
        -- Learn visible boss abilities without guessing a tactic or a cooldown.
        row=engine:learn(spell or name,name,db.history[engine.profile.id])
    end
    if row then
        engine.wake=true
        if success then ns.kickOutcome(engine,spell,elapsed()) end
        local now=elapsed()
        local pair=success and row.finishAt and now<=row.finishAt+.7
        -- Use only readable event identities. Never query a unit to fill in a missing ID.
        local track=row.rule.id==1308207
        local token=track and safe(castID)
        if type(token)~="string" or token=="" then
            token=nil
        end
        local distinct=false
        if token then
            -- A previous cast can finish after a rapid recast has already begun.
            if token==row.lastCastID or token==row.priorCastID then
                pair=success
            elseif row.lastCastID and unit==row.castUnit then
                pair,distinct=false,true
            end
        end
        if not pair then
            local at=now
            if from and from/1000>=start and from/1000<=GetTime() and (reread or GetTime()-from/1000<.5) then at=from/1000-start end
            local previous=row.last
            local source
            if not success and (spell==1292465 or spell==1293180 or spell==1288490) then
                source=UnitGUID and safe(UnitGUID(unit))
                if not source and unit:match("^boss%d+$") then source=unit end
            end
            engine:observe(spell,name,at,success,distinct,source)
            if not engine.lite and not success then
                if engine.blindUnit==unit then engine.blindPending,engine.blindUnit=nil,nil end
                if engine.castRetry then engine.castRetry[unit]=nil end
            end
            if track and row.last~=previous then
                row.priorCastID,row.lastCastID,row.castUnit=row.lastCastID,token,unit
                row.startMS=from
                row.finishAt=nil
            end
        end
        if not success and ends then row.finishAt=ends/1000-start end
        if engine.profile.id==3491 and row.rule.id==1302770 and ev=="UNIT_SPELLCAST_START" and spell==1302770 then
            local t=elapsed()
            if not engine.rock or t-engine.rock.at>5 then
                engine.rock={units={},at=t,retry=t,snow=true}
            end
            engine.rock.units[unit]=true
        elseif engine.profile.id==3339 and row.rule.id==1291080 and ev=="UNIT_SPELLCAST_START" and (not spell or spell==1291080) then
            local t=elapsed()
            if not engine.rock or t-engine.rock.at>5 then
                if not engine.rock then db.rockStats={casts=0,own=0,other=0} end
                db.rockStats.casts=db.rockStats.casts+1
                engine.rock={units={},at=t,retry=t}
            end
            engine.rock.units[unit]=true
        end
        if engine.profile.id==1084 then
            if not success or row.rule.id==19633 then ns.onyCast(engine,row.rule,now,call,unit)
            elseif row.rule.id==18392 and engine.fireball and now-engine.fireball.at>1 then engine.fireball.retry=nil end
        else ns.phase(engine,row.rule.id,elapsed(),call) end
        if (tankSource or unit:match("^boss%d+$") or ((unit=="target" or unit=="focus") and spell and engine.map[spell] or engine.profile.id==3348 and spell==1331365) and UnitCanAttack and safe(UnitCanAttack("player",unit))) and from and ends and ends>from and ends>GetTime()*1000 then
            engine.casting={name=row.rule.title,unit=unit,token=safe(castID),id=spell or row.rule.id,locked=locked,icon=icon,from=from/1000-start,ends=ends/1000-start,
                channel=ev=="UNIT_SPELLCAST_CHANNEL_START"}
            engine.activeCasts=engine.activeCasts or {}
            engine.activeCasts[unit]=engine.casting
            engine.castDirty=engine.castDirty or {}
            engine.castDirty[unit]=true
            ns.kickTurn(engine,engine.casting,elapsed(),call)
        end
    end
end
-- Only consume readable casts of Onyxia herself. A success names the
-- projectile's recipient, not necessarily the target of the next cast.
function ns.onyLogCast(e,source,id,success,mine)
    if e~=engine or preview or not e.map[id] or type(source)~="string"
        or not source:match("^Creature%-%d+%-%d+%-%d+%-%d+%-10184%-") then return end
    local now=elapsed()
    local row=e.map[id]
    if not success or id==19633 then
        local before=row.last
        e:observe(id,nil,now,success)
        if before~=row.last then
            e.logFallbacks=(e.logFallbacks or 0)+1
            e.wake=true
            ns.onyCast(e,row.rule,now,call,"boss1")
        end
    end
    if id==18392 and mine and (not e.lastOwnFire or now-e.lastOwnFire>3.5) then
        ns.onyPersonal(e,now,call,success)
        e.wake=true
    end
end
local function timeline(ev,arg,bootstrap)
    if not engine or preview then return end
    if ev=="ENCOUNTER_TIMELINE_EVENT_ADDED" then
        local v=safe(arg)
        if type(v)=="number" and C_EncounterTimeline and C_EncounterTimeline.GetEventInfo then
            v=C_EncounterTimeline.GetEventInfo(v)
        end
        v=ns.readableTable(v)
        if v and safe(v.source)==2 then return end
        local spell,name=v and safe(v.spellID),v and safe(v.spellName)
        if type(spell)~="number" or spell<=0 then spell=nil end
        if type(name)~="string" or name=="" then name=nil end
        if not spell and not name then

            return
        end
        local id,duration=safe(v.id),safe(v.duration)
        if type(id)~="number" then return end
        local row=visibleRaidRow(engine,spell,name)
        -- A pre-existing entry may already be part-way through its countdown.
        -- Never learn from an unrelated, expired or unidentifiable queued entry.
        if bootstrap then
            if not row or not C_EncounterTimeline.GetEventTimeRemaining then return end
            duration=safe(C_EncounterTimeline.GetEventTimeRemaining(id))
        end
        if type(duration)~="number" or duration<=0 or duration>1200 then return end
        if row and row.event==id then return end
        if row and row.live and row.live>elapsed() and row.live<=elapsed()+duration then return end
        if engine.blocked[spell] or engine.blocked[name] or (engine.blockedNames and engine.blockedNames[name]) then return end
        if not row and name and name~="" and #engine.rows<30 then
            row=engine:learn(spell or name,name,nil)
        end
        if row then
            row.event=id;row.live=elapsed()+duration
            row.paused,row.pausedDue,row.canceledDue=nil,nil,nil
            row.approx=(issecretvalue and issecretvalue(v.isApproximate)) or v.isApproximate==true
            row.nativePhase,row.highlightAt=nil,nil
            if engine.bossAudio then
                row.nativePhase=spell and engine.eventSlots[spell]
                if row.nativePhase=="finish" then row.finishEvent=id end
            end

            if bootstrap then ns.bossState(engine,row,id,elapsed(),false,ns.timelineState(id)) end
        end
    else
        local id=safe(arg)
        if type(id)~="number" then return end
        local removed=ev=="ENCOUNTER_TIMELINE_EVENT_REMOVED"
        local highlight=ev=="ENCOUNTER_TIMELINE_EVENT_HIGHLIGHT"
        for _,row in ipairs(engine.rows) do
            if row.event==id or row.finishEvent==id then
                if highlight then
                    if row.event==id and not row.paused and row.nativePhase=="highlight" and not row.highlightAt and engine.bossAudio then
                        ns.bossHighlight(engine,row,elapsed())
                    end
                else
                    local state
                    if not removed then state=ns.timelineState(id) end
                    ns.bossState(engine,row,id,elapsed(),removed,state)
                    if row.event==id and C_EncounterTimeline and C_EncounterTimeline.GetEventTimeRemaining
                        and (not row.paused or (state~=nil and state==Enum.EncounterTimelineEventState.Active)) then
                        local left=safe(C_EncounterTimeline.GetEventTimeRemaining(id))
                        if type(left)=="number" and left>=0 then
                            row.paused,row.pausedDue=nil,nil
                            row.live=elapsed()+left
                        end
                    end
                end
                return
            end
        end
    end
end
local function importTimeline()
    local api=C_EncounterTimeline
    if not api or not api.GetEventList or not api.GetEventInfo then return end
    local ok,ids=pcall(api.GetEventList)
    if not ok then engine.timelineErrors=(engine.timelineErrors or 0)+1;return end
    ids=ns.readableTable(ids)
    if not ids then return end
    for i=1,math.min(40,#ids) do
        if not pcall(timeline,"ENCOUNTER_TIMELINE_EVENT_ADDED",ids[i],true) then
            engine.timelineErrors=(engine.timelineErrors or 0)+1
        end
    end
end
-- Only explicit, readable spell targets are displayed. No boss-target guesses.
local function castTarget(unit)
    if not UnitSpellTargetName then return end
    if UnitShouldDisplaySpellTargetName and safe(UnitShouldDisplaySpellTargetName(unit))~=true then return end
    local n=safe(UnitSpellTargetName(unit))
    if type(n)~="string" or n=="" then return end
    local me=UnitName and safe(UnitName("player"))
    if me and n==me then return "YOU" end
    return "Player"
end
local function readBoss(unit,t)
    if not UnitCastingInfo or not UnitExists or not safe(UnitExists(unit)) then return end
    if (unit=="target" or unit=="focus") and (not UnitCanAttack or not safe(UnitCanAttack("player",unit))) then return end
    local n,_,_,a,b,_,castKey,locked,id=UnitCastingInfo(unit)
    local channel=false
    if not safe(n) and not safe(id) and UnitChannelInfo then
        n,_,_,a,b,_,locked,id=UnitChannelInfo(unit)
        channel=true
    end
    n,a,b,id=safe(n),safe(a),safe(b),safe(id)
    if type(id)~="number" or id<=0 then id=nil end
    if type(n)~="string" or n=="" then n=nil end
        local known=visibleRaidRow(engine,id,n)
        if not known then return end
        if engine.castRetry then engine.castRetry[unit]=nil end
        id=id or known.rule.id
        n=n or known.rule.title
        if not a or not b then
            if not known.last or t-known.last>4 then
                observe(channel and "UNIT_SPELLCAST_CHANNEL_START" or "UNIT_SPELLCAST_START",unit,id,nil,nil,true)
            end
            return
        end
    if not n or not a or not b or b<=a or b<=GetTime()*1000 or a>GetTime()*1000 then return end
    local from=a/1000-start
    if engine.stopped and engine.stopped[unit]==from then return end
    local c=engine.activeCasts[unit]
    if c and c.from~=from and id and c.id==id and c.ends>t and math.abs(c.from-from)<1 then c.from=from end
    if not c or c.from~=from or (id and c.id~=id) then
        if not id then return end
        observe(channel and "UNIT_SPELLCAST_CHANNEL_START" or "UNIT_SPELLCAST_START",unit,id,nil,nil,true)
        c=engine.activeCasts[unit]
    end
    if not c or c.from~=from or id and c.id~=id then return end
    castKey=safe(castKey)
    if not channel and type(castKey)=="string" and castKey~="" then c.castKey=castKey end
    local was=c.locked
    c.ends,c.locked=b/1000-start,safe(locked)
    if engine.call and engine.call.kickCast==c then
        if c.locked~=false then engine.call=nil
        else
            engine.call.deadline=c.ends
            engine.call.expires=math.min(c.ends,engine.call.at+2.35)
        end
    end
    if was~=false and c.locked==false and ns.calls[c.id] and ns.calls[c.id][1]=="stop" then
        ns.kickTurn(engine,c,t,call)
        engine.pending={id=c.id,at=t}
    end
    c.target=nil
    if not channel and id and not (engine.profile.id==1084 and id==18392)
        and not (engine.profile.id==3491 and id==1302770) then c.target=castTarget(unit) end
end
local function castPriority(c)
    local k=ns.calls[c.id]
    return c.locked==false and k and k[1]=="stop" and (1+(ns.kickRanks[c.id] or 1)) or 1
end
-- Raid only. Reuse the two assigned tanks already found by the roster watcher.
-- No scan of the raid, no inference from a protected name/icon/duration.
local function probeTankCasts(e,t)
    local tanks=e.tankTargets
    local active=e.tankCastUnits
    local covered=not tanks or not tanks[1] or (safe(UnitExists("boss1")) and safe(UnitExists("boss2")))
    for i=1,2 do
        local u=not covered and tanks[i]
        local key,readable
        if u and safe(UnitExists(u)) and safe(UnitCanAttack("player",u))
            and not (UnitIsUnit and safe(UnitExists("boss1")) and safe(UnitIsUnit(u,"boss1"))) then
            local actor=actorID(u)
            local listed=raidActors[e.profile.id]
            local valid=actor and listed and listed[actor]
            if not valid and (not actor or not listed) and UnitClassification then
                valid=safe(UnitClassification(u))=="worldboss"
            end
            if valid and not (i==2 and active[1] and UnitIsUnit and safe(UnitIsUnit(active[1],u))) then

                local n,_,_,_,_,_,_,_,id,bar=UnitCastingInfo(u)
                readable=safe(id) or safe(n)
                key=safe(bar) or readable
                if not key and UnitChannelInfo then
                    local cn,_,_,_,_,_,_,cid,_,_,cb=UnitChannelInfo(u)
                    readable=safe(cid) or safe(cn)
                    key=safe(cb) or readable
                end
            end
        end
        if not key then u=nil end
        local old=active[i]
        -- Same bar ID can become readable later. Reuse this probe, no extra polling.
        if u and old==u and e.castKeys[i]==key and readable and not e.tankReadable[i] then
            e.castDirty=e.castDirty or {}
            e.castDirty[u]=true
        end
        e.tankReadable[i]=readable and true or nil
        if old~=u or e.castKeys[i]~=key then
            if old then
                e.activeCasts[old]=nil
                if e.castDirty then e.castDirty[old]=nil end
            end
            active[i],e.castKeys[i]=u,key
            e.mirrorDirty=true
            if u then

                e.castDirty=e.castDirty or {}
                e.castDirty[u]=true
            end
        end
    end
end
local function liveCasts(t)
    engine.activeCasts=engine.activeCasts or {}
    if engine.tankCastUnits and not engine.tankProbeFailed and UnitExists and UnitCastingInfo and UnitCanAttack
        and (not engine.nextTankProbe or t>=engine.nextTankProbe) then
        engine.nextTankProbe=t+.5
        if not pcall(probeTankCasts,engine,t) then
            engine.tankProbeFailed=true
            engine.tankCastUnits=nil
            engine.mirrorDirty=true
        end
    end
    if engine.castRetry then
        for u,at in pairs(engine.castRetry) do
            if t>=at then
                engine.castRetry[u]=nil
                if t-at<.45 and not engine.castDirty[u] then
                    engine.castDirty[u]=true
                end
            end
        end
        if not next(engine.castRetry) then engine.castRetry=nil end
    end
    if engine.castDirty then
        for u in pairs(engine.castDirty) do
            if not pcall(readBoss,u,t) then engine.unitErrors=(engine.unitErrors or 0)+1 end
            engine.castDirty[u]=nil
        end
    end
    local first,second
    for u,c in pairs(engine.activeCasts) do
        if c.ends<=t then engine.activeCasts[u]=nil
        elseif not first or castPriority(c)>castPriority(first) or castPriority(c)==castPriority(first) and c.ends<first.ends then
            second,first=first,c
        elseif not second or c.ends<second.ends then second=c end
    end
    engine.casting=first
    -- Decide once per real cast, even when two starts share a frame or a repeat is inside the timer debounce.
    local selected=first and castPriority(first)>1 and first or nil
    if selected~=engine.kickSelection then
        engine.kickSelection=selected
        if selected then engine.pending={id=selected.id,at=t} end
    end
    local info=second or first
    engine.liveLabel=info and (second or info.target) and
        (info.name..(info.target and "  >  "..info.target or "")..("  %.1fs"):format(info.ends-t)) or nil
end
local function changed(unit,t)
    local observeFix
    if unit~="player" and engine.profile.id==3489 and engine.map[1308207] then observeFix=fixate end
    ns.checkTeam(engine,t,call,unit,observeFix)
end
local function flushAuras(t)
    local dirty,q=engine.dirty,engine.queue
    if dirty.player then
        dirty.player=nil

        if engine.profile.id==3483 and not engine.wellDisabled then
            local ok,why=pcall(wellAuras,engine)
            if not ok then engine.wellDisabled=true;auraFault(engine,"well",why) end
        end
        local ok,why=pcall(auras,t)
        if not ok then auraFault(engine,"scan",why) end
        if not engine.indexDisabled and engine.role=="TANK" and engine.teamRelevant and not engine.lite then
            ok,why=pcall(changed,"player",t)
            if not ok then auraFault(engine,"personal team",why) end
        end
    end
    if not q[engine.head] or t<(engine.auraAt or 0) then return end
    engine.auraAt=t+.08
    for i=1,3 do
        local u=q[engine.head]
        if not u then break end
        dirty[u]=nil
        engine.head=engine.head+1
        local ok,why=pcall(changed,u,t)
        if not ok then auraFault(engine,"team",why) end
    end
    if engine.head>#q and #q>0 then engine.head=1;engine.queue={}
    elseif engine.head>64 then
        engine.queue={}
        for i=engine.head,#q do
            local index=i-engine.head+1
            engine.queue[index]=q[i];dirty[q[i]]=index
        end
        engine.head=1
    end
end
-- Separate clocks for timers and alerts. Missed frames never trigger catch-up loops.
local function quiet(e,t)
    return e.emptyBars and not e.objective and not e.casting and not e.pending and not next(e.cues)
        and not (e.call and e.call.expires>t) and not e.fireball and not e.fix
        and (not e.rangeGap or (e.profile.id==1084 and e.stage==2))
        and not e.castRetry and not (e.rock and e.rock.retry)
end
panel:SetScript("OnUpdate",function(_,dt)
    if not engine then return end
    local t=elapsed()
    local due=not engine.nextDraw or t>=engine.nextDraw-.00001
    if not due then
        if preview then return end
        if not engine.wake and not engine.mirrorDirty and not engine.pending and not engine.dirty.player
            and not (engine.queue[engine.head] and t>=(engine.auraAt or 0)) then return end
    end
    -- A new timeline or instant cast may add a bar while the previous list was empty.
    local wake=engine.wake
    if wake and t>=(engine.lastDraw or 0)+.125 then due=true end
    engine.wake=nil
    if not preview then  end
    liveCasts(t)
    if engine.dirty.player or engine.queue[engine.head] then flushAuras(t) end
    draw(t,not due)
    if due then
        engine.lastDraw=t
        engine.nextDraw=t+(not preview and quiet(engine,t) and .5 or .125)
    elseif wake or not quiet(engine,t) then
        engine.nextDraw=math.min(engine.nextDraw,math.max(t,(engine.lastDraw or 0)+.125))
    end
end)
function ns.refreshWatch()
    if not db or InCombatLockdown() then return end
    pcall(ns.registerSounds,db)
end
-- Fixed unit tokens only. Never cache GUIDs or names across encounters.
local groupSlot={}
for i=1,40 do groupSlot["raid"..i]=true end
for i=1,4 do groupSlot["party"..i]=true end
driver:RegisterEvent("ADDON_LOADED")
driver:SetScript("OnEvent",function(self,ev,a,b,c,d,e)
    if engine and not preview then

        if (ev=="UNIT_SPELLCAST_START" or ev=="UNIT_SPELLCAST_SUCCEEDED" or ev=="UNIT_SPELLCAST_STOP"
            or ev=="UNIT_SPELLCAST_CHANNEL_START" or ev=="UNIT_SPELLCAST_CHANNEL_STOP"
            or ev=="UNIT_SPELLCAST_INTERRUPTED") and groupSlot[safe(a)] then return end
        if ev=="UNIT_AURA" and engine.sayaadWatch and groupSlot[safe(a)] then
            ns.sayaadGroup(engine,safe(a),ns.readableTable(b),elapsed)
        end
        if ev=="UNIT_AURA" and not engine.teamWatch and not engine.minderelWatch and groupSlot[safe(a)] then
            return
        end
    end
    if ev=="ADDON_LOADED" then
        if a~=addon then return end
        self:UnregisterEvent(ev)
        EmberframeRaidSignalsDB=EmberframeRaidSignalsDB or {}
        db=EmberframeRaidSignalsDB
        if db.guideMode and db.guideMode~="full" and db.guideMode~="lite" then db.guideMode="lite";db.audio="off";db.setupDone=false end
        if not db.language then db.setupDone=false end
        db.language=db.language or ((GetLocale and GetLocale()=="deDE") and "de" or "en")
        ns.de=db.language=="de"
        db.locked=true
        db.audio=db.audio or "voice"
        db.enabled=true
        ns.mapButton(db)
        db.scale,db.x,db.y=db.scale or 1,db.x or 360,db.y or 100
        db.alerts,db.ax,db.ay=db.alerts or 1,db.ax or 0,db.ay or 110
        db.muted=db.muted or {}
        -- Earlier versions used a spell name for this per-spec switch.
        local function updateMute(profile)
            local m=profile.muted and profile.muted[3349]
            if m and m.Malignancy then m[1269624],m.Malignancy=true,nil end
        end
        updateMute(db)
        for _,profile in pairs(db.profiles or {}) do updateMute(profile) end
        ns.createFX()
        if db.countdown==nil then db.countdown=true end
        db.history=db.history or {}
        if db.enabled==nil then db.enabled=true end
        if db.locked==nil then db.locked=true end
        ns.syncProfile(db)
        anchor()

        self:RegisterEvent("PLAYER_REGEN_DISABLED")
        pcall(self.RegisterEvent,self,"PLAYER_TALENT_UPDATE")
        pcall(self.RegisterEvent,self,"PLAYER_ROLES_ASSIGNED")
        pcall(self.RegisterEvent,self,"ACTIVE_TALENT_GROUP_CHANGED")
        self:RegisterEvent("PLAYER_ENTERING_WORLD")
        self:RegisterEvent("PLAYER_REGEN_ENABLED")

        if C_EncounterTimeline then
            for _,suffix in ipairs({"ADDED","REMOVED","STATE_CHANGED","HIGHLIGHT"}) do pcall(self.RegisterEvent,self,"ENCOUNTER_TIMELINE_EVENT_"..suffix) end
        end
        for _,k in ipairs({"ENCOUNTER_START","ENCOUNTER_END","PLAYER_LEAVING_WORLD"}) do self:RegisterEvent(k) end
    elseif ev=="PLAYER_REGEN_DISABLED" then
        db.locked=true;editLayout(false);ns.closeMenu()
        ns.clearViews()
    elseif ev=="PLAYER_ROLES_ASSIGNED" then
        if not engine and not db.role and not InCombatLockdown() then ns.refreshBossAudio(db) end
    elseif ev=="PLAYER_ENTERING_WORLD" or ev=="PLAYER_TALENT_UPDATE" or ev=="ACTIVE_TALENT_GROUP_CHANGED" or ev=="PLAYER_REGEN_ENABLED" then
        if ev=="PLAYER_REGEN_ENABLED" or ev=="PLAYER_ENTERING_WORLD" then
            if not engine then ns.watchHazards(db,false) end
        end
        if not InCombatLockdown() and (not engine or preview) then
            if ns.syncProfile(db) then ns.closeMenu();anchor() end
            ns.mapButton(db)
            pcall(ns.registerSounds,db)
            if not engine and db.enabled and (not db.setupDone or not db.guideMode) and
                (ev=="PLAYER_ENTERING_WORLD" or ev=="PLAYER_REGEN_ENABLED") then
                ns.quick(db,SlashCmdList.EMBERFRAMERAIDSIGNALS)
            end
        end
    elseif ev=="PLAYER_TARGET_CHANGED" or ev=="PLAYER_FOCUS_CHANGED" or ev=="INSTANCE_ENCOUNTER_ENGAGE_UNIT" then
        if engine and not preview then
            local dirty=engine.castDirty or {}
            if ev=="INSTANCE_ENCOUNTER_ENGAGE_UNIT" then
                if engine.profile.id==3338 then pcall(ns.gloomUnit,engine,"boss1",elapsed()) end
                engine.blindPending,engine.blindUnit=nil,nil
                for _,u in ipairs(bossUnits) do
                    dirty[u]=true
                    if engine.castRetry then engine.castRetry[u]=nil end
                    if engine.activeCasts then engine.activeCasts[u]=nil end
                end
                engine.nextTankProbe=nil
            else
                local unit=ev=="PLAYER_TARGET_CHANGED" and "target" or "focus"
                if engine.profile.id==3338 then pcall(ns.gloomUnit,engine,unit,elapsed()) end
                if engine.activeCasts then engine.activeCasts[unit]=nil end
                dirty[unit]=true
                if engine.castRetry then engine.castRetry[unit]=nil end
                if engine.blindUnit==unit then engine.blindPending,engine.blindUnit=nil,nil end
            end
            engine.castDirty,engine.wake,engine.mirrorDirty=dirty,true,true
        end
    elseif ev=="NAME_PLATE_UNIT_REMOVED" then
        forgetPlate(safe(a))
    elseif ev=="NAME_PLATE_UNIT_ADDED" then
        if engine and engine.npcOrders and not preview then pcall(ns.addSeen,engine,safe(a),elapsed()) end
    elseif ev=="PLAYER_DEAD" then
        for _,f in ipairs(wellIcons) do f:Hide();ns.personalDisplay(f) end
    elseif ev=="UNIT_AURA" then
        if engine and not preview then
            local u=safe(a)
            if engine.minderelWatch and (u=="target" or u=="focus" or u and u:match("^boss[1-5]$")) then
                local delta=ns.readableTable(b)
                local added=delta and not safe(delta.isFullUpdate) and ns.readableTable(delta.addedAuras)
                if added then
                    for i=1,#added do
                        local v=ns.readableTable(added[i])
                        if v and safe(v.spellId)==1293889 then
                            local ok,npc=pcall(actorID,u)
                            if ok and npc==253861 then ns.minderelAnchor(engine,1293889,elapsed()) end
                            break
                        end
                    end
                end
                return
            end
            if engine.profile.id==3340 and (u=="boss1" or u=="boss2") then
                if not engine.graceSeen then ns.graceAdded(engine,safe(b),elapsed()) end
                return
            end
            if not u or (u~="player" and not groupSlot[u]) then return end
            -- Ignore pure additions that cannot affect a watched rule. Full/opaque updates still get checked.
            local delta=ns.readableTable(b)
            local added=delta and ns.readableTable(delta.addedAuras)
            if u=="player" then ns.notePlayerDelta(engine,delta,added) end
            if added and #added>0 and not safe(delta.isFullUpdate) and not safe(delta.updatedAuraInstanceIDs)
                and not safe(delta.removedAuraInstanceIDs) then
                local harmless=true
                for i=1,#added do
                    local v=ns.readableTable(added[i])
                    if not v or safe(v.isHelpful)~=true then
                        local id=v and safe(v.spellId)
                        if not id or u=="player" or engine.profile.personal[id]
                            or id==1308207 and engine.profile.id==3489 then harmless=false;break end
                    end
                end
                if harmless then return end
            end
            if u~="player" then
                if engine.minderelWatch and added and not safe(delta.isFullUpdate) then
                    ns.minderelDelta(engine,elapsed(),added)
                end
                if not engine.teamWatch or engine.teamBlocked or engine.dirty[u] then return end
            end
            engine.dirty[u]=true
            if u~="player" then
                local index=#engine.queue+1
                engine.queue[index]=u
                engine.dirty[u]=index
            end
        end
    elseif ev=="GROUP_ROSTER_UPDATE" then
        if engine and not preview then
            -- Group slots can change owners, but "player" remains the same unit.
            if engine.fixAura and engine.fixAura.unit~="player" then engine.fix,engine.fixAura=nil,nil end
            local player=engine.fixRetired and engine.fixRetired.player
            engine.fixRetired=player and {player=player} or nil
            queueRoster()
        end
    elseif ev=="UNIT_HEALTH" then
        if engine and not preview then engine.healthDirty=true;engine.hpDirty=true end
    elseif ev=="UNIT_SPELLCAST_DELAYED" or ev=="UNIT_SPELLCAST_CHANNEL_UPDATE" or ev=="UNIT_SPELLCAST_INTERRUPTIBLE" or ev=="UNIT_SPELLCAST_NOT_INTERRUPTIBLE" then
        local u=safe(a)
        if engine and not preview and u and u:match("^boss%d+$") then
            engine.castDirty=engine.castDirty or {}
            engine.castDirty[u]=true
            engine.wake=true
        end
    elseif ev=="ENCOUNTER_START" then
        local raw=safe(a)
        if not db.enabled or (db.raids==false and raw and ns.encounters[raw]) then return end
        local id=raw and ns.encounters[raw] and raw
        if not id then return end
        if IsInInstance and safe(select(2,IsInInstance()))=="party" then return end
        begin(id,false)
        if engine then
            ns.watchHazards(db,true,makeWarning,role,not engine.lite)
        end
        if engine and not engine.lite then
            importTimeline()
        end
    elseif ev=="ENCOUNTER_END" then
        if not engine or preview then return end
        local id=safe(a)
        if id and id~=engine.profile.id then return end
        ns.watchHazards(db,false);finish(safe(e) or 0)
    elseif ev=="PLAYER_LEAVING_WORLD" then ns.refreshBossAudio(nil);ns.watchHazards(db,false);finish()
    elseif ev=="ENCOUNTER_WARNING" then
        if engine and engine.bossAudio and not preview then
            local stats=engine.bossAudio
            if not stats.errors and not pcall(ns.bossWarning,engine,a,elapsed()) then stats.errors=1 end
        end
    elseif ev:find("^ENCOUNTER_TIMELINE_") then
        if engine and (engine.lite) then return end
        if engine then engine.wake=true end
        if engine and not pcall(timeline,ev,a) then engine.timelineErrors=(engine.timelineErrors or 0)+1 end
    elseif engine and not preview then
        local u=safe(a)
        if not u or u=="player" and ev~="UNIT_SPELLCAST_SUCCEEDED" or u:find("^party") or u:find("^raid") then return end
        if engine.tankCastUnits and u:match("^boss[1-5]$") then
            engine.mirrorDirty=true
            if ev=="UNIT_SPELLCAST_START" or ev=="UNIT_SPELLCAST_CHANNEL_START" then

            end
        end
        if not pcall(observe,ev,u,c,b,d) then engine.unitErrors=(engine.unitErrors or 0)+1 end
    end
end)
SLASH_EMBERFRAMERAIDSIGNALS1="/ers"
SlashCmdList.EMBERFRAMERAIDSIGNALS=function(input)
    if not db or InCombatLockdown() or engine then return end
    local cmd,value=input:lower():match("^%s*(%S*)%s*(%S*)")
    if cmd=="status" then
        local version=C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(addon,"Version")
        print("Emberframe Raid Signals  "..(version or "").."  |  "..(db.guideMode or "full").."  |  Raid "..((db.enabled and db.raids~=false) and "ON" or "OFF").."  |  Audio "..(db.audio or "off"))
    elseif cmd=="options" then ns.options(db,SlashCmdList.EMBERFRAMERAIDSIGNALS)
    elseif cmd=="kicks" then
        local a,b=value:match("^(%d+)/(%d+)$")
        a,b=tonumber(a),tonumber(b)
        if value=="off" then db.rotation=nil
        elseif a and b and a>=1 and a<=b and b<=20 then db.rotation={slot=a,total=b} end
        print("Kick  "..(db.rotation and db.rotation.slot.."/"..db.rotation.total or "off"))
    elseif cmd=="defensive" then
        local id=tonumber(value)
        if value=="auto" then db.defensive=nil
        elseif id and id>0 and id<10000000 and id==math.floor(id) and C_Spell and C_Spell.GetSpellName and safe(C_Spell.GetSpellName(id)) then db.defensive=id end
        print("Defensive  "..(db.defensive or "auto"))
    elseif cmd=="mute" or cmd=="unmute" then
        local b,k=input:lower():match("^%s*%S+%s+(%d+)%s+(%S+)%s*$")
        b=tonumber(b)
        if b and ns.bossName(b) and k and (tonumber(k) or k:match("^me:%d+$")) then
            local key=tonumber(k) or k
            db.muted[b]=db.muted[b] or {}
            db.muted[b][key]=cmd=="mute" or nil
            ns.refreshWatch()
            print(ns.bossName(b).."  "..k.."  "..cmd)
        end

    elseif cmd=="lock" or cmd=="hide" then
        db.locked=true;editLayout(false);ns.closeMenu()
    elseif cmd=="unlock" or cmd=="arrange" then
        ns.closeMenu();db.locked=false;anchor();editLayout(true)
    elseif cmd=="reset" then
        db.locked=true;editLayout(false)
        db.bx,db.by,db.cx,db.cy,db.ux,db.uy,db.hx,db.hy=nil,nil,nil,nil,nil,nil,nil,nil
        db.stackX,db.stackY=nil,nil
        db.ringX,db.ringY=0,0
        db.x,db.y,db.scale,db.ax,db.ay,db.alerts=360,100,1,0,110,1
        anchor()
    elseif cmd=="mode" and ns.chooseMode(db,value) then
        db.setupDone=true;ns.closeMenu()
    else
        db.locked=true;editLayout(false)
        ns.quick(db,SlashCmdList.EMBERFRAMERAIDSIGNALS,true)
    end
end
