--[[
局内游戏UI系统：InGameUI
用途：管理局内游戏相关的UI逻辑

核心职责：
1. 管理游戏面板的显示/隐藏
2. 管理自动飞行按钮和降落按钮
3. 管理金币和倍率文本显示
4. 管理按钮特效的显示/隐藏
5. 处理按钮点击事件
]]

--外部配置
---@var landBtn:UnityEngine.UI.Button
---@var autoFlyingBtn:UnityEngine.UI.Button
---@var autoFlyingSprite:UnityEngine.Sprite
--显示本局获取金币文本
---@var totalCoinText:UnityEngine.UI.Text


-- ==================== 常量定义模块 ====================

local UnityImageType = typeof(CS.UnityEngine.UI.Image)
local UnityObject = CS.UnityEngine.Object

-- ==================== 系统状态变量模块 ====================

-- UI状态
local landBtnListenerAdded = false
local landBtnClickAction = nil
local autoFlyingBtnClickAction = nil
local autoFlyingBtnDefaultSprite = nil
local autoFlyingEffectGo = nil
local landBtnEffectGo = nil
local autoFlyingEffectGuideActive = false
local hasShownAutoFlyingGuideEffect = false

-- ==================== 工具函数模块 ====================

--- 获取 GameLogicSystem 实例
--- @return table|nil GameLogicSystem 实例
local function GetGameLogicSystem()
    return GetSys("GameLogicSystem")
end

-- ==================== UI控制模块 ====================
--- 格式化金币数量（千、万、亿、万亿）
--- @param amount number 金币数量
--- @return string 格式化后的字符串
local function FormatCoinAmount(amount)
    local value = tonumber(amount) or 0
    value = math.floor(value + 0.5)
    if value >= 1000000000000 then
        -- 万亿
        local scaled = value / 1000000000000
        local formatted = string.format("%.1f", scaled)
        formatted = formatted:gsub("0+$", "")
        formatted = formatted:gsub("%.$", "")
        if formatted == "" then formatted = "0" end
        return formatted .. "万亿"
    elseif value >= 100000000 then
        -- 亿
        local scaled = value / 100000000
        local formatted = string.format("%.1f", scaled)
        formatted = formatted:gsub("0+$", "")
        formatted = formatted:gsub("%.$", "")
        if formatted == "" then formatted = "0" end
        return formatted .. "亿"
    elseif value >= 10000 then
        -- 万
        local scaled = value / 10000
        local formatted = string.format("%.1f", scaled)
        formatted = formatted:gsub("0+$", "")
        formatted = formatted:gsub("%.$", "")
        if formatted == "" then formatted = "0" end
        return formatted .. "万"
    else
        return tostring(value)
    end
end

--- 格式化倍率显示（1000用k，10000用w，保留一位小数）
--- @param value number 要格式化的数值
--- @return string 格式化后的字符串
local function FormatMultiplierText(value)
    if not value or value <= 0 then
        return "x0.0"
    end
    
    if value >= 10000 then
        -- 10000及以上用w（万）
        local wValue = value / 10000
        return string.format("x%.1fw", wValue)
    elseif value >= 1000 then
        -- 1000及以上用k（千）
        local kValue = value / 1000
        return string.format("x%.1fk", kValue)
    else
        -- 1000及以下保留一位小数
        return string.format("x%.1f", value)
    end
end

--- 更新总金币文本
--- @param coinReward number 金币奖励
local function UpdateTotalCoinText(coinReward)
    if not totalCoinText then
        return
    end
    local reward = coinReward or 0
    totalCoinText.text = FormatCoinAmount(reward)
    
    -- 发送事件更新UI（金币数值和特效）- 每次更新总金币数时调用，传递总金币数
    if reward > 0 then
        local EventSystem = GetSys("EvtMsgSystem")
        if EventSystem then
            EventSystem:Emit("SetCurrencyText", reward)
        end
    end
end

--- 更新倍率文本显示
--- @param coinMultiplier number 金币倍率
--- @param speedMultiplier number 速度倍率
local function UpdateMultiplierTexts(coinMultiplier, speedMultiplier)
    if coinMultiplierText then
        coinMultiplierText.text = FormatMultiplierText(coinMultiplier or 1)
    end
    if speedMultiplierText then
        speedMultiplierText.text = FormatMultiplierText(speedMultiplier or 1)
    end
end

--- 获取自动飞行按钮的Image组件
--- @return UnityEngine.UI.Image|nil Image组件
local function GetAutoFlyingButtonImage()
    if not autoFlyingBtn then return nil end
    if autoFlyingBtn.image then return autoFlyingBtn.image end
    if UnityImageType then return autoFlyingBtn:GetComponent(UnityImageType) end
    return nil
