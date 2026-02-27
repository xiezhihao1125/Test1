--[[
数据存储系统：DataStoreSystem
用途：提供从 Douyin 服务器拉取和存储数据的基础接口

使用方式：
1. 挂载：将此脚本挂载到场景中的 GameObject（建议挂载到 GamePlay 下）
2. 在 Awake 中自动注册到 IOC 容器
3. 通过 GetSys("DataStoreSystem") 访问

核心接口：
- LoadData(GameName, storeKey, dataKey, callback) - 从服务器加载数据
- SaveData(GameName, storeKey, dataKey, data, callback, noLog) - 保存数据到服务器（带回调，兼容旧代码）
- SaveDataAsync(GameName, storeKey, dataKey, data) - 异步保存数据（无回调，使用 DataStoreProcesser，推荐使用）

参数说明：
- GameName: 游戏名（英文）
- storeKey: 存储键（某个功能或模块）
- dataKey: 数据字段名（某数据，可以为表）
- callback: 读取/保存完成回调函数（参数：data/success，错误时 data 为 nil 或 success 为 false）
- data: 要保存的数据（table 会自动转换为 JSON，或直接传入 string）
- noLog: 是否禁用日志输出（可选，默认 false）

注意：高级功能（队列管理、版本控制、重试机制）请使用 SaveDataAsync
]]

-- 使用 BaseClass 定义类，继承 BaseSystem
DataStoreSystem = BaseClass:DefineClass("DataStoreSystem", BaseSystem)

-- 实现 BaseSystem 接口
function DataStoreSystem:__init()
    -- 初始化 stores 字典
    self.stores = {}
    self._processer = nil  -- DataStoreProcesser 实例
    
    -- 创建 DataStoreProcesser 实例，传入实际保存函数
    self._processer = DataStoreProcesser.New(function(gameName, storeKey, dataKey, data, callback)
        return self:_DoSaveData(gameName, storeKey, dataKey, data, callback)
    end)
    print("[DataStoreSystem] 系统初始化完成")
end

function DataStoreSystem:__delete()
    if self._processer then
        self._processer:Delete()
        self._processer = nil
    end
    self.stores = {}
    print("[DataStoreSystem] 系统释放")
end

--- 从 Douyin 服务器加载数据
---@param GameName string 游戏名（英文）
---@param storeKey string 存储键（某个功能或模块）
---@param dataKey string 数据字段名（某数据，可以为表）
---@param callback function 读取完成回调函数（参数：data, success），success 为 true 表示成功（包括新号-10001），false 表示失败
---@return boolean 是否成功发起加载请求（参数校验通过）
function DataStoreSystem:LoadData(GameName, storeKey, dataKey, callback)
    -- 参数校验
    if not GameName or type(GameName) ~= "string" or GameName == "" then
        print("[DataStoreSystem] LoadData: 错误：GameName 必须是非空字符串")
        if callback then
            callback(nil, false)
        end
        return false
    end

    if not storeKey or type(storeKey) ~= "string" or storeKey == "" then
        print("[DataStoreSystem] LoadData: 错误：storeKey 必须是非空字符串")
        if callback then
            callback(nil, false)
        end
        return false
    end

    if not dataKey or type(dataKey) ~= "string" or dataKey == "" then
        print("[DataStoreSystem] LoadData: 错误：dataKey 必须是非空字符串")
        if callback then
            callback(nil, false)
        end
        return false
    end

    if not callback or type(callback) ~= "function" then
        print("[DataStoreSystem] LoadData: 错误：callback 必须是函数")
        return false
    end

    -- 使用 DATASTORE 异步读取（Douyin 内置方法）
    DATASTORE(function()
        -- 取用户存档
        if self.stores[storeKey] == nil then
            local ok, store = DouyinDataService.GetDataStore(GameName, storeKey, false)
            if ok ~= 0 then
                print("[DataStoreSystem] LoadData: 提取用户数据失败,GameName为: " .. GameName .. "storeKey为:" ..
                    storeKey .. "失败码为:" .. ok .. " " .. tostring(store))
                if callback then
                    callback(nil, false) -- 失败，返回 false
                end
                return
            end
            self.stores[storeKey] = store
        end

        print(string.format("[DataStoreSystem] LoadData: storeData 获取成功，GameName: %s, storeKey: %s",
            GameName, storeKey))

        local ok1, data1 = self.stores[storeKey]:GetData(dataKey)

        if ok1 ~= 0 then
            print("[DataStoreSystem] LoadData: 读取数据失败，错误码: " .. ok1 .. " " .. tostring(data1))
            if ok1 == -10001 then
                -- 数据不存在（新数据），这种情况算成功
                print("[DataStoreSystem] LoadData: 数据不存在（新数据），dataKey: " .. dataKey)
                if callback then
                    callback(nil, true) -- 新数据，返回 true（成功）
                end
            else
                -- 其他错误，返回失败
                print("[DataStoreSystem] LoadData: 读取数据错误，错误码: " .. ok1)
                if callback then
                    callback(nil, false) -- 失败，返回 false
                end
            end
        else
            local decodedData = Json.decode(data1)
            if callback then
                callback(decodedData, true) -- 成功，返回数据和 true
            end
        end
    end)
    
    return true -- 成功发起加载请求
end

