-- Shared cartography for launch, sign-in and the workspace handoff.
local function smooth(t,a,b)
    local u=math.clamp((t-a)/(b-a),0,1)
    return u*u*(3-2*u)
end

local function trace(parent,points,color,width)
    local path=Core.make("Path2D",parent,{Color3=color,Thickness=width})
    path:SetControlPoints(points)
end

-- Construct the path geometry just once. The entire group drifts as one.
local function contourHill(w,map,x,y,rx,ry,count,phase)
    for i=1,count do
        local points={}
        local r=i/count
        for j=0,64 do
            local a=j*math.pi/32
            local d=r*(1+.14*math.cos(3*a+phase+r)+.07*math.sin(5*a+phase-r))
            local u=x+rx*(d*math.cos(a)+.21*d*math.sin(a))
            local v=y+ry*d*math.sin(a)
            points[j+1]=Path2DControlPoint.new(UDim2.fromScale(u,v))
        end
        trace(map,points,w.colors.BackgroundEnd:Lerp(w.colors.Accent,.13+.23*(1-r)),1)
    end
end

local function routeMarker(w,root)
    local marker=w:box(root,0,0,0,0)
    local function disk(diameter,token,alpha)
        local v=w:box(marker,0,0,diameter,diameter,100,token,alpha)
        v.AnchorPoint=Vector2.new(.5,.5)
        return v
    end
    local halo=disk(34,"Accent",1)
    local ring=Core.make("UIStroke",halo,{Color=w.colors.Accent,Thickness=1})
    local glow=disk(18,"Accent",1)
    local dot=disk(9,"White",1)
    marker.ZIndex=3
    return marker,function(position,light,diameter)
        marker.Position=position
        halo.Size=UDim2.fromOffset(diameter,diameter)
        halo.BackgroundTransparency=1-.12*light
        ring.Transparency=1-.6*light
        glow.BackgroundTransparency=1-.48*light
        dot.BackgroundTransparency=1-light
    end
end

