-- The core owns routing, access checks and serialization. All installed modules start together.
LFSOCore = {}
local C = LFSOCore
C.__index = C
C.version = 1

-- Only integers, strings, boolean flags and tables. No Lua source is evaluated.
local function write(out,v,depth)
    assert(depth <= 12, "LFSO data depth")
    if type(v) == "number" then
        assert(v == math.floor(v) and math.abs(v) < 9007199254740992)
        out[#out+1] = "i"..string.format("%.0f",v)..";"
    elseif type(v) == "string" then
        out[#out+1] = "s"..#v..":"..v
    elseif type(v) == "boolean" then
        out[#out+1] = v and "y" or "n"
    else
        assert(type(v) == "table")
        local keys = {}
        for k in pairs(v) do keys[#keys+1] = k end
        table.sort(keys)
        out[#out+1] = "{"
        for _,k in ipairs(keys) do
            write(out,k,depth+1)
            write(out,v[k],depth+1)
        end
        out[#out+1] = "}"
    end
end

function C.pack(v)
    local out = {}
    write(out,v,0)
    return table.concat(out)
end

function C.unpack(s)
    local p = 1
    local function read(depth)
        assert(depth <= 12 and p <= #s, "Incomplete LFSO data")
        local tag = s:sub(p,p)
        p = p+1
        if tag == "{" then
            local result = {}
            while s:sub(p,p) ~= "}" do
                local k = read(depth+1)
                assert((type(k) == "number" or type(k) == "string") and result[k] == nil)
                result[k] = read(depth+1)
            end
            p = p+1
            return result
        elseif tag == "y" or tag == "n" then
            return tag == "y"
        end
        assert(tag == "s" or tag == "i")
        local stop = assert(s:find(tag == "i" and ";" or ":",p,true))
        local n = assert(tonumber(s:sub(p,stop-1)))
        assert(n == math.floor(n) and math.abs(n) < 9007199254740992)
        p = stop+1
        if tag == "i" then return n end
        assert(n >= 0 and p+n <= #s+1)
        p = p+n
        return s:sub(p-n,p-1)
    end
    local data = read(0)
    assert(p == #s+1,"Unexpected trailing LFSO data")
    return data
end

function C.new(adapter,modules,saved)
    local data = saved and C.unpack(saved) or {version=C.version,modules={}}
    assert(data.version == C.version and type(data.modules) == "table", "Unknown LFSO format")
    local self = setmetatable({adapter=adapter, modules={}, data=data,
        sessions=setmetatable({},{__mode="k"}), sequence=0},C)
    for _,m in ipairs(modules) do
        assert(not self.modules[m.id] and (not saved or data.modules[m.id] or m.optionalOnUpgrade))
        self.modules[m.id] = m
        data.modules[m.id] = m.prepare(data.modules[m.id])
    end
    for id in pairs(data.modules) do assert(self.modules[id],"Unknown module") end
    return self
end

function C:save()
    assert(not self.failed and not self.busy)
    return C.pack(self.data)
end

function C:stop()
    self.sessions, self.modules, self.data = {}, {}, nil
end

-- A request references exactly one view issued for this connection and farm.
-- The server derives the farm from the connection on every request.
function C:request(peer,id,token,op,args,batch)
    local module = self.modules[id]
    if not module or not module.request or not module.revision or self.failed or self.busy then
        return {error="Service unavailable"}
    end
    local farm = self.adapter:authorize(peer)
    local old = self.sessions[peer]
    if not farm then
        self.sessions[peer] = nil
        return {error="Farm manager permission required"}
    end
    local state = self.data.modules[id]
    local rev = module.revision(state,farm)
    if not rev then return {error="Farm unavailable"} end
    if op ~= "view" and (not old or old.id ~= id or old.farm ~= farm
        or old.token ~= token or old.revision ~= rev) then
        return {error="View expired. Reopen finance."}
    end
    self.sequence = self.sequence+1
    local session = {id=id, farm=farm, token=self.sequence}
    self.sessions[peer] = session
    self.busy = true
    local ok, reply = pcall(module.request,state,self.adapter,farm,session,old,op,args,batch)
    self.busy = false
    if not ok then
        self.failed = true
        print("LFSO transaction stopped: "..tostring(reply))
        return {error="Finance stopped. Check log."}
    end
    session.revision = module.revision(state,farm)
    reply.token, reply.farm = session.token, farm
    return reply
end
