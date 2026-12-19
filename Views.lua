if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
local edge,ring
function ns.clearViews()
 if edge then edge:Hide();ring:Hide() end
end
function ns.centerRing(db)
 if not ring then return end
 ring:ClearAllPoints()
 ring:SetPoint("CENTER",UIParent,"CENTER",db.ringX or 0,db.ringY or 0)
end
function ns.createFX()
 if edge then return end
 edge=CreateFrame("Frame",nil,UIParent)
 edge:SetAllPoints(UIParent);edge:SetFrameStrata("LOW");edge:EnableMouse(false)
 for _,side in ipairs({"TOP","BOTTOM","LEFT","RIGHT"}) do
    for i=1,5 do
        local strip=edge:CreateTexture(nil,"ARTWORK")
        strip:SetPoint(side)
        if side=="TOP" or side=="BOTTOM" then strip:SetSize(6000,i*5)
        else strip:SetSize(i*5,6000) end
        strip:SetColorTexture(1,.03,.01,.095)
    end
 end
 ring=CreateFrame("Frame",nil,UIParent)
 ring:SetSize(180,180);ring:EnableMouse(false)
 ring:SetFrameStrata("MEDIUM")
 ring.arc=ns.arc(ring,ring,91)
 ns.tint(ring.arc,1,.81,.2)
 ring:SetScript("OnUpdate",function(self)
    if self.deadline and ns.now then ns.paint(self.arc,(self.deadline-ns.now())/5) end
 end)
 edge:Hide();ring:Hide()
end
function ns.ringStyle(ice,sample)
 if not ring then return end
 if ice then ns.tint(ring.arc,.32,.88,1) else ns.tint(ring.arc,1,.81,.2) end
 if sample then
    ring.deadline=nil
    ns.paint(ring.arc,1)
    ring:Show()
 end
end
function ns.fx(e,t,dead,ground,deadline)
 if dead then edge:Hide();ring:Hide();return end
 if ground then
    edge:SetAlpha(.7+.24*math.sin(t*5));edge:Show()
    e.exposure=(e.exposure or 0)+math.min(.25,t-(e.lastRisk or t))
    e.lastRisk=t
 else edge:Hide();e.lastRisk=nil end
 local left=deadline and deadline-t
 if e.db.cinema~=false and left and left>0 and left<=5 then
    ring.deadline=deadline
    ns.paint(ring.arc,left/5)
    ring:Show()
 else ring:Hide() end
end

