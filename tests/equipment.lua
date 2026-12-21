-- Exercise the real input router with an eight-item client snapshot.
return function(fixture,m,input,click,draw)
    local P,C=LFSOPanel,LFSOControls.colors
    local original=P.data
    local view=LFSOCore.unpack(LFSOCore.pack(original))
    P:receive(view)
    view.credit={}
    local items=view.items
    local sys=g_currentMission.vehicleSystem
    local lookup,network,ready,new=sys.getVehicleByUniqueId,NetworkUtil,getIsOverlayReady,Overlay.new
    local opened,closed,drawn,reads=0,0,0,0
    local available=false
    local objects={}
    for i,item in ipairs(items) do
        local id=i+300
        local vehicle={id=id,getOwnerFarmId=function() return view.farm end,
            getImageFilename=function()
                local root=id==302 and "$data/vehicles/" or id==303 and "data/vehicles/" or ""
                return root.."icon-"..id..".dds"
            end}
        objects[id]=vehicle
        if i>1 then item.net=id end
    end
    function sys:getVehicleByUniqueId(key)
        reads=reads+1
        assert(key==items[1].key)
        return objects[301]
    end
    NetworkUtil={getObjectId=function(v) return v.id end,getObject=function(id)
        reads=reads+1
        return objects[id]
    end}
    assert(LFSOFarm:displayId(objects[302])==302)
    getIsOverlayReady=function() return available end
    Overlay.new=function(file)
        opened=opened+1
        assert(opened-closed<=5,"Loaded more than the five visible images")
        local image={file=file,overlayId=opened}
        function image:setUVs(uv)
            assert(not self.uv and uv[1]==0 and uv[2]==28 and uv[3]==100 and uv[4]==72)
            self.uv=uv
        end
        function image:setPosition(x,y) self.x,self.y=x,y end
        function image:setDimension(w,h) self.w,self.h=w,h end
        function image:render()
            assert(not self.deleted and self.x>0 and self.y>0)
            local ratio=self.uv and self.uv[3]/self.uv[4] or 1
            assert(math.abs(self.w*(g_screenAspectRatio or 16/9)-self.h*ratio)<1e-8)
            drawn=drawn+1
        end
        function image:delete()
            assert(not self.deleted)
            self.deleted=true
            closed=closed+1
        end
        return image
    end
    local function prompts()
        local left,right=0,0
        for _,r in ipairs(m.ui.prompts) do
            if r.icon=="both" then left,right=left+1,right+1
            elseif r.icon=="LT" then left=left+1 elseif r.icon=="RT" then right=right+1 end
        end
        assert(left==1 and right==1)
    end
    fixture.gamepad=true
    prompts()
    assert(not g_inGameMenu:inputEvent(InputAction.MENU_PAGE_NEXT,1,false))
    assert(m.page=="home")
    input("LIST_PAGE_PREV")
    assert(m.page=="home")
    local function pull(value,alias)
        local key=alias and InputAction.MENU_LIST_PAGE_END_GAMEPAD or InputAction.MENU_LIST_PAGE_NEXT
        assert(g_inGameMenu:inputEvent(key,value,false))
    end
    pull(.6)
    assert(m.page=="home")
    pull(.95)
    for i=1,30 do pull(1,i%2==0) end
    pull(.5)
    pull(1)
    assert(m.page=="loans")
    pull(.05)
    input("LIST_PAGE_END_GAMEPAD")
    assert(m.page=="credit")
    input("LIST_PAGE_NEXT")
    assert(m.page=="credit")
    input("LIST_PAGE_START_GAMEPAD")
    assert(m.page=="loans")
    input("LIST_PAGE_PREV")
    assert(m.page=="home")
    -- Bypass the normal input helper. It sends a release after every press.
    local nextKey,prevKey=InputAction.MENU_LIST_PAGE_NEXT,InputAction.MENU_LIST_PAGE_PREV
    local oldTime=g_time
    g_time=3000
    local function frames(n,action,step)
        for i=1,n do
            g_time=g_time+(step or 16)
            if action then assert(g_gui:onMenuInput(action,1,0,true)) end
            draw()
        end
    end
    local function press(action)
        frames(10)
        frames(10,action)
    end
    for i=1,3 do
        press(nextKey)
        frames(100,InputAction.MENU_LIST_PAGE_END_GAMEPAD)
        frames(2,nextKey,350)
        assert(m.page=="loans","A held trigger repeated")
        press(nextKey)
        assert(m.page=="credit","RT stayed locked after release")
        press(prevKey)
        assert(m.page=="loans")
        press(prevKey)
        assert(m.page=="home","LT stayed locked after release")
    end
    frames(12,nil,0)
    frames(5,nextKey,0)
    frames(10,nil,0)
    frames(5,nextKey,0)
    assert(m.page=="credit")
    -- A native release allows an immediate new press with no quiet frames.
    assert(g_inGameMenu:inputReleaseEvent(prevKey))
    frames(1,prevKey)
    assert(m.page=="loans")
    assert(g_inGameMenu:inputReleaseEvent(prevKey) and g_inGameMenu.lastRelease==prevKey)
    frames(1,prevKey)
    assert(m.page=="home")
    input("LIST_PAGE_NEXT",0)
    input("LIST_PAGE_PREV",0)
    g_time=oldTime
    print("PASS: repeated LT and RT without release callbacks, long holds, pauses and native releases")
    fixture.gamepad=false
    input("PAGE_NEXT")
    assert(m.page=="loans")
    input("PAGE_PREV")
    assert(m.page=="home")
    fixture.gamepad=true
    local seq=LFSORuntime.core.sequence
    click("equipmentLink")
    assert(opened==5 and reads==5 and drawn==0)
    local function line(text)
        for _,r in ipairs(m.ui.draws) do if r.text==text then return r end end
        error("Missing label "..text)
    end
    local function checkValues(i,item)
        local resale,adjusted=line("Resale Value"),line("Adjusted Value")
        assert(resale.x+resale.w<adjusted.x and resale.y==adjusted.y)
        local f=m.ui.byId["asset"..i]
        local values={}
        for _,r in ipairs(m.ui.draws) do
            if r.text and r.y>f.y and r.y<f.y+f.h and r.align=="right" then
                values[r.x]=r.text
            end
        end
        assert(values[resale.x]==P.money(item.value))
        assert(values[adjusted.x]==P.money(LFSOFinance.capacity(view.score,item.value)))
    end
    assert(line("Credit score").y<line("Borrowing capacity").y)
    checkValues(1,items[1])
    local first=m.ui.photos[items[1]]
    assert(first.x==line("Equipment").x and first.w==128 and first.h==86)
    assert(first.y+first.h/2==m.ui.byId.asset1.y+m.ui.byId.asset1.h/2)
    assert(m.photos[items[2]].uv and m.photos[items[3]].uv and not m.photos[items[1]].uv)
    local score,price=view.score,items[1].value
    items[1].value=1000000
    for _,band in ipairs({{300,7500},{580,8000},{670,8500},{740,9000},{800,9500}}) do
        view.score=band[1]
        m:refresh()
        local values=m.ui.equipmentValues[items[1]]
        assert(values.adjusted==P.money(band[2]*100))
        checkValues(1,items[1])
        m:refresh()
        assert(m.ui.equipmentValues[items[1]]==values)
    end
    items[1].value=1200000
    m:refresh()
    assert(m.ui.equipmentValues[items[1]].adjusted==P.money(1140000))
    view.score,items[1].value=score,price
    m:refresh()
    assert(opened==5 and reads==5)
    checkValues(1,items[1])
    available=true
    for _,ratio in ipairs({16/9,16/10,3440/1440}) do
        g_screenAspectRatio=ratio
        draw()
        local area=m:viewport()
        local img=m.photos[items[2]]
        local frame=m.ui.photos[items[2]]
        assert(math.abs(img.x+img.w/2-area.absPosition[1]-(frame.x+frame.w/2)*area.absSize[1]/1380)<1e-7)
        assert(math.abs(img.y+img.h/2-1+(frame.y+frame.h/2)/760)<1e-7)
        assert(img.w>m.photos[items[1]].w)
    end
    g_screenAspectRatio=nil
    assert(drawn==15)
    input("BACK")
    assert(closed==5 and not m.photos)
    input("CANCEL")
    input("ACTIVATE")
    prompts()
    assert(m.page=="collateral" and opened==10)
    checkValues(1,items[1])
    for i=1,120 do draw() end
    assert(opened==10 and reads==10 and drawn==620)
    local img=m.photos[items[1]]
    assert(img.file=="icon-301.dds")
    input("ACCEPT")
    -- The handle moves the complete row before the local draft changes.
    local function drag(x,y,down,up)
        local area=m:viewport()
        local px=area.absPosition[1]+x*area.absSize[1]/1380
        local py=area.absPosition[2]+(1-y/760)*area.absSize[2]
        assert(m:mouseEvent(px,py,down,up,(down or up) and 1 or 0,false))
    end
    local function startDrag(i)
        local f=m.ui.byId["asset"..i]
        drag(125,f.y+f.h/2,true,false)
        assert(m.drag and m.drag.field==f)
    end
    local function dropOn(i)
        local f=m.ui.byId["asset"..i]
        drag(125,f.y+f.h/2,false,true)
        assert(not m.drag)
        draw()
    end
    fixture.gamepad=false
    draw()
    assert(not m.ui.byId.asset2.firstDraw)
    local origin=img.y
    local label=line(items[1].name)
    local cached=m.ui
    local measure,render,box=getTextWidth,renderText,drawFilledRect
    local rowY,marker
    renderText=function(x,y,size,t)
        if t==items[1].name then rowY=y end
        render(x,y,size,t)
    end
    drawFilledRect=function(x,y,w,h,r,g,b,a)
        if r==C.lime[1] and g==C.lime[2] and w>.5 then marker=y end
        box(x,y,w,h,r,g,b,a)
    end
    startDrag(1)
    local top=m.ui.byId.asset1.y
    local shift=m.ui.byId.asset2.y-top
    getTextWidth=function() error("Dragged row measured text during movement") end
    for i=1,60 do
        drag(125,top+41+shift*i/60,false,false)
        draw()
        assert(P.order[1]==1 and m.ui==cached and m.photos[items[1]]==img)
        assert(math.abs(img.y-origin+shift*i/60/760)<1e-6)
        assert(rowY and math.abs(label.ty-rowY-shift*i/60/760)<1e-6)
    end
    assert(marker and m.drag.line and m.drag.target==2 and opened==10)
    getTextWidth,renderText,drawFilledRect=measure,render,box
    dropOn(2)
    assert(P.order[2]==1 and P.selected[1]==1 and m.focus=="asset2")
    startDrag(2)
    dropOn(1)
    assert(P.order[1]==1 and m.focus=="asset1")
    startDrag(1)
    drag(950,450,false,true)
    assert(not m.drag and P.order[1]==1)
    startDrag(1)
    input("BACK")
    assert(not m.drag and m.page=="collateral" and P.order[1]==1)
    startDrag(1)
    m:refresh()
    assert(not m.drag and not m.pressed and P.order[1]==1)
    assert(seq==LFSORuntime.core.sequence and opened==10 and reads==10)
    fixture.gamepad=true
    draw()
    assert(m.ui.photos[items[1]].color==C.selected)
    assert(not g_inGameMenu:inputEvent(InputAction.MENU_PAGE_NEXT,1,false))
    input("LIST_PAGE_NEXT",0)
    assert(m.focus=="asset1")
    pull(1)
    for i=1,30 do pull(1,i%2==0) end
    pull(0)
    assert(m.focus=="asset2" and P.order[2]==1 and P.selected[1]==1)
    assert(m.ui.photos[items[1]].image==img and opened==10)
    input("LIST_PAGE_PREV")
    assert(m.focus=="asset1" and P.order[1]==1)
    g_time=10000
    local noticeCount=#m.messages
    for i=2,5 do
        press(nextKey)
        assert(m.focus=="asset"..i and P.order[i]==1)
        assert(#m.messages==noticeCount)
        checkValues(i,items[1])
    end
    for i=4,1,-1 do
        press(prevKey)
        assert(m.focus=="asset"..i and P.order[i]==1)
    end
    input("LIST_PAGE_NEXT",0)
    input("LIST_PAGE_PREV",0)
    g_time=oldTime
    assert(m.ui.photos[items[1]].image==img and opened==10)
    for i=1,5 do input("AXIS_UP_DOWN",-1) end
    assert(m.focus=="asset6" and m.offset==2 and img.deleted)
    assert(not m.ui.equipmentValues[items[1]])
    checkValues(6,items[P.order[6]])
    assert(opened==11 and closed==6 and reads==11)
    assert(m.photos[items[6]].file=="icon-306.dds")
    input("BACK")
    assert(opened==closed and not m.photos)
    input("BACK")
    assert(m.page=="home" and LFSORuntime.core.sequence==seq)
    -- Simulate a late join, wrong farm, sale and invalid configuration.
    local second=objects[302]
    objects[302]=nil
    objects[303].getOwnerFarmId=function() return 2 end
    objects[304].markedForDeletion=true
    objects[305].getImageFilename=function() error("bad image") end
    click("equipmentLink")
    assert(opened-closed==1 and m.ui.byId.asset5 and not m.ui.photos[items[2]].image)
    objects[302]=second
    m:refresh()
    assert(m.ui.photos[items[2]].image.file=="$data/vehicles/icon-302.dds")
    input("BACK")
    -- Management of existing collateral uses the same trigger pair.
    local loan=view.loans[1]
    local saved=loan.items
    loan.items={items[1].key,items[2].key}
    click("loansLink") click("loan1")
    assert(line("Collateral").y>555 and line("2 items").y>555)
    assert(m.ui.byId.order.x>697 and m.ui.byId.order.y>555)
    assert(line("Change collateral sale order").x>697)
    for _,message in ipairs(m.messages) do assert(message[1]~="Collateral") end
    click("order")
    assert(m.page=="order" and #m.messages==1 and m.messages[1][2]==P.text.order)
    checkValues(1,items[1])
    fixture:checkDetail(m.ui,"Sale order",432)
    fixture.gamepad=false
    draw()
    startDrag(1)
    dropOn(2)
    assert(P.order[2]==1 and loan.items[1]==items[1].key)
    startDrag(2)
    dropOn(1)
    fixture.gamepad=true
    draw()
    prompts()
    input("LIST_PAGE_END_GAMEPAD")
    assert(m.focus=="asset2" and P.order[2]==1)
    input("LIST_PAGE_START_GAMEPAD")
    assert(m.focus=="asset1" and P.order[1]==1)
    input("BACK") input("BACK") input("BACK")
    assert(m.page=="home" and opened==closed)
    loan.items=saved
    P:receive(original)
    sys.getVehicleByUniqueId,NetworkUtil,getIsOverlayReady,Overlay.new=lookup,network,ready,new
    print("PASS: trigger navigation, local and remote images, five-row reuse, fallbacks and cleanup")
end
