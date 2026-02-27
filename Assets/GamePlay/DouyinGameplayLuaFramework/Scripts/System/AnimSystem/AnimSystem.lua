--[[
动画系统：AnimSystem
用途：管理游戏中所有Actor的动画播放

核心职责：
- 管理Actor动画的播放和停止
- 支持动画优先级和遮罩类型
- 支持动画时长控制和自动停止
- 提供动画播放接口

使用方式：
1. 通过 GetSys("AnimSystem") 访问
]]

AnimSystem = BaseClass:DefineClass("AnimSystem", BaseSystem)

-- ==================== 常量定义模块 ====================

-- 动画控制器键值定义
AnimSystem.AnimatorControKeys = {
    StandIdle = "proxy_pet_stand_idle",
    SitIdle = "proxy_pet_sit_idle",
    WalkForward = "proxy_pet_walk",
    RunForward = "proxy_pet_run",
    JumpUp = "proxy_pet_jump_up",
    JumpDown = "proxy_pet_jump_down",
    JumpAir = "proxy_pet_jump_air",
    FlyUp = "proxy_pet_fly_up",
    FlyIdle = "proxy_pet_fly_idle",
    FlyMove = "proxy_pet_fly_move",
    Sitting = "proxy_pet_sitting",
    HoldItem = "proxy_pet_hand_hold"
}

-- 动画优先级定义
local AnimePriority = { Base = 1, Additive = 2, Action = 3 }
AnimSystem.AnimePriority = AnimePriority

-- ==================== 系统状态变量模块 ====================

-- Actor动画数据：actorsAnimeData[actorID][maskType][priority] = {动画数据列表}
local actorsAnimeData = {}

-- 动画遮罩类型映射表
local DouyinAnimatorMaskType = {}

-- ==================== 工具函数模块 ====================

--- 获取动画遮罩类型
--- @param animeKey string 动画键值
--- @return CS.DouyinAnimatorMask 遮罩类型
local function GetMaskType(animeKey)
    local isContain = self.AnimationClipsMaskType:ContainsKey(animeKey)
    local maskType = isContain and DouyinAnimatorMaskType[self.AnimationClipsMaskType:GetValue(animeKey)] or DouyinAnimatorMaskType[0]
    return maskType
end

--- 比较动画优先级
--- @param actorID number Actor ID
--- @param maskType CS.DouyinAnimatorMask 遮罩类型
--- @param newData table 新动画数据
--- @return boolean 是否可以播放
local function ComparePriority(actorID, maskType, newData)
    local priorityData = actorsAnimeData[actorID][maskType]
    if priorityData == nil or newData == nil then return true end
    for _, value in pairs(AnimePriority) do
        local priorityItemData = priorityData[value]
        if priorityItemData ~= nil and priorityItemData[1] ~= nil then
            if priorityItemData[1].animePriority < newData.animePriority then
                return false
            end
        end
    end
    return true
end

-- ==================== BaseSystem 接口实现 ====================

--- 系统初始化
function AnimSystem:__init(animationClips, animationClipsMaskType, animationClipsTime)

    self.AnimationClips = animationClips
    self.AnimationClipsMaskType = animationClipsMaskType
    self.AnimationClipsTime = animationClipsTime

    -- 初始化动画遮罩类型映射
    DouyinAnimatorMaskType[0] = CS.DouyinAnimatorMask.WholeBody
    DouyinAnimatorMaskType[1] = CS.DouyinAnimatorMask.UpperBody
    DouyinAnimatorMaskType[2] = CS.DouyinAnimatorMask.LowerBody
    DouyinAnimatorMaskType[3] = CS.DouyinAnimatorMask.Head
    DouyinAnimatorMaskType[4] = CS.DouyinAnimatorMask.Arms
    DouyinAnimatorMaskType[5] = CS.DouyinAnimatorMask.LeftArm
    DouyinAnimatorMaskType[6] = CS.DouyinAnimatorMask.RightArm
    DouyinAnimatorMaskType[7] = CS.DouyinAnimatorMask.LeftHand
    DouyinAnimatorMaskType[8] = CS.DouyinAnimatorMask.RightHand
    print("[AnimSystem] 初始化完成")
end

--- 系统释放
function AnimSystem:__delete()
    -- 清理所有Actor动画数据
    actorsAnimeData = {}
    print("[AnimSystem] 系统释放")
