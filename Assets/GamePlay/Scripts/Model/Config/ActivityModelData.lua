
ActivityModelData = BaseClass:DefineClass("ActivityModelData", BaseModelData)

--- 构造函数
--- @param config table|string 配置数据（table 或 JSON 字符串）
--- @param key string|nil 用于索引的键名（可选）
function ActivityModelData:__init(config, key)
    BaseModelData.__init(self, config, key)
    self._modelName = "ActivityModelData"  -- 设置默认模型名称
    self:ProcessActivityData()
end

function ActivityModelData:ProcessActivityData(config)
     for index, value in ipairs(self._data) do
        value.dateInterval = self:toTimestampRange(value.activityTime)
        value.eventAmount = tonumber(value.eventAmount)
        value.eventInterval = tonumber(value.eventInterval)
    end
end


-- 转换时间区间字符串为时间戳区间
-- 输入："startTime-endTime"（如 "2025.11.12:00:00:00-2025.11.12:24:24:24"）
-- 返回：成功返回 {startTimestamp, endTimestamp}，失败返回 nil + 错误信息
function ActivityModelData:toTimestampRange(rangeStr)
    -- 拆分开始时间和结束时间（按 "-" 分割）
    local startTimeStr, endTimeStr = string.match(rangeStr, "^(.-)-(.*)$")

    -- 区间格式校验失败
    if not startTimeStr or not endTimeStr then
        print("区间格式错误：" .. rangeStr .. "（正确格式：start-end，如 2025.11.12:00:00:00-2025.11.12:23:59:59）")
        return nil
    end

    -- 解析开始时间
    local startTs, startErr = self:ParseTimeStr(startTimeStr)
    if not startTs then
        print("开始时间错误：" .. startErr)
        return nil
    end

    -- 解析结束时间
    local endTs, endErr = self:ParseTimeStr(endTimeStr)
    if not endTs then
        print("结束时间错误：" .. endErr)
        return nil
    end

    -- 校验开始时间 <= 结束时间
    if startTs > endTs then
        print("时间区间非法：开始时间晚于结束时间")
        return nil
    end

    -- 返回时间戳区间（秒级）
    return { startTimestamp = startTs, endTimestamp = endTs }
end


-- 解析单个时间字符串为时间戳（输入格式：YYYY.MM.DD:HH:mm:ss）
-- 返回：成功返回时间戳（秒级），失败返回 nil + 错误信息
function ActivityModelData:ParseTimeStr(timeStr)
    -- 校验输入格式（正则匹配：年.月.日:时:分:秒）
    local pattern = "^(%d%d%d%d)%.(%d%d)%.(%d%d):(%d%d):(%d%d):(%d%d)$"
    local year, month, day, hour, min, sec = string.match(timeStr, pattern)
    if not year then
        pattern = "^(%d%d%d%d)%.(%d%d)%.(%d):(%d%d):(%d%d):(%d%d)$"
        year, month, day, hour, min, sec = string.match(timeStr, pattern)
    end
    if not year then
        pattern = "^(%d%d%d%d)%.(%d)%.(%d%d):(%d%d):(%d%d):(%d%d)$"
        year, month, day, hour, min, sec = string.match(timeStr, pattern)
    end
    if not year then
        pattern = "^(%d%d%d%d)%.(%d)%.(%d):(%d%d):(%d%d):(%d%d)$"
        year, month, day, hour, min, sec = string.match(timeStr, pattern)
    end
    -- 格式校验失败
    if not year then
        return nil, "时间格式错误：" .. timeStr .. "（正确格式：YYYY.MM.DD:HH:mm:ss）"
    end

    -- 转换为数字并校验合法性
    year = tonumber(year)
    month = tonumber(month)
    day = tonumber(day)
    hour = tonumber(hour)
    min = tonumber(min)
    sec = tonumber(sec)

    -- 基础合法性检查
    if month < 1 or month > 12 then
        return nil, "月份非法：" .. month
    end
    if day < 1 or day > 31 then
        return nil, "日期非法：" .. day
    end
    if hour < 0 or hour > 23 then
        return nil, "小时非法：" .. hour
    end
    if min < 0 or min > 59 then
        return nil, "分钟非法：" .. min
    end
    if sec < 0 or sec > 59 then
        return nil, "秒数非法：" .. sec
    end

    -- 转换为时间戳
    local timestamp = os.time({
        year = year,
        month = month,
        day = day,
        hour = hour,
        min = min,
        sec = sec
    })

    if not timestamp then
        return nil, "日期不存在：" .. timeStr
    end

    return timestamp
end

_G["ActivityModelData"]=ActivityModelData