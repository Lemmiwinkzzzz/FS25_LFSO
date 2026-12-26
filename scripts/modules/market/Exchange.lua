-- Public, read-only market channel. Never replace a finance session or send
-- the private generator state. All peers use the same numeric snapshot.
LFSOMarketExchange={}
local E,M=LFSOMarketExchange,LFSOMarket
local limit=12288

function E:catalog()
    if not self.index then self.index=LFSOCatalog.build(g_storeManager) end
    return self.index
end

local function line(r,model)
    local v={r.id,r.model,r.category,r.base,r.price,r.hours or 0,r.age or 0,r.docs or 0,
        r.issue or 0,r.use or 0,r.note or 0,r.reason or 0}
    if r.expires then
        v[#v+1]=r.expires
        v[#v+1]=r.deal
    end
    for _,k in ipairs(model.keys) do v[#v+1]=r.options[k] end
    for _,record in ipairs(r.records) do v[#v+1]=record[1]*10+record[2] end
    return table.concat(v,",")
end

function E.snapshot(state,catalog)
    local out={}
    local function add(name,idx)
        for _,lot in ipairs(state.groups[name] or {}) do
            local m=catalog.byKey[lot.key]
            local r=M.describe(lot,m,idx)
            out[#out+1]=line(r,m)
        end
    end
    for i,name in ipairs(catalog.order) do add(name,i) end
    add("@",0)
    return table.concat(out,"\n")
end
function E.read(s,catalog,month)
    local result={}
    for row in s:gmatch("[^\n]+") do
        local v={}
        for n in row:gmatch("%d+") do v[#v+1]=tonumber(n) end
        local m=assert(catalog.models[v[2]])
        local r={id=v[1],model=m,category=catalog.order[v[3]],base=v[4],price=v[5],hours=v[6],age=v[7],
            docs=v[8],issue=v[9],use=v[10],note=v[11],reason=v[12],powered=m.powered,
            offer=v[3]==0,records={},options={},counts={0,0},last={}}
        local i=12
        if r.offer then
            i=i+1
            r.remaining=v[i]-(month or 0)
            i=i+1
            r.deal=v[i]
            assert(LFSOFinance.deals[r.deal] and r.price==LFSOFinance.offerPrice(r.base,r.deal))
        end
        for _,key in ipairs(m.keys) do
            i=i+1
            r.options[key]=assert(v[i])
        end
        for j=i+1,#v do
            local hour,work=math.floor(v[j]/10),v[j]%10
            local kind=M.work[work][1]=="Maintenance" and 1 or 2
            r.counts[kind]=r.counts[kind]+1
            r.last[kind]=r.last[kind] or hour
            r.records[#r.records+1]={hour,work}
        end
        r.percent=math.floor((r.price/r.base-1)*100+.5)
        result[#result+1]=r
    end
    return result
end

local function send(peer,p)
    if peer==LFSOFarm then E:receive(p)
    else peer:sendEvent(LFSOEvent.new(LFSOCore.pack(p))) end
end
local function deliver(peer,token,known)
    local index=E:catalog()
    local month=E.month
    if not month or #index.order==0 then
        send(peer,{market=token,error="Equipment catalog unavailable."})
        return
    end
    -- Farm-specific information never enters the shared inventory cache.
    local core=LFSORuntime.core
    local finance=core and core.data.modules.finance
    local farm=finance and finance.farms and LFSOFarm:authorize(peer)
    local score=farm and finance.farms[farm] and finance.farms[farm].score
    if month==known then
        send(peer,{market=token,month=month,cached=true,farm=farm,score=score})
        return
    end
    if not E.snapshotData then E.snapshotData=E.snapshot(E.state,index) end
    local data=E.snapshotData
    local total=math.max(1,math.ceil(#data/limit))
    for i=1,total do
        send(peer,{market=token,month=month,signature=index.signature,part=i,total=total,
            farm=i==total and farm or nil,score=i==total and score or nil,
            bytes=data:sub((i-1)*limit+1,i*limit)})
    end
end
function E:dispatch(peer,s)
    local raw,op,version=s:match("^(%d+)|(market%a*)|(%d*)$")
    if not raw then return false end
    if #raw>10 or #version>10 then return true end
    local token=tonumber(raw)
    if not self.peers then
        if op=="market" then send(peer,{market=token,error="Equipment market unavailable."}) end
        return true
    end
    if op=="marketclose" then
        if self.peers[peer]==token then self.peers[peer]=nil end
    elseif op=="market" and self.peers[peer]~=token then
        if peer~=LFSOFarm and not g_currentMission.userManager:getUserIdByConnection(peer) then return true end
        self.peers[peer]=token
        deliver(peer,token,tonumber(version))
    end
    return true
end

function E:receive(p)
    local target=self.target
    if not target or p.market~=self.token then return end
    if p.error then return target:receive(nil,p.error) end
    if self.cache and self.cache.month>p.month then return end
    if p.cached and self.cache and self.cache.month==p.month then
        return target:receive(self.cache.rows,nil,p.farm,p.score)
    end
    if p.signature~=self:catalog().signature then
        return target:receive(nil,"Equipment catalogs differ. Check the installed content.")
    end
    if p.part==1 then self.pending={month=p.month} end
    local pending=self.pending
    if not pending or p.month~=pending.month or p.part~=#pending+1 then return end
    pending[p.part]=p.bytes
    if p.part==p.total then
        self.pending=nil
        local ok,rows=pcall(E.read,table.concat(pending),self.index,p.month)
        if not ok then return target:receive(nil,"Could not read the equipment listings.") end
        self.cache={month=p.month,rows=rows}
        target:receive(rows,nil,p.farm,p.score)
    end
end

function E:open(target)
    self.target,self.token,self.pending=target,(self.token or 0)+1,nil
    LFSORuntime:send(self.token,"market",self.cache and self.cache.month or "")
end
function E:close()
    if not self.target then return end
    self.target,self.pending=nil,nil
    LFSORuntime:send(self.token,"marketclose")
end
function E:permissionsChanged()
    if not self.peers or not self.month then return end
    for peer,token in pairs(self.peers) do
        if peer==LFSOFarm or g_currentMission.userManager:getUserIdByConnection(peer) then
            deliver(peer,token,self.month)
        else self.peers[peer]=nil end
    end
end
function E:reload()
    local state,month=self.state,self.month
    self.index,self.month,self.cache,self.pending,self.snapshotData=nil,nil,nil,nil,nil
    if state then self:advance(state,month)
    elseif self.target then self:open(self.target) end
end
function E:advance(state,month)
    self.peers=self.peers or setmetatable({},{__mode="k"})
    if month==self.month then return end
    M.advance(state,self:catalog(),month)
    self.state,self.month,self.snapshotData=state,month,nil
    for peer,token in pairs(self.peers) do
        if peer==LFSOFarm or g_currentMission.userManager:getUserIdByConnection(peer) then
            deliver(peer,token)
        else self.peers[peer]=nil end
    end
end
function E:stop()
    self.index,self.cache,self.state,self.snapshotData=nil,nil,nil,nil
    self.peers,self.pending,self.target,self.month=nil,nil,nil,nil
end
