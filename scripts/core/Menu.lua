-- The frame owns menu input only while the finance page is active.
LFSOMenu={}
local M,P,V=LFSOMenu,LFSOPanel,LFSOViews
local directory,pageName=g_currentModDirectory,"lfsoFarmSystems"
local frameMT
-- LFSO owns the full height to the right of the game tab rail.
local function edge(element,axis,limit)
    if not element or not element.absSize or not element.absPosition then return 0 end
    local extent=element.absSize[axis]
    if not extent or extent<=0 then return 0 end
    local far=element.absPosition[axis]+extent
    if far<=0 or far>limit then return 0 end
    return far
end
function M:viewport()
    local area=self.area
    if not area then
        area={absPosition={0,0},absSize={1,1}}
        self.area=area
    end
    local menu=self.shop or M.menu
    local ratio=g_screenAspectRatio or 16/9
    local left=0
    if menu then
        left=edge(menu.header,1,.3)
        if left==0 then left=edge(menu.pagingTabList,1,.3) end
        local pager=menu.pagingElement
        if left==0 and pager and pager.profile=="uiInGameMenuPaging" and pager.absSize then
            local width=pager.absSize[1]
            if width and width>.7 and width<1 then left=1-width end
        end
    end
    if left==0 and g_screenAspectRatio then left=125/1080/ratio end
    area.absPosition[1]=left
    area.absSize[1],area.aspect=1-left,ratio
    return area
end
function M:getMainElementSize() return self:viewport().absSize end
function M:getMainElementPosition() return self:viewport().absPosition end

local function gamepad()
    return GS_INPUT_HELP_MODE_GAMEPAD~=nil and g_inputBinding.getInputHelpMode
        and g_inputBinding:getInputHelpMode()==GS_INPUT_HELP_MODE_GAMEPAD
end
local function active(self)
    if self.shop then return self.opened and self.ui end
    return P.visible and P.frame==self and self.ui and P.data and not P.waiting
        and P.data.farm==g_currentMission:getFarmId()
end
-- Keep at most one handle per visible equipment row. Preserve the handles
-- when the order changes. A server snapshot replaces the item objects.
local function loadPhoto(item,farmId)
    local file=LFSOFarm:equipmentImage(item,farmId)
    if type(file)~="string" or file=="" or (ShopController and file==ShopController.EMPTY_FILENAME) then return end
    local image=Overlay.new(file,0,0,1,1)
    if image and image.overlayId and image.overlayId~=0 then
        -- The standard square store images have clear space above the vehicle.
        -- Keep the full texture for other paths. Set the UVs only on load.
        local path=file:lower():gsub("\\","/")
        if path:match("^%$?data/vehicles/") or path:find("/data/vehicles/",1,true) then
            image:setUVs(GuiUtils.getUVs({0,28,100,72},{100,100}))
            image.lfsoRatio=100/72
        end
        return image
    end
end
local function updatePhotos(frame,visible)
    local cache=frame.photos
    if cache then
        for item,image in pairs(cache) do
            if not visible or not visible[item] then
                image:delete()
                cache[item]=nil
            end
        end
    end
    if not visible then frame.photos=nil return end
    cache=cache or {}
    frame.photos=cache
    for item,row in pairs(visible) do
        if not cache[item] then
            -- A missing vehicle or an invalid store configuration must not block input.
            local ok,image=pcall(loadPhoto,item,P.data.farm)
            if ok then cache[item]=image end
        end
        row.image=cache[item]
    end
end
function M:refresh()
    self.pressedPrompt=nil
    -- A refreshed view may have new inventory indices or permissions.
    if self.drag then self.drag,self.pressed=nil,nil end
    if P.frame~=self then
        updatePhotos(self,nil)
        self.ui,self.pad,self.lastData,self.typed,self.drag=nil,nil,nil,nil,nil
        self.primary,self.secondary,self.messages,self.underlay=nil,nil,nil,nil
        self.priorChecked,self.priorOrder,self.pressed,self.ctrl=nil,nil,nil,nil
        self.lastScreen,self.page,self.focus=nil,nil,nil
        self.noticeBody,self.noticeStart,self.contextField,self.alertText=nil,nil,nil,nil
        self.fromLoans,self.equipment,self.modal,self.prevPay=nil,nil,nil,nil
        -- Losing farm access can close the session while the tab stays open.
        -- Keep the exit control available without retaining any farm data.
        if self.routeInput and not P.visible then
            self.gamepad=gamepad()
            V.build(self)
        end
        return
    end
    self.gamepad=gamepad()
    V.build(self)
    updatePhotos(self,self.ui.photos)