end

-- ==================== 公共 API ====================

--- 播放动画
--- @param actorID number Actor ID
--- @param animeKey string 动画键值
--- @param animePriority number 动画优先级（1:Base, 2:Additive, 3:Action）
--- @param animeEvent function|nil 动画事件回调（可选）
function AnimSystem:PlayAnimation(actorID, animeKey, animePriority, animeEvent)
    local actor = CS.DouyinActorService.GetActorById(actorID)
    if actor == nil then return end
    if actorsAnimeData[actorID] == nil then
        -- print(string.format("[AnimSystem] PlayAnimation -> Actor %s 动画数据不存在", tostring(actorID)))
        return
    end
    
    local maskType = GetMaskType(animeKey)
    if actorsAnimeData[actorID][maskType] == nil then 
        actorsAnimeData[actorID][maskType] = {} 
    end
    if actorsAnimeData[actorID][maskType][animePriority] == nil then 
        actorsAnimeData[actorID][maskType][animePriority] = {} 
    end
    
    local data = actorsAnimeData[actorID][maskType][animePriority]
    if data[1] ~= nil and data[1].animeTime ~= nil then
        self:StopAnimation(actorID, data[1].animeKey)
    end
    
    local newData = {}
    newData[1] = {
        animeKey = animeKey,
        animeTime = self.AnimationClipsTime:ContainsKey(animeKey) and self.AnimationClipsTime:GetValue(animeKey) or nil,
        animeEvent = animeEvent,
        animePriority = animePriority
    }
    if newData[1].animeTime ~= nil then
        newData[1].endTiming = DouyinUtility.GetServerUnixTime() + newData[1].animeTime
    end
    for index, value in ipairs(data) do 
        newData[index + 1] = value 
    end
    actorsAnimeData[actorID][maskType][animePriority] = newData

    if ComparePriority(actorID, maskType, newData[1]) then
        actor:PlayAnimation(self.AnimationClips:GetValue(animeKey), animeEvent, maskType)
        -- print(string.format("[AnimSystem] PlayAnimation -> Actor:%s, Key:%s, Priority:%s, QueueSize:%s", 
        --     tostring(actorID), animeKey, tostring(animePriority), tostring(#newData)))
    else
        -- print(string.format("[AnimSystem] PlayAnimation -> Cache Anime Actor:%s, Key:%s, Priority:%s, QueueSize:%s", 
        --     tostring(actorID), animeKey, tostring(animePriority), tostring(#newData)))
    end
end

--- 停止动画
--- @param actorID number Actor ID
--- @param animeKey string 动画键值
--- @param animePriority number|nil 动画优先级（可选，不传则停止所有优先级中的该动画）
function AnimSystem:StopAnimation(actorID, animeKey, animePriority)
    local actor = CS.DouyinActorService.GetActorById(actorID)
    if actor == nil then return end
    if actorsAnimeData[actorID] == nil then
        -- print(string.format("[AnimSystem] StopAnimation -> Actor %s 动画数据不存在", tostring(actorID)))
        return
    end
    
    local maskType = GetMaskType(animeKey)
    if actorsAnimeData[actorID][maskType] == nil then return end
    
    local needCheckNextAnimation = false  -- 是否需要检查下一个动画
    
    -- 如果指定了优先级，只停止该优先级的动画
    if animePriority ~= nil then
        local data = actorsAnimeData[actorID][maskType][animePriority]
        if data == nil then return end
        local newData, isStop, stopIndex = {}, false, 0
        for index, value in ipairs(data) do
            if value.animeKey == animeKey then 
                isStop = true
                stopIndex = index 
            end
        end
        if isStop then
            for i = 1, #data do
                if stopIndex < i then 
                    newData[i-1] = data[i]
                elseif stopIndex > i then 
                    newData[i] = data[i] 
                end
            end
        else
            return
        end
        actorsAnimeData[actorID][maskType][animePriority] = newData
        if stopIndex == 1 then
            needCheckNextAnimation = true
        else
            -- print(string.format("[AnimSystem] StopAnimation -> Remove Cache Actor:%s, Key:%s, Priority:%s, QueueSize:%s", 
            --     tostring(actorID), animeKey, tostring(animePriority), tostring(#newData)))
            return
        end
    else
        -- 未指定优先级，停止所有优先级中的该动画
        local hasStopped = false
        local stoppedFirstInPriority = nil  -- 记录哪个优先级的第一个动画被停止了
        
        for _, priority in pairs(AnimePriority) do
            local data = actorsAnimeData[actorID][maskType][priority]
            if data ~= nil then
                local newData, isStop, stopIndex = {}, false, 0
                for index, value in ipairs(data) do
                    if value.animeKey == animeKey then 
                        isStop = true
                        stopIndex = index 
                    end
                end
                if isStop then
                    hasStopped = true
                    for i = 1, #data do
                        if stopIndex < i then 
                            newData[i-1] = data[i]
                        elseif stopIndex > i then 
                            newData[i] = data[i] 
                        end
                    end
                    actorsAnimeData[actorID][maskType][priority] = newData
                    -- 如果停止的是第一个动画，需要检查下一个动画
                    if stopIndex == 1 then
                        stoppedFirstInPriority = priority
                    end
                end
            end
        end
        if not hasStopped then
            return
        end
        -- 如果停止的是某个优先级的第一个动画，需要检查下一个动画
        if stoppedFirstInPriority ~= nil then
            needCheckNextAnimation = true
        end
    end
    
    -- 如果需要，查找下一个应该播放的动画
    if needCheckNextAnimation then
        local priorityData = actorsAnimeData[actorID][maskType]
        for _, value in pairs(AnimePriority) do
            local itemData = priorityData[value]
            if itemData ~= nil and itemData[1] ~= nil then
                local nextAnimeKey = itemData[1].animeKey
                if #itemData > 0 then
                    if ComparePriority(actorID, maskType, itemData[1]) then
                        actor:PlayAnimation(self.AnimationClips:GetValue(nextAnimeKey), itemData[1].animeEvent, maskType)
                        if itemData[1].animeTime ~= nil then
                            itemData[1].endTiming = DouyinUtility.GetServerUnixTime() + itemData[1].animeTime
                        end
                        -- print(string.format("[AnimSystem] PlayAnimation -> Next Actor:%s, Key:%s, Priority:%s, QueueSize:%s", 
                        --     tostring(actorID), itemData[1].animeKey, tostring(itemData[1].animePriority), tostring(#itemData)))
                        return
                    end
                end
            end
        end
        
        -- 没有下一个动画，停止该遮罩类型的动画
        actor:StopAnimation(maskType)
        -- print(string.format("[AnimSystem] StopAnimation -> Actor:%s, Key:%s", tostring(actorID), animeKey))
    end
end

-- ==================== Unity 生命周期 ====================

--- Update：检查并停止到期的动画
function AnimSystem:OnUpdate()
    local stopAnimationKeys = {}
    for key1, actorDataList in pairs(actorsAnimeData) do
        for key2, maskDataList in pairs(actorDataList) do
            for key3, priorityDataList in pairs(maskDataList) do
                for _, value in ipairs(priorityDataList) do
                    if value ~= nil and value.endTiming ~= nil and value.endTiming < DouyinUtility.GetServerUnixTime() then
                        table.insert(stopAnimationKeys, { key = value.animeKey, actorID = key1 })
                    end
                end
            end
        end
    end
    for _, value in ipairs(stopAnimationKeys) do
        self:StopAnimation(value.actorID, value.key)
    end
end

--- Actor生成回调
--- @param actor CS.Actor Actor对象
function AnimSystem:OnActorSpawned(actor)
    if actor == nil then return end
    if actorsAnimeData[actor.actorID] ~= nil then
        -- print(string.format("[AnimSystem] OnActorSpawned -> Actor %s 动画数据已存在", tostring(actor.actorID)))
        return
    end
    -- print(string.format("[AnimSystem] OnActorSpawned -> Actor ID:%s", tostring(actor.actorID)))
    actorsAnimeData[actor.actorID] = {}
end

--- Actor销毁回调
--- @param actor CS.Actor Actor对象
function AnimSystem:OnActorDespawned(actor)
    if actor == nil then return end
    if actorsAnimeData[actor.actorID] == nil then
        -- print(string.format("[AnimSystem] OnActorDespawned -> Actor %s 动画数据不存在", tostring(actor.actorID)))
        return
    end
    -- print(string.format("[AnimSystem] OnActorDespawned -> Actor ID:%s", tostring(actor.actorID)))
    actorsAnimeData[actor.actorID] = nil
end