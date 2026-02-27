--[[
工具初始化文件：UtilsInit
用途：注册所有工具到 UtilManager

注意：此文件应在 GamePlay 之前加载
]]

-- 定义工具管理器（内联定义，避免 require 问题）
UtilManager = {}
local _utils = {}  -- {utilName = utilObject, ...}

function UtilManager:RegisterUtil(utilName, utilObject)
    if not utilName or type(utilName) ~= "string" then
        error("UtilManager.RegisterUtil: utilName 必须是非空字符串")
        return false
    end
    
    if _utils[utilName] then
        print(string.format("[UtilManager] 警告：工具 %s 已存在，将覆盖", utilName))
    end
    
    _utils[utilName] = utilObject
    print(string.format("[UtilManager] 注册工具: %s", utilName))
    return true
end

function UtilManager:GetUtil(utilName)
    if not utilName or type(utilName) ~= "string" then
        error("UtilManager.GetUtil: utilName 必须是非空字符串")
        return nil
    end
    
    local util = _utils[utilName]
    if not util then
        print(string.format("[UtilManager] 警告：工具 %s 不存在", utilName))
    end
    return util
end

function UtilManager:RemoveUtil(utilName)
    if _utils[utilName] then
        _utils[utilName] = nil
        print(string.format("[UtilManager] 移除工具: %s", utilName))
    end
end

function UtilManager:ClearAllUtils()
    _utils = {}
    print("[UtilManager] 清空所有工具")
end

function UtilManager:HasUtil(utilName)
    return _utils[utilName] ~= nil
end

-- 注册到全局
_G.UtilManager = UtilManager
-- 定义全局 GetUtil 函数（立即注册，确保在 Awake 之前可用）
_G.GetUtil = function(utilName)
    return _G.UtilManager:GetUtil(utilName)
end