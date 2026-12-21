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
function C:equipment(x,y,item,stroke)
    local r={x=x,y=y,w=106,h=68,photo=true,color=stroke or col.frame}
    if item then
        self.photos=self.photos or {}
        self.photos[item]=r
    end
    self.draws[#self.draws+1]=r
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
    -- Preserve the square store icon inside a recessed landscape frame.
    stamp(art,"keyRound",cx-53*dx,cy-34*dy,106*dx,68*dy,r.color)
    stamp(art,"keyRound",cx-51*dx,cy-32*dy,102*dx,64*dy,col.footer)
    stamp(art,"keyRound",cx-49*dx,cy-30*dy,98*dx,60*dy,col.photo)
    local image=r.image
    if image and (not getIsOverlayReady or getIsOverlayReady(image.overlayId)) then
        image:setPosition(cx-30*dx,cy-30*dy)
        image:setDimension(60*dx,60*dy)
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
    if r.wrap then
        r.first,r.second=nil,nil
        if measured>room then
            local mid,split=#r.text/2,nil
            for pos in r.text:gmatch("()%s+") do
                if not split or abs(pos-mid)<abs(split-mid) then split=pos end
            end
            if split then
                r.first,r.second=r.text:sub(1,split-1),r.text:sub(split+1)
                measured=math.max(getTextWidth(size,r.first),getTextWidth(size,r.second))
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
    if r.second then r.ty2=r.ty-24*dy end
end

-- Prompts form one row. Actions have separate mouse targets so they
-- do not add stops to directional navigation or change the selected row.
function C:prompt(icon,key,label,command,disabled)
    local list=self.prompts
    local prompt={icon=icon,key=key,label=label,command=command,disabled=disabled}
    list[#list+1]=prompt
    return prompt
end

function C:actionAt(x,y)
    local list=self.prompts
    if not list or not list.y or y<list.y or y>list.y+list.height then return end
    for _,p in ipairs(list) do
        if p.command and x>=p.x and x<p.x+p.width then return p end
    end
end

-- All labels and glyphs use the same scale, even in the longest row.
-- Use physical widths for text and spacing. Align the last action to the right.
local function layoutPrompts(list,x,top,w,h,dx,dy)
    local size,total=17*dy,0
    for i,p in ipairs(list) do
        p.symbol=list.gamepad and (p.icon=="both" and 60 or 28)*dx or getTextWidth(size,p.key)
        p.width=p.symbol+9*dx+getTextWidth(size,p.label)+(p.command and 26*dx or 0)
        p.gap=i==1 and 0 or (p.command and list[i-1].command and 10 or 26)*dx
        total=total+p.gap+p.width
    end
    local scale=math.min(1,1340*w/total)
    local cursor=x+1360*w-total*scale
    list.size,list.dx,list.dy=size*scale,dx*scale,dy*scale
    list.center=top-739*h
    list.y,list.height=top-756*h,34*h
    for _,p in ipairs(list) do
        p.x,p.width=cursor+p.gap*scale,p.width*scale
        p.keyX=p.x+(p.command and 13*list.dx or 0)
        p.labelX=p.keyX+(p.symbol+9*dx)*scale
        if p.field then p.field.x,p.field.w=(p.x-x)/w,p.width/w end
        cursor=p.x+p.width
    end
end

local function drawPrompts(list,art,focus)
    local dx,dy,size=list.dx,list.dy,list.size
    local baseline=list.center-size*.44
    for _,p in ipairs(list) do
        if p.command then
            local face=p.disabled and col.inset or p.command=="primary" and col.active or col.key
            local active=p.field and p.field.id==focus
            if active then stamp(art,"key",p.x,list.y,p.width,list.height,col.lime) end
            local bx,by=active and 2*dx or 0,active and 2*dy or 0
            stamp(art,"key",p.x+bx,list.y+by,p.width-2*bx,list.height-2*by,face)
        end
        local ink=p.disabled and col.muted or col.lime
        if list.gamepad then
            local pair=p.icon=="both"
            stamp(art,pair and "LT" or p.icon,p.keyX,list.center-14*dy,28*dx,28*dy,ink)
            if pair then stamp(art,"RT",p.keyX+32*dx,list.center-14*dy,28*dx,28*dy,ink) end
        else
            setTextColor(ink[1],ink[2],ink[3],1)
            renderText(p.keyX,baseline,size,p.key)
        end
        ink=p.disabled and col.muted or col.white
        setTextColor(ink[1],ink[2],ink[3],1)
        renderText(p.labelX,baseline,size,p.label)
    end
end

function C:draw(area,focus,overlay,art)
    local x,top,w,h=transform(area,false)
    local ratio=area.aspect
    local k=math.min(w*ratio,h)
    local dx,dy=k/ratio,k
    local bold,ink,alignment=false,nil,nil
    local resize=self.width~=w or self.height~=h or self.aspect~=ratio
    self.width,self.height,self.aspect=w,h,ratio
    setTextBold(false)
    for i,r in ipairs(self.draws) do
        local c=r.color
        if r.text then
            if bold~=r.bold then bold=r.bold setTextBold(bold) end
            if resize then
                layoutLabel(r,x,top,w,h,dx,dy)
            end
            if r.symbol then stamp(art,r.symbol,r.iconX,r.iconY,26*dx,26*dy,r.tint) end
            if alignment~=r.anchor then alignment=r.anchor setTextAlignment(alignment) end
            if ink~=c then
                ink=c
                setTextColor(c[1],c[2],c[3],c[4] or 1)
            end
            renderText(r.tx,r.ty,r.font,r.first or r.text)
            if r.second then renderText(r.tx,r.ty2,r.font,r.second) end
        else
            local a,b=x+r.x*w,top-r.y*h
            if i==self.layer then
                new2DLayer()
                ink,alignment=nil,nil
                drawFilledRect(a,b-r.h*h,r.w*w,r.h*h,c[1],c[2],c[3],c[4])
                x,top,w,h=transform(area,true)
            elseif r.icon then
                stamp(art,r.icon,a+r.w*(w-dx)/2,b-r.h*(h+dy)/2,r.w*dx,r.h*dy,c)
            elseif r.photo then
                drawPhoto(r,art,a+r.w*w/2,b-r.h*h/2,dx,dy)
            elseif r.gauge then
                drawDial(r,overlay,art,a+r.w*w/2,b-r.h*h/2,k,ratio)
            elseif r.mask then
                local width,height=r.w*w,r.h*h
                local active=r.id and r.id==focus and i>(self.layer or 0)
                if active or r.stroke then
                    local border=active and 2 or 1
                    stamp(art,r.mask,a,b-height,width,height,active and col.lime or r.stroke)
                    a,b=a+border*dx,b-border*dy
                    width,height=width-2*border*dx,height-2*border*dy
                end
                stamp(art,r.mask,a,b-height,width,height,active and c==col.input and col.focus or c)
            else drawFilledRect(a,b-r.h*h,r.w*w,r.h*h,c[1],c[2],c[3],c[4] or 1) end
        end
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
        setTextBold(true)
        setTextAlignment(RenderText.ALIGN_LEFT)
        if self.modal then x,top,w,h=transform(area,false) end
        if resize then layoutPrompts(self.prompts,x,top,w,h,dx,dy) end
        drawFilledRect(x,top-760*h,1380*w,42*h,col.footer[1],col.footer[2],col.footer[3],1)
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
function A:valid()
    return self.value>0 and self.value<=1000000000000
        and (not self.payment or (self.value<=self.cash and self.value<=self.maximum))
end
function A:move(dx,dy)
    local key=self.key
    if key==0 then
        if dy<0 then self.key=8 end
    elseif dy>0 and key>=7 then self.key=0
    elseif dx~=0 and (key-1)%3+dx>=0 and (key-1)%3+dx<=2 then self.key=key+dx
    elseif dy~=0 and key+dy*3>=1 then self.key=key+dy*3 end
end
