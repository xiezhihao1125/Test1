--[[
排行榜数据模型：RankingModel
用途：持久化排行榜相关数据
]]

RankingModel = BaseClass:DefineClass("RankingModel", BaseModelData)

RankingModel.event_name = {}

function RankingModel:__init(data)
    BaseModelData.__init(self, nil, nil)
    self._modelName = "RankingModel"
    self.event_name = {}
    
    local localPlayer = DouyinPlayerService.GetLocalPlayer()
    self.playerOpenID = localPlayer and localPlayer.playerOpenID or nil
    
    if data ~= nil then
        -- 只在真正读到存档后修正结构
        self._data = data
        if self._data.time == nil then
            self._data.time = CS.DouyinUtility.GetServerUnixTime()
        end
        if self._data.currency == nil then
            self._data.currency = 0
        end
        if self._data.isUpdateToast == nil then
            self._data.isUpdateToast = false
        end
    else
        self._data = {
            time = CS.DouyinUtility.GetServerUnixTime(),
            currency = 0,
            isUpdateToast = false,
        }
        self:SyncSave()
    end
end

function RankingModel:__delete()
    BaseModelData.__delete(self)
    self.playerOpenID = nil
end

function RankingModel:ClearData()
    self._data = {
        time = CS.DouyinUtility.GetServerUnixTime(),
        currency = 0,
        isUpdateToast = false,
    }
    self:SyncSave()
end

function RankingModel:AddCurrency(currency)
    if not self._data then
        return
    end
    
    local currentTime = CS.DouyinUtility.GetServerUnixTime()
    if not self:isSameDay(self._data.time, currentTime) then
        self._data.currency = 0
        self._data.isUpdateToast = false
        self._data.time = currentTime
    end
    
    local oldCurrency = self._data.currency
    self._data.currency = oldCurrency + currency
    self:SyncSave()
    
    if self._data.currency > 1e8 then
        if not self._data.isUpdateToast then
            self._data.isUpdateToast = true
            -- 发送事件通知MainPanel显示一亿祝贺UI
            local eventSystem = GetSys("EvtMsgSystem")
            if eventSystem then
                eventSystem:Emit("RankingModel_OverOneHundredMillion")
            end
        end
        
        CS.DouyinRankService.SetRankData(
            math.floor(self._data.currency / 1e6),
            self:ComputeCurrency(self._data.currency),
            function(is_success)
                if not is_success then
                    self._data.currency = oldCurrency
                end
            end
        )
    end
end

function RankingModel:SyncSave()
    local dataStoreService = GetSys("DataStoreSystem")
    if dataStoreService and dataStoreService.SaveDataAsync and self.playerOpenID then
        dataStoreService:SaveDataAsync("sim_game", "ranking_" .. self.playerOpenID, "ranking_data", self._data)
    end
end

function RankingModel:isSameDay(ts1, ts2, useUTC)
    if type(ts1) ~= "number" or type(ts2) ~= "number" or ts1 < 0 or ts2 < 0 then
        return false
    end

    local dateFormat = useUTC and "!%Y%m%d" or "%Y%m%d"
    local dateStr1 = os.date(dateFormat, ts1)
    local dateStr2 = os.date(dateFormat, ts2)
    return dateStr1 == dateStr2
end

function RankingModel:ComputeCurrency(num)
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