end

--- 更新自动飞行按钮的Sprite（根据飞行状态）
--- @param hasFlightStarted boolean 是否已开始飞行
local function UpdateAutoFlyingButtonSprite(hasFlightStarted)
    local image = GetAutoFlyingButtonImage()
    if not image then
        return
    end

    if hasFlightStarted and autoFlyingSprite then
        image.sprite = autoFlyingSprite
    elseif autoFlyingBtnDefaultSprite then
        image.sprite = autoFlyingBtnDefaultSprite
    end
end

--- 缓存自动飞行按钮特效引用
local function CacheAutoFlyingButtonEffect()
    if autoFlyingEffectGo and autoFlyingEffectGo:IsNull() then return end
    if not autoFlyingBtn or not autoFlyingBtn.transform then return end
    local effectTrans = autoFlyingBtn.transform:Find("Effect_Ring_2D")
    if effectTrans and effectTrans.gameObject then
        autoFlyingEffectGo = effectTrans.gameObject
        autoFlyingEffectGo:SetActive(false)
    end
end

--- 缓存着陆按钮特效引用
local function CacheLandButtonEffect()
    if landBtnEffectGo then
        return
    end
    if not landBtn or not landBtn.transform then
        return
    end
    local effectTrans = landBtn.transform:Find("Effect")
    if effectTrans and effectTrans.gameObject then
        landBtnEffectGo = effectTrans.gameObject
        landBtnEffectGo:SetActive(false)
    end
end

--- 设置自动飞行按钮特效的可见性
--- @param visible boolean 是否可见
local function SetAutoFlyingEffectVisible(visible)
    if not autoFlyingEffectGo or autoFlyingEffectGo:IsNull() then return end
    if autoFlyingEffectGo.activeSelf ~= visible then
        autoFlyingEffectGo:SetActive(visible)
    end
end

--- 设置着陆按钮特效的可见性
--- @param visible boolean 是否可见
local function SetLandButtonEffectVisible(visible)
    if not landBtnEffectGo or landBtnEffectGo:IsNull() then
        return
    end
    if landBtnEffectGo.activeSelf ~= visible then
        landBtnEffectGo:SetActive(visible)
    end
end

--- 获取新手引导步骤
--- @return number|nil 引导步骤
local function GetNoviceGuideStep()
    local actorModel = GetMol("ActorModel")
    if not actorModel or not actorModel.GetNoviceGuid then return nil end
    local step = actorModel:GetNoviceGuid()
    if step == nil then
        return nil
    end
    return tonumber(step)
end

--- 判断是否应该显示自动飞行引导特效
--- @return boolean 是否应该显示
local function ShouldShowAutoFlyingEffectForTutorial()
    if hasShownAutoFlyingGuideEffect then
        return false
    end
    local step = GetNoviceGuideStep()
    if not step then
        return false
    end
    return step <= 1
end

-- ==================== 按钮事件处理模块 ====================

--- 着陆按钮点击处理（结束游戏）
local function OnLandBtnClicked()
    local gameLogicSystem = GetGameLogicSystem()
    if not gameLogicSystem then
        return
    end
    
    if not gameLogicSystem.IsGameRunning or not gameLogicSystem:IsGameRunning() then
        return
    end
    
    if gameLogicSystem.RemoveGameEntryBuff then
        gameLogicSystem:RemoveGameEntryBuff()
    end
    
    gameLogicSystem:EnterLobby("land_button")
    -- gameLogicSystem:EndGame()
end

--- 自动飞行按钮点击处理
local function OnAutoFlyingBtnClicked()
    local gameLogicSystem = GetGameLogicSystem()
    if not gameLogicSystem then
        return
    end
    
    if not gameLogicSystem.IsGameRunning or not gameLogicSystem:IsGameRunning() then
        -- print("[InGameUI] 自动飞行按钮点击 -> 游戏未开始")
        return
    end

    -- 通知 GameLogicSystem 开始飞行
    if gameLogicSystem.OnAutoFlyingButtonClicked then
        gameLogicSystem:OnAutoFlyingButtonClicked()
    end
    
    if autoFlyingEffectGuideActive then
        autoFlyingEffectGuideActive = false
        hasShownAutoFlyingGuideEffect = true
        SetAutoFlyingEffectVisible(false)
    end
end

-- ==================== 公共接口 ====================

InGameUI = {}

--- 更新总金币文本（供外部调用）
--- @param coinReward number 金币奖励
function InGameUI:UpdateTotalCoinText(coinReward)
    UpdateTotalCoinText(coinReward)
end

