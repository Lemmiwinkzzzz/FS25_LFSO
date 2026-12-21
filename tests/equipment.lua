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
            getImageFilename=function() return "icon-"..id..".dds" end}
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
        function image:setPosition(x,y) self.x,self.y=x,y end
        function image:setDimension(w,h) self.w,self.h=w,h end
        function image:render()
            assert(not self.deleted and self.x>0 and self.y>0)
            assert(math.abs(self.w*(g_screenAspectRatio or 16/9)-self.h)<1e-8)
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
    input("LIST_PAGE_NEXT")
    assert(m.page=="loans")
    input("LIST_PAGE_END_GAMEPAD")
    assert(m.page=="credit")
    input("LIST_PAGE_NEXT")
    assert(m.page=="credit")
    input("LIST_PAGE_START_GAMEPAD")
    assert(m.page=="loans")
    input("LIST_PAGE_PREV")
    assert(m.page=="home")
    fixture.gamepad=false
    input("PAGE_NEXT")
    assert(m.page=="loans")
    input("PAGE_PREV")
    assert(m.page=="home")
    fixture.gamepad=true
    local seq=LFSORuntime.core.sequence
    click("equipmentLink")
    assert(opened==5 and reads==5 and drawn==0)
    available=true
    for _,ratio in ipairs({16/9,16/10,3440/1440}) do
        g_screenAspectRatio=ratio
        draw()
    end
    g_screenAspectRatio=nil
    assert(drawn==15)
    input("BACK")
    assert(closed==5 and not m.photos)
    input("CANCEL")
    input("ACTIVATE")
    prompts()
    assert(m.page=="collateral" and opened==10)
    for i=1,120 do draw() end
    assert(opened==10 and reads==10 and drawn==620)
    local img=m.photos[items[1]]
    assert(img.file=="icon-301.dds")
    input("ACCEPT")
    assert(m.ui.photos[items[1]].color==C.selected)
    assert(not g_inGameMenu:inputEvent(InputAction.MENU_PAGE_NEXT,1,false))
    input("LIST_PAGE_NEXT",0)
    assert(m.focus=="asset1")
    input("LIST_PAGE_NEXT")
    assert(m.focus=="asset2" and P.order[2]==1 and P.selected[1]==1)
    assert(m.ui.photos[items[1]].image==img and opened==10)
    input("LIST_PAGE_PREV")
    assert(m.focus=="asset1" and P.order[1]==1)
    for i=1,5 do input("AXIS_UP_DOWN",-1) end
    assert(m.focus=="asset6" and m.offset==2 and img.deleted)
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
    assert(m.ui.photos[items[2]].image.file=="icon-302.dds")
    input("BACK")
    -- Management of existing collateral uses the same trigger pair.
    local loan=view.loans[1]
    local saved=loan.items
    loan.items={items[1].key,items[2].key}
    click("loansLink") click("loan1") click("order")
    assert(m.page=="order")
    fixture:checkDetail(m.ui,"Sale order",432)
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
