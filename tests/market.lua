-- Store and transport fixtures use the same source order as the game.
local function noop() end
local function yes() return true end
local function no() return false end
local function loadScripts()
    g_currentModDirectory=""
    function Class(c) return {__index=c} end
    Event={new=function(mt)return setmetatable({},mt)end}
    InitEventClass=noop
    Utils={appendedFunction=function(_,b)return b end}
    Mission00,FSCareerMissionInfo={},{}
    addModEventListener=noop
    local f=assert(io.open("modDesc.xml"))
    for path in f:read("*a"):gmatch('<sourceFile filename="([^"]+)"') do dofile(path) end
    f:close()
end
loadScripts()
local C,M,E,V,S=LFSOCore,LFSOMarket,LFSOMarketExchange,LFSOMarketView,LFSOShop
StoreSpecies={VEHICLE=1,PLACEABLE=2,HANDTOOL=3}
local items={}
local function add(k,group)
    local item={categoryNames={group},categoryName=group,species=1,price=45000,showInStore=true,
        name="Model "..k,brandNameRaw=k%2==0 and "North" or "East",xmlFilename="data/vehicles/test/"..k..".xml",
        imageFilename="data/vehicles/test/"..k..".dds"}
    items[#items+1]=item
    return item
end
for i=1,96 do
    local it=add(i,"CATEGORY"..i)
    if i%2==0 then
        it.configurations={motor={{name="Standard"},{name="Large",price=5000}},
            wheel={{name="Standard"},{name="Wide",price=1500}}}
        it.configurationSets={{configurations={motor=1,wheel=1}},{configurations={motor=2,wheel=2}}}
    end
end
add(97,"BIGBAGS")
add(98,"HANDTOOLSMISC")
add(99,"EXCLUDED").locked=true
add(100,"EXCLUDED").species=2
add(101,"EXCLUDED").species=3
add(102,"EXCLUDED").showInStore=false
add(103,"EXCLUDED").price=0
add(104,"EXCLUDED").isBundleItem=true
add(105,"EXCLUDED").canBeSold=false
items[1].brandNameRaw=nil
items[2].brandNameRaw="  n/a  "
items[3].name="East Model 3"
-- Use a mix of small, medium and large categories. Keep the first model
-- of each group for the name and controller checks.
local totalModels=96
for i=1,96 do
    local size=i==1 and 1 or i==2 and 2 or i<=6 and 4 or i<=12 and 8 or 12
    for j=2,size do
        totalModels=totalModels+1
        local it=add(1000+totalModels,"CATEGORY"..i)
        it.configurations=items[2].configurations
        it.configurationSets=items[2].configurationSets
    end
end
local names={"Drivables","Loaders","More equipment"}
local types,categories,byName={},{},{}
for i,title in ipairs(names) do types[i]={name="GROUP"..i,title=title} end
for i=1,96 do
    local name="CATEGORY"..i
    local cat={name=name,title="Type "..i,type=types[i<=6 and 1 or i<=16 and 2 or 3].name,image="shop/"..name..".dds"}
    categories[i],byName[name]=cat,cat
end
local scans=0
g_storeManager={categoryTypes=types,categories=categories,getItems=function() scans=scans+1 return items end,
    getCategoryByName=function(_,name)return byName[name] or {name=name,title=name} end,
    getIsItemUnlocked=function(_,it) return not it.locked end}
local index=E:catalog()
assert(#index.order==96 and #index.models==totalModels and scans==1)
for i=1,3 do
    local model=index.byKey[items[i].xmlFilename]
    assert(model.make==(i==3 and "East" or "N/A"))
    assert(model.full==(i==3 and "East Model 3" or "Model "..i))
end
local frame={categoryTypes=types,categories={GROUP1={{id="category3"},{id="category1"},{id="category2"}}}}
local groups=LFSOCatalog.sections(index,g_storeManager,frame)
assert(#groups==3 and #groups[1].items==6 and groups[1].items[1].name=="CATEGORY3")
assert(groups[1].items[4].name=="CATEGORY4" and groups[2].items[1].image=="shop/CATEGORY7.dds")
assert(LFSOCatalog.sections(index,g_storeManager)[1].items[1].name=="CATEGORY1")
assert(index.order[1]=="CATEGORY1" and index.order[3]=="CATEGORY11")
local seed=42073
local state=M.prepare({seed=seed,origin=seed,serial=0,version=1,groups={}})
M.advance(state,index,0)
local payload=E.snapshot(state,index)
-- Reproduce a saved listing from the first version of the market.
local old=M.prepare({seed=1,origin=1,serial=1,version=1,groups={CATEGORY1={
    {key=index.groups.CATEGORY1.models[1].key,id=1,seed=42073,expires=3}}}})
assert(old.version==3 and old.groups.CATEGORY1[1].legacy)
local oldPayload=E.snapshot(old,index)
assert(E.snapshot(M.prepare(C.unpack(C.pack(old))),index)==oldPayload)
local sample={category="BEETLOADING",age=19,hours=281,use=4,note=4,reason=6,docs=3,records={},issue=1}
local styles,beet={},false
for i=1,100 do
    sample.id,sample.seller=i,nil
    local note=M.sellerNote(sample)
    assert(not note:find("transport") and M.sellerNote(sample)==note)
    if note:find("loading sugar beets") then beet=true end
    local _,sentences=note:gsub("%.[%s$]","")
    styles[sentences+1]=true
end
assert(beet and styles[1] and styles[2] and styles[3])
sample.hours,sample.docs,sample.note,sample.category=8,1,1,"CUSTOM"
for i=1,100 do
    sample.id,sample.seller=i,nil
    local note=M.sellerNote(sample)
    assert(not note:find("beets") and not note:find("Long days") and not note:find("hours on this one"))
end
assert(#payload>12288)
-- Imported used listings remain until expiry even if an earlier save
-- exceeded the new cap. New offers receive a plan on upgrade.
do
    local lots={}
    for i=1,8 do lots[i]={key=index.groups.CATEGORY1.models[1].key,id=i,seed=i,expires=2} end
    local inventory=M.prepare({version=2,seed=1,origin=1,serial=9,groups={
        CATEGORY1=lots,["@"]={{key=lots[1].key,id=9,seed=91,expires=2}}}})
    M.advance(inventory,index,1)
    assert(#inventory.groups.CATEGORY1==8 and inventory.groups["@"][1].deal==1)
    M.advance(inventory,index,2)
    assert(#inventory.groups.CATEGORY1<=1)
end
local snapshot=C.pack(state)
local recovered=M.prepare(C.unpack(snapshot))
M.advance(recovered,index,0)
assert(C.pack(recovered)==snapshot and E.snapshot(recovered,index)==payload)
local legacy={version=1,modules={finance={balance=144}}}
local finance={id="finance",prepare=function(s)return s end}
local core=C.new({}, {finance,M}, C.pack(legacy))
assert(core.data.modules.finance.balance==144 and core.data.modules.market)
assert(core:request({},"market",0,"accept").error)
assert(not pcall(C.new,{},{finance},core:save()))
assert(not pcall(C.new,{},{finance,M},C.pack({version=1,modules={}})))
local stats={premium=0,issue=0,none=0,history=0,factory=0}
local all=E.read(payload,index)
local duplicate,hasHistory
for i,r in ipairs(all) do
    assert(r.id and r.price>0 and not r.private and not r.seed)
    if r.offer then
        assert(r.price==LFSOFinance.offerPrice(r.base,r.deal) and r.remaining>=1 and r.remaining<=2)
    else
        if r.price>r.base then stats.premium=stats.premium+1 end
        if r.issue>1 then stats.issue=stats.issue+1 end
        if r.docs==1 then stats.none=stats.none+1 assert(#r.records==0) end
        if #r.records>=6 then stats.history=stats.history+1 hasHistory=i end
        if r.options.motor then
            assert(r.options.motor==r.options.wheel)
            if r.options.motor==2 then stats.factory=stats.factory+1 assert(r.base==51500) end
        end
        if i>1 and all[i-1].model==r.model then
            duplicate=true
            assert(all[i-1].id~=r.id)
        end
        local prev=r.hours
        for _,entry in ipairs(r.records) do
            assert(entry[1]<=prev and entry[1]>0 and M.work[entry[2]])
            if not r.powered then assert(M.work[entry[2]][2]=="Equipment") end
            prev=entry[1]
        end
        assert(r.hours<=r.age*8 and (r.age<12 or r.hours>=math.floor(r.age*20/12)))
        local note=M.sellerNote(r)
        assert(#note>5 and (r.hours>=200 or not note:find("Long days")))
        r.seller=nil
        assert(note==M.sellerNote(r))
    end
end
assert(duplicate and hasHistory)
for key,n in pairs(stats) do assert(n>0,key) end
local typical,total=0,0
for month=1,24 do
    local kept={}
    for name,lots in pairs(recovered.groups) do
        for _,lot in ipairs(lots) do if lot.expires>month then kept[lot.id]=true end end
    end
    M.advance(recovered,index,month)
    for _,name in ipairs(index.order) do
        local lots=recovered.groups[name]
        local size=#index.groups[name].models
        local cap=size<=2 and size or size<=5 and 3 or size<=10 and 10 or 20
        assert(#lots<=cap)
        local seen={}
        for _,lot in ipairs(lots) do
            seen[lot.key]=(seen[lot.key] or 0)+1
            assert(seen[lot.key]<=(size<=5 and 1 or size<=10 and 2 or 3))
        end
        total=total+1
        if #lots>=1 and #lots<=5 then typical=typical+1 end
    end
    for _,lots in pairs(recovered.groups) do
        for _,lot in ipairs(lots) do
            assert(lot.expires>month)
            kept[lot.id]=nil
        end
    end
    assert(not next(kept))
end
assert(typical/total>.5)
for _,case in ipairs({{1,95,5,0,0,1},{2,90,10,0,0,1},{3,70,30,0,0,1},
        {5,70,30,0,0,1},{6,45,50,5,0,2},{10,45,50,5,0,2},{11,25,60,12,3,3}}) do
    local bins={0,0,0,0}
    for n=1,100 do
        local target,cap=M.target(case[1],function(a,b) return b==100 and n or b end)
        assert(cap==case[6])
        local bin=target==0 and 1 or target<=5 and 2 or target<=10 and 3 or 4
        bins[bin]=bins[bin]+1
    end
    for j=1,4 do assert(bins[j]==case[j+1]) end
end
print("PASS: catalog, duplicate models, new offers, hidden condition, service records, turnover and save upgrade")

-- Public snapshots must not invalidate a manager's outstanding finance quote.
g_server,g_client={},{}
FarmManager={SPECTATOR_FARM_ID=0}
g_farmManager={getFarmById=function()return {getBalance=function()return 170000 end} end}
g_currentMission={getFarmId=function()return 1 end,environment={currentYear=2,currentPeriod=4,daylight={latitude=1}},
    userManager={getUserIdByConnection=function(_,p)return p.uid end}}
local remote={uid=1,packets={},getIsServer=no}
function remote:sendEvent(e)
    local stream={}
    e:writeStream(stream,self)
    self.packets[#self.packets+1]=stream
end
streamWriteString=function(s,v) assert(#v<=512) s[#s+1]=v end
streamWriteInt32=function(s,v) s[#s+1]=v end
streamReadInt32=function(s) return table.remove(s,1) end
streamReadString=streamReadInt32
local server={getIsServer=yes}
local function receive()
    g_server=nil
    for _,s in ipairs(remote.packets) do LFSOEvent.emptyNew():readStream(s,server) end
    g_server={}
    remote.packets={}
end
E:advance(state,0)
local target={calls=0,receive=function(self,rows,err,farm,score)
    self.rows,self.err,self.farm,self.score=rows,err,farm,score
    self.calls=self.calls+1
end}
local manager=true
g_farmManager.getFarmByUserId=function(_,uid)
    return {farmId=1,userIdToPlayer={[uid]={isFarmManager=manager}}}
end
core.data.modules.finance.farms={[1]={score=678}}
core.sessions[remote]={token=712}
LFSORuntime.core=core
E.token,E.target=7,target
LFSORuntime:dispatch(remote,"7|market|")
assert(#remote.packets>1)
local packets=#remote.packets
LFSORuntime:dispatch(remote,"7|market|")
assert(#remote.packets==packets)
receive()
assert(target.farm==1 and target.score==678 and E.cache.score==nil)
manager=false
assert(target.calls==1 and #target.rows==#all and core.sessions[remote].token==712)
for i,r in ipairs(target.rows) do assert(r.id==all[i].id and r.price==all[i].price) end
E.token=8
LFSORuntime:dispatch(remote,"8|market|0")
assert(#remote.packets==1)
receive()
assert(target.calls==2 and not target.farm and not target.score)
manager=true
LFSORuntime:dispatch(remote,"7|marketclose|")
E:advance(state,1)
receive()
assert(target.calls==3 and E.cache.month==1 and target.score==678)
manager=false
E:permissionsChanged()
receive()
assert(target.calls==4 and not target.score and not target.farm)
manager=true
LFSORuntime:dispatch(remote,"8|marketclose|")
E:advance(state,2)
assert(#remote.packets==0)
E:receive({market=7,error="Expired"})
assert(target.calls==4)
E:receive({market=8,signature=-1,month=2})
assert(target.err and not target.rows)
E:stop()
print("PASS: paged remote snapshots, cache, month refresh, stale close, mismatched catalog and finance isolation")

g_currentMission.missionInfo={isMultiplayer=false}
-- Native tab, callbacks, input, hit testing and cleanup.
g_inputBinding={registerActionEvent=noop,removeActionEventsByTarget=noop}
InputAction={}
RenderText={ALIGN_LEFT=1,ALIGN_RIGHT=2}
MessageType={}
local fixture=dofile("tests/menu.lua")
Input.MOUSE_BUTTON_WHEEL_UP,Input.MOUSE_BUTTON_WHEEL_DOWN=4,5
local active,loads,metrics,peak=0,0,0,0
function Overlay.new(file)
    active,loads=active+1,loads+1
    peak=math.max(active,peak)
    local o={file=file,overlayId=loads,setUVs=noop,setDimension=noop,setPosition=noop,setColor=noop,render=noop}
    function o:delete() assert(not self.deleted) self.deleted=true active=active-1 end
    return o
end
function getTextWidth(size,text) metrics=metrics+1 return #text*size*.52 end
setTextAlignment,setTextColor,renderText,drawFilledRect=noop,noop,noop,noop
g_screenAspectRatio=16/9
local stockDraw,stockInput,back,bought=0,0,0,0
-- The native frame has no obligation to expose a translated name or an ID.
local used,other={draw=noop},{id="sale",rootName="SALE"}
local menu={pageUsedSale=used,currentPage=other,isOpen=true,update=noop,onOpen=noop,onPageChange=noop,draw=function()stockDraw=stockDraw+1 end,
    onClickBack=function() back=back+1 end,inputEvent=function()stockInput=stockInput+1 end,
    onClose=noop,keyEvent=noop,mouseEvent=noop,inputReleaseEvent=noop,buyItem=function()bought=bought+1 end}
menu.buttonsPanel={visible=true,setVisible=function(self,v)self.visible=v end}
g_shopMenu=menu
menu.pageShopVehicles=frame
local rootClicks=0
local function nativeMouse() rootClicks=rootClicks+1 return true end
local root={mouseEvent=nativeMouse,target=menu}
g_gui.currentListener=root
local original=menu.draw
E:advance(state,2)
local log,write={},print
print=function(line)
    log[#log+1]=line
    write(line)
end
local send,commands=LFSORuntime.send,0
LFSORuntime.send=function(...)
    commands=commands+1
    return send(...)
end
S.install()
S.install()
local m=S.instance
menu:onOpen()
menu:update()
menu:draw()
menu:buyItem()
assert(not m.opened and bought==1 and not E.target and active==0,"An unrelated sale page must stay native")
assert(commands==0 and #log==2 and log[1]:find("callbacks installed") and log[2]:find("id=sale"))
menu.currentPage=used
menu:onPageChange()
menu:draw()
menu:buyItem()
assert(bought==1 and m.opened and V.browsing(m) and active==17 and not menu.buttonsPanel.visible,
    "The pageUsedSale frame must open the category screen and suppress native purchase")
assert(#log==5 and log[3]:find("Detected pageUsedSale by frame") and log[4]:find("listings") and log[5]:find("draw complete"))
assert(used.draw~=noop and E.target==m and commands==1)
local function input(name,value) return menu:inputEvent(InputAction["MENU_"..name],value or 1,false) end
local function hit(field,from)
    local area=LFSOMenu.viewport(m)
    return area.absPosition[1]+(field.x+field.w*(from or .5))*area.absSize[1]/1380,1-(field.y+field.h/2)/760
end
local function click(x,y,listener)
    listener=listener or root
    assert(listener:mouseEvent(x,y,true,false,Input.MOUSE_BUTTON_LEFT,false))
    assert(listener:mouseEvent(x,y,false,true,Input.MOUSE_BUTTON_LEFT,false))
end
local function footer(cmd)
    menu:draw()
    for _,p in ipairs(m.ui.prompts) do
        if p.command==cmd then return click(p.x+p.width/2,m.ui.prompts.center) end
    end
    error("Missing footer action "..cmd)
end
local function idle()
    menu:draw()
    local before,measure=loads,metrics
    for i=1,100 do menu:update() menu:draw() end
    assert(loads==before and metrics==measure and scans==2 and commands==1 and #log==5)
end
local function quote()
    for _,d in ipairs(m.ui.draws) do
        if d.paragraph then
            assert(d.text:match("^“.*”$") and d.block and table.concat(d.block," ")==d.text)
            assert(#d.block*d.pitch<=d.h*m.ui.height)
            return
        end
    end
    error("Missing seller note")
end
idle()
do
    local empty=false
    for i,row in ipairs(m.categoryRows) do
        for j,cat in ipairs(row.items) do
            if not m.byCategory[cat.name] then
                V.locate(m,i,j)
                m:refresh()
                menu:draw()
                click(hit(m.ui.byId[V.cardId(i,j)]))
                input("ACCEPT")
                assert(V.browsing(m) and not m.category and #m.filtered==0)
                empty=true
                break
            end
        end
        if empty then break end
    end
    assert(empty)
    V.locate(m,1,1)
    m:refresh()
end
assert(#m.categoryRows[1].items==6 and m.categoryRows[1].title=="Drivables")
assert(m.categoryRows[2].title=="Loaders" and m.categoryRows[2].first and not m.categoryRows[3].first)
assert(m.ui.byId.category3_4 and not m.ui.byId.category3_5 and not m.ui.byId.lot1)
assert(m.photos[m.catalog.groups.CATEGORY3].file=="shop/CATEGORY3.dds")
local x,y=hit(m.ui.byId.category1_2)
root:mouseEvent(x,y,false,false,nil)
assert(m.hover=="category1_2" and m.column==1)
root:mouseEvent(x,y,true,false,1)
root:mouseEvent(.01,y,false,true,1)
assert(V.browsing(m) and rootClicks==1 and not m.pressed)
click(x,y)
if m.byCategory.CATEGORY1 then
    assert(m.category=="CATEGORY1" and m.brands[2].title=="N/A" and not m.ui.byId.category)
    menu:draw()
    quote()
    footer("back")
else
    assert(V.browsing(m) and not m.category)
end
assert(m.column==2 and V.browsing(m))
click(hit(m.ui.byId.tab2))
assert(m.offer and #m.filtered==8)
click(hit(m.ui.byId.tab1))
assert(V.browsing(m) and m.column==2)
m.analog=true
input("AXIS_UP_DOWN",-1)
assert(m.row==2)
input("AXIS_UP_DOWN",-1)
assert(m.row==4)
input("AXIS_UP_DOWN",1)
input("AXIS_UP_DOWN",1)
m.analog=nil
assert(m.row==1 and m.top==1)
for i=1,4 do input("AXIS_LEFT_RIGHT",1) end
input("AXIS_UP_DOWN",-1)
assert(m.column==6 and m.row==2)
input("AXIS_UP_DOWN",-1)
assert(m.column==4 and m.row==3)
input("AXIS_UP_DOWN",-1)
assert(m.top==2 and m.row==4)
input("ACCEPT")
if m.byCategory.CATEGORY20 then
    assert(m.category=="CATEGORY20")
    input("BACK")
else assert(not m.category) end
assert(m.row==4 and m.column==4 and m.top==2)
root:mouseEvent(x,y,true,false,5)
assert(m.top==3)
root:mouseEvent(x,y,true,false,4)
assert(m.top==2)
click(hit(m.ui.byId.track))
assert(m.top>2 and m.row==m.top)
menu:keyEvent(0,Input.KEY_tab,0,true,false)
local chosen,record
for i,line in ipairs(m.categoryRows) do
    for j,cat in ipairs(line.items) do
        local lots=m.byCategory[cat.name]
        if lots and #lots>=9 then
            for _,r in ipairs(lots) do
                if #r.records>5 then chosen,record={i,j},r.id break end
            end
        end
        if chosen then break end
    end
    if chosen then break end
end
assert(chosen)
V.locate(m,chosen[1],chosen[2])
m:refresh()
footer("press")
assert(m.category and #m.filtered>=9 and active==7 and not m.ui.byId.category)
for _,r in ipairs(m.filtered) do assert(r.category==m.category) end
assert(m.ui.byId.message and #m.messages==2 and m.ui.byId.sort and m.ui.byId.brand)
idle()
quote()
assert(input("AXIS_LEFT_RIGHT",1) and m.index==2)
assert(input("AXIS_UP_DOWN",-1) and m.index==5)
input("AXIS_UP_DOWN",-1)
assert(m.index==8 and m.first==4 and active==7)
input("ACCEPT")
assert(m.modal=="configuration")
menu:draw()
input("BACK")
assert(not m.modal and back==0)
for i,r in ipairs(m.filtered) do if r.id==record then V.select(m,i) break end end
m:refresh()
assert(not m.ui.byId.history)
click(hit({x=881,y=351,w=479,h=163}))
assert(not m.modal)
footer("secondary")
assert(m.modal=="records")
menu:draw()
input("AXIS_UP_DOWN",-1)
assert(m.offset==2)
footer("back")
assert(not m.modal)
click(hit(m.ui.byId.sort,.85))
assert(m.filtered[1].price>=m.filtered[#m.filtered].price)
click(hit(m.ui.byId.brand,.85))
assert(m.brand)
click(hit(m.ui.byId.brand,.15))
assert(not m.brand)
fixture.gamepad=true
menu:update()
m.focus="grid"
local locks=0
FocusManager.lockFocusInput=function() locks=locks+1 end
g_time=100
input("AXIS_UP_DOWN",-1)
assert(m.index==4)
input("AXIS_UP_DOWN",-1)
assert(m.index==4)
m.analog=true
input("AXIS_UP_DOWN",1)
assert(m.index==4 and m.focus=="brand" and locks==0)
input("AXIS_LEFT_RIGHT",1)
assert(m.focus=="sort")
input("AXIS_UP_DOWN",-1)
assert(m.focus=="grid")
m.analog=false
g_time=345
input("AXIS_UP_DOWN",-1)
assert(m.index==7)
menu:inputReleaseEvent(InputAction.MENU_AXIS_UP_DOWN)
input("AXIS_UP_DOWN",1)
assert(m.index==4)
m.analog=nil
input("LIST_PAGE_NEXT")
input("LIST_PAGE_NEXT")
assert(m.offer and #m.filtered==8)
local plansSeen,changed={},{}
assert(m.score==678)
for i,r in ipairs(m.filtered) do
    assert(r.remaining==1 or r.remaining==2)
    plansSeen[r.deal]=true
    V.select(m,i)
    m:refresh()
    menu:draw()
    local expectedRate=r.deal==2 and 4 or 6
    local scoreShown,rateShown=false,false
    for _,d in ipairs(m.ui.draws) do
        if d.text=="678 / 850" then scoreShown=true end
        if d.text==expectedRate.."%" then rateShown=true end
    end
    assert(scoreShown and rateShown)
    input("ACCEPT")
    menu:draw()
    assert(m.modal=="configuration")
    if r.deal==3 then
        assert(not m.ui.byId.option1)
        m:changeOption(1,1)
        assert(not m.previews[r])
    elseif r.options.motor then
        local original=r.options.motor
        assert(m.ui.byId.option1)
        m:handle("axis",1,0)
        local choice=assert(m.previews[r])
        assert(choice.options.motor~=original and choice.options.motor==choice.options.wheel)
        assert(r.options.motor==original and r.base~=choice.base)
        assert(choice.price==LFSOFinance.offerPrice(choice.base,r.deal))
        changed[r.deal]=true
        m:handle("axis",-1,0)
        assert(m.previews[r].price==r.price)
    end
    input("BACK")
end
assert(plansSeen[1] and plansSeen[2] and plansSeen[3] and changed[1] and changed[2])
assert(commands==1 and bought==1)
menu:draw()
menu:inputReleaseEvent(InputAction.MENU_LIST_PAGE_NEXT)
input("LIST_PAGE_NEXT")
assert(not m.offer and V.browsing(m))
fixture.gamepad=false
menu:update()
input("ACCEPT")
assert(m.category)
for _,aspect in ipairs({4/3,16/9,21/9,32/9}) do
    g_screenAspectRatio=aspect
    menu:draw()
    quote()
    x,y=hit(m.ui.byId.lot2)
    local was=m.index
    root:mouseEvent(x,y,false,false,nil)
    assert(m.hover=="lot2" and m.index==was)
    root:mouseEvent(x,y,true,false,1)
    local x3,y3=hit(m.ui.byId.lot3)
    root:mouseEvent(x3,y3,false,true,1)
    assert(m.index==was and not m.modal)
    click(x,y)
    assert(m.index==2 and not m.modal)
    x,y=hit(m.ui.byId.lot3)
    click(x,y,menu)
    assert(m.index==3 and not m.modal)
    click(x,y)
    assert(m.modal=="configuration")
    footer("back")
    assert(not m.modal)
    menu:draw()
    for _,d in ipairs(m.ui.draws) do
        if d==m.ui.draws[1] then assert(d.x==0 and d.y==0 and d.w==1380 and d.h==760)
        else assert(d.x>=0 and d.x+d.w<=1380 and d.y>=0 and d.y+(d.h or d.size)<=715) end
    end
end
-- A month boundary can remove the selected listing while a dialog is open.
m.focus="grid"
m.sort=1
V.filter(m)
for i,r in ipairs(m.filtered) do if #r.records>0 then V.select(m,i) break end end
m:refresh()
input("ACTIVATE")
assert(m.modal=="records")
local selectedId=m.filtered[m.index].id
for month=3,6 do
    E:advance(state,month)
    menu:draw()
    if m.modal then assert(m.filtered[m.index].id==selectedId) end
end
assert(not m.modal)
for _,r in ipairs(m.filtered) do assert(r.id~=selectedId) end
if not V.browsing(m) then input("BACK") end
assert(back==0 and V.browsing(m))
-- Handle a catalog mismatch without exposing stale categories or listings.
m:receive(nil,"Equipment catalogs differ. Check the installed content.")
assert(#m.categoryRows==0 and #m.filtered==0 and m.msg==1 and #m.messages==2)
input("AXIS_LEFT_RIGHT",1)
assert(m.msg==2)
m:receive(E.cache.rows)
assert(m.ui.byId.category1_1 and m.focus=="grid" and m.msg==1)
assert(#log==7 and log[6]:find("catalogs differ") and log[7]:find("listings"))
input("BACK")
assert(back==1 and peak<=19 and rootClicks==1)
menu.currentPage=other
menu:update()
menu:draw()
assert(active==0 and not m.opened and menu.buttonsPanel.visible and root.mouseEvent==nativeMouse)
assert(not E.target and used.draw==noop and commands==2)
menu.currentPage=used
menu:update()
menu:draw()
assert(m.opened and #log==7 and commands==3)
-- Rebind without changing currentPage. The old frame must immediately
-- return to the native shop, even if its ID still looks correct.
used.id="pageUsedSale"
local replacement={draw=noop}
menu.pageUsedSale=replacement
menu:update()
assert(not m.opened and used.draw==noop and active==0 and not E.target)
menu.currentPage=replacement
menu:update()
assert(m.opened and replacement.draw~=noop and active==17)
menu:onClose()
S.uninstall()
assert(active==0 and menu.draw==original and used.draw==noop and replacement.draw==noop and #log==7)
-- A missing frame reference must never hijack arbitrary sales or a closed shop.
menu.pageUsedSale,menu.currentPage,menu.isOpen=nil,other,false
S.install()
menu:update()
menu.currentPage=nil
menu:update()
menu.currentPage=used
menu:update()
assert(not S.instance.opened)
menu.isOpen=true
menu.currentPage=other
menu:onOpen()
assert(not S.instance.opened)
menu.currentPage=used
menu:onPageChange()
assert(S.instance.opened and log[#log-1]:find("by control ID"))
S.uninstall()
assert(not E.target and active==0 and menu.onOpen==noop and menu.onPageChange==noop)
-- The shop can register its frame after startup. No page change is required.
used.id=nil
S.install()
menu:update()
assert(not S.instance.opened)
menu.pageUsedSale=used
menu:update()
assert(S.instance.opened and active==17)
S.uninstall()
assert(not E.target and active==0)
LFSORuntime.send,print=send,write
E:stop()
print("PASS: used sale frame, late binding, replacement, unrelated pages, bounded diagnostics and idle requests")
print("PASS: grouped categories, mouse selection, controller handoff, seller notes, filters, records, idle draw and teardown")
print("PASS: weighted stock, empty categories, discount plans, private rates and configuration restrictions")
