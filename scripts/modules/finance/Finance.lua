-- Monetary quantities are integer cents. The ledger has no dependency on the game.
LFSOFinance = {}
local F = LFSOFinance
local floor, min, max = math.floor, math.min, math.max
local debtCurve = {100,100,95,85,75,60,45,30,15,5,0}
local function valid(n, limit)
    return type(n) == "number" and n >= 0 and n <= limit and n == floor(n)
end
local function round(n) return floor(n + 0.5) end
F.durations = {
    cash={12,24,36,60}, equipment={24,36,60,84},
    land={60,84,120,180,240}, building={36,60,84,120,180}
}
local ratings = {
    {min=300, name="Poor", rate=8, limit=75},
    {min=580, name="Fair", rate=7, limit=80},
    {min=670, name="Good", rate=6, limit=85},
    {min=740, name="Very good", rate=5, limit=90},
    {min=800, name="Exceptional", rate=4, limit=95}
}
function F.rating(score)
    for i=#ratings,1,-1 do
        if score >= ratings[i].min then return ratings[i] end
    end
end

function F.capacity(score,value)
    local percent = F.rating(score).limit
    return floor(value/100)*percent + floor((value%100)*percent/100)
end

function F.allowed(kind,term,step)
    if step ~= 1 and step ~= 3 and step ~= 12 then return false end
    for _,m in ipairs(F.durations[kind] or {}) do
        if term == m then return m >= step*2 end
    end
    return false
end

-- Carry fractional interest until a due date or payoff. Never accrue on arrears.
function F.balance(l)
    return l.principal + l.interest + round(l.accrual / 1200)
end

function F.nextRating(score)
    for _,band in ipairs(ratings) do
        if score < band.min then return band end
    end
end

function F.recentLoss(n)
    return min(100,10*min(5,max(0,n-1))+5*max(0,n-6))
end

-- Raw integer inputs are the saved and transmitted snapshot. The client can
-- derive display values without recomputing a score or reading the live farm.
local function contributions(snapshot)
    local debt,assets = snapshot.debt,snapshot.assets
    local ratio = debt == 0 and 0 or (assets <= 0 and 10 or min(10,debt*10/assets))
    local i = floor(ratio)
    local leverage = 0
    if i < 10 then
        leverage = debtCurve[i+1] + (ratio-i)*(debtCurve[i+2]-debtCurve[i+1])
    end
    local kinds=snapshot.mix
    local mix=(kinds.cash and 1 or 0)+(kinds.equipment and 1 or 0)
        +(kinds.land and 1 or 0)+(kinds.building and 1 or 0)
    return 2.2*snapshot.history,1.65*leverage,82.5*min(120,snapshot.age)/120,
        6.875*mix,55-0.55*F.recentLoss(snapshot.recent)
end

function F.points(snapshot)
    return {contributions(snapshot)}
end

function F.score(f, assets, save)
    local debt,recent = 0,#f.opened
    for i=1,#f.loans do debt = debt+F.balance(f.loans[i]) end
    for i=1,recent do
        if f.opened[i]>f.month-12 then break end
        recent=recent-1
    end
    local snap = save and (f.report or {}) or {}
    snap.history,snap.age,snap.recent = f.history,f.age,recent
    snap.assets,snap.debt = assets,debt
    snap.mix = snap.mix or {}
    local mix,source=snap.mix,f.mix
    mix.cash,mix.equipment,mix.land,mix.building=source.cash,source.equipment,source.land,source.building
    if save then f.report = snap end
    local history,ratio,age,mix,activity = contributions(snap)
    return round(300+history+ratio+age+mix+activity+1e-10)
end