--- 保存数据到 Douyin 服务器（带回调，兼容旧代码）
---@param GameName string 游戏名（英文）
---@param storeKey string 存储键（某个功能或模块）
---@param dataKey string 数据字段名（某数据，可以为表）
---@param data string|table 要保存的数据（table 会自动转换为 JSON）
---@param callback function 保存成功回调 function(success) -> void
---@param noLog boolean 是否禁用日志输出（可选，默认 false）
function DataStoreSystem:SaveData(GameName, storeKey, dataKey, data, callback, noLog)
    -- 参数校验
    if not GameName or type(GameName) ~= "string" or GameName == "" then
        print("[DataStoreSystem] SaveData: 错误：GameName 必须是非空字符串")
        if callback then callback(false) end
        return false
    end

    if not storeKey or type(storeKey) ~= "string" or storeKey == "" then
        print("[DataStoreSystem] SaveData: 错误：storeKey 必须是非空字符串")
        if callback then callback(false) end
        return false
    end

    if not dataKey or type(dataKey) ~= "string" or dataKey == "" then
        print("[DataStoreSystem] SaveData: 错误：dataKey 必须是非空字符串")
        if callback then callback(false) end
        return false
    end

    if data == nil then
        print("[DataStoreSystem] SaveData: 错误：data 不能为 nil")
        if callback then callback(false) end
        return false
    end

    -- 带回调的情况：直接保存，不使用 DataStoreProcesser（为了兼容旧代码）
    return self:_DoSaveData(GameName, storeKey, dataKey, data, callback, noLog)
end

--- 异步保存数据到 Douyin 服务器（无回调，使用 DataStoreProcesser 处理队列、版本、重试）
--- 用户无需感知保存是否成功，使用本地缓存数据
---@param GameName string 游戏名（英文）
---@param storeKey string 存储键（某个功能或模块）
---@param dataKey string 数据字段名（某数据，可以为表）
---@param data string|table 要保存的数据（table 会自动转换为 JSON）
---@return boolean 是否成功加入处理队列
function DataStoreSystem:SaveDataAsync(GameName, storeKey, dataKey, data)
    -- 参数校验
    if not GameName or type(GameName) ~= "string" or GameName == "" then
        print("[DataStoreSystem] SaveDataAsync: 错误：GameName 必须是非空字符串")
        return false
    end

    if not storeKey or type(storeKey) ~= "string" or storeKey == "" then
        print("[DataStoreSystem] SaveDataAsync: 错误：storeKey 必须是非空字符串")
        return false
    end

    if not dataKey or type(dataKey) ~= "string" or dataKey == "" then
        print("[DataStoreSystem] SaveDataAsync: 错误：dataKey 必须是非空字符串")
        return false
    end

    if data == nil then
        print("[DataStoreSystem] SaveDataAsync: 错误：data 不能为 nil")
        return false
    end

    -- 使用 DataStoreProcesser 处理（队列、版本、重试）
    if self._processer then
        return self._processer:SaveData(GameName, storeKey, dataKey, data)
    else
        -- 如果 processer 未初始化，回退到直接保存（无回调）
        print("[DataStoreSystem] SaveDataAsync: WARN: DataStoreProcesser 未初始化，使用直接保存")
        return self:_DoSaveData(GameName, storeKey, dataKey, data, nil, true)
    end
end

--- 实际执行保存操作（底层实现，供 DataStoreProcesser 调用）
---@param GameName string 游戏名（英文）
---@param storeKey string 存储键（某个功能或模块）
---@param dataKey string 数据字段名（某数据，可以为表）
---@param data string|table 要保存的数据（table 会自动转换为 JSON）
---@param callback function 保存成功回调（可选）
---@param noLog boolean 是否禁用日志输出（可选，默认 false）
---@return boolean 是否成功提交保存任务
function DataStoreSystem:_DoSaveData(GameName, storeKey, dataKey, data, callback, noLog)
    -- 将数据转换为 JSON 字符串
    local jsonStr = nil
    if type(data) == "table" then
        local json = GetUtil("Json")
        if not json then
            error("[DataStoreSystem] _DoSaveData: Json 工具未加载")
            if callback then callback(false) end
            return false
        end
        jsonStr = json.Encode(data)
    elseif type(data) == "string" then
        jsonStr = data
    else
        error("[DataStoreSystem] _DoSaveData: data 必须是 table 或 string")
        if callback then callback(false) end
        return false
    end

    -- 使用 DATASTORE 异步保存（Douyin 内置方法）
    DATASTORE(function()
        -- 取用户存档
        if self.stores[storeKey] == nil then
            local ok, store = DouyinDataService.GetDataStore(GameName, storeKey, false)
            if ok ~= 0 then
                print("[DataStoreSystem] _DoSaveData: 提取用户数据失败 " .. ok .. " " .. tostring(store))
                if callback ~= nil then
                    callback(false)
                end
                return
            end
            self.stores[storeKey] = store
        end

        if noLog == false or noLog == nil then
            print("[DataStoreSystem] _DoSaveData: storeData 获取成功")
        end

        -- 保存数据
        local ok1, message = self.stores[storeKey]:SetData(dataKey, jsonStr)
        if ok1 ~= 0 then
            print("[DataStoreSystem] _DoSaveData: 保存数据失败，错误码: " .. ok1 .. " " .. tostring(message))
            if callback ~= nil then
                callback(false)
            end
            return false
        end
        if callback ~= nil then
            callback(true)
        end
        if noLog == false or noLog == nil then
            print(string.format("[DataStoreSystem] _DoSaveData: 保存成功，GameName: %s, storeKey: %s, dataKey: %s, data: %s",
                GameName, storeKey, dataKey, jsonStr))
        end
        return true
    end)

    return true
end

