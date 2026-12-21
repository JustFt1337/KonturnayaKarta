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
    -- Closed isolines, computed once. Only the map's transform changes in flight.
    local map=layer(root)
    map.AnchorPoint=Vector2.new(.5,.5)
    map.Position=UDim2.fromScale(.5,.5)
    local mapScale=Core.make("UIScale",map,{Scale=.88})
    contourHill(w,map,.74,.67,.205,.26,14,.2)
    contourHill(w,map,.46,.29,.164,.199,10,2.1)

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
    local _,placeMarker=routeMarker(w,root)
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
    local started=os.clock()
    while not skip() and header.Parent and frame.Position==destination do
        local t=os.clock()-started
        if t>=1.68 then break end
        local fade=smooth(t,0,.32)
        local travel=smooth(t,.06,.98)
        local settle=smooth(t,.13,.98)
        local pulse=smooth(t,.94,1.43)
        local light=smooth(t,0,.11)*(1-pulse)
        local p=route(travel)
        ui.content.GroupTransparency=fade
        ui.divider.BackgroundTransparency=.58+.42*fade
        ui.version.TextTransparency=fade
        ui.subtitle.TextTransparency=fade
        ui.brand.Position=logoPos:Lerp(landing,settle)
        ui.zoom.Scale=zoom+(targetZoom-zoom)*settle
        ui.logo.TextColor3=ink:Lerp(heading.TextColor3,settle)
        map.GroupTransparency=1-smooth(t,.10,.53)*(1-smooth(t,.84,1.62))
        mapScale.Scale=.88+.12*smooth(t,.02,1.4)
        line.GroupTransparency=1-smooth(t,.1,.24)*(1-smooth(t,.88,1.26))
        trail.Offset=Vector2.new(p.X/W-.5,0)
        for fraction,beacon in beacons do
            local r=smooth(travel,fraction,fraction+.36)
            beacon.pulse.Size=offset(8+62*r,8+62*r)
            beacon.ring.Transparency=.13+.87*r
        end
        placeMarker(UDim2.fromScale(p.X/W,p.Y/H),light,34+108*pulse)
        shell.Position=origin:Lerp(destination,smooth(t,0,.82))
        if t>=.82 then frame.Visible=true end
        sweep.Offset=Vector2.new(-1+2*smooth(t,.78,1.68),0)
        edge.Offset=sweep.Offset
        step:Wait()
    end
end
