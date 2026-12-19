if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
function ns.tip(button,help)
 button.frgHelp=help
 button:SetScript("OnEnter",function(self)
    if not GameTooltip or InCombatLockdown() or not self.frgHelp then return end
    GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
    GameTooltip:SetText("Emberframe Raid Signals",1,.82,.4)
    GameTooltip:AddLine(ns.L(self.frgHelp),1,1,1,true)
    GameTooltip:Show()
 end)
 button:SetScript("OnLeave",function(self) if GameTooltip and GameTooltip:IsOwned(self) then GameTooltip:Hide() end end)
end
function ns.closeMenu() ns.closeQuick() end
function ns.chooseMode(db,k)
 if InCombatLockdown() or ns.hazardEngine() or (k~="full" and k~="lite") then return end
 db.guideMode=k
 ns.refreshWatch()
 return true
end
function ns.setLanguage(db,key)
 db.language=key;ns.de=key=="de"
 ns.endSpeech()
 ns.refreshWatch()
end
