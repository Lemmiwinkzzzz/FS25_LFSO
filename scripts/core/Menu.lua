-- Native game menu page. Finance and the field shortcut share one client view.
LFSOMenu = {}
local M, panel = LFSOMenu, LFSOPanel
local directory = g_currentModDirectory
local pageName = "lfsoFarmSystems"
local pageSize = 8
local frameMT
local adjustments = {message=true,item=true,move=true,term=true,step=true,inc=true,amount=true,partial=true}
local actions = {
    new="Set loan terms",detail="View agreement",quote="Review offer",
    accept="Accept loan",partial="Review payment",catchup="Review payment",
    payoff="Review payoff",confirm="Confirm payment",item="Select collateral",
    recovery="View repossession",refinance="Refinance loan",order="Change order",saveorder="Save order"
}
local sections = {home="Overview",new="Loan application",offer="Review offer",
                  detail="Agreement",confirm="Review payment",order="Sale order",recovery="Repossession"}

function M:getMainElementSize() return self.lfsoContent.size end
function M:getMainElementPosition() return self.lfsoContent.absPosition end

function M:onFrameOpen()
    M:superClass().onFrameOpen(self)
    if panel.visible then panel:toggle(false) end
    panel:toggle(true,self)
end

function M:onFrameClose()
    if panel.frame == self then panel:toggle(false) end
    M:superClass().onFrameClose(self)
end

local function bind(button,caption,value,enabled,selected)
    button.lfsoCaption,button.lfsoValue = caption,value
    button.lfsoEnabled,button.lfsoSelected = enabled,selected
    button:setVisible(caption ~= nil)
    button:setDisabled(not enabled)
end

-- Rebuild labels only on input and server responses. Never query game assets while drawing.
function M:refresh()
    local active = panel.frame == self and panel.visible
    local waiting = active and panel.waiting
    local ready = active and not waiting and panel.data ~= nil
    local count = ready and #panel.rows or 0
    local index = ready and panel.index or 1
    local offset = math.floor((index-1)/pageSize)*pageSize
    self.offset = offset
    self.section = ready and sections[panel.screen] or "Farm finance"
    self.caption = waiting and "Waiting for server" or (active and panel.heading or "Finance unavailable")
    self.note = not waiting and active and panel.note or ""
    if not active then self.note = "Select the tab again to request access." end
    self.range = count > pageSize and string.format("%d - %d   /   %d",offset+1,math.min(offset+pageSize,count),count) or ""
    for i=1,pageSize do
        local row = i+offset <= count and panel.rows[i+offset] or nil
        bind(self["lfsoRow"..i],row and row.a,row and row.b,row ~= nil,index == i+offset)
    end
    local row = ready and panel.rows[index] or nil
    local op = row and row.op
    self.selection = row and row.a or ""
    self.value = row and row.b or ""
    self.sideTitle,self.hint = "SELECTION",""
    self.totals = nil
    if ready and panel.screen == "home" then
        local summary = panel.data.overview
        if count <= 5 then self.totals = summary end
        if op == "new" then
            self.sideTitle = "AVAILABLE EQUIPMENT"
            self.selection = summary.available
            self.value = summary.count == 1 and "1 eligible item" or summary.count.." eligible items"
            self.hint = "Collateral limit    "..LFSOFinance.rating(panel.data.score).limit.."% of resale value"
        elseif op == "detail" then
            local loan = row.ref
            self.sideTitle = "OUTSTANDING BALANCE"
            self.selection = panel.money(loan.amount)
            self.value = loan.state == "active" and "Instalment    "..panel.money(loan.payment) or "Interest frozen"
            self.hint = "Overdue    "..panel.money(loan.state == "active" and loan.past or loan.amount)
        end
    elseif op == "accept" then
        local q = panel.offer
        self.sideTitle = "TOTAL REPAYMENT"
        self.selection = panel.money(q.amount+q.totalInterest)
        self.value = math.floor(q.term/q.step).." scheduled payments"
        self.hint = "Principal    "..panel.money(q.amount)
    end
    local adjust = adjustments[op]
    local action = actions[op]
    local less,more = "Decrease","Increase"
    if op == "item" or op == "move" then
        less,more = "Move up","Move down"
        if op=="item" and panel.checked[row.ref] then action="Remove collateral" end
    elseif op == "message" then
        less,more = "Previous","Next"
    elseif op == "accept" and panel.offer.replace then
        action = "Accept refinancing"
    elseif op == "quote" then action = row.a end
    bind(self.lfsoPrev,count > pageSize and "Previous" or nil,nil,offset > 0)
    bind(self.lfsoNext,count > pageSize and "Next" or nil,nil,offset+pageSize < count)
    bind(self.lfsoLess,adjust and less or nil,nil,adjust)
    bind(self.lfsoMore,adjust and more or nil,nil,adjust)
    bind(self.lfsoApply,action,nil,action ~= nil,true)
    bind(self.lfsoBack,ready and panel.screen ~= "home" and "Back" or nil,nil,ready)
end

local function available(self)
    return panel.frame == self and panel.data and not panel.waiting
end

function M:selectRow(index)
    if not available(self) or not panel.rows[index] then return end
    panel.index = index
    self:refresh()
end

for i=1,pageSize do
    local slot = i
    M["choose"..slot] = function(self) self:selectRow(self.offset+slot) end
end

function M:previousRows() self:selectRow(self.offset-pageSize+1) end
function M:nextRows() self:selectRow(self.offset+pageSize+1) end

local function navigate(self,key)
    if not available(self) then return end
    panel:navigate(key)
    self:refresh()
