--[[
数据存储处理器：DataStoreProcesser
用途：统一管理数据存储的高级功能，支持队列管理、版本控制、重试机制

核心功能：
1. 相同 dataKey 串行存储：同一 dataKey 的保存操作按顺序执行，保证数据一致性
2. 不同 dataKey 并行存储：不同 dataKey 的保存操作可以并行执行，提高性能
3. 自动清理旧版本任务：执行时自动取最新版本，移除所有旧版本任务，避免重复保存
4. 重试机制：Save 失败自动重试，使用指数退避策略，避免频繁重试造成服务器压力

使用方式：
local processer = DataStoreProcesser.New(saveFunction)
-- saveFunction: function(gameName, storeKey, dataKey, data, callback) -> boolean
-- callback: function(success) -> void

-- 保存数据（任意时机调用，无回调）
processer:SaveData("sim_game", "player_" .. playerOpenID, "player_data", self._data)
]]

DataStoreProcesser = BaseClass:DefineClass("DataStoreProcesser")

-- 正在处理的任务：key = fullKey, value = task（当前正在保存的任务）
local _processingTasks = {}

-- 等待处理的任务：key = fullKey, value = task（等待保存的任务，只保留最新版本）
local _pendingTasks = {}

-- 重试配置
local MAX_RETRY_COUNT = 3           -- 最大重试次数
local INITIAL_RETRY_DELAY = 1000    -- 初始重试延迟（毫秒）
local MAX_RETRY_DELAY = 10000       -- 最大重试延迟（毫秒）

--- 系统初始化
--- @param saveFunction function 实际保存函数 function(gameName, storeKey, dataKey, data, callback) -> boolean
function DataStoreProcesser:__init(saveFunction)
    if not saveFunction or type(saveFunction) ~= "function" then
        error("[DataStoreProcesser] __init: saveFunction 必须是函数")
    end
    self._saveFunction = saveFunction
    _processingTasks = {}
    _pendingTasks = {}
end

--- 系统释放
function DataStoreProcesser:__delete()
    _processingTasks = {}
    _pendingTasks = {}
    self._saveFunction = nil
end

--=========================================================================
-- 工具方法
--=========================================================================

--- 获取完整数据键（用于任务管理）
--- @param gameName string 游戏名
--- @param storeKey string 存储键
--- @param dataKey string 数据键
--- @return string 完整数据键 (gameName_storeKey_dataKey)
local function GetFullKey(gameName, storeKey, dataKey)
    return string.format("%s_%s_%s", gameName, storeKey, dataKey)
end

--- 获取当前最大版本号（从正在处理和等待处理的任务中获取）
--- @param fullKey string 完整数据键
--- @return number 最大版本号（如果没有任务则返回0）
local function GetMaxVersion(fullKey)
    local maxVersion = 0
    local processingTask = _processingTasks[fullKey]
    if processingTask and processingTask.version > maxVersion then
        maxVersion = processingTask.version
    end
    local pendingTask = _pendingTasks[fullKey]
    if pendingTask and pendingTask.version > maxVersion then
        maxVersion = pendingTask.version
    end
    return maxVersion
end

--- 验证参数
--- @param gameName string 游戏名
--- @param storeKey string 存储键
--- @param dataKey string 数据键
--- @return boolean, string 是否有效, 错误信息
local function ValidateParams(gameName, storeKey, dataKey)
    if not gameName or type(gameName) ~= "string" or gameName == "" then
        return false, "gameName 必须是非空字符串"
    end
    if not storeKey or type(storeKey) ~= "string" or storeKey == "" then
        return false, "storeKey 必须是非空字符串"
    end
    if not dataKey or type(dataKey) ~= "string" or dataKey == "" then
        return false, "dataKey 必须是非空字符串"
    end
    return true
end

--=========================================================================
-- 数据保存
--=========================================================================

