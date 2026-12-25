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
local scans=0
g_storeManager={getItems=function() scans=scans+1 return items end,
    getCategoryByName=function(_,name)return {name=name,title=name} end,
    getIsItemUnlocked=function(_,it) return not it.locked end}
local index=E:catalog()
assert(#index.order==96 and #index.models==96 and scans==1)
local seed=42073
local state=M.prepare({seed=seed,origin=seed,serial=0,version=1,groups={}})
M.advance(state,index,0)
local payload=E.snapshot(state,index)
assert(#payload>12288)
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
    if r.offer then assert(r.price<r.base and r.remaining>=1 and r.remaining<=2) else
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
        assert(#M.noteLines(r)==3 and #table.concat(M.noteLines(r)," ")>10)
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
        assert(#lots>=1 and #lots<=20)
        total=total+1
        if #lots>=5 and #lots<=10 then typical=typical+1 end
    end
    for _,lots in pairs(recovered.groups) do
        for _,lot in ipairs(lots) do
            assert(lot.expires>month)
            kept[lot.id]=nil
        end
    end
    assert(not next(kept))
end
assert(typical/total>.6)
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
local target={calls=0,receive=function(self,rows,err) self.rows,self.err=rows,err self.calls=self.calls+1 end}
core.sessions[remote]={token=712}
LFSORuntime.core=core
E.token,E.target=7,target
LFSORuntime:dispatch(remote,"7|market|")
assert(#remote.packets>1)
local packets=#remote.packets
LFSORuntime:dispatch(remote,"7|market|")
assert(#remote.packets==packets)
receive()
assert(target.calls==1 and #target.rows==#all and core.sessions[remote].token==712)
for i,r in ipairs(target.rows) do assert(r.id==all[i].id and r.price==all[i].price) end
E.token=8
LFSORuntime:dispatch(remote,"8|market|0")
assert(#remote.packets==1)
receive()
assert(target.calls==2)
LFSORuntime:dispatch(remote,"7|marketclose|")
E:advance(state,1)
receive()
assert(target.calls==3 and E.cache.month==1)
LFSORuntime:dispatch(remote,"8|marketclose|")
E:advance(state,2)
assert(#remote.packets==0)
E:receive({market=7,error="Expired"})
assert(target.calls==3)
E:receive({market=8,signature=-1,month=2})
assert(target.err and not target.rows)
E:stop()
print("PASS: paged remote snapshots, cache, month refresh, stale close, mismatched catalog and finance isolation")

-- Native tab, callbacks, input, hit testing and cleanup.
g_inputBinding={registerActionEvent=noop,removeActionEventsByTarget=noop}
InputAction={}
RenderText={ALIGN_LEFT=1,ALIGN_RIGHT=2}
MessageType={}
local fixture=dofile("tests/menu.lua")
local active,loads,metrics=0,0,0
function Overlay.new(file)
    active,loads=active+1,loads+1
    assert(active<=7)
    local o={overlayId=loads,setUVs=noop,setDimension=noop,setPosition=noop,setColor=noop,render=noop}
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
assert(bought==1 and m.opened and #m.filtered>=6 and active==7 and not menu.buttonsPanel.visible,
    "The pageUsedSale frame must open the market and suppress native purchase")
assert(#log==5 and log[3]:find("Detected pageUsedSale by frame") and log[4]:find("listings") and log[5]:find("draw complete"))
assert(used.draw~=noop and E.target==m and commands==1)
local seen=0
for id,_ in pairs(m.ui.byId) do if id:match("^lot") then seen=seen+1 end end
assert(seen==6 and m.ui.byId.message and #m.messages==2)
local before,measure=loads,metrics
for i=1,100 do menu:update() menu:draw() end
assert(loads==before and metrics==measure and scans==2 and commands==1 and #log==5)
local function input(name,value) return menu:inputEvent(InputAction["MENU_"..name],value or 1,false) end
assert(input("AXIS_LEFT_RIGHT",1) and m.index==2)
assert(input("AXIS_UP_DOWN",-1) and m.index==5)
input("AXIS_UP_DOWN",-1)
assert(m.index==8 and m.first==4 and active==7)
input("ACCEPT")
assert(m.modal=="configuration")
menu:draw()
input("BACK")
assert(not m.modal and back==0)
for i,r in ipairs(m.filtered) do if #r.records>5 then V.select(m,i) break end end
m:refresh()
input("ACTIVATE")
assert(m.modal=="records")
menu:draw()
input("AXIS_UP_DOWN",-1)
assert(m.offset==2)
input("BACK")
local was=m.index
m.analog=true
input("AXIS_UP_DOWN",1)
m.analog=nil
assert(m.focus~="grid" and m.index==was)
m.focus="category"
input("AXIS_LEFT_RIGHT",1)
assert(m.category and #m.filtered>=1)
for _,r in ipairs(m.filtered) do assert(r.category==m.category) end
local f=m.ui.byId.category
local area=LFSOMenu.viewport(m)
local x=area.absPosition[1]+(f.x+4)*area.absSize[1]/1380
local y=1-(f.y+10)/760
menu:mouseEvent(x,y,true,false,Input.MOUSE_BUTTON_LEFT,false)
menu:mouseEvent(x,y,false,true,Input.MOUSE_BUTTON_LEFT,false)
assert(m.category==nil)
m.focus="sort"
input("AXIS_LEFT_RIGHT",1)
assert(m.filtered[1].price>=m.filtered[#m.filtered].price)
fixture.gamepad=true
menu:update()
menu:draw()
input("LIST_PAGE_NEXT")
input("LIST_PAGE_NEXT")
assert(m.offer and #m.filtered==8)
for _,r in ipairs(m.filtered) do assert(r.remaining==1 or r.remaining==2) end
menu:draw()
menu:inputReleaseEvent(InputAction.MENU_LIST_PAGE_NEXT)
input("LIST_PAGE_NEXT")
assert(not m.offer)
for _,aspect in ipairs({4/3,16/9,21/9,32/9}) do
    g_screenAspectRatio=aspect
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
input("BACK")
assert(back==1)
menu.currentPage=other
menu:update()
menu:draw()
assert(active==0 and not m.opened and menu.buttonsPanel.visible)
assert(not E.target and used.draw==noop and commands==2)
menu.currentPage=used
menu:update()
menu:draw()
assert(m.opened and #log==5 and commands==3)
-- Rebind without changing currentPage. The old frame must immediately
-- return to the native shop, even if its ID still looks correct.
used.id="pageUsedSale"
local replacement={draw=noop}
menu.pageUsedSale=replacement
menu:update()
assert(not m.opened and used.draw==noop and active==0 and not E.target)
menu.currentPage=replacement
menu:update()
assert(m.opened and replacement.draw~=noop and active==7)
menu:onClose()
S.uninstall()
assert(active==0 and menu.draw==original and used.draw==noop and replacement.draw==noop and #log==5)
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
assert(S.instance.opened and active==7)
S.uninstall()
assert(not E.target and active==0)
LFSORuntime.send,print=send,write
E:stop()
print("PASS: used sale frame, late binding, replacement, unrelated pages, bounded diagnostics and idle requests")
print("PASS: store routing, six visible images, input, filters, records, cache, aspect ratios and teardown")