end

function M:drawBody(body)
    if self.ui and self.routeInput then
        -- Count displayed frames even while the farm simulation is paused.
        self.triggers.frame=self.triggers.frame+1
        if self.gamepad~=gamepad() then self:refresh() end
        self.ui:draw(self:viewport(),self.pad and "key"..self.pad.key or self.focus,self.scaleImage,self.art,self.drag)
    end
end
local function setFocus(m,id)
    if m.focus~=id then m.typed=nil end
    m.focus=id
    local k=id and id:match("^factor(%d)$")
    if k then m.factor=tonumber(k) end
end
function M:handle(cmd,dx,dy)
    if self.drag then
        self.drag,self.pressed=nil,nil
        if cmd=="back" then return true end
    end
    -- Controller, Escape and the footer use the same native close request.
    -- Closing the menu can destroy this view before onClickBack returns.
    if cmd=="back" and (self.page=="home" or not active(self)) then
        if M.menu.currentPage~=self then return false end
        M.menu:onClickBack()
        return true
    end
    if not active(self) then return false end
    self.gamepad=gamepad()
    local f=self.ui.byId[self.focus]
    local pad=self.pad
    if pad then
        if cmd=="press" then pad:enter(pad.key)
        elseif cmd=="primary" then V.acceptAmount(self)
        elseif cmd=="secondary" then pad:erase()
        elseif cmd=="back" then self.pad=nil
        elseif cmd=="axis" then pad:move(dx,dy) end
    elseif cmd=="focus" or cmd=="axis" then
        if cmd=="axis" and f and f.adjust and dx~=0 then f.adjust(dx)
        elseif cmd=="axis" and f and f.scroll and dy~=0 then f.scroll(dy)
        elseif cmd=="focus" or not self.gamepad or self.analog==nil then
            local target=self.ui:neighbor(self.focus,dx,dy)
            if self.focus=="history" and dx<0 then target=self.ui.byId.factor1 end
            -- The dialog and footer can have different horizontal scales.
            if self.modal and dy<0 and f and f.footer then target=self.ui.byId.message end
            if self.modal and dy>0 and self.focus=="message" then target=self.ui.byId.back end
            if not target then return true end
            setFocus(self,target.id)
        end
    elseif cmd=="tab" then
        local list=self.ui.fields
        for i,v in ipairs(list) do
            if v==f then
                local j=i+dx
                while f.group and list[j] and list[j].group==f.group do j=j+dx end
                if list[j] then setFocus(self,(list[j].group and list[j].current) or list[j].id) end
                break
            end
        end
    elseif cmd=="page" then
        if not V.page(self,dx) then return false end
    elseif cmd=="back" then
        V.back(self)
    elseif cmd=="press" then
        if f and f.run then f.run() end
    elseif cmd=="primary" or cmd=="secondary" then
        if self[cmd] then self[cmd]() end
    else return false end
    self:refresh()
    return true
end

function M:keyEvent(unicode,sym,modifier,isDown,used)
    if not active(self) or used then return used or false end
    if Input.MOD_LCTRL and bit32 then self.ctrl=bit32.band(modifier,Input.MOD_LCTRL)~=0 end
    if not isDown then return false end
    if self.pad then return true end
    if sym==Input.KEY_tab and sym~=nil then
        local reverse=Input.MOD_LSHIFT and bit32 and bit32.band(modifier,Input.MOD_LSHIFT)~=0
        return self:handle("tab",reverse and -1 or 1)
    end
    local digit=unicode and unicode>=48 and unicode<=57 and unicode-48
    if digit or sym==Input.KEY_backspace then
        if V.typeDigit(self,digit) then self:refresh() return true end
    end
    return false
end

