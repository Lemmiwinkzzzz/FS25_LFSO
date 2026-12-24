-- The save holds only stable model keys, lot seeds, identifiers and deadlines.
-- Generation uses a private sequence so browsing cannot affect the simulation.
LFSOMarket={id="market",optionalOnUpgrade=true}
local M=LFSOMarket
local floor,min,max=math.floor,math.min,math.max
local function random(seed)
    return function(a,b)
        seed=(seed*48271)%2147483647
        return a+floor((b-a+1)*seed/2147483647)
    end
end
local function integer(v)
    return type(v)=="number" and v==floor(v) and v>0
end
function M.prepare(state)
    if not state then
        local seed=math.random(1,1000000000)
        return {version=1,seed=seed,origin=seed,serial=0,groups={}}
    end
    assert(state.version==1 and integer(state.seed) and integer(state.origin) and integer(state.serial+1) and type(state.groups)=="table",
        "Invalid equipment market")
    local seen={}
    for _,lots in pairs(state.groups) do
        for _,l in ipairs(lots) do
            assert(integer(l.id) and l.id<=state.serial and not seen[l.id] and integer(l.seed)
                and integer(l.expires) and type(l.key)=="string","Invalid equipment listing")
            seen[l.id]=true
        end
    end
    return state
end

local function count(roll)
    local n=roll(1,100)
    if n<=10 then return roll(1,4) end
    if n<=90 then return roll(5,10) end
    return roll(11,20)
end

