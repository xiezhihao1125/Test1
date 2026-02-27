--碰撞检测
function UnityRaycast(origin, direction, checkNum, checkDistance, checkLayers, checkTrigger)
    if checkNum == nil or checkNum < 0 then
        checkNum = 1
    end
    if checkDistance == nil or checkDistance < 0 then
        checkDistance = math.maxinteger
    end
    if checkLayers == nil or checkLayers < 0 then
        checkLayers = -1
    end
    if checkTrigger == nil then
        checkTrigger = UnityEngine.QueryTriggerInteraction.UseGlobal
    elseif checkTrigger == false then
        checkTrigger = UnityEngine.QueryTriggerInteraction.Ignore
    elseif checkTrigger == true then
        checkTrigger = UnityEngine.QueryTriggerInteraction.Collide
    end

    local results = CS.System.Array.CreateInstance(typeof(UnityEngine.RaycastHit), checkNum)
    local resultsNum = UnityEngine.Physics.RaycastNonAlloc(origin, direction, results, checkDistance, checkLayers, checkTrigger)

    if resultsNum < 1 then
        return false, nil
    end

    if resultsNum == 1 then
        return true, results[0]
    end

    local minDistance = math.maxinteger
    local nearest = nil
    for i = 0, resultsNum - 1 do
        local distance = results[i].distance
        if minDistance > distance then
            minDistance = distance
            nearest = results[i]
        end
    end
    return true, nearest
end

--字符串转Vector3
function StringConvertVector3(str)
    -- 去除字符串中的括号和空格
    str = string.gsub(str, "%(", "")
    str = string.gsub(str, "%)", "")
    str = string.gsub(str, " ", "")

    -- 分割字符串得到x、y、z的值
    local x, y, z = string.match(str, "([%d.-]+),([%d.-]+),([%d.-]+)")

    -- 创建Vector3对象
    local vector3 = UnityEngine.Vector3(tonumber(x), tonumber(y), tonumber(z))
    return vector3
end

--Vector3转字符串
function Vector3ConvertString(vector)
    local vectorString = "(" .. tostring(vector.x) .. ", " .. tostring(vector.y) .. ", " .. tostring(vector.z) .. ")"
    return vectorString
end