function M:mouseEvent(x,y,down,up,button,used)
    if used or not self.ui or not self.routeInput or M.menu.currentPage~=self then
        if up then self.pressedPrompt,self.drag,self.pressed=nil,nil,nil end
        return used or false
    end
    local area=self:viewport()
    if self.drag then
        if not active(self) or (down and button~=Input.MOUSE_BUTTON_LEFT) then
            self.drag,self.pressed=nil,nil
            return true
        end
        -- A movement event need not contain a mouse button.
        local drag=self.drag
        self.ui:positionRow(drag,self.ui:coordinates(area,x,y))
        if up then
            self.drag,self.pressed=nil,nil
            local source,target=drag.field.asset,drag.target
            if button==Input.MOUSE_BUTTON_LEFT and target and source~=target then
                table.insert(P.order,target,table.remove(P.order,source))
                self.asset=target
                setFocus(self,"asset"..target)
                P:build()
                self:refresh()
            end
        end
        return true
    end
    if button==Input.MOUSE_BUTTON_LEFT then
        local prompt=self.ui:actionAt(x,y)
        local prior=self.pressedPrompt
        if prompt or prior then
            if down then
                self.pressedPrompt=prompt
                self.pressed,self.drag=nil,nil
            elseif up then
                self.pressedPrompt,self.pressed,self.drag=nil,nil,nil
                if prior and prior==prompt and not prompt.disabled then
                    self:handle(prompt.command)
                end
            end
            return true
        end
    end
    if not active(self) then return false end
    local px,py=self.ui:coordinates(area,x,y)
    if px<0 or px>1380 or py<0 or py>760 then
        if up then self.pressed,self.drag=nil,nil end
        return false
    end
    local track=self.ui.track
    if track and px>=track.x-7 and px<=track.x+14 and py>=track.y and py<=track.y+track.h then
        if down and button==Input.MOUSE_BUTTON_LEFT then
            self.pressed,self.drag,self.typed=nil,nil,nil
            track.jump((py-track.y)/track.h)
            self:refresh()
        elseif up then self.pressed,self.drag=nil,nil end
        return true
    end
    local f=self.ui:at(px,py)
    -- The footer uses the page transform even when the dialog has its own scale.
    if f and f.footer then f=nil end
    if button==Input.MOUSE_BUTTON_LEFT then
        if down then
            self.pressed=f and f.id
            if f and f.firstDraw and px>=110 and px<146 then
                self.drag=self.ui:liftRow(f,py)
            end
        elseif up then
            local old=self.pressed
            self.pressed=nil
            if f and old==f.id then
                if not self.pad then setFocus(self,f.id) end
                if f.run then f.run()
                elseif f.adjust then f.adjust(px<(f.split or f.x+f.w/2) and -1 or 1) end
            end
            self:refresh()
        end
    end
    return true
end

-- The list actions and their gamepad variants can describe the same pull.
-- Latch the direction across page changes, including asynchronous reports.
local function triggerDirection(action)
    local a=InputAction
    if action==a.MENU_LIST_PAGE_PREV or action==a.MENU_LIST_PAGE_START_GAMEPAD then return -1 end
    if action==a.MENU_LIST_PAGE_NEXT or action==a.MENU_LIST_PAGE_END_GAMEPAD then return 1 end
end
local function releaseTrigger(held,action)
    local direction=triggerDirection(action)
    if direction then held[direction].frame=nil end
end

-- Some menu bindings stop sending samples on release. Measure silence from
-- the LAST sample. A continuous pull and a single slow frame cannot repeat.
local function triggerPress(held,direction,value)
    local state=held[direction]
    local travel=math.abs(value or 0)
    if travel<=.1 then state.frame=nil return false end
    local now=g_time or 0
    if state.frame then
        local frames,elapsed=held.frame-state.frame,now-state.time
        -- Require two clear frames as well as a gap in samples. When the
        -- clock stops, use eight displayed frames in place of elapsed time.
        local quiet=frames>=3 and (elapsed>=100 or (elapsed==0 and frames>=8))
        if not quiet then
            state.frame,state.time=held.frame,now
            return false
        end
        state.frame=nil
    end
    if travel<.9 then return false end
    state.frame,state.time=held.frame,now
    return true
end
local function listenForRelease(frame)
    -- A GUI release is a separate action event. It need not reach inputEvent
    -- as a zero value. Own only these listeners while this page is open.
    local held={frame=0,[-1]={},[1]={}}
    frame.triggers=held
    for _,key in ipairs({"MENU_LIST_PAGE_PREV","MENU_LIST_PAGE_NEXT",
            "MENU_LIST_PAGE_START_GAMEPAD","MENU_LIST_PAGE_END_GAMEPAD"}) do
        local action=InputAction[key]
        if action then
            local _,id=g_inputBinding:registerActionEvent(action,held,releaseTrigger,true,false,false,true)
            if id then g_inputBinding:setActionEventTextVisibility(id,false) end
        end
    end
end

