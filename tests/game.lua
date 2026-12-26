-- Small in-memory engine boundary. Run the shipped scripts in descriptor order.
local function noop() end
local function yes() return true end
local function no() return false end
local files,events = {},{}
local function xml(path)
    local x={data={}}
    function x:setString(key,value) self.data[key]=value end
    function x:getString(key) return self.data[key] end
    function x:save() files[path]=self.data end
    function x:delete() end
    return x
end
function fileExists(path) return files[path]~=nil end
XMLFile = {create=function(_,path) return xml(path) end,
           load=function(_,path) local x=xml(path) x.data=files[path] return x end}
function Class(c) return {__index=c} end
function InitEventClass() end
Event={new=function(mt) return setmetatable({},mt) end}
function streamWriteString(s,v) s[#s+1]=v end
function streamReadString(s) return table.remove(s,1) end
streamWriteInt32,streamReadInt32=streamWriteString,streamReadString
Utils = {}
function Utils.appendedFunction(a,b) return function(...) a(...) b(...) end end
function Utils.overwrittenFunction(a,b) return function(o,...) return b(o,a,...) end end
local listener
function addModEventListener(x) listener=x end
Mission00={onStartMission=noop}
FSCareerMissionInfo={saveToXMLFile=noop}
ChangeLoanEvent={run=function() error("Standard loan processing") end}
SellVehicleEvent={run=function(e) e.executed=true end}
MessageType={PERIOD_CHANGED=1,FARM_CREATED=2,FARM_DELETED=3}
g_messageCenter={subscribe=function(_,k,f,v) events[k]=function(...) f(v,...) end end,
                 unsubscribeAll=function() events={} end}
InputAction={}
for _,v in ipairs({"OPEN","UP","DOWN","LEFT","RIGHT","SELECT","BACK"}) do InputAction["LFSO_"..v]=v end
g_inputBinding={registerActionEvent=function(_,k) return true,k end,
    setActionEventTextVisibility=noop,setActionEventActive=noop,removeActionEventsByTarget=noop}
RenderText={ALIGN_LEFT=1,ALIGN_RIGHT=2}
drawFilledRect,setTextColor,setTextAlignment,renderText=noop,noop,noop,noop
function getTextWidth(size,s) return size*#s/2 end
local farms={}
local function add(id,debt)
    farms[id]={farmId=id,loan=debt,cash=100000,getBalance=function(self) return self.cash end,
        userIdToPlayer={[id]={isFarmManager=true}}}
end
add(1,100000)
add(2,0)
FarmManager={SPECTATOR_FARM_ID=0}
Farm={PERMISSION={MANAGE_RIGHTS=1}}
MoneyType={LOAN=1}
VehiclePropertyState={LEASED=2,OWNED=1}
g_farmManager={getFarms=function() return farms end,getFarmById=function(_,id) return farms[id] end,
               getFarmByUserId=function(_,uid) return farms[uid] end}
g_farmlandManager={getFarmlands=function() return {{id=2,price=10000}} end,getFarmlandOwner=function() return 2 end}
local info={isValid=false,savegameDirectory="test",isMultiplayer=true}
local vehicles={}
local function vehicle(key,id)
    local v={propertyState=1,getOwnerFarmId=function() return id end,getUniqueId=function() return key end,
      getName=function() return "Tool" end,getCanBeSold=yes,getSellPrice=function() return 100000 end,
      getIsInUse=no,getIsAIActive=no,delete=function(self,immediate) self.markedForDeletion=true self.isDeleted=immediate end}
    vehicles[#vehicles+1]=v
    return v
end
local tractor=vehicle("tractor",1)
local plow=vehicle("plow",2)
local building={getOwnerFarmId=function() return 2 end,getMonetaryValue=function() return 40000 end}
g_currentMission={missionInfo=info,environment={currentPeriod=12},getFarmId=function() return 1 end,
    userManager={getUserIdByConnection=function(_,p) return p.uid end},
    vehicleSystem={vehicles=vehicles},placeableSystem={placeables={building,building}},
    getHasPlayerPermission=yes,removeLeasedItem=noop,addOwnedItem=noop,
    addMoney=function(_,value,id) farms[id].cash=farms[id].cash+value end}
g_server,g_client={},{}
g_currentModDirectory=""
local xmlSource=assert(io.open("modDesc.xml"))
for path in xmlSource:read("*a"):gmatch('<sourceFile filename="([^"]+)"') do dofile(path) end
xmlSource:close()
local R,G,P,C=LFSORuntime,LFSOFarm,LFSOPanel,LFSOCore
local function start()
    listener:loadMap()
    Mission00:onStartMission()
    assert(R.core and not R.core.failed)
    return R.core.data.modules.finance.farms
end
-- Vehicle names are display data. Keep the permanent equipment key unchanged.
do
    local v={getName=function() return "3650" end}
    assert(G:equipmentName(v,"key")=="3650")
    v.getFullName=function() return "Farm Brand 3650" end
    assert(G:equipmentName(v,"key")=="Farm Brand 3650")
    v.getName=function() return "Farm Brand 3650" end
    v.getFullName=function(self) return "FARM BRAND "..self:getName() end
    assert(G:equipmentName(v,"key")=="Farm Brand 3650")
    v.getFullName=function() error("Missing brand") end
    assert(G:equipmentName(v,"key")=="Farm Brand 3650")
    v.getName=function() return "" end
    assert(G:equipmentName(v,"key")=="key")
end
-- Load a real market record alongside finance through the mission callbacks.
local product={xmlFilename="data/vehicles/test/tool.xml",species=1,categoryName="PLOWS",
    name="Plow",price=4000,showInStore=true}
StoreSpecies={VEHICLE=1}
g_storeManager={
    getItems=function() return {product} end,
    getCategoryByName=function(_,k) return {name=k,title="Plows"} end,
    getIsItemUnlocked=yes
}
g_shopMenu={draw=noop,inputEvent=noop,onClose=noop,update=noop}
local menuFixture=dofile("tests/menu.lua")
local data=start()
assert(LFSOShop.instance and LFSOMarketExchange.month==0)
assert(#R.core.data.modules.market.groups.PLOWS<=1)
menuFixture:verify()
dofile("tests/review.lua")(menuFixture,farms,vehicle,vehicles,tractor)
assert(farms[1].loan==0 and farms[1].cash==100000 and data[1].score==596 and data[2].score==655)
assert(G:assets(2)==15000000 and not G:inventory(1).plow)
ChangeLoanEvent:run()
local function action(k) P:action(k) listener:draw() end
action("OPEN")
assert(P.visible and #P.data.loans==1)
local field,measure=P.fieldUI,getTextWidth
assert(field and field.index==P.index)
getTextWidth=function() error("Idle field shortcut repeated text measurements") end
listener:draw()
assert(P.fieldUI==field)
getTextWidth=measure
action("SELECT")
assert(P.fieldUI~=field)
action("UP")
assert(P.rows[P.index].op=="message" and P.rows[P.index].b=="1 / 2")
do
    local draft,selection=P.rows,P.selected
    action("RIGHT")
    assert(P.note==P.context.new[2] and P.rows[P.index].b=="2 / 2")
    action("LEFT")
    assert(P.rows==draft and P.selected==selection and P.note==P.text.select)
end
action("UP")
assert(P.rows[P.index].op=="item")
action("SELECT")
action("UP")
action("SELECT")
assert(P.offer.amount==1000000)
action("SELECT")
assert(#P.data.loans==2 and farms[1].cash==110000)
local sale={vehicle=tractor}
SellVehicleEvent.run(sale)
assert(not sale.executed)
sale.vehicle=plow
SellVehicleEvent.run(sale)
assert(sale.executed)
local remote={uid=2,getIsServer=no}
local host={getIsServer=yes}
function remote:sendEvent(e)
    local wire={}
    e:writeStream(wire,self)
    local back=LFSOEvent.emptyNew()
    function back:run(conn) assert(conn:getIsServer()) remote.reply=C.unpack(self.payload) end
    back:readStream(wire,host)
end
local function transmit(cmd)
    local wire={}
    LFSOEvent.new(cmd):writeStream(wire,host)
    LFSOEvent.emptyNew():readStream(wire,remote)
    return remote.reply
end
local view=transmit("0|view|")
assert(view.farm==2 and view.items[1].key=="plow" and #view.loans==0)
local credit=transmit(view.token.."|report|")
assert(credit.farm==2 and credit.credit.snapshot.history==50 and credit.credit.snapshot.debt==0)
assert(not credit.items and not credit.loans and not LFSOCommands.decode("0|report|1"))
local q=transmit(credit.token.."|quote|cash,7500000,0,36,3|1")
assert(q.offer.cap==8000000)
farms[2].userIdToPlayer[2].isFarmManager=false
assert(transmit(q.token.."|accept|").error and farms[2].cash==100000)
farms[2].userIdToPlayer[2].isFarmManager=true
view=transmit("0|view|")
q=transmit(view.token.."|quote|cash,7500000,0,36,3|1")
local accepted=transmit(q.token.."|accept|")
assert(#accepted.loans==1 and farms[2].cash==175000)
assert(transmit(q.token.."|accept|").error and farms[2].cash==175000)
assert(transmit(accepted.token.."|pay|1,1000").loans[1].amount==7499000)
assert(transmit(accepted.token.."|pay|1,1000").error and farms[2].cash==174990)
assert(transmit("0|pay|1,-100").error)
assert(transmit("0|quote|land,90000,0,36,1|5").error)
local _,op,request = LFSOCommands.decode("9|quote|land,90000,90000,240,12|1,2")
assert(op=="quote" and request.term==240 and request.indices[2]==2)
assert(not LFSOCommands.decode("9|quote|land,90000,90000,1000,12|1,2"))
assert(not LFSOCommands.decode("9|refinance|1,60,1|1,,2"))
assert(not LFSOCommands.decode("9|order|1|1,"))
local _,cmd,rf=LFSOCommands.decode("23|refinance|1,120,3|2,1")
assert(cmd=="refinance" and rf.id==1 and rf.term==120 and rf.step==3 and rf.indices[1]==2)
local quoteView=transmit("0|view|")
local badPurchase=transmit(quoteView.token.."|quote|land,90000,90000,240,12|1")
assert(not badPurchase.offer and farms[2].cash==174990)
local old=farms[1].cash
g_currentMission.environment.currentPeriod=1
events[1]()
local now=farms[1].cash
assert(now<old and farms[2].cash==174990 and P.data.cash==math.floor(now*100+0.5))
events[1]()
assert(farms[1].cash==now)
add(3,0)
events[2](3)
assert(data[3])
events[3](3)
farms[3]=nil
assert(not data[3])
FSCareerMissionInfo.saveToXMLFile(info)
local saved=R.core:save()
assert(LFSOMarketExchange.month==1)
local listings=LFSOMarketExchange.snapshot(R.core.data.modules.market,LFSOMarketExchange:catalog())
listener:deleteMap()
assert(not LFSOShop.instance and g_shopMenu.draw==noop and not LFSOMarketExchange.index)
g_client=nil
info.isValid=true
data=start()
assert(not P.events and R.core:save()==saved and farms[1].cash==now)
assert(not LFSOShop.instance and LFSOMarketExchange.month==1)
assert(LFSOMarketExchange.snapshot(R.core.data.modules.market,LFSOMarketExchange:catalog())==listings)
assert(data[1].pledged.tractor and data[2].pledged.plow)
assert(transmit("0|view|").farm==2)
listener:deleteMap()
files["test/lfso.xml"]["lfso#records"]="bad"
assert(not pcall(LFSOStorage.load,info))
files={}
farms[1].loan=50000
tractor.propertyState=2
data=start()
assert(tractor.propertyState==1 and farms[1].loan==0 and #data[1].loans==0)
assert(farms[1].cash==now and data[1].score==655)
tractor.spec_livestockTrailer={}
assert(not G:inventory(1).tractor)
tractor.spec_livestockTrailer=nil
tractor.getFillUnits=function() return {{}} end
tractor.getFillUnitFillLevel=function() return 250 end
tractor.getFillUnitFillType=function() return 1 end
FillType={DIESEL=1}
local item=G:inventory(1).tractor
assert(not G:recover(2,item,"tractor"))
assert(not G:recover(1,item,"other"))
tractor.isResetInProgress=true
assert(not G:recover(1,item,"tractor"))
tractor.isResetInProgress=false
tractor.getIsInUse=yes
tractor.getIsAIActive=yes
tractor.getAttachedImplements=function() return {plow} end
assert(G:recover(1,item,"tractor")==10000000 and not G:inventory(1).tractor)
assert(not G:recover(1,item,"tractor") and not plow.isDeleted)
-- Drive the recovery path through the authoritative month callback.
local function collateral(key)
    local v=vehicle(key,2)
    v.getIsInUse=yes
    v.getIsAIActive=yes
    v.getAttachedImplements=function() return {plow} end
    v.getFillUnits=function() return {{}} end
    v.getFillUnitFillLevel=function() return 1000 end
    return v
end
local tool=collateral("tool")
local loanFarm=data[2]
local F=LFSOFinance
local req={kind="cash",amount=5000000,cost=0,term=60,step=1,items={"tool","plow"}}
local loan=assert(F.accept(loanFarm,assert(F.quote(loanFarm,req,G:inventory(2))),G:inventory(2),0))
farms[2].cash=0
local function nextMonth()
    g_currentMission.environment.currentPeriod=g_currentMission.environment.currentPeriod%12+1
    events[1]()
    assert(not R.core.failed)
end
for i=1,4 do nextMonth() end
assert(not tool.isDeleted and loan.state=="settling")
local frozen=F.balance(loan)
view=transmit("0|view|")
assert(view.loans[1].deadline==view.month+1)
-- Verify the primary default message and local cycling on a simulated client.
assert(P.reply("Invalid selection")==P.reply("Invalid item"))
assert(P.reply("Request expired")==P.reply("Offer expired"))
assert(P.reply("Farm access changed")=="Farm access changed")
assert(P.reply("Other error")=="Other error")
for months,expected in pairs({[0]="0 months",[1]="1 month",[11]="11 months",[12]="1 year",
    [13]="1 year 1 month",[14]="1 year 2 months",[24]="2 years",[25]="2 years 1 month",
    [36]="3 years",[50]="4 years 2 months",[239]="19 years 11 months",[240]="20 years"}) do
    assert(P.duration(months)==expected)
end
local home=g_currentMission.getFarmId
g_currentMission.getFarmId=function() return 2 end
P.visible=true
P:receive(view)
assert(P.critical and P.note:find("in default") and P.rows[1].op=="detail")
local savedView=P.data
P.data={cash=10000000,loans={},score=850}
P:build()
assert(P.note==P.context.home[2] and P.messageIndex==1 and P.rows[#P.rows].op~="message")
P.data=savedView
P:build()
local seq=R.core.sequence
assert(P.rows[#P.rows].b=="1 / 2" and P.note:find("end of this month"))
-- A separate transaction response is still reachable after the urgent notice.
view.message="Payment recorded"
P:build()
assert(P.rows[#P.rows].op=="message")
P.index=#P.rows
P:navigate("RIGHT")
assert(not P.critical and P.note=="Payment recorded" and P.rows[#P.rows].b=="2 / 3")
P:navigate("RIGHT")
assert(not P.critical and P.note==P.context.home[2] and P.rows[#P.rows].b=="3 / 3")
P:navigate("RIGHT")
assert(P.critical and R.core.sequence==seq)
view.message=""
P:build()
assert(P.rows[#P.rows].b=="1 / 2")
P.index=1
P:navigate("SELECT")
P:navigate("SELECT")
assert(P.screen=="recovery" and P.critical and P.note:find("unloaded"))
P:navigate("SELECT")
assert(P.screen=="confirm" and P.pay==frozen)
P:navigate("BACK")
assert(P.screen=="recovery" and G:cash(2)==0)
P.visible=false
g_currentMission.getFarmId=home
local original=tool.delete
tool.delete=noop
nextMonth()
assert(not tool.isDeleted and not plow.isDeleted and farms[2].cash==0 and F.balance(loan)==frozen)
tool.delete=original
nextMonth()
assert(tool.isDeleted and not plow.isDeleted and not next(loanFarm.pledged))
assert(G:cash(2)==10000000-frozen)
nextMonth()
assert(G:cash(2)==10000000-frozen)
listener:deleteMap()
menuFixture:closed()
print("PASS: simulated host, remote manager, dedicated restart, sale guard, recovery and save checks")