local function record(f,l,event,change)
    f.pending = f.pending+change
    f.events[#f.events+1] = {loan=l.id,event=event,change=change}
end

-- Anchor an older statement once. Retain events from this game year only.
-- Values before the retained rows belong in Carryover, including limit adjustments.
function F.anchor(f,year,period)
    if not year or not period or (f.period==period and f.year==year) then return end
    local rows,carry={},f.history
    local last=f.period or (f.month-1)%12+1
    for _,e in ipairs(f.historyRows) do
        local mapped=period-(last-e.month)
        if mapped>=1 and mapped<=period then
            e.month=mapped
            rows[#rows+1]=e
            carry=carry-e.change
        end
    end
    f.period,f.year,f.carry,f.historyRows=period,year,carry,rows
end

local function finishHistory(f)
    local period=(f.month-1)%12+1
    local year = floor((f.month-1)/12)+1
    if f.period then
        period=f.period%12+1
        year=f.year+(period==1 and 1 or 0)
        f.period=period
    end
    if f.year ~= year then
        f.year,f.carry,f.historyRows = year,f.history,{}
    end
    for i=1,#f.events do
        local e=f.events[i]
        f.events[i]=nil
        e.month = period
        f.historyRows[#f.historyRows+1] = e
    end
    local raw = f.history+f.pending
    f.history = min(100,max(0,raw))
    if raw ~= f.history then
        f.historyRows[#f.historyRows+1] = {
            month=period,event="History limit",change=f.history-raw}
    end
    f.pending = 0
end

function F.terms(amount, annual, months, step)
    local n, r = months / step, annual * step / 1200
    local instalment = max(1,round(amount * r / (1 - (1+r)^(-n))))
    local balance, total = amount, 0
    for k=1,n do
        local cost = round(balance * annual * step / 1200)
        local due = k == n and balance + cost or min(instalment, balance + cost)
        balance, total = balance + cost - due, total + cost
    end
    return instalment, total
end

-- Prices in the shop are whole currency units. All financing and
-- settlement amounts are cents. Promotion A alone permits a 48-month term.
F.deals={
    {title="Finance discount",discount=10,down=20,term=48,reduction=0},
    {title="Special financing",discount=0,down=30,term=36,reduction=2},
    {title="Fixed configuration",discount=15,down=20,term=60,reduction=0,fixed=true}
}
function F.offerPrice(base,deal)
    return max(1,round(base*(100-F.deals[deal].discount)/100))
end
function F.offerTerms(base,deal,score)
    local plan=F.deals[deal]
    local price=F.offerPrice(base,deal)
    local down=round(price*plan.down/100)
    local q={kind="equipment",base=base,deal=deal,cost=price*100,amount=(price-down)*100,
        discount=(base-price)*100,term=plan.term,step=1,deposit=down*100}
    if score then
        q.rate=F.rating(score).rate-plan.reduction
        q.payment,q.totalInterest=F.terms(q.amount,q.rate,q.term,q.step)
    end
    return q
end

-- Recover the fraction of the discount attributable to principal paid
-- ahead of schedule. Cumulative rounding makes split payments equivalent.
function F.earlyFee(l,amount)
    local p=l.promo
    if not p or l.state~="active" then return 0 end
    local past=l.past-(l.billed or 0)
    local early=min(l.principal-past,max(0,amount-past-(l.billed or l.interest)))
    local total=min(p.original,p.early+early)
    local function charge(v) return round((v/p.original)*p.discount) end
    return charge(total)-charge(p.early),total
end
function F.refinanceFee(l,amount)
    if not l then return 0,0 end
    local early=F.earlyFee(l,amount)
    return 100000+round(amount/50)+early,early
end

local function insert(f, q, previous)
    local l = {id=previous and previous.id or f.nextId, kind=q.kind, principal=q.amount, rate=q.rate, step=q.step,
        due=q.due, maturity=f.month+q.term, payment=q.payment, missed=0,
        highest=f.score and F.rating(f.score).min or 300, eligible=false, arrears={},
        accrual=0, interest=0, past=0, state="active", items={}}
    if q.deal and q.discount>0 then
        l.promo={original=q.amount,discount=q.discount,early=0}
    end
    for _,key in ipairs(q.items) do
        f.pledged[key] = l.id
        l.items[#l.items+1] = key
    end
    if previous then
        for i,old in ipairs(f.loans) do
            if old == previous then f.loans[i] = l break end
        end
    else
        f.nextId = f.nextId + 1
        f.loans[#f.loans+1] = l
    end
    f.mix[l.kind] = true
    -- The activity factor is already zero at 16 agreements. Only the newest 16
    -- can affect a future score, since the oldest leave the window first.
    if #f.opened == 16 then table.remove(f.opened,1) end
    f.opened[#f.opened+1] = f.month
    f.revision = f.revision + 1
    return l
end

function F.new(month, assets, startingDebt)
    assert(valid(month, 10000000) and valid(startingDebt, 1000000000000))
    local f = {month=month, age=36, history=50, pending=0, revision=1, nextId=1,
               mix={}, opened={}, loans={}, pledged={}, events={}, year=1, carry=50, historyRows={}}
    if startingDebt > 0 then
        insert(f, {kind="cash", amount=startingDebt, rate=0, term=60, step=1,
            due=month+1, payment=0, items={}})
    end
    f.score = F.score(f, assets,true)
    local loan = f.loans[1]
    if loan then
        local rating = F.rating(f.score)
        loan.rate,loan.highest = rating.rate,rating.min
        loan.payment = F.terms(startingDebt,loan.rate,60,1)
    end
    return f
end

function F.find(f,id)
    for _,loan in ipairs(f.loans) do if loan.id == id then return loan end end
end

-- Use the same principal and interest split for the forecast and the actual bill.
local function installment(l,month,principal,accrual)
    local charge=round(accrual/1200)
    local capital=month>=l.maturity and principal or min(principal,max(0,l.payment-charge))
    return charge+capital,charge,capital
end

-- Both the ledger and the view expose overdue principal separately from new charges.
function F.nextPayment(l,month)
    if l.state~="active" or l.due>l.maturity then return 0 end
    local past=l.past-(l.billed or 0)
    local amount=installment(l,l.due,l.principal-past,l.accrual+(l.due-month)*l.principal*l.rate)
    return amount
end

-- Simulate only on request. Include accrued interest once in the next charge.
function F.remaining(l,month)
    local principal,interest,elapsed,count = l.principal,0,0,0
    local due,accrual = l.due,l.accrual
    while principal > 0 and count < 240 do
        local _,charge,capital = installment(l,due,principal,accrual+(due-month-elapsed)*principal*l.rate)
        interest = interest + charge
        principal = principal-capital
        count,elapsed,accrual = count+1,due-month,0
        due = due+l.step
    end
    return elapsed,l.principal+interest,count
end

-- Inventory contains only eligible equipment belonging to this farm.
function F.quote(f, req, inventory)
    local old,remaining,cost
    if req.replace then
        old = F.find(f,req.replace)
        if not old or not old.eligible or old.state ~= "active" or #old.arrears > 0 then
            return nil,"Refinancing unavailable"
        end
        remaining,cost = F.remaining(old,f.month)
        if req.kind ~= old.kind or req.amount ~= F.balance(old) or req.cost ~= 0 then
            return nil,"Loan changed"
        end
    end
    -- Only a server-verified equipment purchase can supply promotion data.
    -- No market fields are accepted by the network cash-loan command.
    local deal
    if req.deal then
        if old or req.kind~="equipment" or not F.deals[req.deal] or not valid(req.base,10000000000)
            or req.base<1 then return nil,"Invalid promotion" end
        deal=F.offerTerms(req.base,req.deal,f.score)
        if req.term~=deal.term or req.step~=deal.step or req.amount~=deal.amount or req.cost~=deal.cost then
            return nil,"Offer terms changed"
        end
    end
    if not F.durations[req.kind] or not valid(req.amount,1000000000000) or req.amount < 100
       or (not deal and not F.allowed(req.kind,req.term,req.step)) or (old and req.term > remaining+24)
       or not valid(req.cost,1000000000000)
       or (req.kind == "cash" and req.cost ~= 0)
       or (not old and req.kind ~= "cash" and req.cost < req.amount) then return nil,"Invalid terms" end
    for _,l in ipairs(f.loans) do
        if l.state ~= "active" then return nil,"Clear the default first" end
    end
    local items, seen, values, value = {}, {}, {}, 0
    local least = math.huge
    for _,key in ipairs(req.items) do
        local item = inventory[key]
        if not item or seen[key] or (f.pledged[key] and (not old or f.pledged[key] ~= old.id))
           or not valid(item.value,1000000000000)
           or item.value == 0 then return nil,"Check the collateral" end
        items[#items+1], seen[key], values[key] = key, true, item.value
        value = value + item.value
        least = min(least,item.value)
    end
    local cap = F.capacity(f.score,value)
    if req.amount > cap then return nil,"Insufficient collateral" end
    local annual = deal and deal.rate or F.rating(f.score).rate
    local fee,earlyFee = F.refinanceFee(old,req.amount)
    local payment, interest = F.terms(req.amount,annual,req.term,req.step)
    return {kind=req.kind, amount=req.amount, cost=req.cost, term=req.term, step=req.step,
        due=f.month+req.step, rate=annual, payment=payment, totalInterest=interest,
        deal=req.deal,base=deal and deal.base,discount=deal and deal.discount,earlyFee=earlyFee,
        replace=req.replace, fee=fee, resale=value, netCost=old and (req.amount+interest+fee-cost) or 0,
        excess=#items>1 and F.capacity(f.score,value-least)>=req.amount,
        deposit=max(0,req.cost-req.amount), items=items, values=values, cap=cap, revision=f.revision}
end

local function release(f,l)
    for _,key in ipairs(l.items) do f.pledged[key] = nil end
    l.items = {}
end

function F.accept(f, offer, inventory, cash)
    if offer.revision ~= f.revision then return nil,"Offer expired" end
    local q, reason = F.quote(f,offer,inventory)
    if not q then return nil,reason end
    for key,v in pairs(q.values) do
        if offer.values[key] ~= v then return nil,"Resale value changed" end
    end
    if q.fee~=offer.fee or q.rate~=offer.rate then return nil,"Offer terms changed" end
    if cash < q.deposit and q.deposit > 0 then return nil,"Insufficient down payment" end
    if q.replace then
        if q.fee > cash then return nil,"Insufficient cash for the refinancing fee" end
        local old = F.find(f,q.replace)
        release(f,old)
        return insert(f,q,old)
    end
    return insert(f,q)
end

local function close(f,l)
    release(f,l)
    if l.state == "active" then record(f,l,"Paid in full",2) end
    l.state = "closed"
end

local function compact(f)
    local n = 0
    for i,l in ipairs(f.loans) do
        if l.state ~= "closed" then
            n = n+1
            if n ~= i then f.loans[n] = l end
        end
    end
    for i=#f.loans,n+1,-1 do f.loans[i] = nil end
end

-- Retain the original due date of every unpaid installment. At most four
-- monthly installments can be outstanding before the default check.
local function apply(f,l,amount)
    while amount > 0 and l.arrears[1] do
        local bill = l.arrears[1]
        local interest = min(bill.interest,amount)
        local capital = min(bill.principal,amount-interest)
        bill.interest,bill.principal = bill.interest-interest,bill.principal-capital
        l.interest,l.past = l.interest-interest,l.past-capital
        l.principal,amount = l.principal-capital,amount-interest-capital
        if bill.principal+bill.interest == 0 then table.remove(l.arrears,1) end
    end
    l.missed = #l.arrears
    if amount > 0 then
        local capital = min(l.principal,amount)
        l.principal = l.principal-capital
        if amount > capital then l.accrual = 0 end
    end
    if F.balance(l) == 0 then close(f,l) end
end

function F.pay(f,id,amount,cash)
    local l = F.find(f,id)
    if not l then return nil,"Unknown loan" end
    local debt = F.balance(l)
    if not valid(amount,debt) or amount == 0 or amount > cash then
        return nil,"Check the amount and available cash"
    end
    if l.state == "settling" and amount ~= debt then
        return nil,"Only full payoff can cancel a pending sale"
    end
    if amount >= l.principal+l.interest and amount ~= debt then return nil,"Include accrued interest" end
    local fee,early=F.earlyFee(l,amount)
    if amount+fee>cash then return nil,"Check the amount and available cash" end
    if early then l.promo.early=early end
    apply(f,l,amount)
    compact(f)
    f.revision = f.revision+1
    return true,nil,fee
end

-- Only a confirmed removal or confirmed absence advances the locked order.
local function settle(f,l,sell)
    local surplus = 0
    while l.state == "settling" and #l.items > 0 do
        local key = l.items[1]
        local value = sell(key)
        if not valid(value,1000000000000) then break end
        table.remove(l.items,1)
        f.pledged[key] = nil
        local debt = F.balance(l)
        apply(f,l,min(debt,value))
        surplus = surplus + max(0,value-debt)
    end
    if l.state == "settling" and #l.items == 0 then l.state = "shortfall" end
    return surplus
end

local function billDue(f,l,month,cash)
    local amount,charge,capital = installment(l,month,l.principal-l.past,l.accrual)
    l.accrual,l.due = 0,month+l.step
    if amount == 0 then return 0 end
    -- The normal payment path never allocates an overdue record.
    if not l.arrears[1] and cash >= amount then
        l.principal = l.principal-capital
        record(f,l,"On time",l.step)
        if l.principal == 0 then close(f,l) end
        return amount
    end
    l.interest,l.past = l.interest+charge,l.past+capital
    l.arrears[#l.arrears+1] = {month=month,principal=capital,interest=charge}
    return 0
end

local function collect(f,l,cash)
    local paid = 0
    while l.arrears[1] do
        local bill = l.arrears[1]
        local amount = bill.principal+bill.interest
        -- A missed final payment can have additional accrued interest on retry.
        if #l.arrears == 1 and bill.principal == l.principal then amount = F.balance(l) end
        if amount > cash-paid then break end
        paid = paid+amount
        if bill.month == f.month then record(f,l,"On time",l.step) end
        apply(f,l,amount)
    end
    l.missed = #l.arrears
    if l.missed > 0 then
        if l.arrears[l.missed].month == f.month then record(f,l,"Missed payment",-10) end
        if f.month >= l.arrears[1].month+3 then
            -- Capitalize all remaining charges once. No further interest accrues.
            l.principal,l.accrual,l.interest,l.past = F.balance(l),0,0,0
            l.promo=nil -- Default accelerates the debt. No voluntary prepayment remains.
            l.rate,l.arrears,l.missed,l.eligible = 0,{},0,false
            l.defaultMonth = f.month
            if #l.items > 0 then
                l.state,l.deadline = "settling",f.month+1
            else
                l.state = "shortfall"
            end
            record(f,l,"Default",-20)
        end
    end
    return paid
end

function F.advance(f,month,cash,assets,sell)
    if month <= f.month then return 0 end
    assert(month == f.month+1, "Process consecutive periods")
    f.month = month
    local delta = 0
    for _,l in ipairs(f.loans) do
        if l.state == "active" then
            l.accrual = l.accrual + l.principal*l.rate
            if month == l.due and month <= l.maturity then
                delta = delta-billDue(f,l,month,cash+delta)
            end
            if #l.arrears > 0 then delta = delta-collect(f,l,cash+delta) end
        elseif l.state == "settling" and month >= l.deadline then
            delta = delta + settle(f,l,sell)
        end
    end
    compact(f)
    while f.opened[1] and month-f.opened[1] >= 12 do table.remove(f.opened,1) end
    finishHistory(f)
    f.age = min(120,f.age+1)
    local previous = F.rating(f.score).min
    f.score = F.score(f,assets()+cash+delta,true)
    local rating = F.rating(f.score).min
    if previous ~= rating then
        for _,l in ipairs(f.loans) do
            if l.state == "active" then
                if rating < previous then l.eligible = false end
                if rating > l.highest then l.highest,l.eligible = rating,true end
            end
        end
    end
    f.revision = f.revision+1
    return delta
end
