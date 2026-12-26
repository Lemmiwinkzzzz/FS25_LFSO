-- Save only the lot identity, generator inputs, promotion and deadline.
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
        return {version=3,seed=seed,origin=seed,serial=0,groups={}}
    end
    assert((state.version==1 or state.version==2 or state.version==3) and integer(state.seed) and integer(state.origin) and integer(state.serial+1) and type(state.groups)=="table",
        "Invalid equipment market")
    local seen={}
    for name,lots in pairs(state.groups) do
        for i,l in ipairs(lots) do
            assert(integer(l.id) and l.id<=state.serial and not seen[l.id] and integer(l.seed)
                and integer(l.expires) and type(l.key)=="string","Invalid equipment listing")
            -- Older listings reproduce their original prices and service logs.
            if state.version==1 then l.legacy=true end
            if name=="@" then
                if state.version<3 then l.deal=(i-1)%3+1 end
                assert(integer(l.deal) and l.deal<=3,"Invalid equipment promotion")
            end
            seen[l.id]=true
        end
    end
    state.version=3
    return state
end

-- Draw a target once per category and month. Surviving listings count
-- towards it. A model is one catalog key, regardless of its options.
function M.target(size,roll)
    local n=roll(1,100)
    if size<1 then return 0,0 end
    if size==1 then return n<=95 and 0 or 1,1 end
    if size==2 then return n<=90 and 0 or roll(1,2),1 end
    if size<=5 then return n<=70 and 0 or roll(1,3),1 end
    if size<=10 then
        if n<=45 then return 0,2 end
        return n<=95 and roll(1,5) or roll(6,10),2
    end
    if n<=25 then return 0,3 end
    if n<=85 then return roll(1,5),3 end
    if n<=97 then return roll(6,10),3 end
    return roll(11,20),3
end

