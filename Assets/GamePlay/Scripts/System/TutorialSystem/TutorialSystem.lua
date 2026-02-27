--[[
新手引导系统：TutorialSystem
职责：
- 管理新手引导流程（进入游戏、打开商店、打开盲盒）
- 控制引导特效的显示
- 通过事件与 GuidePanel 通信
]]

---@class TutorialSystem: BaseSystem
TutorialSystem = BaseClass:DefineClass("TutorialSystem", BaseSystem)

-- 引导步骤枚举
TutorialSystem.TutorialStep = {
    EnterGame = 1,
    OpenShop = 2,
    OpenBlindBox = 3,
    Completed = 4,
}

-- 引导事件名称
TutorialSystem.TutorialEvent = {
    EnterGame = "Tutorial_OnEnterGame",
    EnterLobby = "Tutorial_OnEnterLobby",
    ShopOpened = "Tutorial_OnShopOpened",
    BlindBoxOpened = "Tutorial_OnBlindBoxOpened",
}

-- 构造函数
function TutorialSystem:__init()
    self.actorModel = nil
    self.eventSystem = nil
    self.currentStep = TutorialSystem.TutorialStep.EnterGame
    self.guideCompleted = false
    self.initialized = false
    self.listenersRegistered = false
    self.isInLobby = true
    self.effectGos = nil
    self._enterGameHandler = nil
    self._enterLobbyHandler = nil
    self._shopOpenedHandler = nil
    self._blindBoxOpenedHandler = nil
    self._actorModelLoadedHandler = nil
end

-- Start 方法：接收外部配置
function TutorialSystem:Start(effectGos)
    self.effectGos = effectGos
end

-- 销毁方法
function TutorialSystem:__delete()
    self:UnregisterEvents()
    self.actorModel = nil
    self.eventSystem = nil
    self.initialized = false
    self.effectGos = nil
end

-- 持久化步骤
function TutorialSystem:PersistStep(value)
    if self.actorModel then
        self.actorModel:SetNoviceGuid(value)
    end
end

-- 更新特效显示
function TutorialSystem:UpdateEffects()
    if not self.effectGos or not self.effectGos.Length or self.effectGos.Length <= 0 then return end
    
    local length = self.effectGos.Length
    
    -- 先隐藏所有特效
    for i = 0, length - 1 do
        local go = self.effectGos[i]
        if go then
            go:SetActive(false)
        end
    end
    
    -- 根据当前状态和步骤显示对应的特效
    if self.isInLobby then
        local targetIndex = self.guideCompleted and 0 or (self.currentStep - 1)
        if targetIndex >= 0 and targetIndex < length then
            local go = self.effectGos[targetIndex]
            if go then
                go:SetActive(true)
            end
        end
    end
end

-- 设置当前步骤
function TutorialSystem:SetCurrentStep(step)
    if self.guideCompleted then return end
    self.currentStep = step
    self:PersistStep(step)
    self:UpdateEffects()
end

-- 完成引导
function TutorialSystem:CompleteGuide()
    self.guideCompleted = true
    self:PersistStep(TutorialSystem.TutorialStep.Completed)
    self.currentStep = TutorialSystem.TutorialStep.EnterGame
    self:UpdateEffects()
end

-- 进入游戏事件处理
function TutorialSystem:OnEnterGame()
    self.isInLobby = false
    local guideType = "second_in_level"
    if not self.guideCompleted and self.currentStep == TutorialSystem.TutorialStep.EnterGame then
        guideType = "first_in_level"
        self:SetCurrentStep(TutorialSystem.TutorialStep.OpenShop)
    else
        self:UpdateEffects()
    end
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():GuideFlow(guideType, "show")
    end
end

-- 进入大厅事件处理
function TutorialSystem:OnEnterLobby()
    self.isInLobby = true
    self:UpdateEffects()
end

-- 商店打开事件处理
function TutorialSystem:OnShopOpened()
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():GuideFlow("shop_open", "show")
    end
    if not self.guideCompleted and self.currentStep == TutorialSystem.TutorialStep.OpenShop then
        self:SetCurrentStep(TutorialSystem.TutorialStep.OpenBlindBox)
    end
end

