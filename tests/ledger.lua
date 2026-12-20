dofile("scripts/core/Core.lua")
dofile("scripts/modules/finance/Finance.lua")
dofile("scripts/modules/finance/Service.lua")
local F, C, S = LFSOFinance, LFSOCore, LFSOService
local function zero() return 0 end
local function blocked() return nil end
local function tick(f,cash,fn) return F.advance(f,f.month+1,cash,zero,fn or blocked) end
local scores = 0
local curve = {100,100,95,85,75,60,45,30,15,5,0}
for _,cash in ipairs({100,250,500,750,1000}) do
    for _,debt in ipairs({0,100,250,500,750,1000}) do
        for _,extra in ipairs({0,100,500,1000}) do
            local r = debt*10/(cash+extra)
            local i = math.floor(r)
            local factor = r >= 10 and 0 or curve[i+1]+(r-i)*(curve[i+2]-curve[i+1])
            local expected = debt == 0 and 655 or math.floor(497.125+1.65*factor+1e-10)
            assert(F.new(0,(cash+extra)*100000,debt*100000).score == expected)
            scores = scores+1
        end
    end
end
assert(scores==120)
local f = F.new(0,10000000,10000000)
assert(f.score==497 and f.loans[1].payment==202764 and f.mix.cash)
assert(tick(f,202764)==-202764 and f.loans[1].principal==9863903)
assert(F.advance(f,1,202764,zero,blocked)==0)
for i=2,60 do tick(f,100000000) end
assert(#f.loans==0 and f.history==100)
local inv = {a={value=10000000},b={value=5000000}}
local function request(amount,items)
    return {kind="cash",term=60,step=1,amount=amount,cost=0,items=items or {"a"}}
end
local function open(amount,step)
    local x = F.new(0,15000000,0)
    local q = request(amount,{"a","b"})
    q.step = step or 1
    local l = assert(F.accept(x,assert(F.quote(x,q,inv)),inv,0))
    return x,l
end
assert(not F.quote(f,request(9500001),inv))
assert(F.quote(f,request(9500000),inv).cap==9500000)
assert(not F.quote(f,request(1000,{"a","a"}),inv))
assert(not F.quote(f,request(-1),inv))
assert(not F.quote(f,request(1000,{"missing"}),inv))
local q = F.quote(f,request(20000),inv)
assert(not F.accept(f,q,{a={value=9999999}},0))
local cases = 0
for _,score in ipairs({300,580,670,740,800}) do
    for kind,terms in pairs(F.durations) do
        for _,term in ipairs(terms) do
            for _,step in ipairs({1,3,12}) do
                local x = F.new(0,0,0)
                x.score = score
                local req = request(4321099)
                req.step,req.term,req.kind = step,term,kind
                req.cost = kind=="cash" and 0 or req.amount
                if term == 12 and step == 12 then
                    assert(not F.quote(x,req,inv))
                else
                    local offer = assert(F.quote(x,req,inv))
                    local l = assert(F.accept(x,offer,inv,0))
                    local total = 0
                    for m=1,term do
                        local delta = tick(x,999999999)
                        if m%step~=0 then assert(delta==0) end
                        assert(l.rate==offer.rate)
                        total = total-delta
                        if m==12 then assert(x.history == (term==12 and 64 or 62)) end
                    end
                    assert(#x.loans==0 and total==offer.amount+offer.totalInterest and not next(x.pledged))
                    cases = cases+1
                end
            end
        end
    end
end
assert(cases==265)
local x,l = open(7500000,3)
local initial = x.score
assert(tick(x,0)==0 and l.accrual>0 and l.missed==0)
local balance = F.balance(l)
assert(balance>7500000 and not F.pay(x,l.id,balance,balance-1))
assert(F.pay(x,l.id,balance,balance) and x.history==50 and not next(x.pledged))
tick(x,0)
assert(x.history==52 and x.score>initial)
x,l = open(5000000)
tick(x,0)
local debt = l.past+l.interest
assert(l.missed==1 and debt==l.payment and l.interest>0)
assert(F.pay(x,l.id,debt-1,debt) and l.missed==1)
assert(F.pay(x,l.id,1,1) and l.missed==0)
assert(not F.quote(x,request(1000),inv))
local seen = {}
local function sale(k) seen[#seen+1] = k return 2000000 end
x,l = open(7000000,3)
for i=1,6 do tick(x,0,sale) end
assert(#seen==0 and l.state=="settling" and l.deadline==7)
tick(x,0,sale)
assert(l.state=="shortfall" and l.rate==0 and table.concat(seen)=="ab" and not next(x.pledged))
local due = F.balance(l)
tick(x,99999999)
assert(F.balance(l)==due and not F.quote(x,request(1000),inv))
assert(F.pay(x,l.id,due,due) and #x.loans==0)
x,l = open(100000)
for i=1,4 do tick(x,0) end
assert(l.state=="settling" and x.pledged.a and x.pledged.b)
local due2 = F.balance(l)
local extra = tick(x,0,function(key) assert(key=="a") return 400000 end)
assert(extra==400000-due2 and #x.loans==0 and not next(x.pledged))
local basic = F.new(0,0,123456)
for i=1,4 do tick(basic,0) end
assert(basic.loans[1].state=="shortfall")
local game = {money=0}
function game:authorize(peer) return peer.farm end
function game:inventory(id) return inv end
function game:cash(id) return self.money end
function game:post(id,value) self.money=self.money+value end
local core = C.new(game,{S})
local data = core.data.modules.finance
data.farms[1] = F.new(0,0,0)
local a,b={farm=1},{farm=1}
local function quote(peer)
    local view = core:request(peer,"finance",0,"view")
    local req = request(500000)
    req.indices = {1}
    return core:request(peer,"finance",view.token,"quote",req)
end
local qa,qb = quote(a),quote(b)
assert(qa.offer and qb.offer)
local current = core:request(a,"finance",qa.token,"accept")
assert(current.loans[1].amount==500000 and game.money==500000)
assert(core:request(a,"finance",qa.token,"accept").error)
assert(core:request(b,"finance",qb.token,"accept").error and game.money==500000)
a.farm=nil
assert(core:request(a,"finance",current.token,"pay",{id=1,amount=100}).error)
local save = core:save()
assert(C.new(game,{S},save):save()==save)
assert(not pcall(C.new,game,{S},save:sub(1,-2)))
assert(not pcall(C.unpack,"{i1;i2;i1;i3;}"))
print("PASS: "..scores.." opening scores, "..cases.." schedules, arrears, settlement, authorization and persistence")
local farms = {}
for i=1,100 do farms[i]=open(7000000) end
local t = os.clock()
for i=1,60 do for j=1,100 do tick(farms[j],100000000) end end
print(string.format("Ledger only: 6000 farm-months in %.2f ms CPU",1000*(os.clock()-t)))

-- The same collateral rules apply to each purchase purpose.
for _,kind in ipairs({"land","building","equipment"}) do
    local buyer = F.new(0,10000000,0)
    local req = request(5000000)
    req.kind, req.cost = kind, 7500000
    local offer = assert(F.quote(buyer,req,inv))
    assert(offer.deposit == 2500000)
    assert(not F.accept(buyer,offer,inv,2499999))
    assert(F.accept(buyer,offer,inv,2500000))
    assert(buyer.mix[kind] and buyer.pledged.a)
end
-- Multiple due items compete for cash in the order in which the farm accepted them.
local buyer = F.new(0,10000000,0)
for _,key in ipairs({"a","b"}) do
    local proposal = F.quote(buyer,request(1000000,{key}),inv)
    assert(F.accept(buyer,proposal,inv,0))
end
local one = buyer.loans[1].payment
assert(tick(buyer,one)==-one)
assert(buyer.loans[1].missed==0 and buyer.loans[2].missed==1)
-- A persisted manual payment must not affect credit before the next month.
local nextScore = buyer.score
assert(F.pay(buyer,1,F.balance(buyer.loans[1]),99999999))
assert(buyer.pending==2 and buyer.score==nextScore)
local restored = C.unpack(C.pack(buyer))
assert(restored.pending==2 and restored.pledged.b and not restored.pledged.a)
print("PASS: purchase budgets, partial cash availability and pending credit")
