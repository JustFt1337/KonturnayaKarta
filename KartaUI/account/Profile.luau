local function portrait(view, parent, data, size)
    -- W1 catalog keys are not URLs. Keep their display name as a monogram
    -- unless the account has an explicit native image.
    local name=data.avatar_label or data.username
    local first=name:sub(1,(utf8.offset(name,2) or #name+1)-1):upper()
    local fallback=view:label(parent,first,0,0,size,size,"NumericValue","White","Center")
    if type(data.avatar)=="string" and data.avatar:match("^rbxassetid://%d+$") then
        local image=view:box(parent,0,0,size,size,size/2,nil,nil,"ImageLabel")
        image.ScaleType=Enum.ScaleType.Fit
        local function loaded()
            if not image.Parent or not fallback.Parent then return end
            image.ImageTransparency=image.IsLoaded and 0 or 1
            fallback.Visible=not image.IsLoaded
        end
        image:GetPropertyChangedSignal("IsLoaded"):Connect(loaded)
        image.Image=data.avatar
        loaded()
    end
end

local function renderProfile(w,v,a,show,signOut,sessionName,connected)
    local narrow=v.width<520
    local h=narrow and 438 or 280
    local host=v.host
    local width=v.width
    if v.height<h then
        host=w:Scroll(host,0,0,width,v.height,h)
        width-=8
    end
    local left=narrow and width or math.floor(width*.46)
    local right=narrow and width or width-left-12
    local identity=w:glass(host,0,0,left,146,18,"Glass","Panel",.05,false)
    local monogram=w:box(identity,16,16,52,52,26,"Accent",.44)
    portrait(w,monogram,a,52)
    w:label(identity,a.username,80,14,left-94,30,"SectionTitle").TextSize=21
    w:label(identity,"@"..a.username,80,40,left-94,21,"Caption","Text")
    w:label(identity,"KK ID "..a.kkid,80,61,left-94,21,"Caption")
    w:label(identity,a.role..(#a.badges>0 and "   ·   "..table.concat(a.badges,"  ·  ") or ""),16,84,left-32,26,"SectionTitle","Accent")
    w:label(identity,(connected and "Connected device" or "Retrying").."  ·  "..sessionName,16,112,left-32,23,"Caption","Text")
    local access=w:glass(host,narrow and 0 or left+12,narrow and 158 or 0,right,146,18,"Glass","Panel",.05,false)
    w:label(access,connected and "License active" or "Access paused",16,12,right-32,24,"Caption")
    w:label(access,a.license.ends and os.date("!%Y-%m-%d",a.license.ends) or "Lifetime",16,38,right-32,34,"Brand","Accent")
    w:label(access,"Profiles".."   "..a.used.." / "..a.license.slots.."    ·    "..a.profile,16,81,right-32,24,"Body")
    local line=w:box(access,16,119,right-32,4,2,"Surface")
    w:box(line,0,0,math.round((right-32)*a.used/a.license.slots),4,2,"Accent")
    local y=narrow and 316 or 158
    local session=w:glass(host,0,y,width,60,16,"Surface","Panel",.1,false)
    w:label(session,"Current device  ·  "..sessionName,14,7,width-28,26,"Body")
    w:label(session,"Last sync".."   "..os.date("!%H:%M UTC",a.seen),14,30,width-28,22,"Caption")
    local col=math.floor((width-16)/3)
    w:Action(host,col<155 and "Website" or "Open website",0,y+72,col,function() show("account") end)
    w:Action(host,col<155 and "Telegram" or "Open Telegram",col+8,y+72,col,function() show("telegram") end)
    local logout=w:box(host,2*col+16,y+72,col,38,12,"Accent")
    if col>=120 then lucide(w,logout,"log-out",col/2-55,10,18,"Panel") end
    w:label(logout,"Sign out",col>=120 and 12 or 0,0,col,38,"SectionTitle","Panel","Center")
    w:button(logout,0,0,col,38,signOut,12)
end