-- Keep existing lots until their own expiry. Reconcile removed store items
-- and categories on load. A monthly target never evicts a live listing.
function M.advance(state,catalog,month)
    if #catalog.order==0 then return end
    local groups=state.groups
    for name in pairs(groups) do
        if name~="@" and not catalog.groups[name] then groups[name]=nil end
    end
    local function fill(name,models,target,offer)
        local lots=groups[name] or {}
        groups[name]=lots
        local used={}
        for j=#lots,1,-1 do
            local l=lots[j]
            local m=catalog.byKey[l.key]
            if not m or l.expires<=month or (not offer and not m.categories[name]) then
                table.remove(lots,j)
            else used[m.key]=true end
        end
        while #lots<target do
            state.serial=state.serial+1
            state.seed=state.seed*48271%2147483647
            local roll=random(state.seed%2147483600+31)
            local index=roll(1,#models)
            if offer then
                while used[models[index].key] do index=index%#models+1 end
            end
            local m=models[index]
            used[m.key]=true
            lots[#lots+1]={key=m.key,id=state.serial,seed=state.seed,
                expires=month+roll(1,offer and 2 or 4)}
        end
    end
    for _,name in ipairs(catalog.order) do
        local group=catalog.groups[name]
        -- Keep a stable target within the month, including after a reload.
        local seed=(month*104729+group.index*9973+state.origin)%2147483646+1
        local target=count(random(seed))
        fill(name,group.models,target,false)
    end
    fill("@",catalog.models,min(8,#catalog.models),true)
end

M.status={"No records","Fragmented","Detailed","Meticulous"}
M.work={
    {"Maintenance","Engine","Oil change"},
    {"Maintenance","Fuel system","Fuel filter change"},
    {"Maintenance","Equipment","Grease moving parts"},
    {"Maintenance","Equipment","Check bearings"},
    {"Repair","Electrical","Work light repair"},
    {"Repair","Engine","Drive belt replacement"},
    {"Repair","Equipment","Bearing replacement"},
    {"Repair","Equipment","Frame repair"},
    {"Maintenance","Engine","Air filter change"}
}
M.issues={"No issues reported.","The engine sometimes needs a second start.",
    "The work lights sometimes go out.","The engine loses power under load.",
    "There is play in a mounting point.","There is an unusual noise during use."}
local use={
    {"Used on our own farm.","We shared this with a neighbour.","Most of the work was seasonal.","Used on several farms during harvest."},
    {"Used for light haulage.","Used mainly around the yard.","Used for fieldwork and transport.","Worked long shifts during harvest."}
}
local history={
    "The paperwork went missing during a move.","The last owner kept the receipts.",
    "Some of the receipts are in the cab.","We kept the workshop invoices.",
    "Every visit to the workshop is in the log.","Our mechanic kept a service log.",
    "It could use a thorough check.","It has been standing for a while.",
    "It needs some attention.","We serviced it before each season."
}
local sale={"We need the space this week.","The replacement arrives tomorrow.",
    "We sold some land and need less equipment.","We changed to a larger model.",
    "We can wait for the right offer.","We no longer need it for contract work."}

function M.noteLines(row)
    return {use[row.powered and 2 or 1][row.use],history[row.note],sale[row.reason]}
end

-- Price noise and documentation are independent of the hidden wear roll.
-- A missing receipt is not evidence of a missed service.
function M.describe(lot,model,category)
    local roll=random(lot.seed%2147483627+19)
    local ids,base=LFSOCatalog.options(model,roll)
    local r={id=lot.id,model=model.index,category=category,base=base,options=ids,records={}}
    if category==0 then
        r.expires=lot.expires
        r.price=max(1,floor(base*(100-roll(4,18))/100+.5))
        return r
    end
    local near=roll(1,100)<=14
    r.age=near and roll(1,9) or roll(6,144)
    r.use,r.reason=roll(1,4),roll(1,6)
    r.hours=near and roll(1,29) or max(5,floor(r.age*roll(10,54)/10)+r.use*roll(8,75))
    local care=roll(1,100)
    local condition=max(0,min(100,100-floor(r.hours/12)-floor(r.age/8)+floor((care-55)/3)+roll(-13,10)))
    if not near and roll(1,100)<=5 then condition=0 end
    local pct=93-floor(r.age/6)-floor(r.hours/22)-floor((100-condition)/4)+roll(-28,17)
    if r.reason<=2 then pct=pct-roll(5,21) end
    if near and roll(1,100)<=13 then pct=roll(101,112)
    else pct=min(99,pct) end
    r.price=max(1,floor(base*max(12,pct)/100+.5))
    local fault=condition<85 and roll(1,100)>condition
    r.issue=1
    if fault and roll(1,100)<=55 then r.issue=model.powered and roll(2,4) or roll(5,6) end
    local evidence=roll(1,100)
    r.docs=evidence<=22 and 1 or evidence<=55 and 2 or evidence<=85 and 3 or 4
    r.note=r.docs==1 and roll(1,2) or r.docs==2 and 3 or r.docs==3 and 4 or roll(5,6)
    if fault and r.issue==1 and roll(1,100)<=65 then r.note=roll(7,9)
    elseif care>80 and roll(1,100)<=40 then r.note=10 end
    local function log(at,work)
        if r.docs==4 or (r.docs==3 and roll(1,100)<=82) or (r.docs==2 and roll(1,100)<=40) then
            r.records[#r.records+1]={at,work}
        end
    end
    if r.docs>1 then
        for at=100,r.hours,100 do
            if care>=30 or roll(1,100)<=50 then
                log(at,model.powered and 1 or 3)
                if at%200==0 then log(at,model.powered and 2 or 4) end
                if model.powered and at%300==0 then log(at,9) end
            end
        end
        for _=1,roll(0,min(5,floor(r.hours/72))) do
            log(roll(1,r.hours),model.powered and roll(5,6) or roll(7,8))
        end
        table.sort(r.records,function(a,b) return a[1]>b[1] or (a[1]==b[1] and a[2]<b[2]) end)
    end
    if #r.records==0 then
        r.docs=1
        if r.note>=3 and r.note<=6 then r.note=roll(1,2) end
    end
    -- Private details are retained on the server only.
    r.private={care=care,condition=condition,fault=fault,dirt=min(100,max(0,100-care+roll(-40,40)))}
    return r
end