M.listenForRelease=listenForRelease
M.releaseTrigger=releaseTrigger
M.gamepad=gamepad
function M:route(action,value)
    if not action then return false end
    local a=InputAction
    if action==a.MENU_BACK then return self:handle("back") end
    local direction=triggerDirection(action)
    if direction and self.triggers then
        if not gamepad() and (action==a.MENU_LIST_PAGE_PREV or action==a.MENU_LIST_PAGE_NEXT) then return false end
        if not triggerPress(self.triggers,direction,value) then return true end
        if not self.pad and not self.modal and active(self) then self:handle("page",direction) end
        return true
    end
    if not active(self) then return false end
    if action==a.MENU_AXIS_UP_DOWN or action==a.MENU_AXIS_LEFT_RIGHT then
        -- The market has separate repeat timers for the stick and D-pad.
        if self.shop then return self:navigate(action,value) end
        if math.abs(value)<0.5 then return true end
        local direction=value>0 and 1 or -1
        local horizontal=action==a.MENU_AXIS_LEFT_RIGHT
        local cmd=self.analog and not self.pad and "focus" or "axis"
        self:handle(cmd,horizontal and direction or 0,horizontal and 0 or -direction)
        if FocusManager and FocusManager.lockFocusInput then
            FocusManager:lockFocusInput(action,175,value)
        end
        return true
    end
    if action==a.MENU_ACCEPT then return self:handle(self.ctrl and not gamepad() and "primary" or "press") end
    if action==a.MENU_CANCEL then return self:handle("primary") end
    if action==a.MENU_ACTIVATE then return self:handle("secondary") end
    -- Q/E use the ordinary page actions. Leave gamepad bumpers to FS25.
    if action==a.MENU_PAGE_PREV or action==a.MENU_PAGE_NEXT then
        if self.pad or self.modal then return true end
        if gamepad() then return false end
        return self:handle("page",action==a.MENU_PAGE_PREV and -1 or 1)
    end
    return false
end

function M:onFrameOpen()
    M:superClass().onFrameOpen(self)
    if P.visible then P:toggle(false) end
    local menu=M.menu
    -- The page has its own action row. Restore the previous visibility
    -- before the game opens another page or removes the frame.
    local panel=menu.buttonsPanel
    if panel and panel.setVisible and panel.visible then
        self.hiddenPanel=panel
        panel:setVisible(false)
    end
    if not self.routeInput then
        listenForRelease(self)
        local original=menu.inputEvent
        self.previousInput=original
        self.routeInput=function(owner,action,value,used)
            if not used and owner.currentPage==self and self:route(action,value) then return true end
            return original(owner,action,value,used)
        end
        menu.inputEvent=self.routeInput
        -- Gui can also deliver the release directly to the menu target.
        local release=menu.inputReleaseEvent
        if release then
            self.previousRelease=release
            self.routeRelease=function(owner,action,...)
                if owner.currentPage==self and self.triggers then releaseTrigger(self.triggers,action) end
                return release(owner,action,...)
            end
            menu.inputReleaseEvent=self.routeRelease
        end
    end
    P:toggle(true,self)
end

local function unhook(menu,frame)
    if frame.triggers then
        g_inputBinding:removeActionEventsByTarget(frame.triggers)
        frame.triggers=nil
    end
    if frame.hiddenPanel then
        frame.hiddenPanel:setVisible(true)
        frame.hiddenPanel=nil
    end
    if frame.routeInput and menu.inputEvent==frame.routeInput then menu.inputEvent=frame.previousInput end
    if frame.routeRelease and menu.inputReleaseEvent==frame.routeRelease then menu.inputReleaseEvent=frame.previousRelease end
    frame.previousRelease,frame.routeRelease=nil,nil
    frame.previousInput,frame.routeInput,frame.pressed=nil,nil,nil
end
function M:onFrameClose()
    unhook(M.menu,self)
    if P.frame==self then P:toggle(false) else self:refresh() end
    M:superClass().onFrameClose(self)
end

local function moveFirst(list,entry)
    for i,v in ipairs(list) do
        if v == entry then
            if i ~= 1 then table.insert(list,1,table.remove(list,i)) end
            return
        end
    end
    error("Missing LFSO page entry")
end

local function rebuild(menu)
    local pager = menu.pagingElement
    pager:updateAbsolutePosition()
    pager:updatePageMapping()
    menu:rebuildTabList()
    if menu.setPageSelectorTitles then menu:setPageSelectorTitles() end
