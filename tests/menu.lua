-- Simulate the tab controller, ordered pages and GUI callbacks for the bundled layout.
local fixture = {loads=0,draws=0}
local function noop() end
local function no() return false end
local function remove(list,entry)
    for i,v in ipairs(list) do
        if v == entry then table.remove(list,i) return end
    end
end

TabbedMenuFrameElement = {onFrameOpen=noop,onFrameClose=noop}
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
GuiUtils = {getUVs=function(rect,base) assert(rect[3]==base[1]) return "uv" end}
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
local menu={pagingElement=pager,pageFrames={},pageTypeControllers={},pageTabs={}}
g_inGameMenu=menu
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
    assert(icon=="icon.dds" and uv=="uv")
    self.pageTabs[frame]=true
end
function menu:rebuildTabList()
    assert(#self.pageFrames==#pager.pages)
    for i,frame in ipairs(self.pageFrames) do assert(frame==pager.elements[i]) end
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
    p:onFrameOpen()
    local P=LFSOPanel
    assert(P.frame==p and P.visible and P.data and p.lfsoRow2.lfsoValue)
    local seq=LFSORuntime.core.sequence
    for i=1,120 do
        p.lfsoBody:draw()
        p.lfsoRow1:draw()
        p.lfsoApply:draw()
    end
    assert(LFSORuntime.core.sequence==seq,"Drawing made extra requests")
    P:action(InputAction.LFSO_OPEN)
    assert(P.visible)
    p.lfsoRow2:click()
    p.lfsoApply:click()
    assert(P.screen=="detail" and p.lfsoApply.lfsoCaption=="Review payoff")
    p.lfsoApply:click()
    assert(P.screen=="confirm")
    p.lfsoBack:click()
    p.lfsoBack:click()
    p.lfsoApply:click()
    assert(P.screen=="new")
    p.lfsoRow2:click()
    p.lfsoMore:click()
    assert(P.term==3)
    p.lfsoLess:click()
    assert(P.term==2)
    p.lfsoRow7:click()
    p.lfsoApply:click()
    assert(#P.selected==1)
    p.lfsoRow6:click()
    p.lfsoApply:click()
    assert(P.screen=="offer" and P.offer.amount==1000000)
    P:rebind()
    assert(P.frame==p and P.offer and p.lfsoApply.lfsoCaption=="Accept loan")
    p.lfsoBack:click()
    assert(P.screen=="new" and #P.selected==1 and P.amount==1000000)
    p.lfsoBack:click()
    assert(P.screen=="home" and #P.data.loans==1)
    for i=1,17 do P.rows[#P.rows+1]={a="Test",b=tostring(i)} end
    p:refresh()
    p.lfsoNext:click()
    assert(P.index==9 and p.lfsoRow1.lfsoValue=="6")
    p.lfsoNext:click()
    assert(P.index==17 and not p.lfsoRow5.visible)
    p.lfsoPrev:click()
    assert(P.index==9)
    p:onFrameClose()
    assert(not P.visible and not P.data and not p.lfsoRow1.lfsoCaption)
    assert(not LFSORuntime.core.sessions[LFSOFarm])
    local permission=g_currentMission.getHasPlayerPermission
    g_currentMission.getHasPlayerPermission=no
    p:onFrameOpen()
    assert(p.note=="Farm manager permission required" and not p.lfsoApply.visible and not P.data)
    p:onFrameClose()
    g_currentMission.getHasPlayerPermission=permission
    -- A late server reply must not repopulate a closed tab.
    local server,client = g_server,g_client
    local requests = {}
    local conn = {sendEvent=function(_,e) requests[#requests+1]=e.payload end}
    g_client,g_server = {getServerConnection=function() return conn end},nil
    p:onFrameOpen()
    assert(P.waiting and not p.lfsoApply.visible and requests[1]=="0|view|")
    p:onFrameClose()
    assert(requests[2]=="0|close|")
    P:receive({farm=1,token=42,items={},loans={},score=620,cash=0,month=1})
    assert(P.data==nil and p.totals==nil)
    p:onFrameOpen()
    P:receive({farm=1,token=43,items={},loans={},score=620,cash=0,month=1})
    assert(P.data.score==620 and p.totals.count==0)
    P:receive({refresh=true})
    assert(P.waiting and not p.lfsoApply.visible and not p.totals)
    p:onFrameClose()
    g_server,g_client=server,client
    self.open=false
end
function fixture:closed()
    assert(#menu.pageFrames==3 and menu.pageFrames[1].name=="map")
    assert(not menu.lfsoFarmSystems and not pager.idPageHash.lfsoFarmSystems)
    assert(not g_gui.frames.lfsoFarmSystems and not LFSOMenu.instance)
    assert(fixture.loads==1,"Dedicated server registered a page")
    print("PASS: first tab, controls, navigation, access, idle requests, cleanup and headless startup")
end
return fixture