--- 更新倍率文本（供外部调用）
--- @param coinMultiplier number 金币倍率
--- @param speedMultiplier number 速度倍率
function InGameUI:UpdateMultiplierTexts(coinMultiplier, speedMultiplier)
    UpdateMultiplierTexts(coinMultiplier, speedMultiplier)
end

--- 更新自动飞行按钮Sprite（供外部调用）
--- @param hasFlightStarted boolean 是否已开始飞行
function InGameUI:UpdateAutoFlyingButtonSprite(hasFlightStarted)
    UpdateAutoFlyingButtonSprite(hasFlightStarted)
end

--- 设置自动飞行按钮特效可见性（供外部调用）
--- @param visible boolean 是否可见
function InGameUI:SetAutoFlyingEffectVisible(visible)
    SetAutoFlyingEffectVisible(visible)
end

--- 设置着陆按钮特效可见性（供外部调用）
--- @param visible boolean 是否可见
function InGameUI:SetLandButtonEffectVisible(visible)
    SetLandButtonEffectVisible(visible)
end

--- 根据速度更新特效显示状态（供外部调用）
--- @param isGameRunning boolean 游戏是否运行中
--- @param hasFlightStarted boolean 飞行是否已开始
--- @param actualFlightSpeed number 实际飞行速度
--- @param giveUpSpeed number 放弃速度
function InGameUI:UpdateEffectVisibilityForSpeed(isGameRunning, hasFlightStarted, actualFlightSpeed, giveUpSpeed)
    if not isGameRunning or not hasFlightStarted then
        if not autoFlyingEffectGuideActive then
            SetAutoFlyingEffectVisible(false)
        end
        SetLandButtonEffectVisible(false)
        return
    end
    if not autoFlyingEffectGuideActive then
        SetAutoFlyingEffectVisible(false)
    end
    local shouldShow = actualFlightSpeed > 0 and actualFlightSpeed <= giveUpSpeed
    SetLandButtonEffectVisible(shouldShow)
end

--- 初始化UI绑定（供外部调用）
function InGameUI:EnsureUIBindings()
    if landBtn then
        if not landBtnClickAction then
            landBtnClickAction = function()
                OnLandBtnClicked()
            end
        end

        landBtn.onClick:RemoveListener(landBtnClickAction)
        landBtn.onClick:AddListener(landBtnClickAction)
        landBtnListenerAdded = true
    end

    if autoFlyingBtn then
        if not autoFlyingBtnClickAction then
            autoFlyingBtnClickAction = function()
                OnAutoFlyingBtnClicked()
            end
        end
        autoFlyingBtn.onClick:RemoveListener(autoFlyingBtnClickAction)
        autoFlyingBtn.onClick:AddListener(autoFlyingBtnClickAction)

        if not autoFlyingBtnDefaultSprite then
            local image = GetAutoFlyingButtonImage()
            if image and image.sprite then
                autoFlyingBtnDefaultSprite = image.sprite
            end
        end
    end

    CacheAutoFlyingButtonEffect()
    CacheLandButtonEffect()
    SetAutoFlyingEffectVisible(false)
    SetLandButtonEffectVisible(false)
end

--- 清理UI绑定（供外部调用）
function InGameUI:CleanupUIBindings()
    if landBtn and landBtnClickAction then
        landBtn.onClick:RemoveListener(landBtnClickAction)
        landBtnListenerAdded = false
    end
    if autoFlyingBtn and autoFlyingBtnClickAction then
        autoFlyingBtn.onClick:RemoveListener(autoFlyingBtnClickAction)
    end
end

--- 设置速度金币显示UI可见性（供外部调用）
--- @param visible boolean 是否可见
function InGameUI:SetSpeedAndCoinViewVisible(visible)
    if speedAndCoinViewCanvasGo then
        speedAndCoinViewCanvasGo:SetActive(visible == true)
    end
end

--- 初始化自动飞行引导特效（供外部调用）
--- @return boolean 是否激活了引导特效
function InGameUI:InitializeAutoFlyingGuideEffect()
    autoFlyingEffectGuideActive = false
    if ShouldShowAutoFlyingEffectForTutorial() then
        autoFlyingEffectGuideActive = true
        hasShownAutoFlyingGuideEffect = true
        SetAutoFlyingEffectVisible(true)
        return true
    else
        SetAutoFlyingEffectVisible(false)
        return false
    end
end

--- 获取是否显示了自动飞行引导特效（供外部调用）
--- @return boolean 是否激活了引导特效
function InGameUI:IsAutoFlyingGuideEffectActive()
    return autoFlyingEffectGuideActive
end

-- ==================== 摇杆输入处理模块 ====================

