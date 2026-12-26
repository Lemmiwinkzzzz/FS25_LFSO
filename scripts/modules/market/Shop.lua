-- The shop keeps its native tab rail. Intercept only the used page. Never use
-- a fixed page number: the game may insert additional store categories.
LFSOShop={}
local S,V,E=LFSOShop,LFSOMarketView,LFSOMarketExchange
local M=LFSOMenu
local floor=math.floor
local directory=g_currentModDirectory
S.__index=S
-- The shop can bind or replace the frame after mission startup. Compare
-- the live references. An unrelated page can have the same heading.
function S:isUsed()
    local menu=self.shop
    local page=menu.currentPage
    if type(page)~="table" or menu.isOpen==false then return false end
    if menu.pageUsedSale then return page==menu.pageUsedSale end
    return page.id=="pageUsedSale"
end

local function image(r)
    local filename
    if r.models then
        filename=r.image
        if not filename or filename=="" then filename=r.models[1].item.imageFilename end
    else
        local item=r.model.item
        filename=item.imageFilename
        for _,key in ipairs(r.model.keys) do
            local opt=item.configurations[key][r.options[key]]
            if opt and opt.vehicleIcon and opt.vehicleIcon~="" then filename=opt.vehicleIcon break end
        end
    end
    if type(filename)~="string" or filename=="" or (ShopController and filename==ShopController.EMPTY_FILENAME) then return end
    local overlay=Overlay.new(filename,0,0,1,1)
    if overlay and overlay.overlayId and overlay.overlayId~=0 then
        local path=filename:lower():gsub("\\","/")
        if path:find("data/vehicles/",1,true) then
            overlay:setUVs(GuiUtils.getUVs({0,28,100,72},{100,100}))
            overlay.lfsoRatio=100/72
        end
        return overlay
    end
end