-- One owner for short-lived effects. Cancellation always leaves the current
-- page at its final layout and removes masks before a new page takes over.
local function accountAnimator(w,root,brand,subtitle,divider,controls)
    local step=game:GetService("RunService").RenderStepped
    local motion={launchDuration=1.48}
    local running,cleanup
    function motion.finish()
        if running then running:Disconnect() running=nil end
        local done=cleanup
        cleanup=nil
        if done and not w.dead and root.Parent then done() end
    end
    w:listen(w.gui.Destroying,motion.finish)
    local function play(duration,draw,done)
        local started=os.clock()
        cleanup=done
        draw(0)
        running=step:Connect(function()
            local t=os.clock()-started
            if t>=duration or w.dead or not root.Parent then motion.finish() else draw(t) end
        end)
    end
    local key=NumberSequenceKeypoint.new
    local function mask(parent,rotation,a,b,invert)
        local l,r=invert and 1 or 0,invert and 0 or 1
        return Core.make("UIGradient",parent,{Rotation=rotation,Transparency=NumberSequence.new({
            key(0,l),key(a,l),key(b,r),key(1,r),
        })})
    end

    function motion.launch(splash,W,H,s,zoom)
        if w:duration("Entrance")==0 then return end
        -- The path passes through the space between the wordmark and status.
        -- Its vertical excursion scales with the content even in portrait.
        local slim=1-math.clamp((W/s-540)/250,0,1)
        local span=.84+.04*slim
        local function route(u)
            local rise=124*math.exp(-((u-.1)/(.142-.036*slim))^2)
                +184*math.exp(-((u-.91)/(.157-.046*slim))^2)
            return UDim2.fromScale(.5+span*(u-.5),.5+(6-rise)*s/H)
        end
        local map=w:box(root,0,0,W,H,nil,nil,nil,"CanvasGroup")
        map.AnchorPoint=Vector2.new(.5,.5)
        map.Position=UDim2.fromScale(.5,.5)
        local scale=Core.make("UIScale",map,{Scale=.9})
        map.ZIndex=0
        contourHill(w,map,.17,.5-116*s/H,.155,.20*s,11,1.3)
        contourHill(w,map,.82,.5-178*s/H,.16,.154*s,12,.5)
        local line=w:box(root,0,0,W,H,nil,nil,nil,"CanvasGroup")
        local points={}
        for i=0,80 do points[i+1]=Path2DControlPoint.new(route(i/80)) end
        trace(line,points,w.colors.Accent,2)
        local trail=Core.make("UIGradient",line,{Transparency=NumberSequence.new({
            key(0,1),key(.26,.65),key(.49,0),key(.505,1),key(1,1),
        })})
        local marker,placeMarker=routeMarker(w,root)
        local ink=mask(brand,0,.32,.62)
        local z=brand.ZIndex
        brand.ZIndex=4
        play(motion.launchDuration,function(t)
            local u=smooth(t,.06,1.13)
            local pos=route(u)
            local pulse=smooth(t,1.01,1.47)
            local fade=smooth(t,.91,motion.launchDuration)
            local x=span*(u-.5)
            map.GroupTransparency=1-.9*smooth(t,0,.58)*(1-fade)
            scale.Scale=.9+.1*smooth(t,0,1.47)
            line.GroupTransparency=1-smooth(t,.07,.29)*(1-fade)
            trail.Offset=Vector2.new(x,0)
            placeMarker(pos,smooth(t,.06,.24)*(1-pulse),(30+84*pulse)*s)
            ink.Offset=Vector2.new(math.clamp(x*W/(310*zoom),-1,1),0)
            subtitle.TextTransparency=1-smooth(t,.56,1.01)
            splash.GroupTransparency=1-smooth(t,.36,.91)
        end,function()
            map:Destroy()
            line:Destroy()
            marker:Destroy()
            ink:Destroy()
            brand.ZIndex=z
            subtitle.TextTransparency=0
            splash.GroupTransparency=0
        end)
    end

    -- The outgoing and incoming masks share the same moving boundary. On
    -- Back, both the boundary and the light on the divider travel upwards.
    function motion.change(old,page,x,y,W,H,first,reverse,instant)
        local function present()
            if old then old:Destroy() end
            divider.BackgroundTransparency=.58
            controls.GroupTransparency=0
            controls.Interactable=true
            page.Position=UDim2.fromOffset(x,y)
            page.GroupTransparency=0
            page.Interactable=true
        end
        if instant or w:duration("Entrance")==0 then present() return end
        local dir=reverse and -1 or 1
        local angle=reverse and 270 or 90
        local into=mask(page,angle,.30,.48)
        local out=not first and mask(old,angle,.52,.70,true)
        local seam=first and divider.Visible and mask(divider,angle,.44,.55)
        local marker,placeMarker=routeMarker(w,root)
        local start=first and (divider.Visible and .69 or .90) or 0
        local length=first and .79 or .41
        local guideX=divider.Visible and math.floor(W*.45)+divider.Size.X.Offset*.5 or 10
        local top=divider.Visible and 50 or y
        local bottom=divider.Visible and H-50 or H-y+32
        local gleam=w:box(marker,-1,-50,2,100,1,"Accent")
        Core.make("UIGradient",gleam,{Rotation=90,Transparency=NumberSequence.new({
            key(0,1),key(.5,0),key(1,1),
        })})
        page.Interactable=false
        if first then controls.Interactable=false end
        play(start+length,function(t)
            local u=smooth(t,start,start+length)
            local shift=(u-.5)*1.48
            local edge=Vector2.new(0,dir*shift)
            if first then
                old.GroupTransparency=smooth(t,0,.34)
                controls.GroupTransparency=1-smooth(t,start,start+.38)
                controls.Interactable=t>=start+.28
                if seam then seam.Offset=edge end
            else
                out.Offset=edge
            end
            into.Offset=edge
            page.Position=UDim2.new((first and 19 or 9)*dir*(1-u)/W,x,0,y)
            page.Interactable=u>.86
            local p=math.clamp(.5+dir*shift,0,1)
            local light=smooth(u,.12,.27)*(1-smooth(u,.73,.92))
            gleam.BackgroundTransparency=1-.78*light
            placeMarker(UDim2.fromScale(guideX/W,(top+(bottom-top)*p)/H),light,first and 31 or 23)
        end,function()
            marker:Destroy()
            into:Destroy()
            if seam then seam:Destroy() end
            present()
        end)
    end
    return motion
end