--- 保存数据到服务器（相同 dataKey 串行，不同 dataKey 并行，只保留最新版本）
--- 
--- 串行/并行机制说明：
--- - 使用 fullKey (gameName_storeKey_dataKey) 作为 key
--- - 相同 dataKey：fullKey 相同 → 共享 _processingTasks 和 _pendingTasks → 串行执行
--- - 不同 dataKey：fullKey 不同 → 独立的处理槽位 → 并行执行
--- - 版本比较：新数据与等待处理的数据比较版本，只保留最新版本
--- 
--- 注意：此方法是异步的，无回调，用户不需要感知保存是否成功（使用本地缓存数据）
--- @param gameName string 游戏名（英文）
--- @param storeKey string 存储键（某个功能或模块）
--- @param dataKey string 数据字段名
--- @param data string|table 要保存的数据（table 会自动转换为 JSON）
--- @return boolean 是否成功加入处理
function DataStoreProcesser:SaveData(gameName, storeKey, dataKey, data)
    local valid, err = ValidateParams(gameName, storeKey, dataKey)
    if not valid then
        print(string.format("[DataStoreProcesser:SaveData] ERROR: 参数校验失败 - %s", err))
        return false
    end
    if data == nil then
        print("[DataStoreProcesser:SaveData] ERROR: data 不能为 nil")
        return false
    end

    local fullKey = GetFullKey(gameName, storeKey, dataKey)
    
    -- 从正在处理和等待处理的任务中获取最大版本号，然后+1
    local maxVersion = GetMaxVersion(fullKey)
    local newVersion = maxVersion + 1
    
    -- 创建新任务
    local newTask = {
        fullKey = fullKey,
        gameName = gameName,
        storeKey = storeKey,
        dataKey = dataKey,
        data = data,
        version = newVersion,
        retryCount = 0
    }

    -- 如果正在处理，则更新等待处理的任务（比较版本，只保留最新）
    local pendingTask = _pendingTasks[fullKey]
    if pendingTask then
        if newVersion > pendingTask.version then
            print(string.format("[DataStoreProcesser:SaveData] DEBUG: 替换等待处理的任务（新版本更高） - fullKey=%s, oldVersion=%d, newVersion=%d", 
                fullKey, pendingTask.version, newVersion))
            _pendingTasks[fullKey] = newTask
        else
            print(string.format("[DataStoreProcesser:SaveData] DEBUG: 忽略旧版本任务 - fullKey=%s, pendingVersion=%d, newVersion=%d", 
                fullKey, pendingTask.version, newVersion))
            return false
        end
    else
        -- 没有等待处理的任务，直接设置为等待处理
        _pendingTasks[fullKey] = newTask
        print(string.format("[DataStoreProcesser:SaveData] INFO: 任务已设置为等待处理 - fullKey=%s, version=%d", 
            fullKey, newVersion))
    end

    -- 尝试处理
    self:_ProcessQueue(fullKey)
    return true
end

--- 处理保存任务（交换机制：将等待处理的任务移到正在处理）
--- 
--- 串行保证机制：
--- - _processingTasks[fullKey] 标记当前 dataKey 是否正在保存
--- - 如果正在保存，直接返回，等待当前保存完成后再处理下一个任务
--- - 这确保了相同 dataKey 的保存操作严格串行执行
--- 
--- @param fullKey string 完整数据键（相同 dataKey 的 fullKey 相同，保证串行）
function DataStoreProcesser:_ProcessQueue(fullKey)
    -- 如果当前 dataKey 正在保存，等待完成（串行保证）
    if _processingTasks[fullKey] then
        print(string.format("[DataStoreProcesser:_ProcessQueue] DEBUG: 等待中（正在保存） - fullKey=%s", fullKey))
        return
    end

    -- 获取等待处理的任务
    local pendingTask = _pendingTasks[fullKey]
    if not pendingTask then
        return
    end

    -- 交换：将等待处理的任务移到正在处理
    _processingTasks[fullKey] = pendingTask
    _pendingTasks[fullKey] = nil
    
    print(string.format("[DataStoreProcesser:_ProcessQueue] INFO: 开始执行保存任务 - fullKey=%s, version=%d", 
        fullKey, pendingTask.version))
    self:_ExecuteSave(pendingTask)
end

