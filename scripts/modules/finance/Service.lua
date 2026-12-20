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

local function summary(f,game,id,session,message)
    local result = {score=f.score, month=f.month, cash=game:cash(id), loans={}, items={}, message=message or ""}
    for _,l in ipairs(f.loans) do
        local remaining
        if l.eligible and l.state == "active" and #l.arrears == 0 then
            remaining = F.remaining(l,f.month)
        end
        result.loans[#result.loans+1] = {remaining=remaining,
            billed=l.interest,deadline=l.deadline,highest=l.highest,
            principal=l.principal,accrual=l.accrual,maturity=l.maturity,
            oldest=l.arrears[1] and l.arrears[1].month, id=l.id, kind=l.kind, due=l.due, step=l.step,
            amount=F.balance(l), payment=l.payment, past=l.past+l.interest,
            missed=l.missed, state=l.state, rate=l.rate, items=l.items}
    end
    for key,item in pairs(game:inventory(id)) do
        result.items[#result.items+1] = {key=key, name=item.name, value=item.value, lock=f.pledged[key] or 0}
    end
    table.sort(result.items,function(a,b)
        if a.value ~= b.value then return a.value < b.value end
        return a.key < b.key
    end)
    session.items = result.items
    return result
end

-- The client selects server-issued item indices. It cannot supply an item value.
function S.request(data,game,id,session,old,op,args)
    local f = data.farms[id]
    local function view(message) return summary(f,game,id,session,message) end
    -- Stage the ledger until the game accepts the cash change. No view or quote clones it.
    local function stage()
        -- Only month-end updates the posted statement. Transactions append to
        -- pending events, which must stay isolated until the cash post succeeds.
        local state={}
        for k,v in pairs(f) do
            if k~="report" and k~="historyRows" then state[k]=v end
        end
        local copy=LFSOCore.unpack(LFSOCore.pack(state))
        copy.report,copy.historyRows=f.report,f.historyRows
        return copy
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
        return {credit=LFSOCore.unpack(LFSOCore.pack(report))}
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
        local q,reason = F.quote(f,req,game:inventory(id))
        if not q then return view(reason) end
        session.offer,session.items = q,old.items
        return {offer=q, month=f.month}
    end
    if op == "accept" and old.offer then
        local offer = old.offer
        local copy = stage()
        local l,reason = F.accept(copy,offer,game:inventory(id),game:cash(id))
        if not l then return view(reason) end
        if offer.replace then
            commit(copy,-offer.fee)
            return view("Loan "..l.id.." refinanced")
        end
        commit(copy,offer.amount)
        return view("Loan "..l.id.." funded")
    end
    if op == "pay" then
        local copy = stage()
        local ok,reason = F.pay(copy,args.id,args.amount,game:cash(id))
        if not ok then return view(reason) end
        commit(copy,-args.amount)
        return view("Payment recorded")
    end
    return view("Request expired")
end
