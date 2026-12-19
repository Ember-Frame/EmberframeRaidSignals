if ... and ForeverRaidGuidePanel and not EmberframeRaidSignalsPanel then return end
local _,ns=...
local function quadrant(tex,i,n)
 local u,v=(n%8*128+2)/1024,(math.floor(n/8)*128+2)/1024
 local a,b=u+124/1024,v+124/1024
 if i==1 then tex:SetTexCoord(u,v,u,b,a,v,a,b)
 elseif i==2 then tex:SetTexCoord(u,b,a,b,u,v,a,v)
 elseif i==3 then tex:SetTexCoord(a,b,a,v,u,b,u,v)
 else tex:SetTexCoord(a,v,u,v,a,b,u,b) end
end
function ns.arc(parent,anchor,size)
 local arc={}
 for i,corner in ipairs({"BOTTOMLEFT","TOPLEFT","TOPRIGHT","BOTTOMRIGHT"}) do
    for layer=1,2 do
        local tx=parent:CreateTexture(nil,"OVERLAY",nil,layer-4)
        tx:SetTexture("Interface\\AddOns\\EmberframeRaidSignals\\Arc.tga","CLAMP","CLAMP","LINEAR")
        tx:SetSize(size,size)
        tx:SetPoint(corner,anchor,"CENTER",0,0)
        if layer==1 then
            quadrant(tx,i,63)
            tx:SetVertexColor(.06,.08,.12,.43)
        else
            arc[i]=tx
            quadrant(tx,i,0)
        end
    end
 end
 return arc
end
function ns.paint(arc,ratio)
 local n=math.min(252,math.max(0,math.ceil(ratio*252)))
 if arc.n==n then return end
 for i=1,4 do
    local k=math.min(63,math.max(0,n-(i-1)*63))
    if arc[i].frameIndex~=k then
        quadrant(arc[i],i,k)
        arc[i].frameIndex=k
    end
 end
 arc.n=n
end
function ns.tint(arc,r,g,b)
 for _,tx in ipairs(arc) do tx:SetVertexColor(r,g,b,1) end
end
