LFSOService = {id="finance"}
local S, F = LFSOService, LFSOFinance
function S.prepare(data)
    if not data then return {version=3,farms={}} end
    assert((data.version == 1 or data.version == 2 or data.version == 3) and type(data.farms) == "table")
    for id,f in pairs(data.farms) do
        assert(type(id) == "number" and f.score >= 300 and f.score <= 850 and f.month >= 0)
        assert(f.history >= 0 and f.history <= 100 and f.age >= 36 and f.age <= 120)
        assert(f.revision > 0 and type(f.pending) == "number")
        local last, seen = 0, {}
        for _,l in ipairs(f.loans) do
            assert(l.id > last and l.id < f.nextId and l.principal >= l.past and l.past >= 0)
            assert(F.balance(l) > 0 and l.payment > 0 and l.interest >= 0 and l.accrual >= 0)
            assert(l.step == 1 or l.step == 3 or l.step == 12)
            if l.promo then
                local p=l.promo
                assert(l.kind=="equipment" and l.state=="active" and p.discount>0 and p.discount<=p.original
                    and p.early>=0 and p.early+l.principal<=p.original and p.original<=1000000000000
                    and p.original%1==0 and p.early%1==0 and p.discount%1==0,"Invalid promotion balance")
            end
            if data.version == 1 then
                -- Older test saves have no installment dates. Do not invent deadlines.
                assert(l.missed == 0 and l.past+l.interest == 0 and l.state == "active",
                    "Legacy loan needs installment history")
                l.arrears,l.highest,l.eligible = {},F.rating(f.score).min,false
            end
            assert(F.durations[l.kind] and F.rating(l.highest).min == l.highest)
            assert(type(l.eligible) == "boolean" and #l.arrears == l.missed and l.missed <= 3)
            local past,interest,month = 0,0,-1
            for _,bill in ipairs(l.arrears) do
                assert(bill.month > month and bill.month <= f.month and f.month-bill.month < 3)
                assert(bill.principal >= 0 and bill.interest >= 0 and bill.principal+bill.interest > 0)
                month,past,interest = bill.month,past+bill.principal,interest+bill.interest
            end
            assert(l.past == past and l.interest == interest)
            if l.state == "settling" then
                assert(#l.items > 0 and l.deadline == l.defaultMonth+1 and l.defaultMonth <= f.month)
            elseif l.state == "shortfall" then
                assert(#l.items == 0)
            end
            assert((l.state == "active" and (l.due > f.month or l.due > l.maturity) and l.rate > 0)
                or ((l.state == "shortfall" or l.state == "settling") and l.rate == 0))
            for _,key in ipairs(l.items) do
                assert(not seen[key] and f.pledged[key] == l.id)
                seen[key] = true
            end
            last = l.id
        end
        for key in pairs(f.pledged) do assert(seen[key]) end
        if data.version < 3 and not f.historyRows then
            f.year = math.floor(math.max(0,f.month-1)/12)+1
            f.carry,f.historyRows,f.events = f.history,{},{}
            if f.pending ~= 0 then f.events[1]={event="Prior transactions",change=f.pending} end
            -- The prior build saved the score but not its underlying asset value.
            -- Wait for the next scheduled calculation before showing a breakdown.
        end
        local sum,pending = f.carry,0
        for _,e in ipairs(f.historyRows) do sum=sum+e.change end
        for _,e in ipairs(f.events) do pending=pending+e.change end
        assert(sum == f.history and pending == f.pending,"Invalid payment history")
        if f.report then
            assert(f.report.history == f.history and f.report.age == f.age)
            F.points(f.report)
        end
    end
    data.version = 3
    return data
end

function S.revision(data,id)
    return data.farms[id] and data.farms[id].revision
end

function S.initialize(data,game,id,month,fresh)
    if data.farms[id] then return end
    assert(type(fresh) == "boolean","Unknown save type")
    local principal = game:opening(id,fresh)
    local f = F.new(month,game:assets(id)+game:cash(id),principal)
    if game.calendar then F.anchor(f,game:calendar()) end
    game:finishOpening(id,fresh)
    data.farms[id] = f
end

function S.period(data,game,month)
    for id,f in pairs(data.farms) do
        if game:exists(id) and month > f.month then
            assert(month-f.month <= 120, "Check save calendar")
            local inventory,seen
            local function sell(key)
                if not inventory then inventory,seen = game:inventory(id,true) end
                if seen and not seen[key] then return 0 end
                return game:recover(id,inventory[key],key)
            end
            while month > f.month do
                local delta = F.advance(f,f.month+1,game:cash(id),function() return game:assets(id) end,sell)
                if delta ~= 0 then game:post(id,delta) end
            end
        end
    end
end

-- A batch lasts only through one server dispatch. Never reuse a valuation on
-- a later request. The sorted rows contain no live vehicle references.
local function equipment(f,game,id,batch,inventory)
    local cached=batch and batch[id]
    if cached and cached.revision==f.revision then return cached.items end
    local items={}
    for key,item in pairs(inventory or game:inventory(id)) do
        local net=game.displayId and item.vehicle and game:displayId(item.vehicle)
        local name=item.name
        if item.vehicle and game.equipmentName then name=game:equipmentName(item.vehicle,key) end
        items[#items+1]={key=key,name=name or key,value=item.value,lock=f.pledged[key] or 0,net=net}
    end
    table.sort(items,function(a,b)
        if a.value~=b.value then return a.value<b.value end
        return a.key<b.key
    end)
    if batch then batch[id]={items=items,revision=f.revision} end
    return items
end

local function copyTable(t)
    local result={}
    for k,v in pairs(t) do
        result[k]=type(v)=="table" and copyTable(v) or v
    end
    return result
end

local function summary(f,game,id,session,message,batch,inventory)
    local result = {score=f.score, month=f.month, cash=game:cash(id), loans={}, message=message or ""}
    if f.period then
        result.year,result.period=f.year,f.period
    end
    for _,l in ipairs(f.loans) do
        local remaining
        if l.eligible and l.state == "active" and #l.arrears == 0 then
            remaining = F.remaining(l,f.month)
        end
        result.loans[#result.loans+1] = {remaining=remaining,
            billed=l.interest,promo=l.promo and copyTable(l.promo),deadline=l.deadline,highest=l.highest,
            principal=l.principal,accrual=l.accrual,maturity=l.maturity,
            oldest=l.arrears[1] and l.arrears[1].month, id=l.id, kind=l.kind, due=l.due, step=l.step,
            amount=F.balance(l), payment=l.payment, past=l.past+l.interest,
            missed=l.missed, state=l.state, rate=l.rate, items=copyTable(l.items)}
    end
    session.items=equipment(f,game,id,batch,inventory)
    session.cash=result.cash
    result.items=session.items
    return result
end

-- The client selects server-issued item indices. It cannot supply an item value.
function S.request(data,game,id,session,old,op,args,batch)
    local f = data.farms[id]
    local inventory
    local function view(message) return summary(f,game,id,session,message,batch,inventory) end
    local function revise(message)
        local reply=view(message)
        reply.reviewAgain=true
        return reply
    end
    if old then session.cash=old.cash end
    -- Stage the ledger until the game accepts the cash change. No view or quote clones it.
    local function stage()
        -- Only month-end updates the posted statement. Transactions append to
        -- pending events, which must stay isolated until the cash post succeeds.
        local state={}
        for k,v in pairs(f) do
            if k~="report" and k~="historyRows" then
                state[k]=type(v)=="table" and copyTable(v) or v
            end
        end
        state.report,state.historyRows=f.report,f.historyRows
        return state
    end
    local function commit(copy,delta)
        game:post(id,delta)
        data.farms[id],f = copy,copy
    end
    if op == "view" then return view() end
    if op == "report" then
        session.items = old.items
        local report={snapshot=f.report,year=f.year,carry=f.carry,rows=f.historyRows}
        -- A local host receives a Lua table directly. Keep the view independent.
        return {credit=copyTable(report)}
    end
    if op == "edit" and old.offer and old.items then
        session.items = old.items
        return {edit=true}
    end
    if op == "order" then
        local l = F.find(f,args.id)
        if not l or l.state ~= "active" or #l.items ~= #args.indices then return view("Invalid order") end
        local order,used = {},{}
        for _,i in ipairs(args.indices) do
            if used[i] or not l.items[i] then return view("Invalid order") end
            used[i],order[#order+1] = true,l.items[i]
        end
        l.items,f.revision = order,f.revision+1
        return view("Sale order saved")
    end
    if op == "quote" or op == "refinance" then
        if not old.items or type(args.indices) ~= "table" or #args.indices > 128 then return view("Invalid selection") end
        local req = {kind=args.kind, term=args.term, step=args.step, amount=args.amount, cost=args.cost, items={}}
        if op == "refinance" then
            local loan = F.find(f,args.id)
            if not loan then return view("Unknown loan") end
            req.replace,req.kind,req.amount,req.cost = loan.id,loan.kind,F.balance(loan),0
        elseif req.kind ~= "cash" then
            return view("Purchase financing requires a verified purchase")
        end
        for _,i in ipairs(args.indices) do
            if not old.items[i] then return view("Invalid item") end
            req.items[#req.items+1] = old.items[i].key
        end
        inventory=game:inventory(id)
        local q,reason = F.quote(f,req,inventory)
        if not q then return revise(reason) end
        session.offer,session.items = q,old.items
        session.cash=game:cash(id)
        return {offer=q,month=f.month,cash=session.cash}
    end
    -- The reviewed cash balance belongs to the server session. An unrelated
    -- expense or receipt must cause a new review, never an automatic retry.
    if op=="pay" or (op=="accept" and old.offer) then
        local cash=game:cash(id)
        if old.cash~=cash then
            local needed=op=="pay" and args.amount or old.offer.fee
            return revise(needed>0 and cash<needed and "Insufficient cash. Review the amount again."
                or "Cash changed. Review the new balance before confirming.")
        end
    end
    if op == "accept" and old.offer then
        local offer = old.offer
        local copy = stage()
        inventory=game:inventory(id)
        local l,reason = F.accept(copy,offer,inventory,old.cash)
        if not l then return revise(reason) end
        if offer.replace then
            commit(copy,-offer.fee)
            return view("Loan "..l.id.." refinanced")
        end
        commit(copy,offer.amount)
        return view("Loan "..l.id.." funded")
    end
    if op == "pay" then
        local copy = stage()
        local ok,reason,fee = F.pay(copy,args.id,args.amount,old.cash)
        if not ok then return view(reason) end
        commit(copy,-args.amount-fee)
        return view("Payment recorded")
    end
    return view("Request expired")
end