--- 执行保存操作
--- @param task table 保存任务 {fullKey, gameName, storeKey, dataKey, data, version, retryCount}
function DataStoreProcesser:_ExecuteSave(task)
    -- 检查版本冲突：如果等待处理的任务版本更高，说明有新数据，需要更新当前任务版本
    local pendingTask = _pendingTasks[task.fullKey]
    if pendingTask and pendingTask.version > task.version then
        print(string.format("[DataStoreProcesser:_ExecuteSave] WARN: 版本冲突，更新版本 - fullKey=%s, taskVersion=%d, pendingVersion=%d", 
            task.fullKey, task.version, pendingTask.version))
        task.version = pendingTask.version
        task.data = pendingTask.data
        task.retryCount = 0
        -- 清除等待处理的任务（已合并到当前任务）
        _pendingTasks[task.fullKey] = nil
    end

    print(string.format("[DataStoreProcesser:_ExecuteSave] INFO: 开始保存数据 - fullKey=%s, version=%d, retryCount=%d", 
        task.fullKey, task.version, task.retryCount))
    
    -- 调用实际保存函数（_DoSaveData）
    -- 注意：虽然用户调用 SaveDataAsync 时不需要 callback，但这里需要传入 callback 给 _DoSaveData
    -- 因为 _DoSaveData 需要知道保存结果，以便我们决定是完成还是重试
    -- 这个 callback 是内部使用的，不是给用户的
    local success = self._saveFunction(task.gameName, task.storeKey, task.dataKey, task.data, function(saveSuccess)
        if saveSuccess then
            -- 保存成功：标记任务完成，继续处理下一个等待的任务
            print(string.format("[DataStoreProcesser:_ExecuteSave] SUCCESS: 数据保存成功 - fullKey=%s, version=%d", 
                task.fullKey, task.version))
            self:_OnSaveComplete(task.fullKey)
        else
            -- 保存失败：触发重试机制（指数退避）
            print(string.format("[DataStoreProcesser:_ExecuteSave] ERROR: 保存数据失败 - fullKey=%s", task.fullKey))
            self:_RetrySave(task)
        end
    end)

    if not success then
        print(string.format("[DataStoreProcesser:_ExecuteSave] ERROR: SaveData 调用失败 - fullKey=%s", task.fullKey))
        self:_RetrySave(task)
    end
end

--- 重试保存（使用指数退避策略）
--- @param task table 保存任务
function DataStoreProcesser:_RetrySave(task)
    task.retryCount = task.retryCount + 1
    if task.retryCount > MAX_RETRY_COUNT then
        print(string.format("[DataStoreProcesser:_RetrySave] ERROR: 重试次数已达上限 - fullKey=%s, maxRetryCount=%d", 
            task.fullKey, MAX_RETRY_COUNT))
        self:_OnSaveComplete(task.fullKey)
        return
    end

    -- 指数退避：延迟时间 = INITIAL_RETRY_DELAY * 2^(retryCount-1)，但不超过 MAX_RETRY_DELAY
    local delay = math.min(INITIAL_RETRY_DELAY * (2 ^ (task.retryCount - 1)), MAX_RETRY_DELAY)
    print(string.format("[DataStoreProcesser:_RetrySave] WARN: 将在 %d ms 后重试 - fullKey=%s, retryCount=%d/%d", 
        delay, task.fullKey, task.retryCount, MAX_RETRY_COUNT))
    
    setTimeout(function()
        -- 从正在处理和等待处理的任务中获取最大版本号，然后+1
        local maxVersion = GetMaxVersion(task.fullKey)
        task.version = maxVersion + 1
        -- 重新设置为等待处理的任务（如果版本更新，会替换旧的等待任务）
        local pendingTask = _pendingTasks[task.fullKey]
        if not pendingTask or task.version > pendingTask.version then
            _pendingTasks[task.fullKey] = task
            print(string.format("[DataStoreProcesser:_RetrySave] INFO: 重试任务已设置为等待处理 - fullKey=%s, newVersion=%d", 
                task.fullKey, task.version))
        else
            print(string.format("[DataStoreProcesser:_RetrySave] DEBUG: 忽略重试任务（已有更新版本等待） - fullKey=%s, retryVersion=%d, pendingVersion=%d", 
                task.fullKey, task.version, pendingTask.version))
        end
        self:_ProcessQueue(task.fullKey)
    end, delay)
end

--- 保存完成回调（清除正在处理的任务，继续处理等待任务）
--- @param fullKey string 完整数据键
function DataStoreProcesser:_OnSaveComplete(fullKey)
    _processingTasks[fullKey] = nil
    print(string.format("[DataStoreProcesser:_OnSaveComplete] INFO: 保存任务完成，继续处理等待任务 - fullKey=%s", fullKey))
    self:_ProcessQueue(fullKey)
end