end

local function attach(menu,frame)
    local pager = menu.pagingElement
    local root = assert(g_gui:loadGui(directory.."gui/LFSOMenu.xml",pageName,frame,true),"Menu XML unavailable")
    assert(frame.lfsoBody,"Incomplete LFSO controls")
    frame.scaleImage=Overlay.new(directory.."gui/creditScale.dds",0,0,1,1)
    frame.art=LFSOControls.loadArt(directory)
    root.title = "LFSO"
    frame:setTitle("LFSO")
    -- An empty custom action list suppresses the native button copies.
    -- The menu keeps its standard Back handler for the overview.
    frame:setMenuButtonInfo({})
    menu[pageName] = frame
    pager:addElement(frame)
    local page
    for _,entry in ipairs(pager.pages) do
        if entry.element == frame then page = entry break end
    end
    assert(page,"LFSO page was not registered")
    page.title = "LFSO"
    moveFirst(pager.elements,frame)
    moveFirst(pager.pages,page)
    menu:registerPage(frame,1,function() return true end)
    menu:addPageTab(frame,directory.."gui/tab.dds",GuiUtils.getUVs({0,0,128,128},{128,128}))
    frame:refresh()
    rebuild(menu)
end

function M.uninstall()
    local menu,frame = M.menu,M.instance
    if not frame then return end
    unhook(menu,frame)
    if g_gui and frame.axisHook and g_gui.onMenuInput==frame.axisHook then
        g_gui.onMenuInput=frame.originalMenuInput
    end
    updatePhotos(frame,nil)
    if frame.art then frame.art.overlay:delete() frame.art=nil end
    if frame.scaleImage then frame.scaleImage:delete() frame.scaleImage=nil end
    M.menu,M.instance = nil,nil
    if P.frame == frame then P:toggle(false) end
    local pager = menu.pagingElement
    if menu[pageName] == frame then menu[pageName] = nil end
    if menu.pageTypeControllers and menu.pageTypeControllers[M] == frame then menu:unregisterPage(M) end
    if menu.restorePage == frame then menu.restorePage,menu.restorePageIndex = nil,nil end
    if menu.currentPage == frame then menu.currentPage = nil end
    if pager and frame.parent == pager then
        pager:removeElement(frame)
        for i=#pager.pages,1,-1 do
            local page = pager.pages[i]
            if page.element == frame then
                if pager.idPageHash and page.id then pager.idPageHash[page.id] = nil end
                table.remove(pager.pages,i)
            end
        end
    end
    if g_gui and g_gui.frames and g_gui.frames[pageName] == frame.elements[1] then
        g_gui.frames[pageName] = nil
    end
    if frame.elements and #frame.elements > 0 then frame:delete() end
    if pager and menu == g_inGameMenu then rebuild(menu) end
end

function M.install()
    local menu = g_inGameMenu
    if not menu or not menu.pagingElement or not g_gui or not TabbedMenuFrameElement then return end
    if M.instance or menu[pageName] then return end
    frameMT = frameMT or Class(M,TabbedMenuFrameElement)
    local frame = TabbedMenuFrameElement.new(nil,frameMT)
    M.menu,M.instance = menu,frame
    local previous = FocusManager and FocusManager.currentGui
    -- Gui registers this callback on entry to a menu context. Its normal
    -- two-argument forwarding loses the distinction between stick and D-pad.
    -- Preserve the action event metadata only for this active frame.
    local forward=g_gui.onMenuInput
    if forward then
        frame.originalMenuInput=forward
        frame.axisHook=function(owner,action,value,state,isAnalog,...)
            local shop=LFSOShop and LFSOShop.instance
            if shop and shop.opened then
                shop.analog=isAnalog
                local result=forward(owner,action,value,state,isAnalog,...)
                shop.analog=nil
                return result
            end
            if menu.currentPage~=frame or P.frame~=frame then
                return forward(owner,action,value,state,isAnalog,...)
            end
            frame.analog=isAnalog
            local result=forward(owner,action,value,state,isAnalog,...)
            frame.analog=nil
            return result
        end
        g_gui.onMenuInput=frame.axisHook
    end
    local ok,err = pcall(attach,menu,frame)
    if not ok then
        print("LFSO menu unavailable: "..tostring(err))
        pcall(M.uninstall)
    end
    if previous and FocusManager.setGui then FocusManager:setGui(previous) end
end
