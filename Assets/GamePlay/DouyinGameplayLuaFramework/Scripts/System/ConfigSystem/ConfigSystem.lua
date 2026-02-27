---@class ConfigSystem 配置系统管理类，负责配置资源的加载、管理和配置数据的创建与缓存
---@field _configDataCache table<string, BaseModelData> 配置数据缓存字典：key 为配置名称（如 "LevelModelData"），value 为 BaseModelData 实例
ConfigSystem = BaseClass:DefineClass("ConfigSystem", BaseSystem)

--- 系统初始化
--- @description 初始化配置系统，将传入的配置资源数组转换为字典并加载到内存中
function ConfigSystem:__init()
    -- 初始化内部字典
    self._configDataCache = {}
end

--- 系统释放
--- @description 释放配置系统资源，清理所有缓存的配置数据和资源
function ConfigSystem:__delete()
    self:ClearAllConfigData()
end

--- 注册配置数据创建函数
--- @param configName string 配置名称（如 "LevelModelData"）
--- @param creator function 创建函数 function() -> BaseModelData
function ConfigSystem:RegisterConfigData(configName, configData)
    if not configName then
        print(string.format("[ConfigSystem] RegisterConfigData: 参数无效"))
        return
    end
    self._configDataCache[configName] = configData
    print(string.format("[ConfigSystem] %s 已加载并缓存", configName))
end

--- 获取配置数据（通过 Key 获取 BaseModelData）
--- @param configName string 配置名称（如 "LevelModelData"、"ShopModelData"）
--- @return BaseModelData|nil 配置数据实例，然后通过 xxxModelData 的函数统一访问
function ConfigSystem:GetConfigData(configName)
    if not configName then
        print("[ConfigSystem] GetConfigData: configName 不能为空")
        return nil
    end
    
    -- 先检查缓存
    if self._configDataCache[configName] then
        return self._configDataCache[configName]
    end

    print(string.format("[ConfigSystem] GetConfigData: 未找到配置数据: %s", configName))
    return nil
end

--- 清除指定配置数据缓存
--- @param configName string 配置数据名称
function ConfigSystem:ClearConfigData(configName)
    local configData = self._configDataCache[configName]
    if configData then
        if configData.Delete then
            configData:Delete()
        end
        self._configDataCache[configName] = nil
        print(string.format("[ConfigSystem] 已清除配置数据缓存: %s", configName))
    end
end

--- 清除所有配置数据缓存
function ConfigSystem:ClearAllConfigData()
    for _, value in pairs(self._configDataCache) do
        if value and value.Delete then
            value:Delete()
        end
    end
    self._configDataCache = {}
    print("[ConfigSystem] 已清除所有配置数据缓存")
end