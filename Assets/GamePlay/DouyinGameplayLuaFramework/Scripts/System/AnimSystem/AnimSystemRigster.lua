--外部配置
---@var AnimationClips:Dictionary<string,UnityEngine.AnimationClip>
-- 动画剪辑映射表，键为动画 ID，值为具体的 UnityEngine.AnimationClip 动画文件
-- 用于存储和获取实际的动画资源

---@var AnimationClipsMaskType:Dictionary<string,int>
-- 动画遮罩类型映射表，键为动画 ID，值为想要局部播放的身体部位类型 ID
-- ID 与 Init 方法中的 DouyinAnimatorMaskType 枚举一一对应：
-- 0:WholeBody 全身, 1:UpperBody 上半身, 2:LowerBody 下半身, 3:Head 头部
-- 4:Arms 双臂, 5:LeftArm 左臂, 6:RightArm 右臂, 7:LeftHand 左手, 8:RightHand 右手

---@var AnimationClipsTime:Dictionary<string,float>
-- 动画播放时长映射表，键为动画 ID，值为动画播放时长（单位：秒）
-- 主要用于支持官方精灵动画单次播放功能，控制动画播放的持续时间

---@end

---@class AnimSystemRegister 管理AnimSystem实例的生命周期，负责将Anim系统注册到IOC容器，并提供注销和资源清理机制
---@field animSystem AnimSystem Anim系统单例实例

local animSystem = nil

function Awake()
    if animSystem ~= nil then
         -- 确保动画系统只被创建一次
        return
    end
    -- 初始化动画系统实例
    animSystem = AnimSystem.New(AnimationClips, AnimationClipsMaskType, AnimationClipsTime);
    -- 注册到 IOC 容器
    IOCContainer:Register("AnimSystem", animSystem)
end

function OnDestroy()
    -- 确保资源正确释放，避免内存泄漏
    if animSystem ~= nil then 
        -- 从IOC容器中移除动画系统注册
        IOCContainer:RemoveSystem("AnimSystem")
        -- 释放动画系统实例引用
        animSystem:Delete()
        animSystem = nil
    end
end

function Update()
    -- 动画系统的更新
    local animSystem = GetSys("AnimSystem")
    if animSystem ~= nil then 
        animSystem:OnUpdate()
    end
end

function OnActorSpawned(actor)
    local animSystem = GetSys("AnimSystem")
    if animSystem ~= nil then 
        animSystem:OnActorSpawned(actor)
    end
end

function OnActorDespawned(actor)
    local animSystem = GetSys("AnimSystem")
    if animSystem ~= nil then 
        animSystem:OnActorDespawned(actor)
    end
end