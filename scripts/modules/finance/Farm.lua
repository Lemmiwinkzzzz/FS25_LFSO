-- Game boundary. Price and balance conversions happen only here.
LFSOFarm = {}
local G = LFSOFarm
local function cents(n) return math.floor(n*100+0.5) end
local function farm(id) return g_farmManager:getFarmById(id) end

function G:exists(id)
    return id ~= nil and id ~= FarmManager.SPECTATOR_FARM_ID and id > 0 and farm(id) ~= nil
end

function G:authorize(peer)
    if peer == self then
        local id = g_currentMission:getFarmId()
        if self:exists(id) and (g_currentMission.missionInfo.isMultiplayer == false
            or g_currentMission:getHasPlayerPermission(Farm.PERMISSION.MANAGE_RIGHTS)) then return id end
        return nil
    end
    local uid = g_currentMission.userManager:getUserIdByConnection(peer)
    if uid == nil then return nil end
    local owner = g_farmManager:getFarmByUserId(uid)
    local player = owner and owner.userIdToPlayer and owner.userIdToPlayer[uid]
    if player and player.isFarmManager == true and self:exists(owner.farmId) then return owner.farmId end
end

-- Read the server calendar only. A missing year leaves dates relative.
function G:calendar()
    local env=g_currentMission.environment
    local year,period=env.currentYear,env.currentPeriod
    if type(year)~="number" or year<0 or year~=math.floor(year)
        or type(period)~="number" or period<1 or period>12 or period~=math.floor(period) then return end
    local latitude=env.daylight and env.daylight.latitude
    if type(latitude)~="number" then return end
    -- Convert the March or September start to a January-based statement.
    local index=period-1+(latitude<0 and 8 or 2)
    return year+math.floor(index/12),index%12+1
end

function G:cash(id) return cents(farm(id):getBalance()) end
function G:post(id,delta)
    g_currentMission:addMoney(delta/100,id,MoneyType.LOAN,true,true)
end

local function vehicles()
    local system = g_currentMission.vehicleSystem
    if system.getVehicles then return system:getVehicles() end
    return assert(system.vehicles)
end

local function owned(v,id)
    return not v.isDeleted and not v.markedForDeletion and v:getOwnerFarmId() == id
end

function G:opening(id,fresh)
    local debt = farm(id).loan
    assert(type(debt) == "number","Missing loan balance")
    return fresh and cents(math.max(0,debt)) or 0
end

function G:finishOpening(id,fresh)
    if not fresh then
        for _,v in ipairs(self.leases[id] or {}) do
            if owned(v,id) and v.propertyState == VehiclePropertyState.LEASED then
                g_currentMission:removeLeasedItem(v)
                v.propertyState = VehiclePropertyState.OWNED
                g_currentMission:addOwnedItem(v)
            end
        end
    end
    farm(id).loan = 0
end

-- Build one farm-wide asset snapshot per month across all farms.
function G:totals(convertLeases)
    local totals, seen = {}, {}
    if convertLeases then self.leases = {} end
    local function add(id,v)
        if id and id > 0 and v and v > 0 then totals[id] = (totals[id] or 0)+cents(v) end
    end
    for key,land in pairs(g_farmlandManager:getFarmlands()) do
        add(g_farmlandManager:getFarmlandOwner(land.id or key),land.price)
    end
    for _,b in pairs(g_currentMission.placeableSystem.placeables) do
        if not seen[b] and not b.isDeleted and b.getMonetaryValue then
            seen[b] = true
            add(b:getOwnerFarmId(),b:getMonetaryValue())
        end
    end
    for _,v in pairs(vehicles()) do
        if convertLeases and not v.isDeleted and v.propertyState == VehiclePropertyState.LEASED then
            local id = v:getOwnerFarmId()
            if id and id > 0 then
                self.leases[id] = self.leases[id] or {}
                table.insert(self.leases[id],v)
            end
        end
        if not seen[v] and not v.isDeleted and not v.markedForDeletion and
            (v.propertyState == VehiclePropertyState.OWNED or
            (convertLeases and v.propertyState == VehiclePropertyState.LEASED)) and v:getCanBeSold() then
            seen[v] = true
            add(v:getOwnerFarmId(),v:getSellPrice())
        end
    end
    return totals
