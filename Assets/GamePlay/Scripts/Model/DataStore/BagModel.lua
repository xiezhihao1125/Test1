--[[
背包数据模型：BagModel
用途：持久化玩家背包数据（金币、道具等）
]]

BagModel = BaseClass:DefineClass("BagModel", BaseModelData)

BagModel.event_name = {
    CurrencyChange = "CurrencyChange",
    BagChange      = "BagChange",
}

local function InitDefaultBagData(model)
    local configSystem = GetSys("ConfigSystem")
    local gameModelData = configSystem and configSystem:GetConfigData("GameModelData") or nil
    model._data = {
        currency = 0,
        goods = {
            [gameModelData and gameModelData:Get("defaultVehicle") or ""] = { number = 1 },
            [gameModelData and gameModelData:Get("defaultPartner") or ""] = { number = 1 },
            ["trophy"] = { number = 0 }
        }
    }
end

function BagModel:__init(data)
    BaseModelData.__init(self, nil, nil)
    self._modelName = "BagModel"
    self.event_name = { CurrencyChange = "CurrencyChange", BagChange = "BagChange" }
    
    local localPlayer = DouyinPlayerService.GetLocalPlayer()
    self.playerOpenID = localPlayer and localPlayer.playerOpenID or nil
    
    if data ~= nil then
        -- 只在真正读到存档后，修正结构
        self._data = data
        if self._data.currency == nil then
            self._data.currency = 0
        end
        if self._data.goods == nil then
            self._data.goods = {}
        end
    else
        InitDefaultBagData(self)
        self:SyncSave()
    end
    
    self:EmitEvent(self.event_name.CurrencyChange, self._data.currency)
    self:EmitEvent(self.event_name.BagChange, self._data.goods)
end

function BagModel:__delete()
    BaseModelData.__delete(self)
    self.playerOpenID = nil
end

function BagModel:ClearData()
    InitDefaultBagData(self)
    self:SyncSave()
    self:EmitEvent(self.event_name.BagChange, self._data.goods)
    self:EmitEvent(self.event_name.CurrencyChange, self._data.currency)
end

function BagModel:SetCurrency(currency, action)
    if not self._data then
        return
    end
    self._data.currency = currency
    self:SyncSave()
    self:EmitEvent(self.event_name.CurrencyChange, self._data.currency)
    if action then
        action(true, currency)
    end
end

function BagModel:AddCurrency(currency, action)
    if not self._data then
        return
    end
    self:SetCurrency(self._data.currency + currency, action)
end

function BagModel:AddedGoods(goodsPK, number, deductCurrency, action)
    if not self._data or not self._data.goods then
        return
    end
    
    if deductCurrency then
        local currency = self._data.currency - deductCurrency
        if currency < 0 then
            if action then action(false, nil) end
            return
        end
        self._data.currency = currency
    end
    
    number = number or 1
    local configSystem = GetSys("ConfigSystem")
    local goodsModelData = configSystem and configSystem:GetConfigData("GoodsModelData") or nil
    
    if not self._data.goods[goodsPK] then
        self._data.goods[goodsPK] = { number = number }
    else
        local sumNumber = (self._data.goods[goodsPK].number or 0) + number
        local goodsData = goodsModelData and goodsModelData:Get(goodsPK)
        if not goodsData or not goodsData.maximum or goodsData.maximum > sumNumber then
            self._data.goods[goodsPK].number = sumNumber
        end
    end
    
    self:SyncSave()
    self:EmitEvent(self.event_name.BagChange, self._data.goods)
    self:EmitEvent(self.event_name.CurrencyChange, self._data.currency)
    if action then
        action(true, self._data.goods[goodsPK])
    end
end

function BagModel:ConsumeGoods(goodsPK, deNumber, action)
    if not self._data or not self._data.goods then
        if action then action(false, nil) end
        return
    end
    
    if not self._data.goods[goodsPK] then
        if action then action(false, nil) end
        return
    end
    
    local consumeCount = deNumber or 1
    local number = (self._data.goods[goodsPK].number or 0) - consumeCount
    
    if number < 0 then
        if action then action(false, nil) end
        return
    end
    
    self._data.goods[goodsPK].number = number
    self:SyncSave()
    self:EmitEvent(self.event_name.BagChange, self._data.goods)
    if action then
        action(true, self._data.goods[goodsPK])
    end
end

function BagModel:SyncSave()
    local dataStoreService = GetSys("DataStoreSystem")
    if dataStoreService and dataStoreService.SaveDataAsync and self.playerOpenID then
        dataStoreService:SaveDataAsync("sim_game", "bag_" .. self.playerOpenID, "bag_data", self._data)
    end
end

function BagModel:GetGoods(goodsPK)
    return self._data and self._data.goods and self._data.goods[goodsPK] or nil
end

function BagModel:GetCurrency()
    return self._data and self._data.currency or 0
end

function BagModel:GetAircraftNumber()
    local goodsModelData = GetSys("ConfigSystem") and GetSys("ConfigSystem"):GetConfigData("GoodsModelData")
    if not goodsModelData then return 0 end
    
    local number = 0
    for key in pairs(self._data.goods or {}) do
        local goodsData = goodsModelData:Get(key)
        if goodsData and goodsData.tag == "Aircrafts" then
            number = number + 1
        end
    end
    return number
end

function BagModel:GetPartnersNumber()
    local goodsModelData = GetSys("ConfigSystem") and GetSys("ConfigSystem"):GetConfigData("GoodsModelData")
    if not goodsModelData then return 0 end
    
    local number = 0
    for key in pairs(self._data.goods or {}) do
        local goodsData = goodsModelData:Get(key)
        if goodsData and goodsData.tag == "Partners" then
            number = number + 1
        end
    end
    return number
end

function BagModel:GetBagData()
    return self._data
end

function BagModel:GetTrophyNumber()
    if not self._data or not self._data.goods then
        return 0
    end
    if not self._data.goods["trophy"] then
        self._data.goods["trophy"] = { number = 0 }
    end
    return self._data.goods["trophy"].number
end

function BagModel:ComputeCurrency(num)
    local numVal = tonumber(num)
    if not numVal then
        return "0"
    end

    if numVal == 0 then
        return "0"
    end

    local sign = numVal < 0 and "-" or ""
    local absNum = math.abs(numVal)

    local thresholds = {
        { 1e16, "京" },
        { 1e12, "万亿" },
        { 1e8,  "亿" },
        { 1e4,  "万" }
    }

    for _, threshold in ipairs(thresholds) do
        local limit, unit = threshold[1], threshold[2]
        if absNum >= limit then
            local count = absNum / limit
            local formattedCount = string.format("%.2f", count)
            return string.format("%s%s%s", sign, formattedCount, unit)
        end
    end

    return tostring(absNum)
end