function S:images()
    local keep={}
    if self.opened then
        if V.browsing(self) then
            for i=self.top,math.min(self.top+V.visibleRows-1,#self.categoryRows) do
                for _,cat in ipairs(self.categoryRows[i].items) do keep[cat]=true end
            end
        else
            for i=self.first,math.min(self.first+5,#self.filtered) do
                keep[self.filtered[i]]=true
            end
        end
    end
    for r,texture in pairs(self.photos) do
        if not keep[r] then
            if texture then texture:delete() end
            self.photos[r]=nil
        end
    end
    for r in pairs(keep) do
        if self.photos[r]==nil then
            local ok,texture=pcall(image,self.previews[r] or r)
            self.photos[r]=ok and texture or false
        end
    end
end
function S:refresh()
    self.hover=nil
    self:images()
    self.gamepad=M.gamepad()
    self.ui=V.build(self)
end
function S:balanceChanged()
    if not self.opened then return end
    local farm=g_currentMission:getFarmId()
    if farm~=self.farmId then
        self.farmId,self.score=farm,nil
        E:open(self)
    end
    local cash=LFSOFarm:exists(farm) and LFSOFarm:cash(farm) or nil
    if self.balance~=cash then
        self.balance=cash
        self:refresh()
    end
end
function S:receive(rows,err,owner,score)
    if not self.opened then return end
    if err and self.lastError~=err then
        print("LFSO market | "..err)
    elseif rows and (not self.received or self.lastError) then
        print("LFSO market | Received "..#rows.." listings.")
        self.received=true
    end
    self.lastError=err
    local old=self.filtered[self.index]
    self.ready,self.error=true,err
    self.farmId=g_currentMission:getFarmId()
    self.score=owner==self.farmId and score or nil
    if rows~=self.source then self.previews={} end
    self.source=rows
    V.inventory(self,rows or {})
    if rows then
        if not self.catalog then self.focus="grid" end
        if self.catalog~=E:catalog() then V.categories(self,E:catalog(),self.shop.pageShopVehicles) end
        if self.category and not self.byCategory[self.category] then
            self.category,self.brand,self.focus,self.msg=nil,nil,"grid",1
        end
    else
        self.catalog,self.category,self.categoryRows,self.focus=nil,nil,{},self.offer and "grid" or "message"
    end
    self.pressed=nil
    V.filter(self,old and old.id)
    self.year,self.period=LFSOFarm:calendar()
    local farm=g_currentMission:getFarmId()
    self.balance=LFSOFarm:exists(farm) and LFSOFarm:cash(farm) or nil
    self:refresh()
end

-- Preserve the native frame lifecycle and rail, but skip its list draw.
-- Restore the previous function even if the selected page has changed.
local function hideList(self)
    local page=self.shop.currentPage
    self.page=page
    if type(page.draw)~="function" then return end
    local draw=page.draw
    self.originalDraw=draw
    self.listDraw=function(owner,...)
        if self.opened and self:isUsed() then return end
        return draw(owner,...)
    end
    page.draw=self.listDraw
end

-- Gui sends clicks to the listener tree before it tries the shop controller.
-- Capture only the visible shop content. The rail and other dialogs stay native.
local function bindPointer(self)
    local root=g_gui and g_gui.currentListener
    if not root or root==self.shop or root.target~=self.shop or type(root.mouseEvent)~="function" then return end
    if root==self.mouseRoot then return end
    if self.mouseRoot and self.mouseRoot.mouseEvent==self.rootMouse then
        self.mouseRoot.mouseEvent=self.originalMouse
    end
    local previous=root.mouseEvent
    self.mouseRoot,self.originalMouse=root,previous
    self.rootMouse=function(owner,x,y,down,up,button,used,...)
        if not used and self.opened and self:isUsed() and g_gui.currentListener==root
            and self:mouse(x,y,down,up,button) then return true end
        return previous(owner,x,y,down,up,button,used,...)
    end
    root.mouseEvent=self.rootMouse
end

function S:open()
    self.opened=true
    hideList(self)
    bindPointer(self)
    local panel=self.shop.buttonsPanel
    if panel and panel.visible and panel.setVisible then
        self.hiddenPanel=panel
        panel:setVisible(false)
    end
    self.offer,self.sort,self.brand,self.category=false,1,nil,nil
    self.photos,self.focus,self.msg={},"grid",1
    self.farmId,self.score,self.previews=g_currentMission:getFarmId(),nil,{}
    self.categoryRows,self.row,self.column,self.top={},1,1,1
    self.repeatInput={focus={},axis={}}
    V.inventory(self,{})
    self.ready,self.error,self.balance,self.year=false,nil,nil,nil
    self.art=LFSOControls.loadArt(directory)
    M.listenForRelease(self)
    V.filter(self)
    self:refresh()
    E:open(self)
end
function S:close()
    if not self.opened then return end
    self.opened=false
    if self.hiddenPanel then
        self.hiddenPanel:setVisible(true)
        self.hiddenPanel=nil
    end
    if self.listDraw and self.page.draw==self.listDraw then self.page.draw=self.originalDraw end
    if self.mouseRoot and self.mouseRoot.mouseEvent==self.rootMouse then
        self.mouseRoot.mouseEvent=self.originalMouse
    end
    self.mouseRoot,self.rootMouse,self.originalMouse=nil,nil,nil
    self.page,self.listDraw,self.originalDraw=nil,nil,nil
    E:close()
    self:images()
    if self.triggers then g_inputBinding:removeActionEventsByTarget(self.triggers) end
    if self.art then self.art.overlay:delete() end
    self.triggers,self.ui,self.art,self.filtered,self.pressed,self.modal=nil,nil,nil,nil,nil,nil
    self.catalog,self.categoryRows,self.byCategory,self.offers,self.repeatInput=nil,nil,nil,nil,nil
    self.previews,self.score,self.farmId,self.source=nil,nil,nil,nil
end

-- Do not lock the game's shared axes. A fresh stick movement can follow
-- a D-pad sample in the same frame. Release also works in a paused shop.
function S:navigate(action,value)
    local cmd=self.analog and "focus" or "axis"
    local held=self.repeatInput[cmd]
    local travel=math.abs(value or 0)
    if travel<.5 then
        if travel<.25 and held.action==action then held.action=nil end
        return true
    end
    local sign=value>0 and 1 or -1
    if M.gamepad() then
        local now,frame=g_time or 0,self.triggers.frame
        local repeatPress=held.action==action and held.sign==sign
        if repeatPress then
            local elapsed=now-held.time
            local paused=elapsed==0 and frame-held.frame>=held.frames
            if not paused and elapsed<held.delay then return true end
        end
        held.action,held.sign,held.time,held.frame=action,sign,now,frame
        held.delay,held.frames=repeatPress and 120 or 240,repeatPress and 8 or 15
    end
    local horizontal=action==InputAction.MENU_AXIS_LEFT_RIGHT
    return self:handle(cmd,horizontal and sign or 0,horizontal and 0 or -sign)
end

local function position(m,dx,dy)
    if m.focus=="grid" then
        if dy<0 then m.focus=(m.index-1)%3==2 and "sort" or "brand"
        elseif dy>0 and #m.messages>1 then m.focus="message" end
    elseif m.focus=="message" then
        if dy<0 then m.focus="grid" end
    elseif dy>0 then m.focus="grid"
    elseif dx<0 then m.focus="brand"
    elseif dx>0 then m.focus="sort" end
end

local function browse(m,cmd,dx,dy)
    local row,column=m.row,m.column
    local current=m.categoryRows[row]
    if m.error then
        if cmd=="axis" and dx~=0 then m.ui.byId.message.adjust(dx) end
        return
    end
    if current and cmd=="press" and m.byCategory[current.items[column].name] then
        m.category,m.brand,m.msg=current.items[column].name,nil,1
        V.filter(m)
        return
    end
    if cmd=="axis" then
        V.locate(m,row+dy,column+dx)
    elseif cmd=="tab" or cmd=="focus" then
        local step=cmd=="tab" and dx or dy
        if step==0 then return end
        repeat row=row+step until not m.categoryRows[row] or m.categoryRows[row].first
        if m.categoryRows[row] then V.locate(m,row,column)
        elseif #m.messages>1 then m.focus="message" end
    end
end
local function move(m,dx,dy)
    if m.focus=="grid" then
        local column=(m.index-1)%3+dx
        local index=m.index+dx+dy*3
        if column>=0 and column<=2 and index>=1 then
            if dy>0 and index>#m.filtered and floor((m.index-1)/3)==floor((#m.filtered-1)/3) then return end
            V.select(m,index)
        end
    elseif dx~=0 then
        local field=m.ui.byId[m.focus]
        if field and field.adjust then field.adjust(dx) end
    elseif not m.gamepad then position(m,0,dy) end
end
local function count(m)
    local r=m.filtered[m.index]
    if m.modal=="records" then return #r.records end
    return #r.model.keys
end
function S:changeOption(index,step)
    local original=self.filtered[self.index]
    if not original or not original.offer or LFSOFinance.deals[original.deal].fixed then return true end
    local r=self.previews[original] or original
    local ids=LFSOCatalog.choice(r.model,r.options,r.model.keys[index],step)
    if ids then
        local base=LFSOCatalog.price(r.model,ids)
        if base then
            local copy={}
            for k,v in pairs(original) do copy[k]=v end
            copy.options,copy.base,copy.price=ids,base,LFSOFinance.offerPrice(base,r.deal)
            self.previews[original]=copy
            if self.photos[original] then self.photos[original]:delete() end
            self.photos[original]=nil
            self.option=index
            self:refresh()
        end
    end
    return true
end

function S:handle(cmd,dx,dy)
    local r=self.filtered[self.index]
    if self.modal then
        if cmd=="back" then
            self.modal,self.msg=nil,self.previousMessage
            if r.offer and self.previews[r] then V.filter(self,r.id) end
        elseif cmd=="axis" and self.modal=="configuration" and r.offer and not LFSOFinance.deals[r.deal].fixed then
            if dx~=0 then return self:changeOption(self.option,dx) end
            self.option=math.max(1,math.min(count(self),self.option+dy))
            self.offset=math.min(self.option,math.max(self.offset,self.option-4))
        elseif cmd=="axis" and dy~=0 then
            self.offset=math.max(1,math.min(count(self)-4,self.offset+dy))
        else return true end
    elseif cmd=="back" then
        if not self.category then
            self.shop:onClickBack()
            return true
        end
        self.category,self.brand,self.focus,self.msg=nil,nil,"grid",1
        V.filter(self)
    elseif cmd=="page" then
        self.offer,self.focus,self.msg=not self.offer,"grid",1
        self.category,self.brand=nil,nil
        V.filter(self)
    elseif V.browsing(self) then
        local row,col,msg,focus=self.row,self.column,self.msg,self.focus
        browse(self,cmd,dx,dy)
        if not self.category and row==self.row and col==self.column and msg==self.msg and focus==self.focus then return true end
    elseif cmd=="tab" then
        local order={"brand","sort","grid"}
        if #self.messages>1 then order[4]="message" end
        for i,name in ipairs(order) do
            if self.focus==name then self.focus=order[(i-1+dx)%#order+1] break end
        end
    elseif cmd=="axis" then
        local index,focus,sort,brand,msg=self.index,self.focus,self.sort,self.brand,self.msg
        move(self,dx,dy)
        if index==self.index and focus==self.focus and sort==self.sort and brand==self.brand and msg==self.msg then return true end
    elseif cmd=="focus" then
        local focus=self.focus
        position(self,dx,dy)
        if focus==self.focus then return true end
    elseif cmd=="secondary" or cmd=="press" then
        if not r or (cmd=="press" and self.focus~="grid") or (cmd=="secondary" and #r.records==0) then return true end
        self.modal=cmd=="press" and "configuration" or "records"
        self.previousMessage,self.msg,self.offset,self.option=self.msg,1,1,1
    else return true end
    self:refresh()
    return true
end

function S:mouse(x,y,down,up,button)
    local area=M.viewport(self)
    if x<area.absPosition[1] and not self.modal then
        self.hover,self.pressed=nil,nil
        return false
    end
    if not down and not up and self.gamepad then return true end
    local u=self.ui
    local px,py=u:coordinates(area,x,y)
    local f=u:at(px,py)
    if not down and not up then
        -- Show which card will receive a click without changing its details.
        self.hover=f and f.framed and f.id or nil
        return true
    end
    if down and button and (button==Input.MOUSE_BUTTON_WHEEL_UP or button==Input.MOUSE_BUTTON_WHEEL_DOWN) then
        local step=button==Input.MOUSE_BUTTON_WHEEL_UP and -1 or 1
        if self.modal then return self:handle("axis",0,step) end
        if f and f.adjust then f.adjust(step) self.focus=f.id
        elseif V.browsing(self) then
            self.focus="grid"
            local top=math.max(1,math.min(self.top+step,#self.categoryRows-V.visibleRows+1))
            V.locate(self,self.row+top-self.top,self.column)
            self.top=top
        else self.focus="grid" V.select(self,self.index+3*step) end
        self:refresh()
    elseif button==Input.MOUSE_BUTTON_LEFT then
        local prompt=u:actionAt(x,y)
        local id=prompt and prompt.command or f and f.id
        if down then self.pressed=id end
        if up then
            local previous=self.pressed
            self.pressed=nil
            if id and id==previous then
                if prompt then
                    if not prompt.disabled then return self:handle(id) end
                    return true
                end
                if id=="track" then
                    local ratio=math.max(0,math.min(1,(py-f.y)/f.h))
                    if self.modal then
                        self.offset=1+math.floor(ratio*math.max(0,count(self)-5)+.5)
                        self.option=self.offset
                    elseif V.browsing(self) then
                        self.focus="grid"
                        self.top=1+floor((#self.categoryRows-V.visibleRows)*ratio+.5)
                        V.locate(self,self.top,self.column)
                    else V.select(self,1+math.floor((#self.filtered-1)*ratio+.5)) self.focus="grid" end
                elseif f.option then return self:changeOption(f.option,px<f.x+f.w/2 and -1 or 1)
                elseif id=="tab1" or id=="tab2" then
                    if (id=="tab2")~=self.offer then return self:handle("page",1) end
                elseif f.row then
                    self.focus="grid"
                    V.locate(self,f.row,f.column)
                    if self.byCategory[self.categoryRows[self.row].items[self.column].name] then
                        return self:handle("press")
                    end
                elseif f.index then
                    if self.index==f.index and self.focus=="grid" then return self:handle("press") end
                    self.focus="grid"
                    V.select(self,f.index)
                elseif f.adjust then self.focus=id f.adjust(px<f.x+f.w/2 and -1 or 1) end
                self:refresh()
            end
        end
    end
    return true
end

local function hook(m,key,handler)
    local previous=m.shop[key]
    if type(previous)~="function" then return end
    local wrapper=function(owner,...)
        if S.instance==m then return handler(m,previous,owner,...) end
        return previous(owner,...)
    end
    m.hooks[key]={previous=previous,wrapper=wrapper}
    m.shop[key]=wrapper
end
local function sync(m,base,owner,...)
    local result=base(owner,...)
    local page=owner.currentPage
    local selected=m:isUsed()
    if m.opened and (not selected or m.page~=page) then m:close() end
    if selected and not m.opened then
        if not m.detected then
            print("LFSO market | Detected pageUsedSale by "..(owner.pageUsedSale and "frame." or "control ID."))
            m.detected=true
        end
        m:open()
    elseif not m.detected and owner.isOpen~=false and type(page)=="table" and not m.visited[page] then
        -- Report each unmatched frame once until the first successful match.
        m.visited[page]=true
        print("LFSO market | Shop page id="..tostring(page.id).." name="..tostring(page.name)
            .." root="..tostring(page.rootName).." pageUsedSale="..tostring(owner.pageUsedSale~=nil))
    end
    if m.opened then
        if g_gui and g_gui.currentListener~=m.mouseRoot then bindPointer(m) end
        if m.gamepad~=M.gamepad() then m:refresh() end
    end
    return result
end
local function render(m,base,owner,...)
    base(owner,...)
    if not m.opened or not m:isUsed() then return end
    m.triggers.frame=m.triggers.frame+1
    new2DLayer()
    local focus=m.focus
    if m.modal then focus=nil end
    if focus=="grid" then
        focus=V.browsing(m) and V.cardId(m.row,m.column) or "lot"..m.index
    end
    m.ui:draw(M.viewport(m),m.hover or focus,nil,m.art)
    if not m.drawn then
        print("LFSO market | First market draw complete.")
        m.drawn=true
    end
end
local function input(m,base,owner,action,value,used)
    if not used and m.opened and m:isUsed() then
        if M.route(m,action,value) then return true end
        if m.modal then return true end
    end
    return base(owner,action,value,used)
end
local function keyEvent(m,base,owner,unicode,sym,mods,down,used)
    if m.opened and m:isUsed() and not used and down then
        if sym==Input.KEY_tab then
            local reverse=Input.MOD_LSHIFT and bit32 and bit32.band(mods,Input.MOD_LSHIFT)~=0
            return m:handle("tab",reverse and -1 or 1)
        end
        if sym==Input.KEY_space then return m:handle("secondary") end
    end
    return base(owner,unicode,sym,mods,down,used)
end
function S.install()
    local menu=g_shopMenu
    if S.instance then return end
    if not menu or not menu.draw or not menu.inputEvent or not (menu.update or menu.onPageChange) then
        print("LFSO market | Shop callbacks unavailable.")
        return
    end
    local m=setmetatable({shop=menu,hooks={},visited=setmetatable({},{__mode="k"})},S)
    S.instance=m
    for _,key in ipairs({"MONEY_CHANGED","PLAYER_FARM_CHANGED"}) do
        if MessageType[key] then g_messageCenter:subscribe(MessageType[key],S.balanceChanged,m) end
    end
    hook(m,"onOpen",sync)
    hook(m,"onPageChange",sync)
    hook(m,"update",sync)
    hook(m,"draw",render)
    hook(m,"inputEvent",input)
    hook(m,"keyEvent",keyEvent)
    hook(m,"inputReleaseEvent",function(s,base,owner,action,...)
        if s.triggers then
            M.releaseTrigger(s.triggers,action)
            for _,held in pairs(s.repeatInput) do
                if held.action==action then held.action=nil end
            end
        end
        return base(owner,action,...)
    end)
    hook(m,"mouseEvent",function(s,base,owner,x,y,down,up,button,used,...)
        if used and up then s.pressed=nil end
        if not used and s.opened and s:isUsed() and s:mouse(x,y,down,up,button) then return true end
        return base(owner,x,y,down,up,button,used,...)
    end)
    hook(m,"onClose",function(s,base,owner,...)
        s:close()
        return base(owner,...)
    end)
    -- Guard native callbacks while the market covers the sale list.
    for _,key in ipairs({"onButtonAcceptItem","onButtonSelect","buyItem","viewVehicle"}) do
        hook(m,key,function(s,base,owner,...)
            if s:isUsed() then return true end
            return base(owner,...)
        end)
    end
    print("LFSO market | Shop callbacks installed. pageUsedSale="..tostring(menu.pageUsedSale~=nil))
end
function S.uninstall()
    local m=S.instance
    if not m then return end
    m:close()
    S.instance=nil
    if g_messageCenter then g_messageCenter:unsubscribeAll(m) end
    for key,pair in pairs(m.hooks) do
        if m.shop[key]==pair.wrapper then m.shop[key]=pair.previous end
    end
end
