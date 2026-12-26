dofile("scripts/core/Core.lua")
dofile("scripts/modules/finance/Finance.lua")
dofile("scripts/modules/finance/Service.lua")
local F,C,S = LFSOFinance,LFSOCore,LFSOService
local inv = {a={value=20000000,name="A"},b={value=10000000,name="B"},c={value=10000000,name="C"}}
local function request(amount,step,items)
    return {kind="cash",term=60,step=step,amount=amount,cost=0,items=items or {"a","b"}}
end
local function open(step)
    local f = F.new(0,0,0)
    local q = assert(F.quote(f,request(5000000,step),inv))
    return f,assert(F.accept(f,q,inv,0))
end
local function assets() return 40000000 end
local function noSale() error("Early or repeated recovery") end
local function tick(f,cash,sell)
    return F.advance(f,f.month+1,cash or 0,assets,sell or noSale)
end
local function reload(f)
    return S.prepare(C.unpack(C.pack({version=3,farms={f}}))).farms[1]
end
for _,case in ipairs({{300,8,75},{579,8,75},{580,7,80},{669,7,80},{670,6,85},
                       {739,6,85},{740,5,90},{799,5,90},{800,4,95},{850,4,95}}) do
    local f = F.new(0,0,0)
    f.score = case[1]
    local cap = case[3]*100000
    local offer = assert(F.quote(f,request(cap,1,{"b"}),inv))
    assert(offer.rate == case[2] and offer.cap == cap)
    assert(not F.quote(f,request(cap+1,1,{"b"}),inv))
    assert(F.quote(f,request(cap,1,{"b","c"}),inv).excess)
    assert(not F.quote(f,request(cap+1,1,{"b","c"}),inv).excess)
