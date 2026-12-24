-- Direction comes from the engine connection. Clients can send only a bounded command.
LFSOEvent = {}
local E = LFSOEvent
local mt = Class(E,Event)
InitEventClass(E,"LFSOEvent")

function E.emptyNew()
    return Event.new(mt)
end
function E.new(payload)
    local e = E.emptyNew()
    e.payload = payload
    return e
end

function E:writeStream(stream,connection)
    if connection:getIsServer() then
        streamWriteString(stream,self.payload)
    else
        local s = self.payload
        if #s > 1048576 then s = LFSOCore.pack({error="View too large"}) end
        streamWriteInt32(stream,#s)
        for p=1,#s,512 do streamWriteString(stream,s:sub(p,p+511)) end
    end
end

function E:readStream(stream,connection)
    if connection:getIsServer() then
        local size,parts = streamReadInt32(stream),{}
        if size < 1 or size > 1048576 then return end
        for p=1,size,512 do parts[#parts+1] = streamReadString(stream) end
        self.payload = table.concat(parts)
        if #self.payload ~= size then return end
    else
        self.payload = streamReadString(stream)
        if #self.payload > 1024 then return end
    end
    self:run(connection)
end

function E:run(connection)
    if connection:getIsServer() then
        if g_client and not g_server then
            local ok,data = pcall(LFSOCore.unpack,self.payload)
            if ok and type(data)=="table" then
                if data.market then LFSOMarketExchange:receive(data)
                else LFSOPanel:receive(data) end
            end
        end
    elseif g_server then
        LFSORuntime:dispatch(connection,self.payload)
    end
end

LFSOCommands = {}
function LFSOCommands.decode(s)
    if #s > 1024 or s:find("[^%d,a-z|]") then return end
    local token,op,fields = s:match("^(%d+)|(%a+)|(.*)$")
    if not token or #token > 10 then return end
    local args = {}
    if op == "pay" then
        local id,amount = fields:match("^(%d+),(%d+)$")
        if not id or #id > 10 or #amount > 13 then return end
        args.id,args.amount = tonumber(id),tonumber(amount)
    elseif op == "quote" or op == "refinance" or op == "order" then
        local params,indices = fields:match("^([^|]+)|([%d,]+)$")
        if not params or indices:match("^,") or indices:match(",$") or indices:find(",,") then return end
        if op == "quote" then
            local kind,amt,cost,term,step = params:match("^(%a+),(%d+),(%d+),(%d+),(%d+)$")
            if not kind or #amt > 13 or #cost > 13 or #term > 3 or #step > 2 then return end
            args.kind,args.amount,args.cost = kind,tonumber(amt),tonumber(cost)
            args.term,args.step = tonumber(term),tonumber(step)
        elseif op == "refinance" then
            local id,term,step = params:match("^(%d+),(%d+),(%d+)$")
            if not id or #id > 10 or #term > 3 or #step > 2 then return end
            args.id,args.term,args.step = tonumber(id),tonumber(term),tonumber(step)
        else
            if #params > 10 or not params:match("^%d+$") then return end
            args.id = tonumber(params)
        end
        args.indices = {}
        for i in indices:gmatch("%d+") do
            if #i > 6 or #args.indices >= 128 then return end
            args.indices[#args.indices+1] = tonumber(i)
        end
    elseif (op ~= "view" and op ~= "report" and op ~= "edit" and op ~= "accept" and op ~= "close") or fields ~= "" then
        return
    end
    return tonumber(token),op,args
end
