---@var root:UnityEngine.GameObject
---@var eventGO:UnityEngine.GameObject
---@var decGO:UnityEngine.GameObject
---@var decText:UnityEngine.UI.Text
---@var timeText:UnityEngine.UI.Text
---@var eventName:UnityEngine.UI.Text
---@var eventValue:UnityEngine.UI.Text
---@var additionImage:UnityEngine.UI.Image
---@var currencyIcon:UnityEngine.Sprite
---@var speedIcon:UnityEngine.Sprite
---@var viewIndex:number
---@end

local EventSystem = nil
local isViewInUse = false

function Start()
    root:SetActive(false)
    EventSystem = GetSys("EvtMsgSystem")
    if EventSystem then
        EventSystem:On("GameEvent_UpdateUI", OnGameEventUpdateUI)
    end
end

function OnDestroy()
    if EventSystem then
        EventSystem:Off("GameEvent_UpdateUI", OnGameEventUpdateUI)
    end
end

function OnGameEventUpdateUI(eventName, targetViewIndex, activeState, eventGOActiveState, countDown, buffPK, duration, tempEventName, buffValue)
    if targetViewIndex ~= viewIndex then return end
    local sprite = (buffPK == "get_more_coins" and currencyIcon) or (buffPK == "speed_up" and speedIcon) or nil
    UpdateUIInfo(activeState, eventGOActiveState, countDown, sprite, duration, tempEventName, buffValue)
    isViewInUse = activeState
end

---Buff持续时间修改
function UpdateUIInfo(activeState, eventGOActiveState, countDown, additionIcon, duration, tempEventName, buffValue)
    root:SetActive(activeState)
    eventGO:SetActive(eventGOActiveState)
    decGO:SetActive(not eventGOActiveState)
    if eventGOActiveState then
        additionImage.sprite = additionIcon
        local hour = math.floor(duration / 3600)
        local min = math.floor(duration / 60)
        local sec = math.floor(duration % 60)
        eventName.text = tempEventName
        eventValue.text = "+" .. tostring(buffValue) .. "%"
        if hour < 10 then
            timeText.text = "0" .. hour .. ":"
        else
            timeText.text = hour .. ":"
        end
        if min < 10 then
            timeText.text = timeText.text .. "0" .. min .. ":"
        else
            timeText.text = timeText.text .. min .. ":"
        end
        if sec < 10 then
            timeText.text = timeText.text .. "0" .. sec
        else
            timeText.text = timeText.text .. sec
        end
    else
        decText.text = "随机事件即将开始"
        if countDown < 10 then
            timeText.text = "00:00:0" .. tostring(countDown)
        else
            timeText.text = "00:00:" .. tostring(countDown)
        end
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