-- Keep existing lots until their own expiry. Reconcile removed store items
-- and categories on load. A monthly target never evicts a live listing.
function M.advance(state,catalog,month)
    if #catalog.order==0 then return end
    local groups=state.groups
    for name in pairs(groups) do
        if name~="@" and not catalog.groups[name] then groups[name]=nil end
    end
    local function fill(name,models,target,limit)
        local offer=name=="@"
        local plans=offer and {0,0,0}
        local lots=groups[name] or {}
        groups[name]=lots
        local used={}
        for j=#lots,1,-1 do
            local l=lots[j]
            local m=catalog.byKey[l.key]
            if not m or l.expires<=month or (not offer and not m.categories[name]) then
                table.remove(lots,j)
            else
                used[m.key]=(used[m.key] or 0)+1
                if offer then plans[l.deal]=plans[l.deal]+1 end
            end
        end
        while #lots<target do
            state.serial=state.serial+1
            state.seed=state.seed*48271%2147483647
            local roll=random(state.seed%2147483600+31)
            local index=roll(1,#models)
            -- The target never exceeds the pool capacity. Bound the search
            -- even when older saves contain more copies than today's limit.
            for _=1,#models do
                if (used[models[index].key] or 0)<limit then break end
                index=index%#models+1
            end
            local m=models[index]
            used[m.key]=(used[m.key] or 0)+1
            local deal
            if offer then
                local fewest=min(plans[1],plans[2],plans[3])
                deal=roll(1,3)
                while plans[deal]~=fewest do deal=deal%3+1 end
                plans[deal]=plans[deal]+1
            end
            lots[#lots+1]={key=m.key,id=state.serial,seed=state.seed,deal=deal,
                expires=month+roll(1,offer and 2 or 4)}
        end
    end
    for _,name in ipairs(catalog.order) do
        local group=catalog.groups[name]
        -- Keep a stable target within the month, including after a reload.
        local seed=(month*104729+group.index*9973+state.origin)%2147483646+1
        -- Mix consecutive months before the first draw to avoid a repeating
        -- monthly progression through the probability bands.
        seed=(seed*(31+seed%65521))%2147483646+1
        local target,limit=M.target(#group.models,random(seed))
        fill(name,group.models,target,limit)
    end
    fill("@",catalog.models,min(8,#catalog.models),1)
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
-- Only describe work that the category supports. Unknown equipment uses
-- neutral wording. Meter readings are tenths of an operating hour.
local tasks={}
local function task(names,work)
    for name in names:gmatch("%S+") do tasks[name]=work end
end
task("BEETLOADING","loading sugar beets")
task("BEETHARVESTERS BEETHARVESTERCUTTERS","harvesting sugar beets")
task("TRACTORSS TRACTORSM TRACTORSL","fieldwork")
task("TRUCKS TRAILERS TRAILERSSEMI TRAILERSCHANGINGSYSTEM","hauling loads")
task("CARS","farm trips")
task("FORKLIFTS","moving pallets")
task("FRONTLOADERS FRONTLOADERVEHICLES FRONTLOADERTOOLS SKIDSTEERVEHICLES SKIDSTEERTOOLS TELELOADERTOOLS TELELOADERVEHICLES WHEELLOADERTOOLS WHEELLOADERVEHICLES","loader work")
task("LOWLOADERS","moving equipment")
task("ANIMALTRANSPORT","moving livestock")
task("HARVESTERS CUTTERS CORNHEADERS SPECIALHEADERS AUGERWAGONS","harvest work")
task("CUTTERTRAILERS FORAGEHARVESTERCUTTERTRAILERS","moving headers")
task("PLOWS SPADERS SUBSOILERS DISCHARROWS POWERHARROWS CULTIVATORS ROLLERS STONEPICKERS","soil preparation")
task("SEEDERS SEEDTANKS","seeding")
task("PLANTERS","planting")
task("SPRAYERS","spraying")
task("WEEDERS","weed control")
task("MULCHERS","mulching")
task("MANURESPREADERS SLURRYTANKS SLURRYTOOLS SLURRYTRANSPORT","manure handling")
task("FERTILIZERSPREADERS","spreading fertilizer")
task("MOWERS","mowing")
task("TEDDERS WINDROWERS GRASSLANDCARE","grassland work")
task("BALELOADERS BALEWRAPPERS BALINGMISC BALERSROUND BALERSSQUARE","bale work")
task("FORAGEHARVESTERS FORAGEHARVESTERCUTTERS LOADERWAGONS","forage harvest")
task("FORAGEMIXERS","mixing feed")
task("SILOCOMPACTION LEVELER","silage work")
task("STRAWBLOWERS","bedding livestock")
task("POTATOHARVESTING","potato harvest")
task("POTATOPLANTING","planting potatoes")
task("GRAPEHARVESTERS GRAPETOOLS GRAPETRAILERS","vineyard work")
task("OLIVEHARVESTERS","olive harvest")
task("RICEHARVESTERS","rice harvest")
task("RICEPLANTERS","planting rice")
task("VEGETABLEPLANTERS","planting vegetables")
task("PEAHARVESTERS SPINACHHARVESTERS GREENBEANHARVESTERS VEGETABLEHARVESTERS","vegetable harvest")
task("SUGARCANETRANSPORT SUGARCANEPLANTERS SUGARCANEHARVESTERS","sugarcane work")
task("COTTONHARVESTERS COTTONTRANSPORT","cotton harvest")
task("WOODTRANSPORT","moving timber")
task("WOODCHIPPERS","chipping wood")
task("WINTEREQUIPMENT","winter work")

-- Generate copy locally from public facts only. Keep the seller's voice
-- stable when reopening a listing, sorting or joining another player's farm.
local reasons={
    {"Quick sale. Need the shed space.","Collect this week and make an offer.","Moving soon. Priced to go."},
    {"Replacement due next week.","New one is on order.","Trade-in fell through. Ready for pickup."},
    {"Less ground to cover now.","The farm is downsizing.","Surplus after a change of acreage."},
    {"Changed the equipment setup.","No room for two on this farm.","Changing the way the farm runs."},
    {"Price firm.","In no hurry to sell.","Sensible offers only."},
    {"No further contracts booked.","The last contract ended.","Contract work has dried up."}
}
local evidence={
    {"No paperwork with it.","The folder went missing in the move."},
    {"Nothing in writing.","No service log to pass on."},
    {"A few receipts come with it.","Only part of the file remains."},
    {"Workshop invoices included.","Receipts available on request."},
    {"Service log included.","Service book comes with it."},
    {"Records filed by operating hour.","Ask for the service file."},
    {"Worth a careful look before buying.","Check it over before making an offer."},
    {"Best to try it under load first.","Give it a good run before deciding."},
    {"Might need some attention.","Allow a little room in the repair budget."},
    {"Stored under cover.","Cleaned after use."}
}
local function meter(t)
    return string.format("%.1f h",t/10)
end
function M.sellerNote(r)
    if r.seller then return r.seller end
    local seed=((r.id%1000000)*1013+r.hours*17+r.age*37+r.reason*103)%2147483646+1
    local roll=random(seed)
    local function pick(list) return list[roll(1,#list)] end
    local reason=pick(reasons[r.reason])
    local detail=pick(evidence[r.note])
    local hint=r.note>=7 and r.note<=9
    if not hint and r.docs==1 and r.hours<30 then
        detail=pick({"No service entries yet.","No invoices to pass on."})
    elseif not hint and r.records[1] and roll(1,3)==1 then
        local record=r.records[1]
        detail=M.work[record[2]][3].." at "..meter(record[1]).."."
    end
    local work=tasks[r.category]
    if not work and type(r.category)=="string" and r.category:match("^FORESTRY") then work="forestry work" end
    local job=work or "farm work"
    local story
    if r.hours<30 then
        story=pick({"Bought for "..job.." and barely used.","Only "..meter(r.hours).." on the clock.",
            "Meant for "..job..", but plans changed."})
    elseif r.hours<100 or r.age<6 then
        story=pick({"Used for "..job..".","A few jobs and that was it.","Kept as a spare for "..job.."."})
    elseif r.use==4 and r.hours>=200 and r.hours>=r.age*5 then
        story=pick({"Long days of "..job..".","Earned its keep doing "..job..".","Plenty of hours on this one."})
    elseif r.age>=36 and r.use==1 then
        story=pick({"A few hours of "..job.." each year.","Kept around for the occasional job.","More time in the shed than out."})
    else
        story=pick({"Mainly used for "..job..".","Bought for "..job..".","Used on the home farm."})
    end
    -- Let the job supply the story when a seller describes a particular
    -- operation. Only claim work across multiple seasons for older listings.
    if r.hours>=30 and roll(1,2)==1 then
        local key=r.category
        if key=="BEETLOADING" then
            story=pick({"Loaded beets straight from the pile into trucks.","The last beet truck left yesterday."})
        elseif key=="RICEHARVESTERS" then
            story=pick({"Finished the last paddy before the rain.","Bought for the rice harvest."})
        elseif key=="FORKLIFTS" then
            story=pick({"Spent most of its time in the warehouse.","Mostly pallet work in the loading bay."})
        elseif key=="TRACTORSS" or key=="TRACTORSM" or key=="TRACTORSL" then
            story=pick({"Mostly yard duties.","Spent the season pulling trailers.","Used for fieldwork on the home farm."})
        elseif key=="BALERSROUND" or key=="BALERSSQUARE" then
            story=pick({"Finished the last cut with it.","Mostly straw after harvest."})
        elseif key=="TRUCKS" then
            story=pick({"Short runs between the yard and the mill.","Mostly local deliveries."})
        elseif r.age>=36 and r.use==1 then
            story="The spare for the past two seasons."
        end
    end
    -- A terse advert, a personal story, a workshop record, an urgent sale
    -- and a cautious account need different structures, not just synonyms.
    local voice=roll(1,7)
    local text
    if voice==1 then text=hint and detail or reason
    elseif voice==2 then text=story.." "..detail
    elseif voice==3 then text=meter(r.hours).." on the meter — "..detail
    elseif voice==4 then text=reason.." "..(hint and detail or story)
    elseif voice==5 then text=detail.." "..reason
    elseif voice==6 then text=story.." "..reason.." "..detail
    elseif r.issue>1 then text=M.issues[r.issue].." "..(hint and detail or reason)
    else text=hint and detail or story end
    r.seller=text
    return text
end

-- Light through intensive use, in tenths of an hour per game year.
local rates={{20,32},{33,49},{50,72},{73,96}}
local function operatingHours(roll,r,near)
    local rate=rates[r.use]
    if near then return roll(1,min(29,r.age*5)) end
    return max(1,floor((r.age*roll(rate[1],rate[2])+6)/12))
end

-- Price noise and documentation are independent of the hidden wear roll.
-- A missing receipt is not evidence of a missed service.
function M.describe(lot,model,category)
    local roll=random(lot.seed%2147483627+19)
    local ids,base=LFSOCatalog.options(model,roll)
    local r={id=lot.id,model=model.index,category=category,base=base,options=ids,records={}}
    if category==0 then
        r.expires,r.deal=lot.expires,lot.deal
        r.price=LFSOFinance.offerPrice(base,r.deal)
        return r
    end
    local near=roll(1,100)<=14
    r.age=near and roll(1,9) or roll(6,144)
    r.use,r.reason=roll(1,4),roll(1,6)
    if lot.legacy then
        r.hours=near and roll(1,29) or max(5,floor(r.age*roll(10,54)/10)+r.use*roll(8,75))
    else
        r.hours=operatingHours(roll,r,near)
    end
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
