-- Logical coordinates match the native content frame. Cache drawing commands
-- and hit rectangles together. No farm, ledger or network calls during draw.
LFSOControls = {}
local C = LFSOControls
C.__index = C
local floor,abs = math.floor,math.abs
C.colors = {
    bg={.004,.011,.014}, tile={.012,.030,.033}, edge={.044,.084,.083},
    inset={.005,.016,.019}, white={.92,.96,.94}, muted={.52,.63,.61},
    mint={.255,.79,.51}, lime={.55,.91,.11}, green={.017,.086,.059},
    red={1,.34,.30}, alert={.065,.019,.021}, amber={1,.50,.19},
    caution={.07,.033,.01}, blue={.37,.71,.94}, info={.009,.030,.043}, black={.001,.003,.004,.78}
}
local col=C.colors
function C.new()
    return setmetatable({draws={},fields={},byId={}},C)
end
function C:box(x,y,w,h,color)
    self.draws[#self.draws+1]={x=x,y=y,w=w,h=h,color=color}
end
function C:line(x,y,w,text,size,color,align)
    self.draws[#self.draws+1]={x=x,y=y,w=w,text=tostring(text),size=size or 20,
        color=color or col.white,align=align}
end
function C:field(id,x,y,w,h,run,adjust,scroll)
    local f={id=id,x=x,y=y,w=w,h=h,run=run,adjust=adjust,scroll=scroll}
    self.fields[#self.fields+1],self.byId[id]=f,f
    return f
end
function C:button(id,x,y,w,h,label,run,primary)
    self:box(x,y,w,h,run and (primary and col.green or col.edge) or col.inset)
    self:line(x+9,y+(h-20)/2,w-18,label,20,run and col.white or col.muted,"center")
    if run then self:field(id,x,y,w,h,run) end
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

function C:draw(body,focus,overlay)
    local x,top=body.absPosition[1],body.absPosition[2]+body.absSize[2]
    local w,h=body.absSize[1]/1380,body.absSize[2]/760
    for _,r in ipairs(self.draws) do
        local a,b=x+r.x*w,top-r.y*h
        local c=r.color
        if r.text then
            if r.scale~=h or r.width~=w then
                local size=r.size*h
                local measured=getTextWidth(size,r.text)
                r.font=measured>r.w*w and size*r.w*w/measured or size
                r.scale,r.width=h,w
            end
            if r.align=="right" then
                setTextAlignment(RenderText.ALIGN_RIGHT)
                a=a+r.w*w
            elseif r.align=="center" then
                setTextAlignment(RenderText.ALIGN_CENTER)
                a=a+r.w*w/2
            else setTextAlignment(RenderText.ALIGN_LEFT) end
            setTextColor(c[1],c[2],c[3],1)
            renderText(a,b-r.font,r.font,r.text)
        elseif r.gauge then
            if overlay then
                overlay:setPosition(a,b-r.h*h)
                overlay:setDimension(r.w*w,r.h*h)
                overlay:render()
            end
        else drawFilledRect(a,b-r.h*h,r.w*w,r.h*h,c[1],c[2],c[3],c[4] or 1) end
    end
    local f=self.byId[focus]
    if f then
        local a,b=x+f.x*w,top-(f.y+f.h)*h
        local width,height=f.w*w,f.h*h
        drawFilledRect(a,b,width,2*h,.55,.91,.11,1)
        drawFilledRect(a,b+height-2*h,width,2*h,.55,.91,.11,1)
        drawFilledRect(a,b,2*w,height,.55,.91,.11,1)
        drawFilledRect(a+width-2*w,b,2*w,height,.55,.91,.11,1)
    end
    setTextColor(1,1,1,1)
    setTextAlignment(RenderText.ALIGN_LEFT)
end

-- The draft belongs to one numeric field. Only the form can submit a transaction.
LFSOAmount = {}
local A=LFSOAmount
A.__index=A
function A.new(value,payment,maximum,cash)
    return setmetatable({value=value,payment=payment,maximum=maximum,cash=cash,
        digits=tostring(floor(value/100)),fresh=true,key=1},A)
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
