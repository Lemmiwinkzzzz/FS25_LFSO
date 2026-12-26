LFSORuntime = {}
local R, G, S = LFSORuntime, LFSOFarm, LFSOService

local function send(peer,data)
    if peer == G then
        LFSOPanel:receive(data)
    else
        local payload=LFSOCore.pack(data)
        if #payload>1048576 then
            payload=LFSOCore.pack({error="View too large",openId=data.openId})
        end
        peer:sendEvent(LFSOEvent.new(payload))
    end
end

local function unchanged(a,b)
    if not a or #a~=#b then return false end
    for i,v in ipairs(a) do
        local w=b[i]
        if v.key~=w.key or v.name~=w.name or v.value~=w.value or v.lock~=w.lock or v.net~=w.net then return false end
    end
    return true
end

-- A refresh replaces the previous token. Reuse equipment only when the client
-- has the exact base view and the sorted rows match, including lock ownership.
local function respond(c,peer,old,reply,openId,update)
    local current=c.sessions[peer]
    if current and reply.token==current.token then
        current.openId=openId
        if old and old.farm==current.farm then
            if update then reply.changed=old.token end
            if reply.items and unchanged(old.items,reply.items) then
                reply.items,reply.itemsFrom=nil,old.token
            end
        end
    end
    reply.openId=openId
    send(peer,reply)
end

