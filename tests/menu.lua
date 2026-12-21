-- Simulate the tab controller, ordered pages and GUI callbacks for the bundled layout.
local fixture = {loads=0,draws=0}
local function noop() end
local function no() return false end
local function remove(list,entry)
    for i,v in ipairs(list) do
        if v == entry then table.remove(list,i) return end
    end
end

TabbedMenuFrameElement = {onFrameOpen=noop,onFrameClose=noop,setMenuButtonInfoDirty=noop,
    setMenuButtonInfo=function(frame,buttons) frame.buttons=buttons end}
function setTextBold(v) fixture.bold=v end
function new2DLayer() fixture.layers=(fixture.layers or 0)+1 end
fixture.images={}
Overlay={new=function(file)
    assert(file=="gui/creditScale.dds" or file=="gui/menu.dds")
    assert(not fixture.images[file])
    local image={file=file,count=0}
    fixture.images[file]=image
    function image:setUVs(rect) self.uv=rect end
    function image:setPosition(x,y) self.x,self.y=x,y end
    function image:setDimension(w,h) self.w,self.h=w,h end
    function image:setColor(r,g,b,a) assert(r and g and b and a) end
    function image:render()
        assert(not self.deleted and (self.uv or self.file=="gui/creditScale.dds"))
        assert(self.w>0 and self.h>0)
        self.count=self.count+1
    end
    function image:delete()
        assert(not self.deleted)
        self.deleted=true
        fixture.deleted=true
    end
    return image
end}
Input={KEY_backspace=8,KEY_tab=9,MOUSE_BUTTON_LEFT=1}
GS_INPUT_HELP_MODE_GAMEPAD=2
g_inputBinding.getInputHelpMode=function() return fixture.gamepad and 2 or 1 end
for _,key in ipairs({"CANCEL","ACTIVATE","ACCEPT","BACK","AXIS_LEFT_RIGHT","AXIS_UP_DOWN","PAGE_NEXT","PAGE_PREV",
    "LIST_PAGE_PREV","LIST_PAGE_NEXT","LIST_PAGE_START_GAMEPAD","LIST_PAGE_END_GAMEPAD"}) do
    InputAction["MENU_"..key]="MENU_"..key
end
function TabbedMenuFrameElement.new(_,mt)
    return setmetatable({elements={},setTitle=function(f,s) f.title=s end,
        delete=function(f) f.deleted=true end},mt)
end
function Class(c,parent)
    setmetatable(c,{__index=parent})
    function c:class() return c end
    function c:superClass() return parent end
    return {__index=c}
end
GuiUtils = {getUVs=function(rect,base)
    assert(rect[1]>=0 and rect[1]+rect[3]<=base[1])
    assert(rect[2]>=0 and rect[2]+rect[4]<=base[2])
    return rect
end}
FocusManager = {currentGui="prior",setGui=function(self,n) self.currentGui=n end}
RenderText.ALIGN_CENTER=3
g_gui={frames={},getIsGuiVisible=function() return fixture.open end}
function g_gui:loadGui(path,name,f,isFrame)
    fixture.loads = fixture.loads+1
    FocusManager:setGui(name)
    assert(isFrame and path=="gui/LFSOMenu.xml")
    local file=assert(io.open(path))
    local source=file:read("*a")
    file:close()
    local root={}
    f.elements[1],f.name,self.frames[name] = root,name,root
    for tag in source:gmatch("<[^<>]+>") do
        local id=tag:match('id="(%w+)"')
        if id then
            local click,draw=tag:match('onClick="(%w+)"'),tag:match('onDraw="(%w+)"')
            local b={absPosition={0,0},absSize={1,1},size={1,1},
                setVisible=function(self,v) self.visible=v end,
                setDisabled=function(self,v) self.disabled=v end,
                getIsFocused=no,getIsHighlighted=no}
            f[id]=b
            if click then
                assert(f[click],click)
                function b:click()
                    assert(self.visible and not self.disabled,id)
                    f[click](f)
                end
            end
            if draw then
                assert(f[draw],draw)
                function b:draw() f[draw](f,b) end
            end
        end
    end
    return root