end
for _,step in ipairs({1,3,12}) do
    local f,l = open(step)
    for m=1,step do tick(f) end
    assert(f.history==40 and l.missed==1)
    for m=1,2 do tick(f) end
    local x = reload(f)
    local first = x.loans[1].arrears[1]
    local amount = first.principal+first.interest
    -- A payment on the last possible date moves the deadline to the next unpaid bill.
    assert(tick(x,amount)==-amount and x.loans[1].state=="active")
    if step==1 then assert(x.loans[1].arrears[1].month==2) end
    if step==12 then assert(x.history==40 and x.loans[1].missed==0) end
    assert(F.pay(f,l.id,1,1))
    tick(f)
    assert(l.defaultMonth==step+3 and l.deadline==step+4 and l.state=="settling")
    assert(l.rate==0 and f.history==(step==1 and 0 or step==3 and 10 or 20))
    local debt = F.balance(l)
    local copy = reload(f)
    assert(not F.pay(copy,l.id,debt-1,debt))
    assert(F.pay(copy,l.id,debt,debt) and #copy.loans==0 and not next(copy.pledged))
    tick(copy)
    assert(copy.history==f.history)
    local count = 0
    tick(f,0,function(key) count=count+1 assert(key=="a") return nil end)
    assert(count==1 and F.balance(l)==debt and f.pledged.a==l.id)
    local saved = reload(f)
    local sold = {}
    local function recover(key)
        sold[#sold+1]=key
        return key=="a" and 0 or debt+1234
    end
    assert(tick(saved,0,recover)==1234 and table.concat(sold)=="ab")
    assert(#saved.loans==0 and not next(saved.pledged))
    assert(F.advance(saved,saved.month,0,assets,noSale)==0)
end
-- A missed last payment cannot leave interest stranded after the final retry.
local f,l=open(1)
for i=1,59 do tick(f,9000000) end
tick(f)
assert(l.missed==1)
assert(tick(f,9000000)<0 and #f.loans==0)
-- Advance a rating twice. A rating drop cancels the unused offer permanently
-- until the farm reaches a new high.
f,l=open(1)
f.history,f.carry=100,100
tick(f,9000000)
assert(l.eligible)
local highest=l.highest
f.history=0
tick(f,9000000)
assert(not l.eligible and l.highest==highest)
f.history,f.carry=100,100
tick(f,9000000)
assert(not l.eligible and l.highest==highest)
-- Two managers receive the same offer. Only one can commit.
local game = {money=1000000}
function game:cash() return self.money end
function game:post(_,amount) self.money=self.money+amount end
function game:authorize(peer) return peer.farm end
function game:inventory() return inv end
local core=C.new(game,{S})
local data=core.data.modules.finance
local a,b={farm=1},{farm=1}
local function send(peer,view,op,args)
    return core:request(peer,"finance",view and view.token or 0,op or "view",args)
end
f,l=open(1)
data.farms[1]=f
local view=send(a)
assert(view.items[1].key=="b" and view.items[2].key=="c" and view.items[3].key=="a")
view=send(a,view,"order",{id=1,indices={1,1}})
assert(l.items[1]=="a")
view=send(a,view,"order",{id=1,indices={2,1}})
assert(l.items[1]=="b" and l.items[2]=="a")
local args={id=1,indices={2},term=36,step=3}
assert(not send(a,view,"refinance",args).offer)
f.history,f.carry=100,100
tick(f,9000000)
assert(l.eligible and l.highest==740)
local function quote(peer) return send(peer,send(peer),"refinance",args) end
local offer=quote(a)
assert(offer.offer and offer.offer.rate==5 and offer.offer.amount==F.balance(l))
local fee=100000+math.floor(F.balance(l)/50+0.5)
assert(offer.offer.fee==fee)
game.money=fee-1
assert(send(a,offer,"accept").message:find("Insufficient") and l.eligible)
game.money=1000000
offer=quote(a)
inv.c.value=inv.c.value-1
assert(send(a,offer,"accept").message:find("changed") and game.money==1000000)
args.indices={1}  -- The lower resale price now places c before b on a fresh view.
local left,right=quote(a),quote(b)
local v=send(a,left,"accept")
assert(v.loans[1].id==1 and v.loans[1].step==3 and v.loans[1].rate==5)
assert(send(b,right,"accept").error and send(a,left,"accept").error)
local updated=data.farms[1]
assert(game.money==1000000-fee and updated.pledged.c==1 and not updated.pledged.a and not updated.pledged.b)
assert(updated.pending==0 and #updated.opened==2 and not updated.loans[1].eligible)
assert(not quote(a).offer)
assert(C.new(game,{S},core:save()):save()==core:save())
-- The term cap follows early payments, even if the old contractual end date is later.
f,l=open(1)
assert(F.pay(f,1,l.principal-100000,9000000))
l.eligible=true
local req=request(F.balance(l),1)
req.replace=1
assert(not F.quote(f,req,inv))
req.term=24
assert(F.quote(f,req,inv))
print("PASS: rating limits, monthly retries, escrow, final payment, sale order and concurrent refinancing")

-- A filtered inventory is not proof of absence. Require a complete fleet check.
f,l=open(1)
for _=1,4 do tick(f) end
data.farms[1]=f
local scans,complete = 0,false
function game:exists() return true end
function game:assets() return 0 end
function game:inventory()
    scans=scans+1
    return {b=inv.b},complete and {b=true} or nil
end
function game:recover(id,item,key)
    if not item then return nil end
    assert(key=="b")
    return item.value
end
local before=game.money
S.period(data,game,5)
assert(game.money==before and scans==1 and l.items[1]=="a")
local frozen=F.balance(l)
complete=true
S.period(data,game,6)
assert(game.money==before+inv.b.value-frozen and scans==2 and #f.loans==0)
S.period(data,game,6)
assert(scans==2 and game.money==before+inv.b.value-frozen)
print("PASS: confirmed missing equipment, incomplete fleet and single recovery credit")

-- Posted history stays fixed until month-end, even for a local host.
f,l=open(1)
data.farms[1]=f
local initial=send(a)
local report=send(a,initial,"report")
assert(report.credit.carry==50 and #report.credit.rows==0)
assert(not report.credit.snapshot.mix.cash and report.credit.snapshot.debt==0)
assert(send(b,report,"report").error)
assert(send(a,initial,"report").error)
for i=1,12 do tick(f,9000000) end
assert(not report.credit.snapshot.mix.cash and #report.credit.rows==0)
assert(f.year==1 and f.carry==50 and #f.historyRows==12 and f.history==62)
f=reload(f)
tick(f,9000000)
assert(f.year==2 and f.carry==62 and #f.historyRows==1 and f.historyRows[1].month==1)
local prior=f.report.debt
assert(F.pay(f,l.id,F.balance(f.loans[1]),9000000))
f=reload(f)
assert(f.report.debt==prior and f.report.history==63 and f.pending==2 and #f.events==1)
tick(f)
assert(f.report.debt==0 and f.report.mix.cash and f.report.history==65 and #f.historyRows==2)
assert(f.historyRows[2].event=="Paid in full" and #f.events==0)
local values=F.points({history=62,assets=78849000,debt=31539600,age=68,recent=3,
    mix={cash=true,land=true,equipment=true,building=true}})
for i,n in ipairs({136.40,123.75,46.75,27.50,44.00}) do assert(math.abs(values[i]-n)<1e-7) end
local legacy=F.new(0,0,0)
legacy.report,legacy.carry,legacy.events,legacy.historyRows=nil,nil,nil,nil
legacy.pending=2
local migrated=S.prepare({version=2,farms={legacy}})
assert(migrated.version==3 and not legacy.report and legacy.events[1].change==2)
tick(legacy)
assert(legacy.report.history==52 and #legacy.historyRows==1)
legacy.historyRows[1].change=99
assert(not pcall(S.prepare,migrated))
print("PASS: five factors, posted history, carryover, migration, deferred payoff and report isolation")

-- A January statement must contain only the current year, also after a reload.
local dated=open(1)
F.anchor(dated,3,10)
tick(dated,10000000)
tick(dated,10000000)
local december=dated.history
assert(dated.period==12 and #dated.historyRows==2)
dated=reload(dated)
tick(dated,10000000)
assert(dated.year==4 and dated.period==1 and dated.carry==december)
assert(#dated.historyRows==1 and dated.historyRows[1].month==1)
assert(dated.carry+dated.historyRows[1].change==dated.history)
local relative=open(1)
for _=1,4 do tick(relative,10000000) end
F.anchor(relative,4,2)
relative=reload(relative)
assert(relative.carry==december and #relative.historyRows==2)
assert(relative.historyRows[1].month==1 and relative.historyRows[2].month==2)
print("PASS: calendar year, carryover and relative statement conversion")

-- Only the verified purchase path can use these plans. Amounts are cents.
do
    local function promo(plan)
        local state=F.new(0,40000000,0)
        local terms=F.offerTerms(100000,plan,state.score)
        terms.items={"a"}
        local offer=assert(F.quote(state,terms,inv))
        local loan=assert(F.accept(state,offer,inv,terms.deposit))
        return state,loan,offer
    end
    assert(not F.allowed("equipment",48,1))
    for i,row in ipairs({{90000,18000,48,7},{100000,30000,36,5},{85000,17000,60,7}}) do
        local state,loan,offer=promo(i)
        assert(offer.cost==row[1]*100 and offer.deposit==row[2]*100 and offer.term==row[3])
        assert(offer.rate==row[4] and offer.step==1 and offer.amount==offer.cost-offer.deposit)
        assert(offer.discount==10000000-offer.cost and F.earlyFee(loan,loan.principal)==offer.discount)
        local invalid=F.offerTerms(100000,i,state.score)
        invalid.items={"b"}
        invalid.term=24
        assert(not F.quote(state,invalid,inv))
        invalid.term,invalid.step=offer.term,3
        assert(not F.quote(state,invalid,inv))
        local scheduled=0
        for month=1,offer.term do scheduled=scheduled-tick(state,30000000) end
        assert(#state.loans==0 and scheduled==offer.amount+offer.totalInterest)
    end
    local state,loan,offer=promo(1)
    local principal=offer.amount
    assert(F.earlyFee(loan,principal/4)==250000)
    assert(not F.pay(state,loan.id,principal,principal+offer.discount-1))
    assert(loan.promo.early==0 and loan.principal==principal)
    local paid=0
    for i=1,60 do
        local ok,_,amount=F.pay(state,loan.id,101,100000)
        assert(ok)
        paid=paid+amount
    end
    state=reload(state)
    loan=state.loans[1]
    assert(paid+F.earlyFee(loan,loan.principal)==offer.discount)
    local current=loan.principal
    assert(tick(state,0)==0)
    local missed=loan.past+loan.interest
    assert(missed>0 and F.earlyFee(loan,missed)==0)
    assert(F.pay(state,1,missed,missed))
    assert(loan.principal<current and loan.promo.early==6060)
    state,loan,offer=promo(3)
    data.farms[1]=state
    function game:inventory() return inv end
    game.money=20000000
    local view=send(a)
    local amount=loan.principal/4
    assert(F.earlyFee(view.loans[1],amount)==375000)
    local receipt=send(a,view,"pay",{id=1,amount=amount})
    assert(receipt.message=="Payment recorded" and game.money==20000000-amount-375000)
    assert(send(a,view,"pay",{id=1,amount=amount}).error)
    loan=data.farms[1].loans[1]
    loan.eligible=true
    local offer1=send(a,send(a),"refinance",{id=1,indices={3},term=36,step=1})
    local q=assert(offer1.offer)
    assert(q.earlyFee==1125000 and q.fee==100000+math.floor(loan.principal/50+.5)+1125000)
    local before=game.money
    assert(send(a,offer1,"accept").message:find("refinanced"))
    assert(game.money==before-q.fee and not data.farms[1].loans[1].promo)
    assert(not send(a,send(a),"quote",{kind="equipment",term=48,step=1,amount=7200000,cost=9000000,indices={3}}).offer)
    print("PASS: promotion terms, scheduled payments, cumulative early fees, cash checks, save and refinancing")
end