--- 摇杆开始输入
--- @param pointer UnityEngine.EventSystems.PointerEventData 指针事件数据
local function OnMoveInputStart(pointer)
    local gameLogicSystem = GetGameLogicSystem()
    if not gameLogicSystem then
        return
    end
    
    if not gameLogicSystem.IsGameRunning or not gameLogicSystem:IsGameRunning() then
        return
    end
    
    -- 通知 GameLogicSystem 开始飞行
    if gameLogicSystem.OnJoystickInputStart then
        gameLogicSystem:OnJoystickInputStart()
    end
end

--- 摇杆输入中
--- @param pointer UnityEngine.EventSystems.PointerEventData 指针事件数据
local function OnMoveInputPerform(pointer)
    -- 直接返回，不做处理
    return
end

--- 摇杆松开输入
--- @param pointer UnityEngine.EventSystems.PointerEventData 指针事件数据
local function OnMoveInputCancel(pointer)
    -- 直接返回，不做处理
    return
end

--- 注册摇杆输入监听器（供外部调用）
function InGameUI:RegisterJoystickListeners()
        CS.DouyinInputService.onMoveInputStart:AddListener(OnMoveInputStart)
        CS.DouyinInputService.onMoveInputPerform:AddListener(OnMoveInputPerform)
        CS.DouyinInputService.onMoveInputCancel:AddListener(OnMoveInputCancel)
end

--- 注销摇杆输入监听器（供外部调用）
function InGameUI:UnregisterJoystickListeners()
        CS.DouyinInputService.onMoveInputStart:RemoveListener(OnMoveInputStart)
        CS.DouyinInputService.onMoveInputPerform:RemoveListener(OnMoveInputPerform)
        CS.DouyinInputService.onMoveInputCancel:RemoveListener(OnMoveInputCancel)
end

-- ==================== Unity生命周期 ====================

--- 初始化
function Awake()
    local EventSystem = GetSys("EvtMsgSystem")
    if not EventSystem then
        return
    end
    
    -- 监听 GameLogicSystem 事件（仅与局内 HUD / 按钮相关）
    EventSystem:On("GameLogicSystem_UpdateTotalCoinText", function(eventName, coinReward)
        UpdateTotalCoinText(coinReward)
    end)
    
    EventSystem:On("GameLogicSystem_UpdateAutoFlyingButtonSprite", function(eventName, hasFlightStarted)
        UpdateAutoFlyingButtonSprite(hasFlightStarted)
    end)
    
    EventSystem:On("GameLogicSystem_SetLandButtonEffectVisible", function(eventName, visible)
        SetLandButtonEffectVisible(visible)
    end)
    
    EventSystem:On("GameLogicSystem_UpdateEffectVisibilityForSpeed", function(eventName, isGameRunning, hasFlightStarted, actualSpeedValue, giveUpSpeedValue)
        InGameUI:UpdateEffectVisibilityForSpeed(isGameRunning, hasFlightStarted, actualSpeedValue, giveUpSpeedValue)
    end)
    
    EventSystem:On("GameLogicSystem_SetAutoFlyingEffectVisible", function(eventName, visible)
        SetAutoFlyingEffectVisible(visible)
    end)
    
    EventSystem:On("GameLogicSystem_EnsureUIBindings", function(eventName)
        InGameUI:EnsureUIBindings()
    end)
    
    EventSystem:On("GameLogicSystem_InitializeAutoFlyingGuideEffect", function(eventName)
        InGameUI:InitializeAutoFlyingGuideEffect()
    end)
    
    EventSystem:On("GameLogicSystem_RegisterJoystickListeners", function(eventName)
        InGameUI:RegisterJoystickListeners()
    end)
    
    EventSystem:On("GameLogicSystem_CleanupUIBindings", function(eventName)
        InGameUI:CleanupUIBindings()
    end)
    
    EventSystem:On("GameLogicSystem_UnregisterJoystickListeners", function(eventName)
        InGameUI:UnregisterJoystickListeners()
    end)
end

--- 释放
function OnDestroy()
    -- print("[InGameUI] OnDestroy：释放局内游戏UI系统")
    
    -- 清理UI绑定
    if InGameUI then
        InGameUI:CleanupUIBindings()
    end
    
    -- 注销摇杆监听器
    if InGameUI then
        InGameUI:UnregisterJoystickListeners()
    end
    
    -- 清除状态
    landBtnListenerAdded = false
    landBtnClickAction = nil
    autoFlyingBtnClickAction = nil
    autoFlyingBtnDefaultSprite = nil
    autoFlyingEffectGo = nil
    landBtnEffectGo = nil
    autoFlyingEffectGuideActive = false
    hasShownAutoFlyingGuideEffect = false
end

