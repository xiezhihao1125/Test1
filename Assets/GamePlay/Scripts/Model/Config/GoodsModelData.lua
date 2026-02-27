--[[
物品配置数据：GoodsModelData
用途：管理物品配置数据，继承自 BaseModelData

特性：
- 继承自 BaseModelData，复用配置数据管理功能
- 不挂载到场景，由 ConfigSystem 统一管理
- 提供物品配置数据的查询等功能
]]

-- 使用 BaseClass 定义类，继承自 BaseModelData
GoodsModelData = BaseClass:DefineClass("GoodsModelData", BaseModelData)

--- 构造函数
--- @param config table|string 配置数据（table 或 JSON 字符串）
--- @param key string|nil 用于索引的键名（可选，默认为 "pk"）
function GoodsModelData:__init(config, key)
    -- 调用父类构造函数
    BaseModelData.__init(self, config, key or "pk")
    
    -- 设置模型名称
    self._modelName = "GoodsModelData"
    
    -- 事件名称
    self.event_name = {
        ToConfig = "ToConfig"
    }
    
    -- 如果有配置数据，处理它
    if config then
        self:ProcessGoodsData()
    end
end

--- 处理物品数据：类型转换
function GoodsModelData:ProcessGoodsData()
    -- 类型转换
    for key, value in pairs(self._data) do
        if type(value) == "table" then
            value.maximum = tonumber(value.maximum)
            value.buffValue = tonumber(value.buffValue)
            if value.scale == nil or value.scale == 0 or value.scale == "" then
                value.scale = 1
            else
                value.scale = tonumber(value.scale)
            end
            value.offset = self:StringTransitionVector3(value.offset)
            value.rotation = self:StringTransitionVector3(value.rotation)
        end
    end
    
    print(string.format("[%s] ProcessGoodsData: 处理了 %d 条物品配置数据", self:GetModelName(), self:Count()))
    
    -- 触发配置加载完成事件（兼容旧的事件名）
    self:EmitEvent(self.event_name.ToConfig, self._data)
    local eventSystem = GetSys("EvtMsgSystem")
    if eventSystem then
        eventSystem:Emit("GoodsModel_ToConfig", self._data)
    end
end

--- 字符串转 Vector3
--- @param str string 格式："x,y,z"
--- @return UnityEngine.Vector3
function GoodsModelData:StringTransitionVector3(str)
    -- 校验输入（非空+格式匹配）
    if type(str) ~= "string" or str == "" then
        -- print("错误：输入必须是非空字符串（格式：x,y,z）", str)
        return CS.UnityEngine.Vector3.zero
    end

    -- 按 "," 分割字符串，提取 x/y/z 数值
    local x, y, z = string.match(str, "^([%-%d%.]+),([%-%d%.]+),([%-%d%.]+)$")
    -- 格式匹配失败
    if not x or not y or not z then
        print("错误：字符串格式错误 → " .. str .. "（正确格式：1,1,1 或 -0.5,2.3,4.0）", str)
        return CS.UnityEngine.Vector3.zero
    end

    -- 转换为数字
    x = tonumber(x)
    y = tonumber(y)
    z = tonumber(z)
    -- 数字转换失败
    if not x or not y or not z then
        print("错误：字符串包含非数字字符 → " .. str)
        return CS.UnityEngine.Vector3.zero
    end

    -- 实例化并返回 Vector3
    return CS.UnityEngine.Vector3(x, y, z)
end

_G["GoodsModelData"]=GoodsModelData