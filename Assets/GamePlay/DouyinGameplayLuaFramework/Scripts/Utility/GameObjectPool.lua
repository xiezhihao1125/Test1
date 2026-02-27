--[[
Unity GameObject 对象池管理器
用途：管理Unity GameObject的对象池，优化大量动态生成与销毁的性能

核心功能：
1. 创建Unity GameObject对象池
2. 自动处理GameObject的激活/禁用
3. 检查对象有效性
4. 支持对象数量限制
]]

GameObjectPool = {}

-- 检查Unity对象是否有效
local function IsUnityNull(go)
    if go == nil then
        return true
    end
    local UnityObject = CS.UnityEngine.Object
    if UnityObject and UnityObject.op_Equality then
        return UnityObject.op_Equality(go, nil)
    end
    return false
end

local function SafeSetActive(go, state)
    if not go or IsUnityNull(go) then
        return false
    end
    
    -- 在调用 SetActive 前再次检查对象是否已被销毁
    if IsUnityNull(go) then
        return false
    end
    
    local ok, err = pcall(function()
        -- 如果对象已被销毁，Unity 会抛出异常，这里捕获它
        go:SetActive(state)
    end)
    if not ok then
        -- 对象可能已被销毁，静默处理，不打印错误日志（避免刷屏）
        -- 错误信息通常包含 "The instance is destroyed"，这是正常情况
        return false
    end
    return true
end

--- 创建Unity GameObject对象池
--- @param prefab UnityEngine.GameObject 预制体
--- @param parent UnityEngine.Transform 父对象（可选）
--- @param maxSize number 最大池大小（可选，0表示无限制）
--- @return table 对象池实例
function GameObjectPool.Create(prefab, parent, maxSize)
    if not prefab or IsUnityNull(prefab) then
        print("[GameObjectPool] 错误：prefab为nil或无效")
        return nil
    end
    
    maxSize = maxSize or 0  -- 0表示无限制
    
    local ObjectPool = GetUtil("ObjectPool")
    if not ObjectPool then
        print("[GameObjectPool] 错误：ObjectPool工具未找到")
        return nil
    end
    
    -- 创建对象的函数
    local createFunc = function()
        local go = nil
        if parent then
            go = CS.UnityEngine.GameObject.Instantiate(prefab, parent, false)
        else
            go = CS.UnityEngine.GameObject.Instantiate(prefab)
        end
        return go
    end
    
    -- 获取对象时的回调（激活对象）
    local onGetFunc = function(go)
        SafeSetActive(go, true)
    end
    
    -- 释放对象时的回调（禁用对象，不销毁）
    local onReleaseFunc = function(go)
        SafeSetActive(go, false)
    end
    
    -- 创建对象池
    local pool = ObjectPool.new(createFunc, onGetFunc, onReleaseFunc)
    
    -- 添加最大大小限制
    pool.maxSize = maxSize
    
    -- 重写release方法，添加大小限制
    local originalRelease = pool.release
    pool.release = function(self, object)
        if IsUnityNull(object) then
            return
        end
        
        -- 如果设置了最大大小，且池已满，直接销毁对象
        if self.maxSize > 0 and #self.pool >= self.maxSize then
            CS.UnityEngine.Object.Destroy(object)
            return
        end
        
        -- 调用原始release方法
        originalRelease(self, object)
    end
    
    -- 添加清理方法：清理池中所有对象
    pool.Clear = function(self)
        if self.pool then
            for i = #self.pool, 1, -1 do
                local go = self.pool[i]
                if go and not IsUnityNull(go) then
                    CS.UnityEngine.Object.Destroy(go)
                end
                table.remove(self.pool, i)
            end
        end
    end
    
    -- 添加获取池大小的方法
    pool.GetSize = function(self)
        return self.pool and #self.pool or 0
    end

    -- 重写get方法，获取前清理已销毁的对象
    local originalGet = pool.get
    pool.get = function(self)
        if self.pool and #self.pool > 0 then
            for i = #self.pool, 1, -1 do
                local candidate = self.pool[i]
                if IsUnityNull(candidate) then
                    table.remove(self.pool, i)
                end
            end
        end
        
        local obj = originalGet(self)
        
        -- 如果对象为空或已销毁，创建新对象
        if IsUnityNull(obj) then
            obj = createFunc()
        end
        
        -- 尝试激活对象，如果失败则创建新对象
        if obj and not IsUnityNull(obj) then
            if not SafeSetActive(obj, true) then
                -- 激活失败，对象可能已被销毁，创建新对象
                obj = createFunc()
                if obj and not IsUnityNull(obj) then
                    SafeSetActive(obj, true)
                end
            end
        else
            -- 对象无效，创建新对象
            obj = createFunc()
            if obj and not IsUnityNull(obj) then
                SafeSetActive(obj, true)
            end
        end
        
        return obj
    end
    
    return pool
end