end
local pager={pages={},elements={},idPageHash={},updateAbsolutePosition=noop}
function pager:addElement(frame)
    local page={id=frame.name,element=frame}
    self.pages[#self.pages+1]=page
    self.elements[#self.elements+1]=frame
    self.idPageHash[page.id]=page
    frame.parent=self
end
function pager:removeElement(frame)
    remove(self.elements,frame)
    frame.parent=nil
end
function pager:updatePageMapping()
    assert(#self.elements==#self.pages)
    for i,page in ipairs(self.pages) do assert(page.element==self.elements[i]) end
end
local nativePanel={visible=true,setVisible=function(self,v) self.visible=v end}
local menu={inputEvent=no,pagingElement=pager,pageFrames={},pageTypeControllers={},pageTabs={},buttonsPanel=nativePanel}
local function nativeRelease(self,action) self.lastRelease=action return true end
menu.inputReleaseEvent=nativeRelease
function menu:onClickBack() self.exits=(self.exits or 0)+1 end
g_inGameMenu=menu
local function nativeAction(gui,action,value) return menu:inputEvent(action,value,false) end
g_gui.onMenuInput=nativeAction
for _,name in ipairs({"map","calendar","general"}) do
    local tab={name=name}
    pager:addElement(tab)
    menu.pageFrames[#menu.pageFrames+1]=tab
end
function menu:registerPage(frame,index,allowed)
    assert(index==1 and allowed())
    table.insert(self.pageFrames,index,frame)
    self.pageTypeControllers[frame:class()]=frame
end
function menu:unregisterPage(class)
    local frame=assert(self.pageTypeControllers[class])
    remove(self.pageFrames,frame)
    self.pageTabs[frame],self.pageTypeControllers[class]=nil,nil
end
function menu:addPageTab(frame,icon,uv)
    assert(icon=="gui/tab.dds" and uv[3]==128 and uv[4]==128)
    self.pageTabs[frame]=true
end
function menu:rebuildTabList()
    assert(#self.pageFrames==#pager.pages)
    for i,frame in ipairs(self.pageFrames) do assert(frame==pager.elements[i]) end
end
-- A count or status on the last line must match the other detail rows.
function fixture:checkDetail(ui,label,y)
    for i,r in ipairs(ui.draws) do
        if i>(ui.layer or 0) and r.text==label and r.y==y then
            local value=ui.draws[i+1]
            assert(r.size==19 and not r.bold and r.color==LFSOControls.colors.muted)
            assert(value.y==y and value.size==r.size and value.bold and value.align=="right")
            return
        end
    end
    error("Missing detail row for "..label)
end
function fixture:checkDialog(m,x,y,w,h)
    local ui=m.ui
    assert(ui.modal and ui.layer and not ui.track and #m.buttons==0)
    for i=1,ui.layer-1 do
        local r=ui.draws[i]
        if r.text or r.icon or r.gauge then
            assert(r.x+r.w<=x or r.x>=x+w or r.y+(r.h or r.size)<=y or r.y>=y+h,
                "Covered content entered the dialog")
        end
    end
    for _,f in ipairs(ui.fields) do
        if f.footer then assert(f.y>=718 and f.y+f.h<=760)
        else assert(f.x>=x and f.x+f.w<=x+w and f.y>=y and f.y+f.h<=y+h,"Background input") end
    end
    if m.modal then
        self:checkDetail(ui,"Collateral",556)
        local found=false
        for i=ui.layer+1,#ui.draws do
            local r=ui.draws[i]
            if r.mask and r.y==169 then
                assert(r.h==56 and r.w==1048)
                local icon,label,body=ui.draws[i+2],ui.draws[i+3],ui.draws[i+5]
                assert(icon.icon and icon.y+icon.h/2==197)
                assert(label.bold and label.y+label.size/2==197)
                assert(body.noticeStart and body.y+body.h/2==197)
                found=true
            end
        end
        assert(found)
    end
    local count=self.layers or 0
    m.lfsoBody:draw()
    assert(self.layers==count+1,"Missing dialog layer")
end
function fixture:verify()
    local p=assert(menu.pageFrames[1])
    assert(p==LFSOMenu.instance and menu.pageTabs[p] and pager.pages[1].title=="LFSO")
    assert(menu.pageFrames[2].name=="map" and menu.pageFrames[3].name=="calendar"
        and menu.pageFrames[4].name=="general" and #menu.pageFrames==4)
    assert(FocusManager.currentGui=="prior")
    LFSOMenu.install()
    assert(self.loads==1 and #menu.pageFrames==4)
    self.open=true
    menu.currentPage=p
    local register,removeEvents=g_inputBinding.registerActionEvent,g_inputBinding.removeActionEventsByTarget
    local releases={}
    function g_inputBinding:registerActionEvent(action,target,fn,up,down,always,...)
        if up and not down and not always then
            releases[action]={target=target,fn=fn}
        end
        return register(self,action,target,fn,up,down,always,...)
    end
    function g_inputBinding:removeActionEventsByTarget(target)
        for key,event in pairs(releases) do
            if event.target==target then releases[key]=nil end
        end
        return removeEvents(self,target)
    end
    p:onFrameOpen()
    assert(not nativePanel.visible and #p.buttons==0)
    local P=LFSOPanel
    assert(P.frame==p and P.visible and P.data and p.page=="home")
    local function draw()
        p.lfsoBody:draw()
        assert(fixture.bold==false)
        for _,r in ipairs(p.ui.draws) do
            assert(r.x>=0 and r.y>=0 and r.x+r.w<=1381 and r.y+(r.h or r.size)<=760,"draw bounds")
        end
        for _,f in ipairs(p.ui.fields) do
            assert(p.ui:at(f.x+f.w/2,f.y+f.h/2)==f,"hit targets overlap")
        end
    end
    local function input(key,value)
        local action=InputAction["MENU_"..key]
        assert(menu:inputEvent(action,value or 1,false),key)
        if key:match("^LIST_PAGE") then
            local event=assert(releases[action])
            event.fn(event.target,action,0)
        end
        draw()
    end
    local function click(id)
        local f=assert(p.ui.byId[id],id)
        local x,y=(f.x+f.w/2)/1380,1-(f.y+f.h/2)/760
        p:mouseEvent(x,y,true,false,1,false)
        p:mouseEvent(x,y,false,true,1,false)
        draw()
    end
    local function clickAction(cmd,disabled)
        draw()
        local row=p.ui.prompts
        for _,a in ipairs(row) do
            if a.command==cmd then
                assert((a.disabled==true)==(disabled==true))
                local x,y=a.x+a.width/2,row.center
                assert(p:mouseEvent(x,y,true,false,1,false))
                assert(p:mouseEvent(x,y,false,true,1,false))
                return
            end
        end
        error("Missing action "..cmd)
    end
    dofile("tests/layout.lua")(fixture,p)
    dofile("tests/promptSizes.lua")(fixture,p)
    dofile("tests/notices.lua")(p)
    draw()
    assert(not p.ui.prompts.gamepad)
    fixture.gamepad=true
    draw()
    assert(p.ui.prompts.gamepad)
    fixture.gamepad=false
    clickAction("primary")
    assert(p.page=="new")
    clickAction("secondary")
    assert(p.page=="collateral")
    clickAction("press")
    assert(#P.selected==1)
    clickAction("back")
    assert(p.page=="new" and #P.selected==0)
    clickAction("back")
    assert(p.page=="home")
    dofile("tests/interface.lua")(p,input,click,draw)
    local seq=LFSORuntime.core.sequence
    for i=1,120 do draw() end
    assert(LFSORuntime.core.sequence==seq,"Drawing made extra requests")
    P:action(InputAction.LFSO_OPEN)
    assert(P.visible)
    click("loansLink")
    click("loan1")
    assert(p.page=="detail")
    input("ACTIVATE")
    assert(p.page=="payment" and p.focus=="pay")
    local row,primary=p.ui.prompts
    for _,a in ipairs(row) do if a.command=="primary" then primary=a end end
    local x,y=primary.x+primary.width/2,row.center
    assert(p:mouseEvent(x,y,true,false,1,false))
    input("CANCEL")
    p:mouseEvent(x,y,false,true,1,false)
    assert(p.page=="confirm" and P.pay==100000)
    self:checkDialog(p,146,95,1088,526)
    clickAction("back")
    assert(p.page=="payment")
    input("ACTIVATE")
    assert(P.pay==P.loan.amount)
    input("CANCEL")
    input("BACK")
    input("ACTIVATE")
    assert(P.pay==100000)
    input("BACK")
    input("BACK")
    input("BACK")
    assert(p.page=="home")
    assert(not p.ui.byId.report and not p.ui:at(839,244))
    p:mouseEvent(839/1380,1-244/760,true,false,1,false)
    p:mouseEvent(839/1380,1-244/760,false,true,1,false)
    assert(p.page=="home")
    click("tab3")
    assert(p.page=="credit" and P.data.credit.snapshot.history==50)
    seq=LFSORuntime.core.sequence
    local notices=p.messages
    local expected={"Credit updates","Credit mix"}
    local function checkFactor(i)
        assert(p.messages==notices and #p.messages==#expected)
        assert(p.msg==(i==4 and 2 or 1))
        for j,n in ipairs(notices) do
            assert(n[1]==expected[j] and #n[2]<=44)
            assert(not n[2]:find("Refinancing") and not n[2]:find("Points lost"))
        end
    end
    checkFactor(1)
    fixture.gamepad=true
    local function axis(key,value,analog)
        assert(g_gui:onMenuInput(InputAction["MENU_AXIS_"..key],value,0,analog))
        draw()
    end
    for i=2,5 do
        axis("UP_DOWN",-1,false)
        assert(p.factor==i and p.focus=="factor"..i and p.ui.byId[p.focus].group=="factors")
        checkFactor(i)
    end
    axis("UP_DOWN",-1,false)
    assert(p.factor==5 and p.focus=="factor5")
    axis("UP_DOWN",-1,true)
    assert(p.factor==5 and p.focus=="message")
    axis("LEFT_RIGHT",1,false)
    assert(p.messages==notices and p.msg==2 and p.factor==5)
    axis("UP_DOWN",1,true)
    assert(p.focus=="factor5" and p.msg==2)
    for i=4,1,-1 do
        axis("UP_DOWN",1,false)
        assert(p.factor==i and p.focus=="factor"..i)
        checkFactor(i)
    end
    local report=P.data.credit
    local updated={rows={},carry=report.carry,year=report.year,snapshot=report.snapshot}
    for i=1,9 do updated.rows[i]={month=i,event="Paid",change=1} end
    P:receive({farm=P.data.farm,token=P.token,credit=updated})
    assert(p.messages~=notices and #p.messages==#expected)
    notices=p.messages
    checkFactor(1)
    axis("LEFT_RIGHT",1,true)
    assert(p.focus=="history")
    axis("UP_DOWN",-1,false)
    assert(p.factor==1 and p.history==2)
    checkFactor(1)
    axis("LEFT_RIGHT",-1,true)
    assert(p.focus=="factor1")
    fixture.gamepad=false
    for i=1,5 do
        click("factor"..i)
        assert(p.factor==i and LFSORuntime.core.sequence==seq)
        checkFactor(i)
    end
    P:receive({farm=P.data.farm,token=P.token,credit=report})
    input("BACK")
    assert(p.page=="home" and not menu.exits)
    fixture.gamepad=true
    input("BACK")
    assert(menu.exits==1)
    fixture.gamepad=false
    input("BACK")
    assert(menu.exits==2)
    clickAction("back")
    assert(menu.exits==3)
    input("CANCEL")
    assert(p.page=="new" and not p.primary)
    input("ACCEPT")
    assert(not p.pad)
    for n in ("10000"):gmatch(".") do assert(p:keyEvent(string.byte(n),0,0,true,false)) end
    assert(P.amount==1000000 and not p.pad)
    input("AXIS_UP_DOWN",-1)
    assert(p.focus=="term")
    input("AXIS_LEFT_RIGHT",1)
    assert(P.term==3)
    input("AXIS_LEFT_RIGHT",-1)
    assert(P.term==2)
    input("AXIS_UP_DOWN",1)
    assert(p.focus=="amount")
    fixture.gamepad=true
    axis("UP_DOWN",-1,true)
    assert(p.focus=="term")
    axis("LEFT_RIGHT",1,true)
    assert(P.term==2)
    axis("LEFT_RIGHT",1,false)
    assert(P.term==3)
    axis("LEFT_RIGHT",-1,false)
    axis("UP_DOWN",1,true)
    assert(p.focus=="amount")
    input("ACCEPT")
    assert(p.pad and p.pad.maximum==0 and p.pad:valid())
    input("LIST_PAGE_NEXT")
    input("LIST_PAGE_START_GAMEPAD")
    assert(p.pad and p.page=="new")
    input("AXIS_LEFT_RIGHT",1)
    input("ACCEPT")
    assert(p.pad.value==200 and P.amount==1000000)
    input("ACTIVATE")
    assert(not p.pad:valid())
    input("CANCEL")
    assert(p.pad)
    input("BACK")
    assert(not p.pad and P.amount==1000000)
    input("ACTIVATE")
    assert(p.page=="collateral")
    input("ACCEPT")
    assert(#P.selected==1)
    input("CANCEL")
    assert(p.page=="new" and p.primary)
    assert(LFSORuntime.core.sequence==seq,"Draft edits made requests")
    input("CANCEL")
    assert(p.page=="offer" and P.offer.amount==1000000)
    P:rebind()
    assert(P.frame==p and P.offer and p.primaryText=="Accept loan")
    input("BACK")
    assert(p.page=="new" and #P.selected==1 and P.amount==1000000)
    input("BACK")
    assert(p.page=="home" and #P.data.loans==1)
    click("loansLink")
    click("loan1")
    input("ACTIVATE")
    input("ACCEPT")
    assert(p.pad and p.pad.payment)
    for i=1,9 do p.pad:enter(9) end
    input("CANCEL")
    clickAction("primary",true)
    assert(p.pad and not p.pad:valid() and p.ui.prompts[4].disabled)
    local balance=P.data.cash
    P:receive({refresh=true})
    assert(p.page=="home" and not p.pad and P.data.cash==balance and #P.data.loans==1)
    -- Exercise scroll and order changes on a client view with more rows than fit.
    local d=P.data
    local model=d.loans[1]
    for i=2,8 do
        local loan=LFSOCore.unpack(LFSOCore.pack(model))
        loan.id=i
        d.loans[i]=loan
        d.items[i]={key="tool"..i,name="Tool "..i,value=10000000+i,lock=0}
    end
    P:receive(d)
    dofile("tests/equipment.lua")(fixture,p,input,click,draw)
    click("loansLink")
    assert(p.ui.byId.loan5 and not p.ui.byId.loan6)
    p:mouseEvent(p.ui.track.x/1380,1-(p.ui.track.y+p.ui.track.h-1)/760,true,false,1,false)
    assert(p.focus=="loan8" and p.offset==4)
    p:mouseEvent(p.ui.track.x/1380,1-(p.ui.track.y+1)/760,true,false,1,false)
    assert(p.focus=="loan1" and p.offset==1)
    for i=1,6 do input("AXIS_UP_DOWN",-1) end
    assert(p.focus=="loan7" and p.offset==3 and not p.ui.byId.loan2)
    input("ACCEPT")
    assert(P.loan.id==7)
    input("BACK")
    input("CANCEL")
    input("ACTIVATE")
    for i=1,7 do input("AXIS_UP_DOWN",-1) end
    input("ACCEPT")
    assert(P.selected[1]==8 and p.focus=="asset8")
    for i=1,7 do input("LIST_PAGE_PREV") end
    assert(P.order[1]==8 and p.focus=="asset1" and P.selected[1]==8)
    input("ACCEPT")
    assert(P.order[1]==8 and #P.selected==0)
    input("BACK")
    assert(P.order[1]==1 and p.page=="new")
    input("BACK")
    assert(p.page=="loans" and p.focus=="loan7")
    model.remaining=60
    p:mouseEvent(p.ui.track.x/1380,1-(p.ui.track.y+1)/760,true,false,1,false)
    click("loan1")
    input("CANCEL")
    assert(p.page=="new" and P.loan and #P.selected==0)
    input("ACTIVATE")
    input("ACCEPT")
    input("AXIS_UP_DOWN",-1)
    input("ACCEPT")
    input("CANCEL")
    assert(p.primary and p.page=="new")
    -- Compare a partial year against a whole-year term in the same row.
    local originalMonths,originalTerm=P.loan.monthsLeft,P.term
    P.loan.monthsLeft,P.term=50,3
    p:refresh()
    local checkedDuration=false
    for i,r in ipairs(p.ui.draws) do
        if r.text=="Time to payoff" then
            assert(p.ui.draws[i+1].text=="4 years 2 months" and p.ui.draws[i+2].text=="3 years")
            checkedDuration=true
        end
    end
    assert(checkedDuration)
    P.loan.monthsLeft,P.term=originalMonths,originalTerm
    p:refresh()
    local quote={replace=1,items={"tractor","tool2"},step=3,term=24,fee=200000,amount=model.amount,
        payment=400000,netCost=-50000,totalInterest=50000,rate=5,due=3,resale=20000001,cap=16000000,kind="cash"}
    p.underlay=p.ui.draws
    P:receive({farm=1,offer=quote,token=d.token})
    draw()
    assert(p.page=="offer" and p.focus=="back" and p.primaryText=="Accept refinancing")
    P:receive({farm=1,edit=true,token=d.token})
    assert(p.page=="new" and #P.selected==2)
    model.items,model.state,model.deadline={"tractor"},"settling",d.month+1
    P:receive(d)
    assert(p.messages[1][1]=="Loan in default" and p.messages[1][3])
    assert(#p.messages==2 and p.messages[1][2]:find(P.money(model.amount),1,true) and p.messages[2]==P.context.home)
    input("CANCEL")
    assert(p.page=="recovery" and p.messages[1][1]=="Risk of cargo loss")
    assert(#p.messages==3 and p.messages[3]==P.context.recovery and p.messages[1][2]=="Ensure all marked equipment is unattached and all cargo is unloaded to avoid unintended losses.")
    assert(p.messages[2][2]=="The default stays on record after payoff.")
    local recoverySeq=LFSORuntime.core.sequence
    p.focus="message"
    input("AXIS_LEFT_RIGHT",-1)
    assert(p.msg==3 and p.messages[p.msg]==P.context.recovery)
    input("AXIS_LEFT_RIGHT",1)
    assert(p.msg==1 and LFSORuntime.core.sequence==recoverySeq)
    p.focus="asset1"
    p:refresh()
    assert(p.ui.photos[d.items[1]].color==LFSOControls.colors.red)
    local values=p.ui.equipmentValues[d.items[1]]
    assert(values.adjusted==P.money(LFSOFinance.capacity(d.score,d.items[1].value)))
    local proceeds
    for i,r in ipairs(p.ui.draws) do
        if r.text=="Estimated sale proceeds" then proceeds=p.ui.draws[i+1].text end
    end
    assert(proceeds==values.price and proceeds~=values.adjusted)
    input("CANCEL")
    assert(p.page=="confirm" and p.focus=="back")
    input("LIST_PAGE_END_GAMEPAD")
    assert(p.page=="confirm" and p.focus=="back")
    input("ACCEPT")
    assert(p.page=="recovery" and P.data.cash==balance)
    P:receive({refresh=true})
    assert(p.page=="home" and #P.data.loans==1 and #P.data.items==1)
    fixture.gamepad=false
    -- Local access loss clears the session before the native page changes.
    P:toggle(false)
    assert(not P.data and not p.primary and not p.photos and #p.ui.prompts==1)
    clickAction("back")
    assert(menu.exits==4)
    p:onFrameClose()
    assert(not next(releases) and not p.triggers and menu.inputReleaseEvent==nativeRelease)
    g_inputBinding.registerActionEvent,g_inputBinding.removeActionEventsByTarget=register,removeEvents
    assert(nativePanel.visible and #p.buttons==0)
    assert(not P.visible and not P.data and not p.ui and menu.inputEvent==no)
    assert(not LFSORuntime.core.sessions[LFSOFarm])
    local permission=g_currentMission.getHasPlayerPermission
    g_currentMission.getHasPlayerPermission=no
    nativePanel.visible=false
    p:onFrameOpen()
    assert(P.note=="Farm manager permission required" and not p.primary and not P.data)
    assert(#p.ui.prompts==1)
    clickAction("back")
    assert(menu.exits==5)
    p:onFrameClose()
    assert(not nativePanel.visible)
    nativePanel.visible=true
    g_currentMission.getHasPlayerPermission=permission
    -- A late server reply must not repopulate a closed tab.
    local server,client = g_server,g_client
    local requests = {}
    local conn = {sendEvent=function(_,e) requests[#requests+1]=e.payload end}
    g_client,g_server = {getServerConnection=function() return conn end},nil
    p:onFrameOpen()
    assert(P.waiting and not p.primary and requests[1]=="1|view|")
    local previousBack=menu.onClickBack
    function menu:onClickBack() p:onFrameClose() end
    assert(menu:inputEvent(InputAction.MENU_BACK,1,false))
    assert(not p.ui and not p.triggers and nativePanel.visible)
    menu.onClickBack=previousBack
    assert(requests[2]=="1|close|")
    P:receive({farm=1,token=42,items={},loans={},score=620,cash=0,month=1})
    assert(P.data==nil and p.ui==nil)
    p:onFrameOpen()
    P:receive({farm=1,openId=1,token=42,items={},loans={},score=640,cash=0,month=1})
    assert(P.waiting and not P.data,"A previous tab replaced the new request")
    fixture.gamepad=true
    assert(menu:inputEvent(InputAction.MENU_LIST_PAGE_NEXT,1,false))
    P:receive({farm=1,openId=2,token=43,items={},loans={},score=620,cash=0,month=1})
    assert(P.data.score==620 and P.data.overview.count==0)
    assert(menu:inputEvent(InputAction.MENU_LIST_PAGE_END_GAMEPAD,1,false))
    assert(p.page=="home","A trigger held over a server reply changed the tab")
    assert(menu:inputEvent(InputAction.MENU_LIST_PAGE_NEXT,0,false))
    fixture.gamepad=false
    click("loansLink")
    assert(not p.ui.byId.loan1 and p.page=="loans")
    input("CANCEL")
    input("ACTIVATE")
    assert(p.page=="collateral" and not p.ui.byId.asset1)
    P:receive({refresh=true,openId=2})
    assert(P.waiting and not p.primary and P.data)
    P:receive({openId=2,error="Access denied"})
    assert(not P.data and not P.order and not p.primary)
    p:onFrameClose()
    g_server,g_client=server,client
    self.open=false
end
function fixture:closed()
    assert(#menu.pageFrames==3 and menu.pageFrames[1].name=="map")
    assert(not menu.lfsoFarmSystems and not pager.idPageHash.lfsoFarmSystems)
    assert(not g_gui.frames.lfsoFarmSystems and not LFSOMenu.instance)
    assert(fixture.deleted and g_gui.onMenuInput==nativeAction)
    for _,image in pairs(fixture.images) do assert(image.deleted and image.count>0) end
    assert(fixture.loads==1,"Dedicated server registered a page")
    print("PASS: first tab, controls, navigation, access, idle requests, cleanup and headless startup")
end
return fixture
