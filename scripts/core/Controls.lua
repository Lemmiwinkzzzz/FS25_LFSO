-- Logical coordinates match the native content frame. Cache drawing commands
-- and hit rectangles together. No farm, ledger or network calls during draw.
LFSOControls = {}
local C = LFSOControls
C.__index = C
local floor,abs = math.floor,math.abs
-- Shared linear RGB values for the menu and the field shortcut.
C.colors = {
    bg={.0048,.0144,.0168}, tile={.0116,.0307,.0331}, header={.008,.025,.027},
    inset={.006,.021,.024}, footer={.0024,.0075,.008}, black={0,.003,.004,.82},
    white={.905,.94,.922}, muted={.55,.655,.65}, border={.036,.068,.072},
    edge={.071,.135,.139}, key={.016,.046,.050}, input={.0048,.013,.015},
    mint={.242,.792,.518}, lime={.57,.92,.13}, blue={.37,.71,.94},
    red={1,.31,.26}, amber={1,.46,.11}, alert={.040,.019,.020},
    caution={.037,.024,.016}, info={.010,.032,.042}, green={.008,.039,.029},
    active={.029,.086,.058}, focus={.021,.061,.043},
    frame={.11,.18,.19}, photo={.029,.056,.065}, selected={.19,.80,.49}
}
local col=C.colors
function C.new()
    return setmetatable({draws={},fields={},byId={}},C)
