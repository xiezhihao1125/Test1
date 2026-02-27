local ActorModel = nil
local EventSystem = nil
local gameLogicSystem = nil
local configSystem = nil

local TriggerEvents = {}
local playTimeData = {
    playTime = 0,
    eventAmountData = {}
}
local Time = UnityEngine.Time
function Start()
    IOCContainer:RegisterSystem("GameEventSystem", self)
    
    -- 系统初始化完成，上报模板请求埋点
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():TemplateRequest(
            "1.0.0",  -- template_frame_version: 模版框架版本号（可根据实际情况调整）
            "sim",    -- template_game_name: 模版玩法名称
            "1.0.0",  -- template_game_version: 模版玩法版本号（可根据实际情况调整）
            "GameEventSystem" -- template_system_name: 模版系统名称
        )
    end
    
    EventSystem = GetSys("EvtMsgSystem")
    if EventSystem == nil then
        return
    end
    EventSystem:On("ActorModel_Loaded",GetSystemAndModel)
end

function OnActorOperationChanged(actor)
    if actor == nil or actor.isLocal == false then
        if EventSystem then
            EventSystem:Emit("GameEvent_UpdateUI", 0, false, true, 0, nil, 0, "", 0)
            EventSystem:Emit("GameEvent_UpdateUI", 1, false, true, 0, nil, 0, "", 0)
        end
        return
    end
    GetSystemAndModel()
end

function GetSystemAndModel()
    ActorModel = GetMol("ActorModel")
    gameLogicSystem = GetSys("GameLogicSystem")
    configSystem = GetSys("ConfigSystem")
end

---记录游玩时长
function RecordPlayTime()
    local localActor = DouyinActorService.GetLocalActor()
    if localActor == nil then
        return
    end
    if playTimeData ~= nil then
        playTimeData.playTime = playTimeData.playTime + 1
    end
end

---判定是否到达活动期间
function IsActivityToBuff()
    local localActor = DouyinActorService.GetLocalActor()
    if localActor == nil or ActorModel == nil then
        return
    end
    local gameEventModelData = configSystem and configSystem:GetConfigData("GameEventModelData") or nil
    local activityModelData = configSystem and configSystem:GetConfigData("ActivityModelData") or nil
    local activityData = activityModelData and activityModelData:GetData() or nil
    local eventData = gameEventModelData and gameEventModelData:GetData() or nil
    if activityData == nil or eventData == nil then
        return
    end
    local currentUnix = CS.DouyinUtility.GetServerUnixTime()
    for index, value in ipairs(activityData) do
        if #TriggerEvents >= 2 then
            return
        end
        local haveEvent = false
        -- for index, eventValue in ipairs(TriggerEvents) do   ---同一时间不能触发同一个活动
        --     haveEvent = eventValue.activityID == value.activityID
        -- end
        if not haveEvent then
            local startTimestamp = value.dateInterval.startTimestamp
            local endTimestamp = value.dateInterval.endTimestamp
            if currentUnix > startTimestamp and currentUnix < endTimestamp then
                local isActivity = true
                if playTimeData.eventAmountData[index] == nil then
                    playTimeData.eventAmountData[index] = 0
                end
                if playTimeData.eventAmountData[index] >= value.eventAmount then
                    isActivity = false
                end
                if isActivity then
                    local gameModelData = configSystem and configSystem:GetConfigData("GameModelData") or nil
                    if gameModelData and playTimeData.playTime >= gameModelData:Get("userEventCondition") * 60 then
                        isActivity = ActorModel:GetIsGuidEvent() == 0 or ActorModel:GetIsGuidEvent() == nil
                        if not isActivity then
                            if value.eventInterval == 0 or value.eventInterval == "" or value.eventInterval == nil then
                                value.eventInterval = 600
                            end
                            isActivity = (playTimeData.playTime - gameModelData:Get("userEventCondition") * 60) %
                                value.eventInterval == 0
                        end
                        if isActivity then
                            local r = math.random()
                            local odds = 0
                            local newbie_luck = gameModelData:Get("defaultEvent")
                            if ActorModel:GetIsGuidEvent() == 0 or ActorModel:GetIsGuidEvent() == nil then
                                local newEvent = {
                                    activityID = value.activityID,
                                    name = eventData[newbie_luck].name,
                                    duration = eventData[newbie_luck].duration,
                                    buffValue = eventData[newbie_luck].buffValue,
                                    buffCategory = eventData[newbie_luck].buffcategory,
                                    buffPK = eventData[newbie_luck].buffPK,
                                    countDown = 10
                                }
                                table.insert(TriggerEvents, newEvent)
                                playTimeData.playTime = playTimeData.playTime + 1
                                playTimeData.eventAmountData[index] = playTimeData.eventAmountData[index] + 1
                                ActorModel:SetIsGuidEvent(1)

                                EventTrackingManager:GetInstance():RadomEventPush(eventData[newbie_luck].id)
                            else
                                for eventPK, eventValue in pairs(eventData) do
                                    if eventPK ~= newbie_luck then
                                        if odds < r and eventValue.odds + odds > r then
                                            local newEvent = {
                                                activityID = value.activityID,
                                                name = eventValue.name,
                                                duration = eventValue.duration,
                                                buffValue = eventValue.buffValue,
                                                buffCategory = eventValue.buffcategory,
                                                buffPK = eventValue.buffPK,
                                                countDown = 10
                                            }
                                            table.insert(TriggerEvents, newEvent)
                                            playTimeData.playTime = playTimeData.playTime + 1
                                            playTimeData.eventAmountData[index] = playTimeData.eventAmountData[index] + 1

                                            EventTrackingManager:GetInstance():RadomEventPush(eventValue.id)
                                        end
                                        odds = eventValue.odds + odds
                                    end
                                end
                            end
                        end
                    end
                end
                -- end
            end
        end
    end
