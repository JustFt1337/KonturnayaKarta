-- A single, frame-rate independent handoff from the filled progress bar to
-- the live header. All visual instances belong to the outgoing account UI.
local function revealWorkspace(w,window,ui,skip,step)
    local shell,root=ui.shell,ui.root
    local W,H=shell.Size.X.Offset,shell.Size.Y.Offset
    local k=ui.scale
    local frame=window.root.Parent
    local origin,destination=shell.Position,frame.Position
    local logoPos,zoom,ink=ui.brand.Position,ui.zoom.Scale,ui.logo.TextColor3
    local header,heading
    for _,child in window.root:GetChildren() do
        if child:IsA("Frame") then
            local title=child:FindFirstChildOfClass("TextLabel")
            if title and title.Text==ui.logo.Text then header,heading=child,title break end
        end
    end
    if not heading then return end
    local function point(node,x,y)
        return (node.AbsolutePosition + node.AbsoluteSize*Vector2.new(x,y) - root.AbsolutePosition)/k
    end
    local start=point(ui.bar,1,.5)
    local left=(heading.AbsolutePosition-window.root.AbsolutePosition)/k
    local size=heading.TextBounds.X/k
    local targetZoom=heading.TextSize/ui.logo.TextSize*window.scale.Scale/k
    local baseline=left.Y+heading.AbsoluteSize.Y/(2*k)
    local centerOffset=(ui.brand.Size.Y.Offset-ui.logo.Size.Y.Offset)*.5
    local landing=UDim2.fromScale((left.X+size*.5)/W,(baseline+centerOffset*targetZoom)/H)
    local goal=Vector2.new(left.X+size+20,baseline)
    if start.X<=goal.X or size<=0 then return end

    local accent=w.colors.Accent
    local offset=UDim2.fromOffset
    local function layer(parent)
        local group=w:box(parent,0,0,W,H,nil,nil,nil,"CanvasGroup")
        group.GroupTransparency=1
        return group
    end
    local function trace(parent,points,color,width)
        local path=Core.make("Path2D",parent,{Color3=color,Thickness=width})
        path:SetControlPoints(points)
    end
    -- Closed isolines, computed once. Only the map's transform changes in flight.
    local map=layer(root)
    map.AnchorPoint=Vector2.new(.5,.5)
    map.Position=UDim2.fromScale(.5,.5)
    local mapScale=Core.make("UIScale",map,{Scale=.88})
    local function hill(x,y,rx,ry,count,phase)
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
            trace(map,points,w.colors.BackgroundEnd:Lerp(accent,.13+.23*(1-r)),1)
        end
    end
    hill(.74,.67,.205,.26,14,.2)
    hill(.46,.29,.164,.199,10,2.1)

    -- The tail is a stationary curve revealed by a moving mask. The point
    -- follows the same equation, so no Path2D geometry is rebuilt per frame.
    local function route(t)
        local y=t*t*(3-2*t)+.088*math.sin(t*math.pi*4)*math.sin(t*math.pi)
        return Vector2.new(start.X+(goal.X-start.X)*t,start.Y+(goal.Y-start.Y)*y)
    end
    local line=layer(root)
    local points={}
    for i=0,80 do
        local p=route(i/80)
        points[i+1]=Path2DControlPoint.new(UDim2.fromScale(p.X/W,p.Y/H))
    end
    trace(line,points,accent,2)
    local key=NumberSequenceKeypoint.new
    local trail=Core.make("UIGradient",line,{Transparency=NumberSequence.new({
        key(0,1),key(.495,1),key(.51,0),key(.72,.3),key(1,1),
    })})
    local beacons={}
    for _,fraction in {.27,.61} do
        local p=route(fraction)
        local node=w:box(line,0,0,7,7,4,"Text")
        node.AnchorPoint=Vector2.new(.5,.5)
        node.Position=UDim2.fromScale(p.X/W,p.Y/H)
        local pulse=w:box(node,0,0,0,0,40)
        pulse.AnchorPoint=Vector2.new(.5,.5)
        pulse.Position=UDim2.fromScale(.5,.5)
        beacons[fraction]={pulse=pulse,ring=Core.make("UIStroke",pulse,{Color=accent,Thickness=1})}
    end
    local marker=w:box(root,0,0,0,0)
    local function disk(diameter,token,alpha)
        local v=w:box(marker,0,0,diameter,diameter,100,token,alpha)
        v.AnchorPoint=Vector2.new(.5,.5)
        return v
    end
    local halo=disk(34,"Accent",1)
    local ring=Core.make("UIStroke",halo,{Color=accent,Thickness=1})
    local glow=disk(18,"Accent",1)
    local dot=disk(9,"White",1)
    ui.brand.ZIndex=4
    local sheen=w:box(root,0,0,W,H,34,"Accent",.86)
    local edge=Core.make("UIGradient",sheen,{
        Rotation=24,Transparency=NumberSequence.new({key(0,1),key(.44,1),key(.56,0),key(.74,1),key(1,1)}),
    })
    local sweep=Core.make("UIGradient",shell,{
        Rotation=edge.Rotation,
        Transparency=NumberSequence.new({key(0,1),key(.36,1),key(.64,0),key(1,0)}),
    })
    sweep.Offset=Vector2.new(-1,0)
    local function ease(t,a,b)
        local u=math.clamp((t-a)/(b-a),0,1)
        return u*u*(3-2*u)
    end
    local started=os.clock()
    while not skip() and header.Parent and frame.Position==destination do
        local t=os.clock()-started
        if t>=1.68 then break end
        local fade=ease(t,0,.32)
        local travel=ease(t,.06,.98)
        local settle=ease(t,.13,.98)
        local pulse=ease(t,.94,1.43)
        local light=ease(t,0,.11)*(1-pulse)
        local p=route(travel)
        ui.content.GroupTransparency=fade
        ui.divider.BackgroundTransparency=.58+.42*fade
        ui.version.TextTransparency=fade
        ui.subtitle.TextTransparency=fade
        ui.brand.Position=logoPos:Lerp(landing,settle)
        ui.zoom.Scale=zoom+(targetZoom-zoom)*settle
        ui.logo.TextColor3=ink:Lerp(heading.TextColor3,settle)
        map.GroupTransparency=1-ease(t,.10,.53)*(1-ease(t,.84,1.62))
        mapScale.Scale=.88+.12*ease(t,.02,1.4)
        line.GroupTransparency=1-ease(t,.1,.24)*(1-ease(t,.88,1.26))
        trail.Offset=Vector2.new(p.X/W-.5,0)
        for fraction,beacon in beacons do
            local r=ease(travel,fraction,fraction+.36)
            beacon.pulse.Size=offset(8+62*r,8+62*r)
            beacon.ring.Transparency=.13+.87*r
        end
        marker.Position=UDim2.fromScale(p.X/W,p.Y/H)
        halo.Size=offset(34+108*pulse,34+108*pulse)
        halo.BackgroundTransparency=1-.12*light
        ring.Transparency=1-.6*light
        glow.BackgroundTransparency=1-.48*light
        dot.BackgroundTransparency=1-light
        shell.Position=origin:Lerp(destination,ease(t,0,.82))
        if t>=.82 then frame.Visible=true end
        sweep.Offset=Vector2.new(-1+2*ease(t,.78,1.68),0)
        edge.Offset=sweep.Offset
        step:Wait()
    end
end