end
function C:box(x,y,w,h,color)
    self.draws[#self.draws+1]={x=x,y=y,w=w,h=h,color=color}
end
function C:surface(x,y,w,h,color,stroke,id)
    local ratio=w/h
    local mask
    if ratio>=6 then mask="strip"
    elseif h>=140 then mask=ratio<1.5 and "tall" or "panel"
    elseif h>=81 then mask="inset"
    else mask=ratio<2 and "keyRound" or "key" end
    self.draws[#self.draws+1]={x=x,y=y,w=w,h=h,color=color,mask=mask,stroke=stroke,id=id}
end
function C:icon(key,x,y,size,ink)
    self.draws[#self.draws+1]={x=x,y=y,w=size,h=size,icon=key,color=ink or col.lime}
end
-- The image frame is part of the row. It never receives separate focus.
function C:equipment(x,mid,item,stroke,large,width,height)
    local w,h=width or (large and 128 or 112),height or (large and 86 or 74)
    local r={x=x,y=mid-h/2,w=w,h=h,photo=true,color=stroke or col.frame}
    if item then
        self.photos=self.photos or {}
        self.photos[item]=r
    end
    self.draws[#self.draws+1]=r
    return r
end
function C:line(x,y,w,text,size,color,align,bold,symbol,tint)
    local label={x=x,y=y,w=w,text=tostring(text),size=size or 20,
        color=color or col.white,align=align,bold=bold==true}
    if symbol then label.symbol,label.tint=symbol,tint or col.lime end
    self.draws[#self.draws+1]=label
end
-- Keep a fixed box for one or two lines. Measure only when geometry changes.
function C:wrappedLine(x,y,w,text,ink,size)
    self:line(x,y,w,text,size or 18,ink or col.white)
    local r=self.draws[#self.draws]
    r.wrap,r.h=true,48
end
-- A fixed paragraph uses the available width and shows the complete text.
function C:paragraph(x,y,w,h,text,size,ink)
    self:line(x,y,w,text,size,ink)
    local r=self.draws[#self.draws]
    r.paragraph,r.h=true,h
end
-- The height and two text baselines are common to every notification.
C.noticeHeight=56
local noticeInterval=6000
-- A page can stretch vertically. A dialog always retains its proportions.
-- Scale both bars about their own centers with the same pixel height.
function C:alignNotice(first,y)
    for i=first,#self.draws do self.draws[i].noticeCenter=y+C.noticeHeight/2 end
end

function C:noticeText(x,y,w,text,owner,ink,bold)
    self:line(x,y+4,w,text,18,ink or col.white,nil,bold)
    local r=self.draws[#self.draws]
    r.wrap,r.h=true,C.noticeHeight-8
    local start=g_time or 0
    if owner then
        if owner.noticeBody~=r.text then owner.noticeBody,owner.noticeStart=r.text,start end
        start=owner.noticeStart
    end
    r.noticeStart=start
end

function C:messageBar(m,x,y,width)
    local u=self
    local alert=m.messages[1][3] and m.messages[1][2] or nil
    if alert and alert~=m.alertText then m.msg=1 end
    m.alertText=alert
    m.msg=math.min(m.msg or 1,#m.messages)
    local message=m.messages[m.msg]
    local kind=message[3]
    local warning,ok=kind=="warning",kind=="ok"
    local ink=ok and col.mint or warning and col.amber or kind and col.red or col.blue
    local fill=ok and col.green or warning and col.caution or kind and col.alert or col.info
    local height=LFSOControls.noticeHeight
    local first=#u.draws+1
    local multiple=#m.messages>1
    u:surface(x,y,width,height,fill,col.edge)
    u:box(x,y+4,4,height-8,ink)
    u:icon(ok and "ok" or kind and "warning" or "info",x+18,y+height/2-12,24,ink)
    u:line(x+54,y+height/2-9,206,message[1],18,ink,nil,true)
    u:box(x+269,y+10,1,height-20,col.edge)
    u:noticeText(x+291,y,width-313-(multiple and 175 or 0),message[2],m)
    if multiple then
        local left=x+width-179
        u:surface(left,y+7,159,42,col.inset,col.edge,"message")
        u:icon("left",left+13,y+19,18,col.mint)
        u:line(left+35,y+19,90,m.msg.." / "..#m.messages,18,col.white,"center",true)
        u:icon("right",left+128,y+19,18,col.mint)
        u:field("message",left,y+7,159,42,nil,function(step)
            m.msg=(m.msg-1+step)%#m.messages+1
        end).framed=true
    end
    u:alignNotice(first,y)
end

function C:field(id,x,y,w,h,run,adjust,scroll)
    local f={id=id,x=x,y=y,w=w,h=h,run=run,adjust=adjust,scroll=scroll}
    self.fields[#self.fields+1],self.byId[id]=f,f
    return f
end
function C:button(id,x,y,w,h,label,run,primary,symbol)
    local face=run and (primary and col.active or col.key) or col.inset
    local digit=id:match("^key%d")
    self:surface(x,y,w,h,face,run and primary and col.mint or col.edge,id)
    local size=digit and 27 or 19
    self:line(x+9,y+(h-size)/2-1,w-18,label,size,run and (digit and primary and col.lime or col.white)
        or col.muted,"center",true,symbol,run and col.lime or col.muted)
    if run then self:field(id,x,y,w,h,run).framed=true end
end
function C:at(x,y)
    for i=#self.fields,1,-1 do
        local f=self.fields[i]
        if x>=f.x and y>=f.y and x<f.x+f.w and y<f.y+f.h then return f end
    end
end
function C:neighbor(id,dx,dy)
    local src=self.byId[id]
    if not src then return self.fields[1] end
    local best,rank
    for _,f in ipairs(self.fields) do
        local x=f.x+f.w/2-src.x-src.w/2
        local y=f.y+f.h/2-src.y-src.h/2
        local along=x*dx+y*dy
        local cross=abs(x*dy+y*dx)
        local overlap=dx==0 and (src.w+f.w)/2 or (src.h+f.h)/2
        local minDistance=dx==0 and (src.h+f.h)/2 or (src.w+f.w)/2
        if along>=minDistance-1 and (dx==0 or cross<overlap) and (not src.group or f.group~=src.group) then
            local score=along+cross*0.6+(cross>=overlap and 2000 or 0)
            if not rank or score<rank then best,rank=f,score end
        end
    end
    if best and best.group then return self.byId[best.current] or best end
    return best
end

-- All glyphs share one texture. Compute UVs once per menu registration.
function C.loadArt(directory)
    local ref={512,512}
    local uv={}
    for n,key in ipairs({"A","B","X","Y","L","vertical","horizontal","D","LT","RT",
        "info","ok","warning","unchecked","checked","lock","left","right","drag","arrow",
        "dot","tick","dash","pointer"}) do
        uv[key]=GuiUtils.getUVs({(n-1)%8*64,floor((n-1)/8)*64,64,64},ref)
    end
    uv.strip=GuiUtils.getUVs({2,194,508,56},ref)
    uv.key=GuiUtils.getUVs({2,258,252,76},ref)
    uv.keyRound=GuiUtils.getUVs({258,258,116,76},ref)
    uv.inset=GuiUtils.getUVs({386,258,124,76},ref)
    uv.panel=GuiUtils.getUVs({2,342,332,168},ref)
    uv.tall=GuiUtils.getUVs({338,342,172,168},ref)
    return {uv=uv,overlay=Overlay.new(directory.."gui/menu.dds",0,0,1,1)}
end
local function stamp(art,name,x,y,w,h,ink)
    local texture=art.overlay
    if art.last~=name then
        texture:setUVs(art.uv[name])
        art.last=name
    end
    if art.ink~=ink then
        texture:setColor(ink[1],ink[2],ink[3],ink[4] or 1)
        art.ink=ink
    end
    texture:setPosition(x,y)
    texture:setDimension(w,h)
    texture:render()
end

-- The page fills the free area. Dialogs, dial and icons use uniform pixel
-- scaling. The inverse transform uses the same centre and scale for clicks.
local function transform(area,modal)
    local x,y=area.absPosition[1],area.absPosition[2]
    local w,h=area.absSize[1]/1380,area.absSize[2]/760
    if modal then
        local k=math.min(w*area.aspect,h)
        x,y=x+690*(w-k/area.aspect),y+380*(h-k)
        w,h=k/area.aspect,k
    end
    return x,y+760*h,w,h
end
function C:coordinates(area,x,y)
    local left,top,w,h=transform(area,self.modal)
    return (x-left)/w,(top-y)/h
end

-- Text can be queued separately from filled rectangles in the game. Never
-- submit covered labels. Flush the retained background before the foreground.
function C:beginModal(source,x,y,w,h)
    self.fields,self.byId,self.track,self.draws={},{},nil,{}
    self.photos,self.prompts=nil,nil
    self.modal=true
    for _,r in ipairs(source or {}) do
        local outside=r.x+r.w<=x-3 or r.x>=x+w+3 or r.y+(r.h or r.size)<=y-3 or r.y>=y+h+3
        if outside or (not r.text and not r.icon and not r.gauge and not r.photo) then
            self.draws[#self.draws+1]=r
        end
    end
    self:box(0,0,1380,760,col.black)
    self.layer=#self.draws
end

local function drawPhoto(r,art,cx,cy,dx,dy)
    local x,y,w,h=cx-r.w*dx/2,cy-r.h*dy/2,r.w*dx,r.h*dy
    stamp(art,"keyRound",x,y,w,h,r.color)
    stamp(art,"keyRound",x+2*dx,y+2*dy,w-4*dx,h-4*dy,col.footer)
    stamp(art,"keyRound",x+4*dx,y+4*dy,w-8*dx,h-8*dy,col.photo)
    local image=r.image
    if image and (not getIsOverlayReady or getIsOverlayReady(image.overlayId)) then
        local ratio=image.lfsoRatio or 1
        local size=math.min((r.w-10)/ratio,r.h-10)
        local iw,ih=size*ratio*dx,size*dy
        image:setPosition(cx-iw/2,cy-ih/2)
        image:setDimension(iw,ih)
        image:render()
    else
        stamp(art,"dash",cx-12*dx,cy-12*dy,24*dx,24*dy,col.muted)
    end
end

local function drawDial(r,overlay,art,cx,cy,k,aspect)
    local size=r.w*k
    overlay:setPosition(cx-size/(2*aspect),cy-size/4)
    overlay:setDimension(size/aspect,size/2)
    overlay:render()
    local ax,ay=cx+r.dx*k/aspect,cy+r.dy*k
    stamp(art,"dot",ax-9*k/aspect,ay-9*k,18*k/aspect,18*k,col.bg)
    stamp(art,"dot",ax-6*k/aspect,ay-6*k,12*k/aspect,12*k,col.white)
end

-- Measure with the active font. Retain positions until the view or bounds change.
-- Fit at word boundaries. Only a single overlong word needs a UTF-8 split.
-- Measure once on layout. Advancing the text uses the cached lines.
local function noticeLines(text,size,room)
    local lines={}
    for paragraph in (text.."\n"):gmatch("([^\n]*)\n") do
        local line=""
        for word in paragraph:gmatch("%S+") do
            local joined=line=="" and word or line.." "..word
            if getTextWidth(size,joined)<=room then
                line=joined
            else
                if line~="" then lines[#lines+1]=line end
                line=word
                if getTextWidth(size,word)>room then
                    line=""
                    for ch in word:gmatch(".[\128-\191]*") do
                        if line~="" and getTextWidth(size,line..ch)>room then
                            lines[#lines+1],line=line,""
                        end
                        line=line..ch
                    end
                end
            end
        end
        lines[#lines+1]=line
    end
    return lines
end

local function layoutLabel(r,x,top,w,h,dx,dy)
    local a,b=x+r.x*w,top-r.y*h
    local tw,th=w,h
    if r.dialX then
        a=a+(r.dialX-r.x)*(w-dx)
        b=b-(r.dialY-r.y)*(h-dy)
        tw,th=dx,dy
    end
    local size=r.size*dy
    local measured=getTextWidth(size,r.text)
    local room=r.w*tw
    if r.paragraph then
        local lines=noticeLines(r.text,size,room)
        local height=r.h*th
        while #lines*size*1.2>height and size>dy do
            size=size-dy
            lines=noticeLines(r.text,size,room)
        end
        r.font,r.anchor,r.tx=size,RenderText.ALIGN_LEFT,a
        r.block,r.pitch=lines,size*1.2
        r.ty=b-(height-r.pitch*#lines)/2-size
        return
    end
    if r.wrap then
        r.first,r.second=nil,nil
        if measured>room then
            local mid,split=#r.text/2,nil
            for pos in r.text:gmatch("()%s+") do
                if not split or abs(pos-mid)<abs(split-mid) then split=pos end
            end
            -- Keep complete sentences together when both fit the bar.
            if r.noticeStart then
                local stop=r.text:find("[.!?]%s")
                if stop and getTextWidth(size,r.text:sub(1,stop))<=room
                    and getTextWidth(size,r.text:sub(stop+2))<=room then split=stop+1 end
            end
            if split then
                r.first,r.second=r.text:sub(1,split-1),r.text:sub(split+1)
                measured=math.max(getTextWidth(size,r.first),getTextWidth(size,r.second))
            end
        end
        if r.noticeStart then
            r.lines=nil
            if measured>room or r.text:find("\n",1,true) then
                local lines=noticeLines(r.text,size,room)
                r.first,r.second,measured=lines[1],lines[2],room
                if #lines>2 then
                    r.lines,r.pages=lines,math.ceil(#lines/2)
                    r.first,r.second=nil,nil
                end
            end
        end
        b=b-(r.h*th-size)/2+(r.second and 12*dy or 0)
    end
    if r.symbol then
        room=room-36*dx
        r.iconX,r.iconY=a+(room-math.min(room,measured))/2,b-(r.size*h+26*dy)/2
        a=a+18*dx
    end
    r.font=measured>room and size*room/measured or size
    r.anchor=RenderText.ALIGN_LEFT
    if r.align=="right" then
        r.anchor,a=RenderText.ALIGN_RIGHT,a+r.w*tw
    elseif r.align=="center" then
        r.anchor,a=RenderText.ALIGN_CENTER,a+r.w*tw/2
    end
    r.tx,r.ty=a,b-((r.wrap and size or r.size*th)+r.font)/2
    -- FS25 TextElement offsets the bitmap baseline by 10% of the font size.
    -- Apply it once to the title, message and counter on the shared center.
    if r.noticeCenter then r.ty=r.ty+r.font*.1 end
    if r.second then r.ty2=r.ty-24*dy end
end

-- Prompts form one row. Actions have separate mouse targets so they
-- do not add stops to directional navigation or change the selected row.
function C:prompt(icon,key,label,command,disabled)
    local list=self.prompts
    local prompt={icon=icon,key=key,label=string.upper(label),command=command,disabled=disabled}
    list[#list+1]=prompt
    return prompt
end

function C:actionAt(x,y)
    local list=self.prompts
    if not list or not list.y or y<list.y or y>list.y+list.height then return end
    local padding=list.gap/2
    for _,p in ipairs(list) do
        if p.command and x>=p.x-padding and x<p.x+p.width+padding then return p end
    end
end

-- Use the live menu profile in screen coordinates. Hidden buttons can
-- retain the previous input mode, so read controller and key sizes separately.
local function promptMetrics(list,dx,dy)
    local buttons=g_inGameMenu and g_inGameMenu.menuButton
    local button=buttons and buttons[1]
    local size=button and button.textSize
    if type(size)~="number" or not (size>0) then size=16/1080 end
    local bold=not button or button.textBold~=false
    local keySize=size
    local iw,ih=30/1080*dx/dy,30/1080
    if button and list.gamepad then
        local icon=button.iconSize
        if icon and type(icon[1])=="number" and type(icon[2])=="number" and icon[1]>0 and icon[2]>0 then
            iw,ih=icon[1],icon[2]
        end
    elseif button then
        local height=button.keyGlyphSize and button.keyGlyphSize[2]
        local factor=button.keyOverlay and button.keyOverlay.textSizeFactor
        if type(height)=="number" and height>0 and type(factor)=="number" and factor>0 then
            keySize=height*factor
        end
    end
    local panel=g_inGameMenu and g_inGameMenu.buttonsPanel
    local height=panel and panel.absSize and panel.absSize[2]
    if type(height)~="number" or height<=0 or height>42/760 then height=40/1080 end
    return size,bold,iw,ih,keySize,height
end

local faceButton={A=true,B=true,X=true,Y=true}
local function layoutPrompts(list,x,top,w,h,dx,dy,resize)
    local size,bold,iw,ih,keySize,height=promptMetrics(list,dx,dy)
    setTextBold(bold)
    if not resize and list.textSize==size and list.bold==bold and list.iconWidth==iw
        and list.iconHeight==ih and list.keySize==keySize and list.height==height then return end
    list.textSize,list.bold,list.iconWidth,list.iconHeight,list.keySize=size,bold,iw,ih,keySize

    local total,inner,gap,limit=0,8*dx,26*dx,1356*w
    for _,p in ipairs(list) do
        if list.gamepad then
            -- The face rings occupy less of a native glyph than the stick.
            p.factor=faceButton[p.icon] and .72 or 1
            p.symbol=iw*p.factor
            if p.icon=="both" then p.symbol=2*iw+4*dx+getTextWidth(size,"/") end
        else
            if not bold then setTextBold(true) end
            p.symbol=getTextWidth(keySize,p.key)
            if not bold then setTextBold(false) end
        end
        p.width=p.symbol+inner+getTextWidth(size,p.label)
        total=total+p.width
    end
    -- Reduce spacing first. Only shrink the row if it still cannot fit.
    if #list>1 then
        gap=math.max(8*dx,math.min(gap,(limit-total)/(#list-1)))
        total=total+gap*(#list-1)
    end
    local tallest=math.max(size,list.gamepad and ih or keySize)
    local scale=math.min(1,limit/total,height/tallest)
    local cursor=x+1368*w-total*scale
    list.size,list.keyFont=size*scale,keySize*scale
    list.iw,list.ih=iw*scale,ih*scale
    list.dx,list.dy,list.gap=dx*scale,dy*scale,gap*scale
    list.height,list.y=height,top-760*h
    list.center=list.y+height/2
    for _,p in ipairs(list) do
        p.x,p.width=cursor,p.width*scale
        p.labelX=p.x+(p.symbol+inner)*scale
        if p.field then
            p.field.x,p.field.w=(p.x-x)/w,p.width/w
            p.field.y,p.field.h=760-height/h,height/h
        end
        cursor=p.x+p.width+list.gap
    end
end

local function drawPrompts(list,art,focus)
    local dx,dy,size=list.dx,list.dy,list.size
    local baseline=list.center-size*.36
    for i,p in ipairs(list) do
        if i>1 then
            drawFilledRect(p.x-list.gap/2,list.center-size*.6,dx,size*1.2,1,1,1,.12)
        end
        local active=p.field and p.field.id==focus
        if active then
            drawFilledRect(p.labelX,baseline-6*dy,p.x+p.width-p.labelX,2*dy,
                col.lime[1],col.lime[2],col.lime[3],1)
        end
        local ink=p.disabled and col.muted or col.lime
        if list.gamepad then
            local pair=p.icon=="both"
            local iw,ih=list.iw*p.factor,list.ih*p.factor
            local iconY=list.center-ih/2
            stamp(art,pair and "LT" or p.icon,p.x,iconY,iw,ih,ink)
            if pair then
                setTextColor(ink[1],ink[2],ink[3],1)
                renderText(p.x+iw+2*dx,baseline,size,"/")
                stamp(art,"RT",p.labelX-8*dx-iw,iconY,iw,ih,ink)
            end
        else
            if not list.bold then setTextBold(true) end
            setTextColor(ink[1],ink[2],ink[3],1)
            renderText(p.x,list.center-list.keyFont*.36,list.keyFont,p.key)
            if not list.bold then setTextBold(false) end
        end
        ink=p.disabled and col.muted or active and col.lime or col.white
        setTextColor(ink[1],ink[2],ink[3],1)
        renderText(p.labelX,baseline,size,p.label)
    end
end

-- Reuse the existing text layouts and equipment image. Only the drawing
-- order changes during a drag. The original hit rectangles stay in place.
function C:liftRow(field,py)
    local top=field.y-(field.asset-field.firstRow)*field.stride
    local drag={field=field,top=top,bottom=top+(field.lastRow-field.firstRow)*field.stride+field.h,
        grab=py-field.y,draws={},shift=0}
    local list=drag.draws
    for i,draw in ipairs(self.draws) do
        if i<field.firstDraw or i>field.lastDraw then list[#list+1]=draw end
    end
    list[#list+1]={x=field.x,y=field.y,w=field.w,h=field.h,color=col.inset}
    drag.start=#list+1
    for i=field.firstDraw,field.lastDraw do list[#list+1]=self.draws[i] end
    return drag
end

function C:positionRow(drag,px,py)
    local f=drag.field
    local y=math.max(drag.top,math.min(drag.bottom-f.h,py-drag.grab))
    drag.shift=y-f.y
    drag.target,drag.line=nil,nil
    if px<f.x or px>f.x+f.w or py<drag.top or py>drag.bottom then return end
    -- Convert a gap in the original list to an index after removal.
    -- A drop at a row's center counts as a move in either direction.
    local gap=f.stride-f.h
    local bias=py>f.y+f.h and gap or 0
    local slot=f.firstRow+floor((py-drag.top+bias)/f.stride+0.5)
    drag.target=slot>f.asset and slot-1 or slot
    if drag.target~=f.asset then
        drag.line=drag.top+(slot-f.firstRow)*f.stride-gap/2
    end
end

function C:draw(area,focus,overlay,art,drag)
    local x,top,w,h=transform(area,false)
    local ratio=area.aspect
    local k=math.min(w*ratio,h)
    local dx,dy=k/ratio,k
    local bold,ink,alignment=false,nil,nil
    local resize=self.width~=w or self.height~=h or self.aspect~=ratio
    self.width,self.height,self.aspect=w,h,ratio
    setTextBold(false)
    local offset=0
    if drag then focus=drag.field.id end
    for i,r in ipairs(drag and drag.draws or self.draws) do
        if drag and i==drag.start then
            local f=drag.field
            -- Flush background labels before drawing the floating row.
            new2DLayer()
            offset=-drag.shift*h
            ink,alignment,bold=nil,nil,false
            setTextBold(false)
            drawFilledRect(x+(f.x+3)*w,top-(f.y+f.h+5)*h+offset,f.w*w,f.h*h,0,0,0,.48)
        end
        local c=r.color
        local origin,step=top,h
        if r.noticeCenter then
            step=area.noticeScale or dy
            origin=top-r.noticeCenter*(h-step)
        end
        if r.text then
            if bold~=r.bold then bold=r.bold setTextBold(bold) end
            if resize then
                layoutLabel(r,x,origin,w,step,dx,r.noticeCenter and step or dy)
            end
            if r.symbol then stamp(art,r.symbol,r.iconX,r.iconY,26*dx,26*dy,r.tint) end
            if alignment~=r.anchor then alignment=r.anchor setTextAlignment(alignment) end
            if ink~=c then
                ink=c
                setTextColor(c[1],c[2],c[3],c[4] or 1)
            end
            if r.block then
                for j,line in ipairs(r.block) do
                    renderText(r.tx,r.ty-(j-1)*r.pitch,r.font,line)
                end
            elseif r.lines then
                local elapsed=math.max(0,(g_time or 0)-r.noticeStart)
                local index=1+2*(floor(elapsed/noticeInterval)%r.pages)
                local nextLine=r.lines[index+1]
                renderText(r.tx,r.ty+(nextLine and 12*step or 0),r.font,r.lines[index])
                if nextLine then renderText(r.tx,r.ty-12*step,r.font,nextLine) end
            else
                renderText(r.tx,r.ty+offset,r.font,r.first or r.text)
                if r.second then renderText(r.tx,r.ty2+offset,r.font,r.second) end
            end
        else
            local a,b=x+r.x*w,origin-r.y*step+offset
            if i==self.layer then
                new2DLayer()
                ink,alignment=nil,nil
                drawFilledRect(a,b-r.h*step,r.w*w,r.h*step,c[1],c[2],c[3],c[4])
                x,top,w,h=transform(area,true)
            elseif r.icon then
                stamp(art,r.icon,a+r.w*(w-dx)/2,b-r.h*(step+dy)/2,r.w*dx,r.h*dy,c)
            elseif r.photo then
                drawPhoto(r,art,a+r.w*w/2,b-r.h*step/2,dx,dy)
            elseif r.gauge then
                drawDial(r,overlay,art,a+r.w*w/2,b-r.h*step/2,k,ratio)
            elseif r.mask then
                local width,height=r.w*w,r.h*step
                local active=r.id and r.id==focus and i>(self.layer or 0)
                if active or r.stroke then
                    local border=active and 2 or 1
                    stamp(art,r.mask,a,b-height,width,height,active and col.lime or r.stroke)
                    a,b=a+border*dx,b-border*dy
                    width,height=width-2*border*dx,height-2*border*dy
                end
                stamp(art,r.mask,a,b-height,width,height,active and c==col.input and col.focus or c)
            else drawFilledRect(a,b-r.h*step,r.w*w,r.h*step,c[1],c[2],c[3],c[4] or 1) end
        end
    end
    if drag and drag.line then
        local row=drag.field
        local a,b=x+(row.x-5)*w,top-drag.line*h
        drawFilledRect(a,b-2*dy,(row.w+10)*w,4*dy,col.lime[1],col.lime[2],col.lime[3],1)
    end
    local f=self.byId[focus]
    if f and not f.framed then
        local a,b=x+f.x*w,top-(f.y+f.h)*h
        local width,height=f.w*w,f.h*h
        local ink=col.lime
        drawFilledRect(a,b,width,2*dy,ink[1],ink[2],ink[3],1)
        drawFilledRect(a,b+height-2*dy,width,2*dy,ink[1],ink[2],ink[3],1)
        drawFilledRect(a,b,2*dx,height,ink[1],ink[2],ink[3],1)
        drawFilledRect(a+width-2*dx,b,2*dx,height,ink[1],ink[2],ink[3],1)
    end
    if self.prompts then
        setTextAlignment(RenderText.ALIGN_LEFT)
        if self.modal then x,top,w,h=transform(area,false) end
        layoutPrompts(self.prompts,x,top,w,h,dx,dy,resize)
        drawFilledRect(x,self.prompts.y,1380*w,self.prompts.height,0,0,0,1)
        drawPrompts(self.prompts,art,focus)
    end
    setTextBold(false)
    setTextColor(1,1,1,1)
    setTextAlignment(RenderText.ALIGN_LEFT)
end

-- The draft belongs to one numeric field. Only the form can submit a transaction.
LFSOAmount = {}
local A=LFSOAmount
A.__index=A
function A.new(value,payment,maximum,cash)
    return setmetatable({value=value,payment=payment,maximum=maximum,cash=cash,
        digits=tostring(LFSOPanel.wholeUnits(value)),fresh=true,key=1},A)
end
function A:enter(n)
    local s=self.fresh and "" or self.digits
    if s=="0" then s="" end
    if #s>=11 then return end
    self.digits,self.fresh=s..tostring(n),false
    self.value=tonumber(self.digits)*100
end
function A:erase()
    self.digits,self.fresh=self.digits:sub(1,-2),false
    self.value=(tonumber(self.digits) or 0)*100
end
function A:total()
    return self.value+(self.loan and LFSOFinance.earlyFee(self.loan,self.value) or 0)
end
function A:valid()
    return self.value>0 and self.value<=1000000000000
        and (not self.payment or (self:total()<=self.cash and self.value<=self.maximum))
end
function A:move(dx,dy)
    local key=self.key
    if key==0 then
        if dy<0 then self.key=8 end
    elseif dy>0 and key>=7 then self.key=0
    elseif dx~=0 and (key-1)%3+dx>=0 and (key-1)%3+dx<=2 then self.key=key+dx
    elseif dy~=0 and key+dy*3>=1 then self.key=key+dy*3 end
end