---拆分字符串
---@param str string 被拆分的源字符串
---@param sep string 拆分的
function string.split(str, sep)
    local result = {}
    if str == nil or sep == nil or type(str) ~= "string" or type(sep) ~= "string" then
        return result
    end

    if string.len(sep) == 0 then
        return result
    end
    local pattern = string.format("([^%s]*)", sep)

    string.gsub(
            str,
            pattern,
            function(c)
                result[#result + 1] = c
            end
    )
    return result
end

--显示最长字符数-1字符+...
function TruncateString(inputString, maxLength)
    if #inputString > maxLength then
        return inputString:sub(1, maxLength - 1) .. "..."
    else
        return inputString
    end
end

-- 生成唯一的n位数字符
function GenerateSomeCharID(n, order)
    local str = "-1"
    order = order + 1
    if order < 1000000000 then
        str = string.format("%0" .. tostring(n) .. "d", order)
    end
    return str
end

--校验是否符合唯一的n位数字符
function IsValidSomeCharID(n, targetStr)
    return #targetStr == n and targetStr:match("^[0-9]+$")
end

--判定是否是有效的http链接
function IsValidHttpLink(str)
    return string.sub(str, 1, 5) == "http:" or string.sub(str, 1, 6) == "https:"
end

---------------------------------------时间设置--------------------------------------------
--获取本地时间
function GetLocalTime()
    return os.date("*t")
end

--获取本地时间戳
function GetLocalTimestamp()
    return os.time()
end

--获取服务器时间
function GetServerTime()
    local tempTime = CS.System.DateTime.Now
    if DouyinUtility.GetServerTime ~= nil then
        tempTime = DouyinUtility.GetServerTime()
    end
    return tempTime
end

--获取服务器时间（UTC）
function GetServerUCTTime()
    local tempTime = CS.System.DateTime.UtcNow
    if DouyinUtility.GetServerTime ~= nil then
        tempTime = DouyinUtility.GetServerTime():ToUniversalTime() or os.date("*t")
    end
    return tempTime
end

--获取服务器时间戳
function GetServerTimestamp()
    local tempTimestamp = CS.System.DateTime.Now.Ticks
    local baseDateTime = CS.System.DateTime(1970, 1, 1, 0, 0, 0, CS.System.DateTimeKind.Utc)
    local serverDateTime = DouyinUtility.GetServerTime and DouyinUtility.GetServerTime():ToUniversalTime() or CS.System.DateTime.Now
    tempTimestamp = (serverDateTime - baseDateTime).TotalSeconds
    tempTimestamp = math.modf(tempTimestamp)
    return tempTimestamp
end

--获取服务器时间戳（UTC）
function GetServerUTCTimestamp()
    --local baseDateTime = CS.System.DateTime(1970, 1, 1, 0, 0, 0, CS.System.DateTimeKind.Utc)
    --local serverDateTime = DouyinUtility.GetServerTime and DouyinUtility.GetServerTime():ToUniversalTime() or CS.System.DateTime.UtcNow
    --local tempTimestamp = (serverDateTime - baseDateTime).TotalSeconds
    --tempTimestamp = math.modf(tempTimestamp)
    local tempTimestamp = DouyinUtility.GetServerUnixTime() and DouyinUtility.GetServerUnixTime() or CS.System.DateTime.UtcNow.Ticks
    return tempTimestamp
end

--获取服务器时间Tick
function GetServerUTCTick()
    local tempTimestamp = CS.System.DateTime.UtcNow.Ticks
    if DouyinUtility.GetServerTime ~= nil then
        tempTimestamp = DouyinUtility.GetServerTime().Ticks or os.time()
    end
    return tempTimestamp
end

--获取当前时间（服务器）
function GetCurrentTimeYMD()
    local currentDate = os.date("*t", GetServerUTCTimestamp())
    local currentTime = os.time { year = currentDate.year, month = currentDate.month, day = currentDate.day }
    return currentTime
end

--日期转字符串 targetDateTime = os.time{year = 2023, month = 5, day = 23}
function DateConvertString(targetDateTime)
    -- 转换为字符串
    local dateString = os.date("%Y-%m-%d", targetDateTime)
    return dateString
end

--字符串转日期（例如：2023-05-23）
function StringConvertDate(dateString)
    -- 解析字符串为年、月、日
    local year, month, day = dateString:match("(%d+)-(%d+)-(%d+)")
    local date = os.time({ year = tonumber(year), month = tonumber(month), day = tonumber(day) })
    return date
end

--获取是否是同一天，timestamp时间戳
function GetIsSameDay(timestamp)
    -- 获取当前时间的日期部分
    local currentDate = os.date("*t", GetServerUTCTimestamp())
    local currentYear = currentDate.year
    local currentMonth = currentDate.month
    local currentDay = currentDate.day

    -- 获取目标时间的日期部分（假设为2023年5月23日）
    local targetDate = os.date("*t", timestamp)
    local targetYear = targetDate.year
    local targetMonth = targetDate.month
    local targetDay = targetDate.day

    -- 判断是否在同一天内
    local isSameDay = currentYear == targetYear and currentMonth == targetMonth and currentDay == targetDay
    return isSameDay
end

function ServiceDayRefresh(timestamp)
    local isCanRefreshState = 0
    local maxRefresh = tonumber(_G.GlobalConfig.refreshTime) or 9
    local lastTimeStamp = timestamp -- 读取数据存储时间戳
    local nowTimeStamp = GetServerUTCTimestamp() -- 读取当前服务器时间戳
    local lastDateTime = CS.System.DateTime(1970, 1, 1, 0, 0, 0, CS.System.DateTimeKind.Utc):AddSeconds(lastTimeStamp) -- 数据存储时间戳，转为 DateTime
    local nowDateTime = CS.System.DateTime(1970, 1, 1, 0, 0, 0, CS.System.DateTimeKind.Utc):AddSeconds(nowTimeStamp) -- 当前服务器时间戳，转为 DateTime
    if (nowDateTime - lastDateTime).TotalDays >= 1 then
        -- 时间差大于一天，直接刷新
        isCanRefreshState = 1
    else
        if (nowDateTime.Hour >= maxRefresh and nowDateTime.Date > lastDateTime.Date) then
            -- 当前时刻大于刷新时刻，且今天没领取过，刷新
            isCanRefreshState = 1
        end
    end
    print("ServiceDayRefresh:", isCanRefreshState, maxRefresh, nowDateTime.Hour, lastDateTime, nowDateTime)
    return isCanRefreshState
end

function TargetMomentIsReached(lastTimestamp, nowTimestamp, targetHour, targetMinute, targetSecond)
    targetHour = tonumber(_G.GlobalConfig.refreshTimeHour) or 0   --targetHour or 0
    targetMinute = tonumber(_G.GlobalConfig.refreshTimeMin) or 0  --targetMinute or 0
    targetSecond = targetSecond or 0

    local baseMomentDateTime = CS.System.DateTime(1970, 1, 1, targetHour, targetMinute, targetSecond, CS.System.DateTimeKind.Utc) -- 以目标时刻作为基准时间
    local baseUtcDateTime = CS.System.DateTime(1970, 1, 1, 0, 0, 0, CS.System.DateTimeKind.Utc)

    local lastDateTime = TimestampToDateTime(lastTimestamp)
    local lastOffsetTimeStamp = (lastDateTime - baseMomentDateTime).TotalSeconds
    local lastOffsetDateTime = baseUtcDateTime:AddSeconds(lastOffsetTimeStamp) -- 以目标时刻为原点的天

    local nowDateTime = TimestampToDateTime(nowTimestamp)
    local nowOffsetTimeStamp = (nowDateTime - baseMomentDateTime).TotalSeconds
    local nowOffsetDateTime = baseUtcDateTime:AddSeconds(nowOffsetTimeStamp) -- 以目标时刻为原点的天

    print("TargetMomentIsReached:", lastOffsetDateTime:ToString(), nowOffsetDateTime:ToString(), nowOffsetDateTime.Date ~= lastOffsetDateTime.Date)
    return nowOffsetDateTime.Date ~= lastOffsetDateTime.Date
end

---(DateTime)日期转时间戳
function DateTimeToTimestamp(time)
    local baseDateTime = CS.System.DateTime(1970, 1, 1, 0, 0, 0, CS.System.DateTimeKind.Utc)
    local tempTimestamp = (time - baseDateTime).TotalSeconds
    tempTimestamp = math.modf(tempTimestamp)
    return tempTimestamp
end

---(DateTime)时间戳转日期
function TimestampToDateTime(timestamp)
    return CS.System.DateTime(1970, 1, 1, 0, 0, 0, CS.System.DateTimeKind.Utc):AddSeconds(timestamp)
end

---------------------------------------其他设置--------------------------------------------
--判定是否是模拟器环境
function IsSimulatorMode()
    local sMode = false
    if UnityEngine.Application.platform == UnityEngine.RuntimePlatform.WindowsEditor then
        -- 当前平台是Windows编辑器
        sMode = true
    elseif UnityEngine.Application.platform == UnityEngine.RuntimePlatform.Android then
        -- 当前平台是Android
        sMode = false
    elseif UnityEngine.Application.platform == UnityEngine.RuntimePlatform.IPhonePlayer then
        -- 当前平台是iOS
        sMode = false
    else
        -- 其他平台
        sMode = true
    end
    return sMode
end

--获取系统语言
function GetSystemLanguage()
    local systemLanguage = UnityEngine.Application.systemLanguage
    local language = "EN"
    if systemLanguage == UnityEngine.SystemLanguage.ChineseSimplified then
        language = "CN"
    elseif systemLanguage == UnityEngine.SystemLanguage.ChineseTraditional then
        language = "CN"
    elseif systemLanguage == UnityEngine.SystemLanguage.English then
        language = "EN"
    else
        language = "EN"
    end
    return language
end

--适配图片分辨率 targetTexture：赋值Texture，rawImage组件
function AdapterImageScale(targetTexture, rawImage, maxWidth)
    --local textureAspect = targetTexture.width / targetTexture.height
    --local rawImageAspect = rawImage.rectTransform.rect.width / rawImage.rectTransform.rect.height
    --local scaleFactor = textureAspect / rawImageAspect
    --if targetTexture.width > targetTexture.height then
    --    --rawImage.rectTransform.sizeDelta = UnityEngine.Vector2(targetTexture.width, targetTexture.height)
    --    --rawImage.rectTransform.sizeDelta = UnityEngine.Vector2(targetTexture.height, targetTexture.width)
    --    rawImage.rectTransform.localScale = UnityEngine.Vector3(scaleFactor, scaleFactor, 1)
    --else
    --    --rawImage.rectTransform.sizeDelta = UnityEngine.Vector2(targetTexture.height, targetTexture.width)
    --    rawImage.rectTransform.sizeDelta = UnityEngine.Vector2(targetTexture.width, targetTexture.height)
    --end

    rawImage.texture = targetTexture
    -- 图片不超过最大宽度，使用原始大小
    if targetTexture.width <= maxWidth then
        rawImage:SetNativeSize()
        return
    end
    -- 图片超过最大宽度，按比例缩放宽高
    local ratio = maxWidth / targetTexture.width
    local height = targetTexture.height * ratio
    rawImage.rectTransform:SetSizeWithCurrentAnchors(UnityEngine.RectTransform.Axis.Horizontal, maxWidth);
    rawImage.rectTransform:SetSizeWithCurrentAnchors(UnityEngine.RectTransform.Axis.Vertical, height);
    -- rawImage.rectTransform.rect.width 会变化，不能用，所以要用到常量 maxWidth。参考组件 Aspect Ratio Fitter . width controls height
end

function SetCameraCullingMask(camera, layerName, include)
    local layerMask = 1 << UnityEngine.LayerMask.NameToLayer(layerName)
    if include then
        camera.cullingMask = camera.cullingMask | layerMask
    else
        camera.cullingMask = camera.cullingMask & ~layerMask
    end
    print("AnimeKing SetCameraCullingMask:", camera.cullingMask)
    return layerMask
end

function Log(...)
    print("#————", ...)
end

--生成GUID
function NewGuid()
    return CS.System.Guid.NewGuid():ToString()
end

--生成MD5
function GetMD5(str)
    return CS.MD5Util.GetMD5(str)
end

---------------------------------------数组相关--------------------------------------------

function tableToHashtable(table, keyName)
    if table == nil then
        return
    end

    local hashtable = {}
    for _, item in pairs(table) do
        if item ~= nil then
            local key = item[keyName]
            if key ~= nil then
                hashtable[key] = item
            end
        end
    end
    return hashtable
end

function arrayToHashtable(array, keyName)
    if array == nil then
        return
    end

    local hashtable = {}
    for i = 0, array.Length - 1 do
        local item = array[i]
        if item ~= nil then
            local key = item[keyName]
            if key ~= nil then
                hashtable[key] = item
            end
        end
    end
    return hashtable
end

function arrayToTable(array)
    if array == nil then
        return
    end

    local table = {}
    for i = 0, array.Length - 1 do
        local item = array[i]
        if item ~= nil then
            table[i + 1] = item
        end
    end
    return table
end

---------------------------------------贝塞尔曲线--------------------------------------------

---计算二阶贝塞尔曲线上的点
---@param p0 any 起点
---@param p1 any 控制点
---@param p2 any 终点
---@param t number 时间参数 [0,1]
---@return any 曲线上的点
function calculateBezierPoint2(p0, p1, p2, t)
    local u = 1 - t;
    local tt = t * t;
    local uu = u * u;

    local point = uu * p0;
    point = point + 2 * u * t * p1;
    point = point + tt * p2;

    return point
end

---计算三阶贝塞尔曲线上的点
---@param p0 any 起点
---@param p1 any 控制点1
---@param p2 any 控制点2
---@param p3 any 终点
---@param t number 时间参数 [0,1]
---@return any 曲线上的点
function calculateBezierPoint3(p0, p1, p2, p3, t)
    local u = 1 - t;
    local tt = t * t;
    local uu = u * u;
    local uuu = uu * u;
    local ttt = tt * t;

    local point = uuu * p0;
    point = point + 3 * uu * t * p1;
    point = point + 3 * u * tt * p2;
    point = point + ttt * p3;

    return point;
end

---------------------------------------DouyinScript--------------------------------------------

function getDouyinScript(root, scriptName)
    local component = root:GetComponent("DouyinScript")
    if component == nil then
        error(string.format("FishingPlayer.GetDouyinScriptComponent from %s is nil.", root.name))
        return nil
    end

    local scriptComponent = component:GetDouyinScript(scriptName)
    if scriptComponent == nil then
        error(string.format("FishingPlayer.GetDouyinScript %s is nil.", scriptName))
        return nil
    end

    return scriptComponent
end

---------------------------------------log--------------------------------------------

function log(...)
    print("<color=green>！" .. CS.System.DateTime.Now:ToString("HH:mm:ss.fff") .. "</color>", ...)
    --print("<color=green>！" .. CS.System.DateTime.Now:ToString("yyyy-MM-dd HH:mm:ss.fff").. "</color>", ...)
end

function logerror(...)
    local msg = table.concat({ ... }, "\t")
    error(msg, 2)
end

---------------------------------------埋点--------------------------------------------

function appLog(key, valueTable)
    if type(key) ~= "string" then
        print("AppLog failed with error key : ", key)
        return
    end

    valueTable = valueTable or {}

    local json = Json.encode(valueTable)
    DouyinUtility.AppLog(key, json)
    --print("AppLog succeed.", key, json)
end

-----------------------------------------ActorLoaded--------------------------------------------
--
--local _actorLoaded = {}
--function actorLoadedAddListener(actor, func)
--    if actor ~= nil and func ~= nil then
--        local key1 = tostring(actor.actorID) -- 防止稀疏数组
--        local key2 = tostring(func)
--        if _actorLoaded[key1] == nil then
--            _actorLoaded[key1] = {}
--        end
--        _actorLoaded[key1][key2] = func
--        
--        actor:onActorLoaded(function()
--            for _, f in pairs(_actorLoaded[key1]) do
--                if f ~= nil then
--                    pcall(f)
--                end
--            end
--        end)
--    end
--end
--
--function actorLoadedRemoveListener(actor, func)
--    if actor ~= nil and func ~= nil then
--        local key1 = tostring(actor.actorID)
--        local key2 = tostring(func)
--        if _actorLoaded[key1] ~= nil then
--            _actorLoaded[key1][key2] = nil
--        end
--    end
--end 