end

---Buff持续时间修改
function SetTriggerEventState()
    local localActor = DouyinActorService.GetLocalActor()
    if localActor == nil then
        return
    end
    local removeEvents = {}
    local coinGainMultiplierSpeed = 1
    local coinGainMultiplierMore = 1
    for index, value in ipairs(TriggerEvents) do
        local viewIndex = index - 1
        if value.countDown > 0 then
            if EventSystem then
                EventSystem:Emit("GameEvent_UpdateUI", viewIndex, true, false, value.countDown, nil, 0, "", 0)
            end
            value.countDown = value.countDown - 1
        else
            local buffPK = value.buffPK
            if value.buffPK == "get_more_coins" then
                if value.buffCategory == 1 then
                    coinGainMultiplierMore = value.buffValue
                elseif value.buffCategory == 2 then
                    coinGainMultiplierMore = value.buffValue
                end
            elseif value.buffPK == "speed_up" then
                if value.buffCategory == 1 then
                    coinGainMultiplierSpeed = value.buffValue
                elseif value.buffCategory == 2 then
                    coinGainMultiplierSpeed = value.buffValue
                end
            end
            if EventSystem then
                EventSystem:Emit("GameEvent_UpdateUI", viewIndex, true, true, 0, buffPK, value.duration, value.name,
                    value.buffValue)
            end
            value.duration = value.duration - 1
            if value.duration < 0 then
                removeEvents[index] = index
            end
        end
    end
    ---TODO调用系数接口
    gameLogicSystem:SetCoinGainMultiplier(coinGainMultiplierMore, 3)
    gameLogicSystem:SetSpeedMultiplier(coinGainMultiplierSpeed, 3)
    local isRemove = false
    for key, value in pairs(removeEvents) do
        local viewIndex = value - 1
        if EventSystem then
            EventSystem:Emit("GameEvent_UpdateUI", viewIndex, false, true, 0, nil, 0, "", 0)
        end
        table.remove(TriggerEvents, value)
        isRemove = true
    end
    if isRemove then
        SetTriggerEventState()
        return
    end
end

---时间戳转换为时间
function TimestampToTable(timestamp)
    -- 处理毫秒级时间戳（自动转为秒级）
    if type(timestamp) == "number" and timestamp > 1e12 then
        timestamp = math.floor(timestamp / 1000)
    end

    -- 转换为日期表（包含年、月、日、时、分、秒）
    local dateTable = os.date("*t", timestamp)

    -- 返回指定格式的table（顺序：年, 月, 日, 小时, 分钟, 秒数）
    return {
        year = dateTable.year,
        month = dateTable.month,
        day = dateTable.day,
        hour = dateTable.hour,
        min = dateTable.min,
        sec = dateTable.sec
    }
end

local timestamp = 0
function Update()
    if timestamp >= 1 then
        timestamp = 0
        RecordPlayTime()
        IsActivityToBuff()
        SetTriggerEventState()
    else
        timestamp = timestamp + Time.deltaTime
    end
end