end
function M:decrease() navigate(self,InputAction.LFSO_LEFT) end
function M:increase() navigate(self,InputAction.LFSO_RIGHT) end
function M:applyChoice()
    if self.lfsoApply.lfsoEnabled then navigate(self,InputAction.LFSO_SELECT) end
end
function M:returnToList()
    if panel.screen ~= "home" then navigate(self,InputAction.LFSO_BACK) end
end

-- Use native control bounds for the layout, focus and pointer hit areas.
local function label(x,y,h,width,s,right)
    if not s or s == "" then return end
    local w = getTextWidth(h,s)
    setTextAlignment(right and RenderText.ALIGN_RIGHT or RenderText.ALIGN_LEFT)
    renderText(x,y,w > width and h*width/w or h,s)
end

function M:drawBody(body)
    local x,y,w,h = body.absPosition[1],body.absPosition[2],body.absSize[1],body.absSize[2]
    drawFilledRect(x,y+h*0.858,w,h*0.142,0.014,0.063,0.066,0.96)
    drawFilledRect(x,y+h*0.858,w*0.005,h*0.142,1,0.59,0.09,1)
    drawFilledRect(x+w*0.681,y+h*0.156,w*0.319,h*0.683,0.014,0.063,0.066,0.96)
    setTextColor(1,0.74,0.34,1)
    label(x+w*0.02,y+h*0.917,h*0.037,w*0.26,self.section)
    label(x+w*0.702,y+h*0.759,h*0.024,w*0.27,self.sideTitle)
    setTextColor(1,1,1,1)
    label(x+w*0.979,y+h*0.917,h*0.035,w*0.67,self.caption,true)
    label(x+w*0.702,y+h*0.690,h*0.036,w*0.27,self.selection)
    label(x+w*0.702,y+h*0.615,h*0.032,w*0.27,self.value)
    label(x+w*0.702,y+h*0.555,h*0.025,w*0.27,self.hint)
    label(x+w*0.298,y+h*0.087,h*0.026,w*0.25,self.range)
    if self.totals then
        drawFilledRect(x,y+h*0.156,w*0.330,h*0.204,0.034,0.105,0.115,0.96)
        drawFilledRect(x+w*0.338,y+h*0.156,w*0.330,h*0.204,0.034,0.105,0.115,0.96)
        setTextColor(0.71,0.89,0.83,1)
        label(x+w*0.018,y+h*0.294,h*0.023,w*0.29,"TOTAL DEBT")
        label(x+w*0.356,y+h*0.294,h*0.023,w*0.29,"OVERDUE")
        setTextColor(1,1,1,1)
        label(x+w*0.018,y+h*0.207,h*0.045,w*0.29,self.totals.balance)
        label(x+w*0.356,y+h*0.207,h*0.045,w*0.29,self.totals.overdue)
    end
    setTextColor(1,0.82,0.52,1)
    if panel.critical and self.note ~= "" then
        drawFilledRect(x,y,w,h*0.051,0.19,0.035,0.032,1)
        setTextColor(1,0.58,0.51,1)
    end
    label(x+w*0.01,y+h*0.012,h*0.026,w*0.98,self.note)
    setTextColor(1,1,1,1)
    setTextAlignment(RenderText.ALIGN_LEFT)
end

function M:drawControl(button)
    if not button.lfsoCaption then return end
    local x,y,w,h = button.absPosition[1],button.absPosition[2],button.absSize[1],button.absSize[2]
    local hot = button.lfsoEnabled and (button:getIsFocused() or button:getIsHighlighted())
    if hot then
        drawFilledRect(x,y,w,h,0.11,0.39,0.33,1)
    elseif button.lfsoSelected then
        drawFilledRect(x,y,w,h,0.046,0.25,0.21,1)
    elseif button.lfsoEnabled and not button.lfsoValue then
        drawFilledRect(x,y,w,h,0.075,0.18,0.19,1)
    else
        drawFilledRect(x,y,w,h,0.021,0.070,0.080,0.95)
    end
    if button.lfsoSelected then drawFilledRect(x,y,h*0.045,h,1,0.64,0.14,1) end
    setTextColor(1,1,1,button.lfsoEnabled and 1 or 0.45)
    if button.lfsoValue then
        label(x+w*0.025,y+h*0.34,h*0.34,w*0.49,button.lfsoCaption)
        setTextColor(0.81,0.93,0.90,1)
        label(x+w*0.975,y+h*0.34,h*0.32,w*0.425,button.lfsoValue,true)
    else
        setTextAlignment(RenderText.ALIGN_CENTER)
        renderText(x+w*0.5,y+h*0.34,h*0.34,button.lfsoCaption)
    end
    setTextColor(1,1,1,1)
    setTextAlignment(RenderText.ALIGN_LEFT)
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
    assert(frame.lfsoBody and frame.lfsoApply and frame.lfsoRow8,"Incomplete LFSO controls")
    root.title = "LFSO"
    frame:setTitle("LFSO")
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
    menu:addPageTab(frame,directory.."icon.dds",GuiUtils.getUVs({0,0,512,512},{512,512}))
    frame:refresh()
    rebuild(menu)
end

function M.uninstall()
    local menu,frame = M.menu,M.instance
    if not frame then return end
    M.menu,M.instance = nil,nil
    if panel.frame == frame then panel:toggle(false) end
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
    local ok,err = pcall(attach,menu,frame)
    if not ok then
        print("LFSO menu unavailable: "..tostring(err))
        pcall(M.uninstall)
    end
    if previous and FocusManager.setGui then FocusManager:setGui(previous) end
end
