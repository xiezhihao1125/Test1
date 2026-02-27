-- 倍率来源类型：1=飞行器, 2=飞行伙伴, 3=事件
local MultiplierSourceType = { Aircraft = 1, Partner = 2, Event = 3 }
local MultiplierSourceLabels = { [1] = "Aircraft", [2] = "Partner", [3] = "Event" }
local coinGainMultiplier = 1      -- 金币获取倍率
local speedMultiplier = 1         -- 飞行速度倍率
-- 倍率来源：[1]=飞行器, [2]=飞行伙伴, [3]=事件
local coinMultiplierSources = { [1] = 1, [2] = 1, [3] = 1 }
local speedMultiplierSources = { [1] = 1, [2] = 1, [3] = 1 }

local function ValidateMultiplierSource(sourceType)
    local source = tonumber(sourceType)
    return source and MultiplierSourceLabels[source] and source or nil
    end

local function RecalculateCoinMultiplier()
    local total = 1
    for _, value in pairs(coinMultiplierSources) do total = total * value end
    coinGainMultiplier = total
end

local function RecalculateSpeedMultiplier()
    local total = 1
    for _, value in pairs(speedMultiplierSources) do total = total * value end
    speedMultiplier = total
end

local function ResetEquipmentMultiplierSources()
    coinMultiplierSources[1] = 1  -- 飞行器金币倍率
    coinMultiplierSources[2] = 1  -- 飞行伙伴金币倍率
    speedMultiplierSources[1] = 1 -- 飞行器速度倍率
    speedMultiplierSources[2] = 1 -- 飞行伙伴速度倍率
end

function Init()
    coinGainMultiplier = 1
    speedMultiplier = 1
    ResetEquipmentMultiplierSources()
end

--- 同步装备倍率（从ActorModel和GoodsModelData读取装备信息）
function SyncEquipmentMultipliers()
    ResetEquipmentMultiplierSources()
    local configSystem = GetSys("ConfigSystem")
    local goodsModelData = configSystem and configSystem:GetConfigData("GoodsModelData")
    local actorModel = GetMol("ActorModel")
    if not goodsModelData or not actorModel then return end
    local aircraftCoinMultiplier, aircraftSpeedMultiplier, partnerCoinSum, partnerSpeedMultiplier = 1, 1, 0, 1
    if actorModel.GetEquipAircraftPK then
        local aircraftKey = actorModel:GetEquipAircraftPK()
        if aircraftKey then
            local goodsData = goodsModelData:Get(aircraftKey)
            if goodsData then
                local buffValue = tonumber(goodsData.buffValue) or 0
                if goodsData.buffPK == "get_more_coins" and buffValue > 0 then
                    aircraftCoinMultiplier = buffValue
                elseif goodsData.buffPK == "speed_up" and buffValue > 0 then
                    aircraftSpeedMultiplier = buffValue
                end
            end
        end
    end
    if actorModel.GetEquipPartnerPK then
        local partners = actorModel:GetEquipPartnerPK()
        if type(partners) == "table" then
            for key, rawValue in pairs(partners) do
                local partnerKey = rawValue
                if (not partnerKey or partnerKey == "") and type(key) == "string" and rawValue == true then
                    partnerKey = key
                end
                if type(partnerKey) == "string" and partnerKey ~= "" then
                    local goodsData = goodsModelData:Get(partnerKey)
                    if goodsData then
                        local buffValue = tonumber(goodsData.buffValue) or 0
                        if goodsData.buffPK == "get_more_coins" and buffValue > 0 then
                            partnerCoinSum = partnerCoinSum + buffValue
                        elseif goodsData.buffPK == "speed_up" and buffValue > 0 then
                            partnerSpeedMultiplier = partnerSpeedMultiplier * buffValue
                        end
                    end
                end
            end
        end
    end
    coinMultiplierSources[1] = aircraftCoinMultiplier      -- 飞行器金币倍率
    coinMultiplierSources[2] = partnerCoinSum > 0 and partnerCoinSum or 1  -- 飞行伙伴金币倍率（累加）
    speedMultiplierSources[1] = aircraftSpeedMultiplier    -- 飞行器速度倍率
    speedMultiplierSources[2] = partnerSpeedMultiplier     -- 飞行伙伴速度倍率（乘法）
    RecalculateCoinMultiplier()
    RecalculateSpeedMultiplier()
end

--- 设置金币获取倍率
--- @param multiplier number 新倍率值
--- @param sourceType number 来源类型：1=飞行器, 2=飞行伙伴, 3=事件
function SetCoinGainMultiplier(multiplier, sourceType)
    local source = ValidateMultiplierSource(sourceType)
    if not source then return coinGainMultiplier end
    local value = math.max(tonumber(multiplier) or 1, 1)
    coinMultiplierSources[source] = value
    RecalculateCoinMultiplier()
    return coinGainMultiplier
end

--- 重置金币获取倍率（仅支持重置事件来源，即sourceType=3）
--- @param sourceType number 来源类型，默认3（事件）
function ResetCoinGainMultiplier(sourceType)
    local targetSource = sourceType and ValidateMultiplierSource(sourceType) or 3
    if targetSource ~= 3 then return coinGainMultiplier end  -- 只支持重置事件来源
    coinMultiplierSources[3] = 1
    RecalculateCoinMultiplier()
    return coinGainMultiplier
end

--- 获取当前金币获取倍率
function GetCoinGainMultiplier()
    return coinGainMultiplier
end

--- 设置飞行速度倍率
--- @param multiplier number 新倍率值
--- @param sourceType number 来源类型：1=飞行器, 2=飞行伙伴, 3=事件
function SetSpeedMultiplier(multiplier, sourceType)
    local source = ValidateMultiplierSource(sourceType)
    if not source then return speedMultiplier end
    local value = math.max(tonumber(multiplier) or 1, 1)
    speedMultiplierSources[source] = value
    RecalculateSpeedMultiplier()
    return speedMultiplier
end

--- 重置飞行速度倍率（仅支持重置事件来源，即sourceType=3）
--- @param sourceType number 来源类型，默认3（事件）
function ResetSpeedMultiplier(sourceType)
    local targetSource = sourceType and ValidateMultiplierSource(sourceType) or 3
    if targetSource ~= 3 then return speedMultiplier end  -- 只支持重置事件来源
    speedMultiplierSources[3] = 1
    RecalculateSpeedMultiplier()
    return speedMultiplier
end

--- 获取当前飞行速度倍率
function GetSpeedMultiplier()
    return speedMultiplier
end

--- 重置所有倍率
function ResetMultipliers()
    coinGainMultiplier = 1
    speedMultiplier = 1
    ResetEquipmentMultiplierSources()
end

function OnDestroy()
    ResetMultipliers()
end

