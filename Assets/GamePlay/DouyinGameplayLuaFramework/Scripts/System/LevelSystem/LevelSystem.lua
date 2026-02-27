--[[
关卡系统：LevelSystem
用途：通用的关卡传送和管理系统，支持热拔插

核心职责：
1. 管理关卡配置字典（levelId -> 关卡配置）
2. 根据配置表的 startSpawnPositionX/Y/Z 和 clearSpawnPositionX/Y/Z 动态创建起点和终点
3. 将玩家传送到关卡起点
4. 提供接口让外部调用到达终点的逻辑（返回传送前的位置）
5. 支持热拔插，删除模块不影响其他系统

对外接口：
- SetLevelConfig(levelId, config)：设置关卡配置
- TeleportToLevel(levelId, actor)：传送玩家到关卡起点
- OnReachExit(actor)：到达终点时调用，返回传送前的位置
- GetCurrentLevelId()：获取当前关卡ID
- IsInLevel()：判断是否在关卡中
]]

---@class LevelSystem: BaseSystem
LevelSystem = BaseClass:DefineClass("LevelSystem", BaseSystem)

-- 关卡配置结构：
-- {
--   startSpawnPositionX = number, -- 起点X坐标（从配置表读取）
--   startSpawnPositionY = number, -- 起点Y坐标（从配置表读取）
--   startSpawnPositionZ = number, -- 起点Z坐标（从配置表读取）
--   clearSpawnPositionX = number,  -- 终点X坐标（从配置表读取）
--   clearSpawnPositionY = number, -- 终点Y坐标（从配置表读取）
--   clearSpawnPositionZ = number, -- 终点Z坐标（从配置表读取）
--   levelOrder = number,          -- 关卡序号
-- }

-- 构造函数
function LevelSystem:__init()
    self.levelConfigs = {}  -- levelId -> 关卡配置
    self.currentLevelId = nil  -- 当前关卡ID
    self.preTeleportPosition = nil  -- 传送前的位置
    self.preTeleportRotation = nil  -- 传送前的旋转
    self.isInLevel = false  -- 是否在关卡中
end

-- Start方法：从配置表初始化关卡配置
function LevelSystem:Start()
    local configSystem = GetSys("ConfigSystem")
    if not configSystem then return end
    
    local levelModelData = configSystem:GetConfigData("LevelModelData")
    if not levelModelData or not levelModelData.GetSortLevelsData then return end
    
    local sortData = levelModelData:GetSortLevelsData()
    if not sortData then return end
    
    for _, levelConfig in ipairs(sortData) do
        local levelId = levelConfig.levelPk or levelConfig.levelId
        if levelId then
            self:SetLevelConfig(levelId, {
                startSpawnPositionX = tonumber(levelConfig.startSpawnPositionX) or 0,
                startSpawnPositionY = tonumber(levelConfig.startSpawnPositionY) or 0,
                startSpawnPositionZ = tonumber(levelConfig.startSpawnPositionZ) or 0,
                clearSpawnPositionX = tonumber(levelConfig.clearSpawnPositionX) or 0,
                clearSpawnPositionY = tonumber(levelConfig.clearSpawnPositionY) or 0,
                clearSpawnPositionZ = tonumber(levelConfig.clearSpawnPositionZ) or 0,
                levelOrder = tonumber(levelConfig.levelOrder) or 1,
            })
        end
    end
end

-- 销毁方法
function LevelSystem:__delete()
    self.levelConfigs = nil
    self.currentLevelId = nil
    self.preTeleportPosition = nil
    self.preTeleportRotation = nil
    self.isInLevel = false
end

-- 设置关卡配置
function LevelSystem:SetLevelConfig(levelId, config)
    if not levelId or not config then return end
    if not config.startSpawnPositionX or not config.startSpawnPositionY or not config.startSpawnPositionZ then return end
    if not config.clearSpawnPositionX or not config.clearSpawnPositionY or not config.clearSpawnPositionZ then return end
    self.levelConfigs[tostring(levelId)] = config
end

-- 获取关卡配置
function LevelSystem:GetLevelConfig(levelId)
    return levelId and self.levelConfigs[tostring(levelId)] or nil
end

-- 传送玩家到关卡起点
function LevelSystem:TeleportToLevel(levelId, actor)
    if not levelId then return false end
    
    local config = self:GetLevelConfig(levelId)
    if not config then return false end
    
    actor = actor or CS.DouyinActorService.GetLocalActor()
    if not actor then return false end
    
    -- 保存当前位置和旋转
    self.preTeleportPosition = CS.UnityEngine.Vector3(actor.position.x, actor.position.y, actor.position.z)
    self.preTeleportRotation = CS.UnityEngine.Quaternion(actor.rotation.x, actor.rotation.y, actor.rotation.z, actor.rotation.w)
    
    -- 计算起点位置（从配置表读取 X、Y、Z 坐标）
    local startX = tonumber(config.startSpawnPositionX) or 0
    local startY = tonumber(config.startSpawnPositionY) or 0
    local startZ = tonumber(config.startSpawnPositionZ) or 0
    local finalStartPos = CS.UnityEngine.Vector3(startX, startY, startZ)
    
    -- 传送到起点
    actor.position = finalStartPos
    
    -- 设置朝向（朝向终点方向）
    local endX = tonumber(config.clearSpawnPositionX) or 0
    local endY = tonumber(config.clearSpawnPositionY) or 0
    local endZ = tonumber(config.clearSpawnPositionZ) or 0
    local finalEndPos = CS.UnityEngine.Vector3(endX, endY, endZ)
    local direction = finalEndPos - finalStartPos
    direction.y = 0
    if direction.magnitude > 0 then
        actor.rotation = CS.UnityEngine.Quaternion.LookRotation(direction)
    end
    
    -- 更新状态
    self.currentLevelId = tostring(levelId)
    self.isInLevel = true
    
    return true
end

-- 到达终点时调用，返回传送前的位置
function LevelSystem:OnReachExit(actor)
    if not self.preTeleportPosition then return false end
    
    actor = actor or CS.DouyinActorService.GetLocalActor()
    if not actor then return false end
    
    -- 返回位置
    actor.position = self.preTeleportPosition
    if self.preTeleportRotation then
        actor.rotation = self.preTeleportRotation
    end
    
    -- 清除状态
    self.currentLevelId = nil
    self.isInLevel = false
    self.preTeleportPosition = nil
    self.preTeleportRotation = nil
    
    return true
end

-- 获取当前关卡ID
function LevelSystem:GetCurrentLevelId()
    return self.currentLevelId
end

-- 判断是否在关卡中
function LevelSystem:IsInLevel()
    return self.isInLevel
end

-- 获取当前关卡的起点位置
function LevelSystem:GetCurrentLevelStartPosition()
    local config = self.currentLevelId and self:GetLevelConfig(self.currentLevelId) or nil
    if not config then return nil end
    local startX = tonumber(config.startSpawnPositionX) or 0
    local startY = tonumber(config.startSpawnPositionY) or 0
    local startZ = tonumber(config.startSpawnPositionZ) or 0
    return CS.UnityEngine.Vector3(startX, startY, startZ)
end

-- 获取当前关卡的终点位置
function LevelSystem:GetCurrentLevelEndPosition()
    local config = self.currentLevelId and self:GetLevelConfig(self.currentLevelId) or nil
    if not config then return nil end
    local endX = tonumber(config.clearSpawnPositionX) or 0
    local endY = tonumber(config.clearSpawnPositionY) or 0
    local endZ = tonumber(config.clearSpawnPositionZ) or 0
    return CS.UnityEngine.Vector3(endX, endY, endZ)
end