-- 盲盒打开事件处理
function TutorialSystem:OnBlindBoxOpened()
    if EventTrackingManager and EventTrackingManager.GetInstance then
        EventTrackingManager:GetInstance():GuideFlow("lottery_open", "show")
    end
    if not self.guideCompleted and self.currentStep == TutorialSystem.TutorialStep.OpenBlindBox then
        self:CompleteGuide()
    end
end

-- 注册事件监听
function TutorialSystem:RegisterEvents()
    if not self.eventSystem or self.listenersRegistered then return end
    
    -- 使用闭包绑定 self
    self._enterGameHandler = function() self:OnEnterGame() end
    self._enterLobbyHandler = function() self:OnEnterLobby() end
    self._shopOpenedHandler = function() self:OnShopOpened() end
    self._blindBoxOpenedHandler = function() self:OnBlindBoxOpened() end
    self._actorModelLoadedHandler = function()
        if not self.actorModel then self.actorModel = GetMol("ActorModel") end
        if not self.initialized then self.initialized = true end
        self:LoadGuideState()
        self:UpdateEffects()
    end
    
    self.eventSystem:On(TutorialSystem.TutorialEvent.EnterGame, self._enterGameHandler)
    self.eventSystem:On(TutorialSystem.TutorialEvent.EnterLobby, self._enterLobbyHandler)
    self.eventSystem:On(TutorialSystem.TutorialEvent.ShopOpened, self._shopOpenedHandler)
    self.eventSystem:On(TutorialSystem.TutorialEvent.BlindBoxOpened, self._blindBoxOpenedHandler)
    self.eventSystem:On("ActorModel_Loaded", self._actorModelLoadedHandler)
    
    self.listenersRegistered = true
end

-- 取消注册事件监听
function TutorialSystem:UnregisterEvents()
    if not self.eventSystem or not self.listenersRegistered then return end
    
    if self._enterGameHandler then
        self.eventSystem:Off(TutorialSystem.TutorialEvent.EnterGame, self._enterGameHandler)
    end
    if self._enterLobbyHandler then
        self.eventSystem:Off(TutorialSystem.TutorialEvent.EnterLobby, self._enterLobbyHandler)
    end
    if self._shopOpenedHandler then
        self.eventSystem:Off(TutorialSystem.TutorialEvent.ShopOpened, self._shopOpenedHandler)
    end
    if self._blindBoxOpenedHandler then
        self.eventSystem:Off(TutorialSystem.TutorialEvent.BlindBoxOpened, self._blindBoxOpenedHandler)
    end
    if self._actorModelLoadedHandler then
        self.eventSystem:Off("ActorModel_Loaded", self._actorModelLoadedHandler)
    end
    
    self._enterGameHandler = nil
    self._enterLobbyHandler = nil
    self._shopOpenedHandler = nil
    self._blindBoxOpenedHandler = nil
    self._actorModelLoadedHandler = nil
    self.listenersRegistered = false
end

-- 加载引导状态
function TutorialSystem:LoadGuideState()
    if not self.actorModel or not self.actorModel.GetNoviceGuid then
        self.currentStep = TutorialSystem.TutorialStep.EnterGame
        self.guideCompleted = false
        return
    end
    
    local savedStepValue = self.actorModel:GetNoviceGuid()
    local savedStep = savedStepValue and (tonumber(savedStepValue) or TutorialSystem.TutorialStep.EnterGame) or TutorialSystem.TutorialStep.EnterGame
    
    if savedStep >= TutorialSystem.TutorialStep.Completed then
        self.guideCompleted = true
        self.currentStep = TutorialSystem.TutorialStep.EnterGame
    else
        self.guideCompleted = false
        self.currentStep = math.max(TutorialSystem.TutorialStep.EnterGame, math.min(savedStep, TutorialSystem.TutorialStep.OpenBlindBox))
    end
end

-- 初始化引导系统
function TutorialSystem:InitializeTutorial()
    if self.initialized then return end
    
    if not self.eventSystem then self.eventSystem = GetSys("EvtMsgSystem") end
    if not self.eventSystem then return end
    
    self:RegisterEvents()
    
    if not self.actorModel then self.actorModel = GetMol("ActorModel") end
    if self.actorModel then
        self.initialized = true
        self:LoadGuideState()
        self:UpdateEffects()
    end
end
