if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
local menu
local function tr(en,de) return ns.de and de or en end
-- One event-driven launcher. Each package contributes only its own menu.
local function addLauncher(item)
    local hub=_G.EmberframeLauncherV1
    if not hub then
        hub={entries={},seen={}}
        _G.EmberframeLauncherV1=hub
        local de=GetLocale and GetLocale()=="deDE"
        local function tr(en,ger) return de and ger or en end
        local function place(b)
            local x,y=math.cos(hub.angle),math.sin(hub.angle)
            if GetMinimapShape and GetMinimapShape()=="SQUARE" then
                local edge=math.max(math.abs(x),math.abs(y))
                x,y=x/edge,y/edge
            end
            b:ClearAllPoints()
            b:SetPoint("CENTER",Minimap,"CENTER",x*(Minimap:GetWidth()/2+5),y*(Minimap:GetHeight()/2+5))
        end
        local function stop(b)
            if not b:GetScript("OnUpdate") then return end
            b:SetScript("OnUpdate",nil)
            for _,entry in ipairs(hub.entries) do entry.save(hub.angle) end
        end
        local function drag(b)
            if InCombatLockdown() then stop(b);return end
            local x,y=Minimap:GetCenter()
            if not x or not y then return end
            local mx,my=GetCursorPosition()
            local scale=Minimap:GetEffectiveScale()
            hub.angle=math.atan2(my/scale-y,mx/scale-x)
            place(b)
        end
        local function hideTip(b)
            if GameTooltip and GameTooltip:IsOwned(b) then GameTooltip:Hide() end
        end
        local function dismiss()
            if hub.menu then hub.menu:Hide() end
        end
        local function run(entry,arg)
            if InCombatLockdown() then return end
            local fn=SlashCmdList[entry.command]
            if fn then fn(arg or entry.arg) end
        end
        local function choose(entry)
            if InCombatLockdown() then return end
            if entry.options then hub.show(entry) else dismiss();run(entry) end
        end
        local function button(parent,x,label,fn)
            local b=CreateFrame("Button",nil,parent,"UIPanelButtonTemplate")
            b:SetSize(26,22)
            b:SetPoint("TOPLEFT",parent,"TOPLEFT",x,-8)
            b:SetText(label)
            b:SetScript("OnClick",fn)
            return b
        end
        local function makeMenu()
            local f=CreateFrame("Frame","EmberframeLauncherMenu",UIParent)
            hub.menu=f
            f.rows={}
            f:Hide()
            f:SetFrameStrata("DIALOG")
            f:SetClampedToScreen(true)
            f:SetMovable(true)
            f:EnableMouse(true)
            f:SetPoint("TOPRIGHT",UIParent,"TOPRIGHT",-170,-100)
            f:RegisterForDrag("LeftButton")
            f:SetScript("OnDragStart",function(self) if not InCombatLockdown() then self:StartMoving() end end)
            f:SetScript("OnDragStop",f.StopMovingOrSizing)
            f:SetScript("OnHide",function(self) self:StopMovingOrSizing();self:UnregisterEvent("PLAYER_REGEN_DISABLED") end)
            f:SetScript("OnEvent",dismiss)
            local bg=f:CreateTexture(nil,"BACKGROUND")
            bg:SetAllPoints()
            bg:SetColorTexture(.025,.038,.06,.98)
            local line=f:CreateTexture(nil,"ARTWORK")
            line:SetPoint("TOPLEFT")
            line:SetPoint("TOPRIGHT")
            line:SetHeight(2)
            line:SetColorTexture(.38,.83,1,1)
            f.title=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
            f.title:SetPoint("TOP",f,"TOP",0,-13)
            f.back=button(f,9,"<",function() hub.show() end)
            button(f,233,"X",dismiss)
            if UISpecialFrames then table.insert(UISpecialFrames,"EmberframeLauncherMenu") end
            return f
        end
        local function selectRow(b)
            if InCombatLockdown() then return end
            if not b.option then choose(b.entry);return end
            if not b.option[4] then dismiss() end
            run(b.entry,b.option[3])
        end
        local function makeRow(f,i)
            local b=CreateFrame("Button",nil,f)
            f.rows[i]=b
            b:SetPoint("TOPLEFT",f,"TOPLEFT",9,-37-(i-1)*29)
            b:SetSize(250,27)
            local bg=b:CreateTexture(nil,"BACKGROUND")
            bg:SetAllPoints()
            bg:SetColorTexture(.085,.127,.175,.94)
            b.icon=b:CreateTexture(nil,"ARTWORK")
            b.icon:SetPoint("LEFT",b,"LEFT",4,0)
            b.icon:SetSize(21,21)
            b.icon:SetTexCoord(.07,.93,.07,.93)
            b.label=b:CreateFontString(nil,"OVERLAY","GameFontHighlight")
            b.label:SetPoint("LEFT",b,"LEFT",33,0)
            b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square")
            b:SetScript("OnClick",selectRow)
            return b
        end
        function hub.show(entry)
            if InCombatLockdown() then return end
            local f=hub.menu or makeMenu()
            local list=entry and entry.options or hub.entries
            f:SetSize(268,46+#list*29)
            f.title:SetText(entry and entry.title or "Emberframe")
            f.back:SetShown(entry~=nil and #hub.entries>1)
            for i,v in ipairs(list) do
                local b=f.rows[i] or makeRow(f,i)
                b.entry,b.option=entry or v,entry and v or nil
                b.icon:SetTexture(b.entry.icon)
                b.label:SetText(entry and tr(v[1],v[2]) or v.title)
                b:Show()
            end
            for i=#list+1,#f.rows do f.rows[i]:Hide() end
            f:RegisterEvent("PLAYER_REGEN_DISABLED")
            f:Show()
        end
        local function open(b)
            if InCombatLockdown() or b:GetScript("OnUpdate") then return end
            hideTip(b)
            if hub.menu and hub.menu:IsShown() then dismiss()
            elseif #hub.entries==1 then choose(hub.entries[1])
            else hub.show() end
        end
        local function start()
            hub.events:UnregisterAllEvents()
            if InCombatLockdown() then hub.events:RegisterEvent("PLAYER_REGEN_ENABLED");return end
            if not Minimap then return end
            local b=hub.button
            if not b then
                b=CreateFrame("Button","EmberframeMinimapButton",Minimap)
                hub.button=b
                b:SetSize(30,30)
                b:SetFrameStrata("MEDIUM")
                b:SetFrameLevel(Minimap:GetFrameLevel()+9)
                b:RegisterForClicks("LeftButtonUp")
                b:RegisterForDrag("LeftButton")
                b.image=b:CreateTexture(nil,"BACKGROUND")
                b.image:SetSize(20,20)
                b.image:SetPoint("CENTER")
                b.image:SetTexCoord(.07,.93,.07,.93)
                local rim=b:CreateTexture(nil,"OVERLAY")
                rim:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
                rim:SetSize(51,51)
                rim:SetPoint("TOPLEFT",0,0)
                b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
                b:SetScript("OnEnter",function(self)
                    if not GameTooltip or InCombatLockdown() then return end
                    local first=hub.entries[1]
                    GameTooltip:SetOwner(self,"ANCHOR_LEFT")
                    GameTooltip:SetText(#hub.entries==1 and first.title or "Emberframe",1,.82,.4)
                    GameTooltip:AddLine(tr("Click to open · Drag to move","Klicken zum Öffnen · Ziehen zum Verschieben"),.85,.89,.97)
                    if #hub.entries==1 then GameTooltip:AddLine(first.hint,.6,.85,1) end
                    GameTooltip:Show()
                end)
                b:SetScript("OnLeave",hideTip)
                b:SetScript("OnClick",open)
                b:SetScript("OnDragStart",function(self)
                    if InCombatLockdown() then return end
                    dismiss();hideTip(self);self:SetScript("OnUpdate",drag)
                end)
                b:SetScript("OnDragStop",stop)
                b:SetScript("OnHide",stop)
                for _,entry in ipairs(hub.entries) do
                    hub.angle=tonumber(entry.read())
                    if hub.angle then break end
                end
                hub.angle=hub.angle or math.rad(215)
                place(b)
            end
            b.image:SetTexture(#hub.entries==1 and hub.entries[1].icon or "Interface\\Icons\\INV_Misc_Gem_Sapphire_02")
            if hub.menu and hub.menu:IsShown() then hub.show() end
        end
        hub.events=CreateFrame("Frame")
        hub.events:SetScript("OnEvent",start)
        hub.start=start
    end
    if hub.seen[item.name] then return end
    hub.seen[item.name]=true
    table.insert(hub.entries,item)
    table.sort(hub.entries,function(a,b) return a.title<b.title end)
    if IsLoggedIn and IsLoggedIn() then hub.start() else hub.events:RegisterEvent("PLAYER_LOGIN") end
end

function ns.mapButton(db)
    if not Minimap then return end
    addLauncher({name="EmberframeRaidSignals",title="Emberframe Raid Signals",command="EMBERFRAMERAIDSIGNALS",arg="menu",hint="/ers",
        icon="Interface\\Icons\\INV_Misc_PocketWatch_01",options=nil,
        read=function() return db.mapAngle end,
        save=function(angle) db.mapAngle=angle end})
end
function ns.closeQuick() if menu then menu:Hide() end end
function ns.quick(db,run,toggle)
    if InCombatLockdown() or ns.hazardEngine() then return end
    if toggle and menu and menu:IsShown() then menu:Hide();return end
    ns.closeMenu()
    if menu then menu.refresh();menu:Show();return end
    local f=CreateFrame("Frame","EmberframeSignalsQuick",UIParent)
    menu=f
    f:SetSize(342,355);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true);f:EnableMouse(true);f:SetMovable(true);f:RegisterForDrag("LeftButton")
    f:SetScript("OnDragStart",function() if not InCombatLockdown() then f:StartMoving() end end)
    f:SetScript("OnDragStop",function() f:StopMovingOrSizing() end)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(f);bg:SetColorTexture(.025,.034,.05,.985)
    local stripe=f:CreateTexture(nil,"ARTWORK")
    stripe:SetPoint("TOPLEFT");stripe:SetSize(342,2);stripe:SetColorTexture(.92,.66,.28,1)
    local function label(x,y,w,font)
        local l=f:CreateFontString(nil,"OVERLAY",font or "GameFontNormal")
        l:SetPoint("TOPLEFT",x,-y);l:SetWidth(w);l:SetJustifyH("LEFT")
        return l
    end
    local function button(x,y,w,fn)
        local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
        b:SetSize(w,25);b:SetPoint("TOPLEFT",x,-y)
        b:SetScript("OnClick",function()
            if InCombatLockdown() or ns.hazardEngine() then return end
            db.setupDone=true;db.guideMode=db.guideMode or "full"
            fn()
            if f:IsShown() then f.refresh() end
        end)
        return b
    end
    label(16,14,285,"GameFontNormalLarge"):SetText("Emberframe Raid Signals")
    local close=button(298,8,31,function() f:Hide() end);close:SetText("X")
    local vl=label(17,52,93)
    local voice=button(113,44,213,function()
        ns.testVoice(db)
    end)
    local sl=label(17,84,93)
    local sound=button(113,76,213,function()
        db.audio=({voice="tone",tone="off",off="voice"})[db.audio or "voice"] or "voice"
        ns.endSpeech();ns.registerSounds(db)
        if db.audio=="voice" then ns.testVoice(db) end
    end)
    local sz=label(17,116,94)
    local function resize(delta)
        local function step(v) return math.max(65,math.min(160,math.floor((v or 1)*100+.5)+delta))/100 end
        db.scale,db.alerts=step(db.scale),step(db.alerts)
        ns.applyLayout()
    end
    local down=button(113,108,52,function() resize(-5) end);down:SetText("−")
    local pct=label(199,116,62,"GameFontHighlight")
    local up=button(274,108,52,function() resize(5) end);up:SetText("+")
    local move=button(13,143,310,function() f:Hide();run("arrange") end)
    local md=label(17,185,94)
    local mode=button(113,177,213,function()
        ns.chooseMode(db,db.guideMode=="lite" and "full" or "lite")
        ns.endSpeech()
    end)
    local help=label(17,209,309,"GameFontHighlightSmall")
    label(17,250,94):SetText("Design")
    local style=button(113,242,213,function() db.iceDesign=not db.iceDesign end)
    local extra=button(13,279,150,function() ns.setLanguage(db,ns.de and "en" or "de") end)
    local more=button(13,312,310,function() ns.options(db,run) end)
    local done=button(176,279,150,function() f:Hide() end)
    function f.refresh()
        local m=db.guideMode or "full"
        vl:SetText(tr("Voice","Stimme"));sl:SetText(tr("Sound","Ton"));sz:SetText(tr("Size","Größe"))
        md:SetText(tr("Mode","Modus"))
        style:SetText(db.iceDesign and tr("Ice","Eisblau") or tr("Base","Basis"))

        if db.iceDesign then stripe:SetColorTexture(.38,.83,1,1)
        else stripe:SetColorTexture(.92,.66,.28,1) end
        mode:SetText(m=="lite" and "Lite" or "Full")
            local note=m=="lite" and tr("Personal alerts and range checks.","Persönliche Warnungen und Abstand.") or
            tr("All alerts, boss timers and raid tools.","Alle Warnungen, Bosstimer und Raidhilfen.")
        help:SetText(note)
        voice:SetText(tr("Play Calm","Calm anhören"))
        sound:SetText(db.audio=="off" and tr("Off","Aus") or
            db.audio=="tone" and tr("Tones","Signale") or tr("Voice & siren","Stimme und Sirene"))
        pct:SetText(math.floor(db.scale*100+.5).."%")
        move:SetText(tr("Move windows","Fenster verschieben"))
        done:SetText(tr("Done","Fertig"))
        extra:SetText(tr("Deutsch","English"))
        more:SetText(tr("Combat options","Kampfoptionen"))
    end
    if UISpecialFrames then table.insert(UISpecialFrames,"EmberframeSignalsQuick") end
    f.refresh();f:Show()
end


-- Created on first use and closed on combat entry.
local tools
local oldClose=ns.closeMenu
function ns.closeMenu()
    if tools then tools:Hide() end
    oldClose()
end
function ns.options(db,run)
    if InCombatLockdown() or ns.hazardEngine() then return end
    ns.closeQuick()
    if tools then tools:update();tools:Show();return end
    local f=CreateFrame("Frame",nil,UIParent)
    tools=f
    f:SetSize(406,320);f:SetPoint("CENTER");f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true);f:EnableMouse(true)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(f);bg:SetColorTexture(.025,.034,.05,.99)
    local title=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge")
    title:SetPoint("TOP",0,-13)
    local controls={}
    local function button(i,caption,click)
        local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
        b:SetSize(184,28);b:SetPoint("TOPLEFT",14+194*((i-1)%2),-43-math.floor((i-1)/2)*33)
        b:SetScript("OnClick",function()
            if InCombatLockdown() or ns.hazardEngine() then return end
            click()
            if f:IsShown() then f:update() end
        end)
        controls[i]={b,caption}
    end
    local function changed() ns.endSpeech();ns.refreshWatch() end
    local function opt(i,key,en,de,default)
        button(i,function()
            local active=db[key]
            if active==nil then active=default end
            return tr(en,de).."  "..(active and tr("On","An") or tr("Off","Aus"))
        end,function()
            if db[key]==nil then db[key]=not default else db[key]=not db[key] end
            changed()
        end)
    end
    opt(1,"raids","Raid","Raid",true)
    opt(3,"countdown","Countdown","Countdown",true)
    opt(4,"hazards","Ground alerts","Bodenwarnung",true)
    button(5,function() return tr("Role  ","Rolle  ")..(({DAMAGER="DPS",HEALER=tr("Healer","Heiler"),TANK="Tank"})[db.role] or "Auto") end,
        function() db.role=({auto="DAMAGER",DAMAGER="HEALER",HEALER="TANK"})[db.role or "auto"];changed() end)
    opt(6,"snap","Snap","Raster",true)
    opt(7,"motion","Animation","Animation",true)
    opt(8,"cinema","Cinematic","Kinoansicht",true)
    button(9,function() return tr("Opacity  ","Deckkraft  ")..math.floor((db.opacity or 1)*100).."%" end,
        function() db.opacity=db.opacity==.8 and .6 or db.opacity==.6 and 1 or .8;ns.applyLayout() end)
    for i,k in ipairs({"personalSound","raidSound"}) do
        button(9+i,function() return (k=="raidSound" and "Raid  " or tr("Personal  ","Persönlich  "))..(db[k]=="ping" and "Ping" or tr("Voice","Stimme")) end,
            function() db[k]=db[k]=="ping" and "voice" or "ping";changed() end)
    end
    button(12,function() return tr("Damage  ","Schaden  ")..(({smart="Smart",all=tr("All","Alle"),off=tr("Off","Aus")})[db.personal or "smart"] or "Smart") end,
        function() db.personal=({smart="all",all="off",off="smart"})[db.personal or "smart"] or "smart";changed() end)
    button(13,function() return tr("Colors  ","Farben  ")..(db.palette=="Ice" and tr("Ice","Eis") or "Gold") end,
        function() db.palette=db.palette=="Ice" and "Gold" or "Ice" end)
    button(14,function() return tr("Font  ","Schrift  ")..(db.face=="WoW" and tr("Standard","Standard") or tr("Unit names","Namen")) end,
        function() db.face=db.face=="WoW" and "Shared" or "WoW" end)
    button(15,function() return tr("Back","Zurück") end,function() f:Hide();ns.quick(db,run) end)
    button(16,function() return tr("Done","Fertig") end,function() db.setupDone=true;f:Hide() end)
    button(2,function() return tr("Mechanic filters","Mechanikfilter") end,function() ns.filters(db,run) end)
    function f:update()
        title:SetText(tr("Combat options","Kampfoptionen"))
        for _,c in ipairs(controls) do c[1]:SetText(c[2]()) end
    end
    f:update();f:Show()
end

-- Per-encounter sound and alert filters. Only built out of combat on explicit request.
local list
local closeOptions=ns.closeMenu
function ns.closeMenu()
    if list then list:Hide() end
    closeOptions()
end
function ns.filters(db,run)
    if InCombatLockdown() or ns.hazardEngine() then return end
    ns.closeMenu()
    if list then list:refresh(true);list:Show();return end
    local f=CreateFrame("Frame",nil,UIParent)
    list=f
    f:SetPoint("CENTER");f:SetSize(404,441);f:SetFrameStrata("DIALOG")
    f:SetClampedToScreen(true);f:EnableMouse(true)
    local bg=f:CreateTexture(nil,"BACKGROUND")
    bg:SetAllPoints(f);bg:SetColorTexture(.025,.034,.05,.99)
    local ids,rows,view={},{},{}
    local index,page=1,1
    local function btn(x,y,w,fn)
        local b=CreateFrame("Button",nil,f,"UIPanelButtonTemplate")
        b:SetSize(w,26);b:SetPoint("TOPLEFT",x,-y)
        b:SetScript("OnClick",function(self)
            if InCombatLockdown() or ns.hazardEngine() then return end
            fn(self)
        end)
        return b
    end
    local heading=f:CreateFontString(nil,"OVERLAY","GameFontNormalLarge");heading:SetPoint("TOP",0,-16)
    btn(13,44,40,function() index=index-1;page=1;f:refresh() end):SetText("<")
    btn(351,44,40,function() index=index+1;page=1;f:refresh() end):SetText(">")
    local title=f:CreateFontString(nil,"OVERLAY","GameFontNormal")
    title:SetPoint("TOP",0,-50);title:SetWidth(286)
    for i=1,10 do
        view[i]=btn(13,79+30*(i-1),378,function(b)
            if not b.key then return end
            local boss=ids[index]
            local mute=db.muted[boss] or {}
            db.muted[boss]=mute
            mute[b.key]=not mute[b.key] or nil
            ns.refreshWatch();f:refresh()
        end)
    end
    local pages=btn(13,393,182,function() page=page+1;f:refresh() end)
    local back=btn(206,393,185,function() f:Hide();ns.options(db,run) end)
    function f:refresh(reset)
        if reset then
            ids={}
                for id in pairs(ns.encounters) do ids[#ids+1]=id end
            table.sort(ids,function(a,b) return ns.bossName(a)<ns.bossName(b) end)
        end
        if #ids==0 then return end
        index=(index-1)%#ids+1
        local id=ids[index]
        local profile=ns.encounters[id]
        heading:SetText("Raid  "..index.."/"..#ids)
        title:SetText(ns.bossName(id))
        rows={}
        for _,r in ipairs(profile.rules) do rows[#rows+1]={key=r.id,text=ns.L(r.title)} end
        for key,r in pairs(profile.personal) do
            rows[#rows+1]={key="me:"..key,text=tr("You","Du").."  •  "..ns.L(r.title)}
        end
        table.sort(rows,function(a,b) return a.text<b.text end)
        local count=math.max(1,math.ceil(#rows/10))
        page=(page-1)%count+1
        for i,b in ipairs(view) do
            local row=rows[(page-1)*10+i]
            b.key=row and row.key
            if row then
                local on=ns.enabled(db,id,row.key)
                b:SetText((on and "|cff70edac"..tr("On","An") or "|cffff8b70"..tr("Off","Aus")).."|r    "..row.text)
                b:Show()
            else b:Hide() end
        end
        pages:SetText(tr("Page ","Seite ")..page.." / "..count)
        back:SetText(tr("Back","Zurück"))
    end
    f:refresh(true);f:Show()
end