end

function G:assets(id)
    if self.values then return self.values[id] or 0 end
    return self:totals(false)[id] or 0
end

-- Transient reference for the client display. The loan uses the permanent key.
function G:displayId(v)
    if g_currentMission.missionInfo.isMultiplayer and NetworkUtil and NetworkUtil.getObjectId then
        local ok,id=pcall(NetworkUtil.getObjectId,v)
        if ok and type(id)=="number" and id>0 then return id end
    end
end

function G:equipmentImage(item,farmId)
    local system=g_currentMission.vehicleSystem
    local vehicle
    if item.net and NetworkUtil and NetworkUtil.getObject then
        vehicle=NetworkUtil.getObject(item.net)
    elseif system and system.getVehicleByUniqueId then
        vehicle=system:getVehicleByUniqueId(item.key)
    end
    if not vehicle or not vehicle.getOwnerFarmId or not owned(vehicle,farmId)
        or not vehicle.getImageFilename then return end
    return vehicle:getImageFilename()
end

-- Exclude carriers whose cargo can be a separate vehicle, object or animal.
local function unsupported(v)
    return v.spec_livestockTrailer or v.spec_baleLoader or v.spec_baleWrapper
        or v.spec_dynamicMountAttacher or v.spec_tensionBelts or v.spec_objectStorage
end

-- Only a client view needs the configured model and brand.
-- Some model names already contain the brand. Keep the supplied spelling.
function G:equipmentName(v,key)
    local named,model=pcall(v.getName,v)
    if not named or type(model)~="string" or model=="" then return key end
    if not v.getFullName then return model end
    local ok,full=pcall(v.getFullName,v)
    if not ok or type(full)~="string" or full=="" then return model end
    if #full>#model and full:sub(-#model)==model then
        local prefix=full:sub(1,#full-#model)
        if (model.." "):sub(1,#prefix):lower()==prefix:lower() then return model end
    end
    return full
end

function G:inventory(id,checkFleet)
    local items,seen = {},{}
    local complete = true
    for _,v in pairs(vehicles()) do
        local eligible = owned(v,id) and v.propertyState == VehiclePropertyState.OWNED
            and not unsupported(v) and v:getCanBeSold()
        if eligible or checkFleet then
            local key = v.getUniqueId and v:getUniqueId()
            if type(key) ~= "string" or key == "" then
                complete = false
            elseif seen[key] then
                items[key] = nil
            else
                seen[key] = true
                if eligible then
                    local value = cents(v:getSellPrice())
                    if value > 0 then items[key]={vehicle=v,value=value} end
                end
            end
        end
    end
    -- Only a complete server snapshot can prove that an ID is missing.
    return items,checkFleet and complete and seen or nil
end

function G:recover(id,item,key)
    local v = item and item.vehicle
    if not g_server or not v or not owned(v,id) or v.propertyState ~= VehiclePropertyState.OWNED
        or v:getUniqueId() ~= key or unsupported(v) or not v:getCanBeSold()
        or v.isResetInProgress or v.isDeleting then return nil end
    local value = cents(v:getSellPrice())
    if value <= 0 or value ~= item.value then return nil end
    -- Use the engine deletion hooks for AI, the driver and implement joints.
    -- The fleet snapshot is not the live vehicle array. Delete only this ID.
    -- No shop transaction or separate cargo payout is made.
    v:delete(true)
    if not v.isDeleted then return nil end
    if self.values then self.values[id] = math.max(0,(self.values[id] or 0)-value) end
    return value
end

function G:pledged(v)
    if not v or not self.core then return false end
    local f = self.core.data.modules.finance.farms[v:getOwnerFarmId()]
    return f and f.pledged[v:getUniqueId()] ~= nil
end
