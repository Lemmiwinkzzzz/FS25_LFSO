-- Link the store inventory once per mission. Never send paths, translated
-- strings or texture handles over the network.
LFSOCatalog = {}
local C = LFSOCatalog
local excluded = {
    HANDTOOLSMISC=true, HANDTOOLS=true, BIGBAGPALLETS=true, BIGBAGS=true,
    PALLETS=true, IBC=true, PALLETSILAGE=true, BALES=true, OBJECTANIMAL=true,
    CONSUMABLES=true, PALLETTANKS=true
}

local function keyOf(item)
    local file = item.xmlFilenameLower or item.xmlFilename
    if type(file) ~= "string" or file == "" then return end
    file = file:lower():gsub("\\","/")
    if item.customEnvironment and item.customEnvironment ~= "" then
        local mod = item.customEnvironment:lower()
        local at = file:find("/"..mod.."/",1,true)
        if at then return file:sub(at+1) end
        return mod.."/"..(file:match(".*/mods/[^/]+/(.+)") or file)
    end
    return file:match(".*/(data/vehicles/.+)") or file
end

local poweredCategories={
    TRACTORSS=true, TRACTORSM=true, TRACTORSL=true, TRUCKS=true, CARS=true, HARVESTERS=true,
    FORAGEHARVESTERS=true, TELELOADERVEHICLES=true, FRONTLOADERVEHICLES=true,
    WHEELLOADERVEHICLES=true, SKIDSTEERVEHICLES=true, FORKLIFTS=true
}

local function describe(store,item)
    if item.species ~= StoreSpecies.VEHICLE or not item.showInStore or item.isBundleItem
        or item.canBeSold == false or not store:getIsItemUnlocked(item)
        or type(item.price) ~= "number" or item.price < 1 or item.price > 1000000000 then return end
    local key = keyOf(item)
    if not key then return end
    local categoryNames = item.categoryNames or {item.categoryName}
    local categories,powered = {},false
    for _,name in ipairs(categoryNames) do
        local cat = store:getCategoryByName(name)
        if cat and not excluded[cat.name] and cat.type ~= "OBJECT" and cat.type ~= "HANDTOOL" then
            categories[cat.name] = cat.title or cat.name
            powered=powered or poweredCategories[cat.name]
        end
    end
    if not next(categories) then return end
    local brand = g_brandManager and item.brandIndex and g_brandManager:getBrandByIndex(item.brandIndex)
    local make = brand and brand.title or item.brandNameRaw or ""
    local name = item.name
    if type(name) ~= "string" or name == "" then return end
    local full = name
    if make ~= "" then
        local prefix = make.." "
        if name:sub(1,#prefix):lower() == prefix:lower() then name=name:sub(#prefix+1)
        else full=prefix..name end
    end
    local keys = {}
    for k,opts in pairs(item.configurations or {}) do
        if type(opts)=="table" and #opts>0 then keys[#keys+1]=k end
    end
    table.sort(keys)
    return {key=key,item=item,make=make,name=name,full=full,categories=categories,keys=keys,
        powered=powered or (item.configurations and item.configurations.motor~=nil) or false}
end

function C.build(store)
    local c = {models={},byKey={},groups={},order={},signature=1}
    if not store or not store.getItems or not StoreSpecies then return c end
    for _,item in pairs(store:getItems()) do
        local ok,m=pcall(describe,store,item)
        if ok and m and not c.byKey[m.key] then
            c.byKey[m.key]=m
            c.models[#c.models+1]=m
        end
    end
    table.sort(c.models,function(a,b) return a.key<b.key end)
    local function add(s)
        for i=1,#s do c.signature=(c.signature*31+s:byte(i))%2147483647 end
        c.signature=c.signature*31%2147483647
    end
    for index,m in ipairs(c.models) do
        m.index=index
        add(m.key)
        for _,k in ipairs(m.keys) do add(k..#m.item.configurations[k]) end
        for name,title in pairs(m.categories) do
            if not c.groups[name] then
                c.groups[name]={name=name,title=title,models={}}
                c.order[#c.order+1]=name
            end
            local list=c.groups[name].models
            list[#list+1]=m
        end
    end
    table.sort(c.order)
    for i,name in ipairs(c.order) do
        add(name)
        c.groups[name].index=i
    end
    return c
end

-- A complete factory configuration set takes precedence over independent
-- options. When dependencies are unknown, retain the store defaults.
function C.options(m,roll)
    local item=m.item
    local sets=item.configurationSets
    local set=sets and #sets>0 and sets[roll(1,#sets)]
    local ids,price={},item.price
    for _,key in ipairs(m.keys) do
        local options=item.configurations[key]
        local idx=(set and set.configurations and set.configurations[key])
            or (item.defaultConfigurationIds and item.defaultConfigurationIds[key]) or 1
        if not set and not next(item.subConfigurations or {}) and #options>1 and roll(1,100)<=45 then
            local pick=roll(1,#options)
            if options[pick] and options[pick].isSelectable~=false then idx=pick end
        end
        if type(idx)~="number" or not options[idx] then idx=1 end
        ids[key]=idx
        local option=options[idx]
        if option and type(option.price)=="number" then price=price+option.price end
    end
    if StoreItemUtil and StoreItemUtil.getDefaultPrice then
        local ok,configured=pcall(StoreItemUtil.getDefaultPrice,item,ids)
        if ok and type(configured)=="number" and configured>0 then price=configured end
    end
    return ids,math.max(1,math.floor(price+.5))
end
