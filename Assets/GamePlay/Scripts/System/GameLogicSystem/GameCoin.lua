--[[
游戏金币：GameCoin
用途：检测玩家触碰金币并销毁

核心职责：
1. 绕 y 轴旋转动画
2. 通过位置检测玩家是否吃到金币（火人z值大于金币z值）
3. 销毁金币GameObject
]]

---end

local rotationSpeed = 90
local coinStates = {}

local function GetCoinKey(script)
    if not script or not script.gameObject then
        return nil
    end
    local go = script.gameObject
    if go.GetInstanceID then
        return go:GetInstanceID()
    end
    return tostring(go)
end

local function GetCoinState(script)
    local key = GetCoinKey(script)
    if not key then
        return nil
    end
    local state = coinStates[key]
    if not state then
        state = { isCollected = false }
        coinStates[key] = state
    end
    return state
end

local function ResetCoinState(script)
    local key = GetCoinKey(script)
    if not key then
        return
    end
    local state = coinStates[key]
    if state then
        state.isCollected = false
    end
end

function ResetState()
    ResetCoinState(self)
end

function Awake()
    ResetCoinState(self)
end

function OnEnable()
    ResetCoinState(self)
end

function Start()
    local gameLogicSystem = GetSys("GameLogicSystem")
    if not gameLogicSystem then
        self.enabled=false
    end
end

function OnDisable()
    local key = GetCoinKey(self)
    if key then
        coinStates[key] = nil
    end
end

-- 每帧更新
function Update()
    -- 如果脚本已禁用，直接返回（避免重复调用 GetSys 产生警告）
    if not self.enabled then
        return
    end
    
    -- 提前获取系统，避免重复调用
    local gameLogicSystem = GetSys("GameLogicSystem")
    if not gameLogicSystem then
        return
    end
    
    local state = GetCoinState(self)
    if not state then
        return
    end
    
    -- 如果已经被收集，不再检测
    if state.isCollected then
        return
    end
    
        -- 绕 y 轴旋转（直接修改 eulerAngles）
        local currentRotation = self.transform.eulerAngles
        local newY = currentRotation.y + rotationSpeed * CS.UnityEngine.Time.deltaTime
        self.transform.eulerAngles = CS.UnityEngine.Vector3(currentRotation.x, newY, currentRotation.z)
    
    -- 检测本地玩家位置
    local activeActor = CS.DouyinActorService.GetLocalActor()

    if not activeActor or not activeActor.gameObject or not activeActor.gameObject.transform then
        return
    end
    
    -- 获取火人和金币的位置
    local playerPos = activeActor.position
    local coinPos = self.transform.position
    
    -- 计算火人和金币的距离
    local distance = CS.UnityEngine.Vector3.Distance(playerPos, coinPos)
    
    -- 根据当前速度动态计算检测距离
    -- 速度越大，检测距离越大；速度越小，检测距离越小
    local currentSpeed = gameLogicSystem:GetCurrentFlightSpeed() or 0
    
    -- 计算动态检测距离：基础距离0.3米 + 速度 * 0.1
    -- 速度越大，检测距离越大，避免高速时穿透
    local detectionDistance = 0.3 + (currentSpeed * 0.1)
    -- 限制最大检测距离为1.5米，最小为0.3米
    detectionDistance = math.max(0.3, math.min(1.7, detectionDistance))
    
    local zDelta = playerPos.z - coinPos.z
    local zThreshold = math.max(0.5, math.min(2.5, detectionDistance * 1.5))
    local withinDistance = distance < detectionDistance or (zDelta >= -0.1 and zDelta <= zThreshold)
    
    -- 当满足距离或Z轴条件时，说明吃到了金币
    if withinDistance then
        state.isCollected = true
        
        -- 播放获得金币音效
        local audioSystem = GetSys("AudioSystem") or nil
        if audioSystem and audioSystem.PlaySFX then
            audioSystem:PlaySFX("sfx_getcoin_coin4")
        end
        
        -- 计算并获取金币奖励
        gameLogicSystem:OnCoinCollected()
    
        -- 播放特效（共享对象池）
        if self and self.gameObject then
            gameLogicSystem:PlayPickupEffect(self.gameObject.transform.position)
        end
        
        -- 释放当前金币GameObject到对象池（而不是销毁）
    if self and self.gameObject then
            gameLogicSystem:ReleaseCoin(self.gameObject)
        end
    end
end