function R:invalidate(batch)
    local c,refresh = self.core,{}
    batch=batch or {}
    for peer,v in pairs(c.sessions) do
        if G:authorize(peer) ~= v.farm then
            c.sessions[peer] = nil
            send(peer,{error="Farm access changed",openId=v.openId})
        elseif v.revision ~= S.revision(c.data.modules.finance,v.farm) then
            refresh[#refresh+1] = peer
        end
    end
    for _,peer in ipairs(refresh) do
        local old=c.sessions[peer]
        if old then
            local view=c:request(peer,"finance",0,"view",nil,batch)
            respond(c,peer,old,view,old.openId,true)
        end
    end
end

function R:dispatch(peer,s)
    if LFSOMarketExchange:dispatch(peer,s) then return end
    local token,op,args = LFSOCommands.decode(s)
    local old=self.core and self.core.sessions[peer]
    local openId=op=="view" and token or old and old.openId
    if not self.core then return send(peer,{error="Finance unavailable",openId=openId}) end
    if not token then return send(peer,{error="Invalid command",openId=openId}) end
    if op == "close" then
        if old and (token==0 or old.openId==token) then self.core.sessions[peer]=nil end
        return
    end
    local batch={}
    local reply=self.core:request(peer,"finance",token,op,args,batch)
    if reply.error and old and token~=old.token and op~="view" and self.core.sessions[peer]==old then
        reply.refresh=true
    end
    respond(self.core,peer,op~="view" and old or nil,reply,openId,false)
    if op=="accept" or op=="pay" or op=="order" then self:invalidate(batch) end
end

function R:send(token,op,fields)
    local cmd = tostring(token or 0).."|"..op.."|"..(fields or "")
    if g_server then
        self:dispatch(G,cmd)
    elseif g_client then
        g_client:getServerConnection():sendEvent(LFSOEvent.new(cmd))
    end
end

function R:permissionsChanged()
    LFSOMarketExchange:permissionsChanged()
    -- A permission or connection change can retire an outstanding quote.
    if self.core then
        for peer,v in pairs(self.core.sessions) do
            if G:authorize(peer) ~= v.farm then
                self.core.sessions[peer]=nil
                if peer~=G and g_currentMission.userManager:getUserIdByConnection(peer)~=nil then
                    send(peer,{error="Farm access changed",openId=v.openId})
                end
            end
        end
    end
    if LFSOPanel.visible and LFSOPanel.data and G:authorize(G) ~= LFSOPanel.data.farm then
        LFSOPanel:toggle(false)
    end
end

-- A store item or a UI error must not interrupt finance settlement.
local function updateMarket(core)
    local modules=core.data.modules
    local ok,err=pcall(LFSOMarketExchange.advance,LFSOMarketExchange,modules.market,modules.finance.month)
    if not ok then print("LFSO market update failed: "..tostring(err)) end
end

local function calendar()
    local period = g_currentMission.environment.currentPeriod
    assert(type(period) == "number" and period >= 0 and period <= 12)
    return period%12
end

function R:period()
    local c = self.core
    if not c or c.failed then return end
    local data = c.data.modules.finance
    local now = calendar()
    local elapsed = (now-data.period)%12
    if elapsed == 0 then return end
    if c.busy then return end
    c.busy = true
    local ok,err = pcall(function()
        G.values = G:totals(false)
        S.period(data,G,data.month+elapsed)
        data.period,data.month = now,data.month+elapsed
        local year,period=G:calendar()
        if year then
            for _,f in pairs(data.farms) do
                if not f.period then LFSOFinance.anchor(f,year,period) end
            end
        end
    end)
    G.values,c.busy = nil,false
    if not ok then
        c.failed = true
        print("LFSO period error: "..tostring(err))
    end
    if ok then updateMarket(c) end
    self:invalidate()
end

function R:created(id)
    local c = self.core
    if c and not c.failed and G:exists(id) then
        local data = c.data.modules.finance
        S.initialize(data,G,id,data.month,true)
    end
end

function R:deleted(id)
    if self.core and type(id) == "number" then
        self.core.data.modules.finance.farms[id] = nil
        self:invalidate()
    end
end

function R:start()
    local info = g_currentMission.missionInfo
    assert(type(self.fresh) == "boolean","Cannot determine save type")
    local saved
    if not self.fresh then saved = LFSOStorage.load(info) end
    local c = LFSOCore.new(G,{S,LFSOMarket},saved)
    local data = c.data.modules.finance
    if not saved then data.month,data.period = 0,calendar() end
    assert(type(data.month) == "number" and type(data.period) == "number")
    for _,f in pairs(data.farms) do assert(f.month == data.month) end
    local fresh = self.fresh or saved ~= nil
    local pending = {}
    G.values = G:totals(not fresh)
    for _,owner in pairs(g_farmManager:getFarms()) do
        local id = owner.farmId
        if G:exists(id) then
            if not data.farms[id] then
                pending[id] = LFSOFinance.new(data.month,G:assets(id)+G:cash(id),G:opening(id,fresh))
            else
                assert(owner.loan == 0,"Unexpected standard loan in LFSO save")
            end
        end
    end
    -- Validate all opening balances before changing the first farm.
    for id,f in pairs(pending) do
        G:finishOpening(id,fresh)
        data.farms[id] = f
    end
    G.values,G.leases = nil,nil
    self.core,G.core = c,c
    self:period()
    updateMarket(c)
    for _,f in pairs(data.farms) do LFSOFinance.anchor(f,G:calendar()) end
    g_messageCenter:subscribe(MessageType.PERIOD_CHANGED,self.period,self)
    g_messageCenter:subscribe(MessageType.FARM_CREATED,self.created,self)
    g_messageCenter:subscribe(MessageType.FARM_DELETED,self.deleted,self)
end

function R:loadMap()
    self.loaded = true
    local info = g_currentMission.missionInfo
    self.fresh = nil
    if type(info.isValid) == "boolean" then self.fresh = not info.isValid end
end

function R:started()
    if not self.loaded or self.running then return end
    self.running = true
    if MessageType.STORE_ITEMS_RELOADED then
        g_messageCenter:subscribe(MessageType.STORE_ITEMS_RELOADED,LFSOMarketExchange.reload,LFSOMarketExchange)
    end
    if g_server then
        local ok,err = pcall(self.start,self)
        if not ok then
            G.values,G.leases = nil,nil
            if self.core then self.core.failed = true end
            print("LFSO initialization stopped: "..tostring(err))
        end
    end
    if g_client and not g_dedicatedServer then
        LFSOPanel:register()
        LFSOMenu.install()
        LFSOShop.install()
        if MessageType.INPUT_BINDINGS_CHANGED then
            g_messageCenter:subscribe(MessageType.INPUT_BINDINGS_CHANGED,LFSOPanel.rebind,LFSOPanel)
        end
    end
    for _,name in ipairs({"PLAYER_FARM_CHANGED","USER_REMOVED","FARM_SETTINGS_CHANGED"}) do
        if MessageType[name] then g_messageCenter:subscribe(MessageType[name],self.permissionsChanged,self) end
    end
end

function R:deleteMap()
    if g_messageCenter then
        g_messageCenter:unsubscribeAll(self)
        g_messageCenter:unsubscribeAll(LFSOPanel)
        g_messageCenter:unsubscribeAll(LFSOMarketExchange)
    end
    LFSOShop.uninstall()
    LFSOMarketExchange:stop()
    LFSOPanel:stop()
    local ok,err = pcall(LFSOMenu.uninstall)
    if not ok then print("LFSO menu cleanup failed: "..tostring(err)) end
    if self.core then self.core:stop() end
    self.core,G.core,G.values,self.loaded,self.running = nil,nil,nil,nil,nil
end

function R:draw()
    if LFSOPanel.visible then LFSOPanel:draw() end
end

Mission00.onStartMission = Utils.appendedFunction(Mission00.onStartMission,function()
    R:started()
end)
FSCareerMissionInfo.saveToXMLFile = Utils.appendedFunction(FSCareerMissionInfo.saveToXMLFile,function(info)
    if g_server and R.core and not R.core.failed and info.savegameDirectory then
        local ok,err = pcall(LFSOStorage.save,info.savegameDirectory,R.core)
        if not ok then print("LFSO save failed: "..tostring(err)) end
    end
end)

-- Enforce restrictions on the server, including requests from remote clients.
if ChangeLoanEvent and ChangeLoanEvent.run then
    ChangeLoanEvent.run = Utils.overwrittenFunction(ChangeLoanEvent.run,function(event,base,connection)
        if g_server and R.core then return end
        return base(event,connection)
    end)
end
if SellVehicleEvent and SellVehicleEvent.run then
    SellVehicleEvent.run = Utils.overwrittenFunction(SellVehicleEvent.run,function(event,base,connection)
        if g_server and G:pledged(event.vehicle) then
            if connection and not connection:getIsServer() and SellVehicleEvent.newServerToClient then
                connection:sendEvent(SellVehicleEvent.newServerToClient(SellVehicleEvent.SELL_VEHICLE_IN_USE,
                    0,event.isDirectSell,true,event.vehicle:getOwnerFarmId()))
            end
            return
        end
        return base(event,connection)
    end)
end
addModEventListener(R)
