--[[
关卡选择UI系统：
用途：管理关卡选择相关的UI逻辑

核心职责：
1. 管理关卡选择面板的显示/隐藏
2. 管理关卡信息UI的生成和更新
3. 处理关卡按钮点击事件
4. 处理关卡解锁逻辑
]]

--外部配置
--关卡UI保存UI父对象
---@var levelsContentTrans:UnityEngine.Transform
--关卡信息UI数组
---@var levelInfoUITrans:UnityEngine.Transform[]
--关卡是否解锁卡片Sprite标志 1解锁图片 0未解锁图片
---@var levelInfoUISprite:UnityEngine.Sprite[]
--关卡是否解锁卡片Sprite标志 1解锁按钮图片 0未解锁按钮图片
---@var levelInfoBtnSprite:UnityEngine.Sprite[]
--关闭关卡选择面板按钮1（从外部拖拽赋值）
---@var Btn_CloseLevelChoice1:UnityEngine.UI.Button
--关闭关卡选择面板按钮2（从外部拖拽赋值）
---@var Btn_CloseLevelChoice2:UnityEngine.UI.Button
---end

-- ==================== 常量定义模块 ====================

local UnityTextType = typeof(CS.UnityEngine.UI.Text)
local UnityButtonType = typeof(CS.UnityEngine.UI.Button)
local UnityImageType = typeof(CS.UnityEngine.UI.Image)

local TROPHY_GOODS_ID = "trophy"

-- ==================== 系统状态变量模块 ====================

-- 关卡选择状态（需要与 GameLogicSystem 共享）
local selectedLevelPk = nil

-- ==================== UI控制模块 ====================

--- 关闭关卡选择面板（使用 UISystem）
local function CloseLevelChoicePanel()
    local uiSystem = GetSys("UISystem")
    if uiSystem then
        uiSystem:CloseUI("Panel_LevelChoice")
    end
end

--- 更新单个关卡信息UI
--- @param levelInfoTransform UnityEngine.Transform 关卡信息UI Transform
--- @param levelData table 关卡数据
--- @param isUnlocked boolean 是否已解锁
local function UpdateLevelInfoUI(levelInfoTransform, levelData, isUnlocked)
    if not levelInfoTransform or not levelData then
        return
    end

    local levelPk = levelData.levelPk or ""
    local unlockCondition = tonumber(levelData.unlockCondition) or 0

    -- 设置关卡名字 Text_LevelName
    local levelNameNode = levelInfoTransform:Find("Img_Level/Text_LevelName")
    if not levelNameNode then
        levelNameNode = levelInfoTransform:Find("Text_LevelName")
    end
    if levelNameNode then
        local textComponent = levelNameNode:GetComponent(UnityTextType)
        if textComponent then
            textComponent.text = levelPk
        end
    end

    -- 处理 Img_LockState 图片和子对象 Text_UnLockNum
    local lockStateNode = levelInfoTransform:Find("Img_Level/Img_LockState")
    if not lockStateNode then
        lockStateNode = levelInfoTransform:Find("Img_LockState")
    end
    if lockStateNode then
        local imageComponent = lockStateNode:GetComponent(UnityImageType)
        if imageComponent and levelInfoUISprite then
            if isUnlocked then
                -- 已解锁：使用解锁图片（levelInfoUISprite[1]），隐藏 Text_UnLockNum
                if levelInfoUISprite[1] then
                    imageComponent.sprite = levelInfoUISprite[1]
                end
                -- 隐藏 Text_UnLockNum 子对象
                local unlockNumNode = lockStateNode:Find("Text_UnLockNum")
                if unlockNumNode and unlockNumNode.gameObject then
                    unlockNumNode.gameObject:SetActive(false)
                end
            else
                -- 未解锁：使用未解锁图片（levelInfoUISprite[0]），显示 Text_UnLockNum 并设置奖杯数
                if levelInfoUISprite[0] then
                    imageComponent.sprite = levelInfoUISprite[0]
                end
                -- 显示 Text_UnLockNum 子对象并设置奖杯数
                local unlockNumNode = lockStateNode:Find("Text_UnLockNum")
                if unlockNumNode and unlockNumNode.gameObject then
                    unlockNumNode.gameObject:SetActive(true)
                    local textComponent = unlockNumNode:GetComponent(UnityTextType)
                    if textComponent then
                        textComponent.text = tostring(unlockCondition)
                    end
                end
            end
        end
    end

    -- 处理 Btn_Click 按钮图片
    local btnTransform = levelInfoTransform:Find("Img_Level/Btn_Click")
    if not btnTransform then
        btnTransform = levelInfoTransform:Find("Btn_Click")
    end
    if btnTransform then
        local buttonComponent = btnTransform:GetComponent(UnityButtonType)
        if buttonComponent and levelInfoBtnSprite then
            local imageComponent = btnTransform:GetComponent(UnityImageType)
            if imageComponent then
                if isUnlocked then
                    -- 已解锁：使用解锁按钮图片（levelInfoBtnSprite[1]）
                    if levelInfoBtnSprite[1] then
                        imageComponent.sprite = levelInfoBtnSprite[1]
                    end
                else
                    -- 未解锁：使用未解锁按钮图片（levelInfoBtnSprite[0]）
                    if levelInfoBtnSprite[0] then
                        imageComponent.sprite = levelInfoBtnSprite[0]
                    end
                end
            end

            buttonComponent.onClick:RemoveAllListeners()
            local levelPkCopy = levelPk
            buttonComponent.onClick:AddListener(function()
                OnLevelButtonClicked(levelPkCopy)
            end)
            buttonComponent.interactable = true
        end
    end
end

--- 生成关卡信息UI
--- @param levelUnLockInfoFromUI table|nil 解锁信息（可选，从外部传入）
local function GenerateLevelInfoUIs(levelUnLockInfoFromUI)
    if not levelInfoUITrans then return end
    local configSystem = GetSys("ConfigSystem")
    if not configSystem then return end
    local levelModelData = configSystem:GetConfigData("LevelModelData")
    if not levelModelData or not levelModelData.GetSortLevelsData then return end
    
    local levelsData = levelModelData:GetSortLevelsData()
    if not levelsData or #levelsData == 0 then return end
    
    local unlockInfo = levelUnLockInfoFromUI
    if not unlockInfo then
        local actorModel = GetMol("ActorModel")
        if actorModel and actorModel.GetLevelUnLockInfo then
            unlockInfo = actorModel:GetLevelUnLockInfo()
        end
    end

    local entries = {}
    local selectionValid = false
    local firstUnlockedPk = nil

    for index, levelData in ipairs(levelsData) do
        local pk = levelData.levelPk or tostring(index)
        local unlocked = false
        if unlockInfo then
            local state = unlockInfo[pk]
            if state == nil then
                state = unlockInfo[tostring(pk)]
            end
            if state == nil then
                state = unlockInfo[index]
            end
            if state ~= nil then
                unlocked = (state == true or state == 1 or state == "1" or state == "true")
            end
        else
            local requirement = tonumber(levelData.unlockCondition) or 0
            unlocked = requirement <= 0
        end

        if unlocked and not firstUnlockedPk then
            firstUnlockedPk = pk
        end

        if selectedLevelPk == pk then
            selectionValid = true
        end

        entries[#entries + 1] = {
            data = levelData,
            pk = pk,
            unlocked = unlocked
        }
    end

    -- 尝试从 ActorModel 加载上次保存的默认关卡
    local actorModel = GetMol("ActorModel")
    local savedDefaultLevelPk = nil
    if actorModel and actorModel.GetDefaultLevelPK then
        savedDefaultLevelPk = actorModel:GetDefaultLevelPK()
    end
    
    -- 如果保存的默认关卡存在且与当前选择不一致，优先使用保存的关卡
    local newSelection = nil
    if savedDefaultLevelPk and savedDefaultLevelPk ~= selectedLevelPk then
        for _, entry in ipairs(entries) do
            if entry.pk == savedDefaultLevelPk then
                -- 如果保存的关卡已解锁，优先使用；如果未解锁，也允许选择（用于查看解锁条件）
                newSelection = savedDefaultLevelPk
                break
            end
        end
    end
    
    -- 如果没有保存的关卡或保存的关卡不存在，且当前选择无效，使用默认逻辑
    if not newSelection and not selectionValid then
        -- 优先使用第一个解锁的关卡
        newSelection = firstUnlockedPk
        
        -- 如果还是没有，使用第一个关卡
        if not newSelection and entries[1] then
            newSelection = entries[1].pk
        end
    end
    
    -- 更新选中的关卡
    if newSelection and newSelection ~= selectedLevelPk then
        selectedLevelPk = newSelection
        -- 通知 GameLogicSystem 更新选中关卡
        local gameLogicSystem = GetSys("GameLogicSystem")
        if gameLogicSystem then
            gameLogicSystem:OnLevelSelected(newSelection)
        end
    end

    -- 根据关卡数据更新对应的UI（第一关对应levelInfoUITrans[0]，以此类推）
    -- 索引从0开始，第一关对应levelInfoUITrans[0]
    -- 所有关卡UI都应该显示，不需要隐藏
    for index, entry in ipairs(entries) do
        local uiIndex = index - 1  -- 索引从0开始，第一关对应levelInfoUITrans[0]
        if levelInfoUITrans and levelInfoUITrans[uiIndex] then
            local levelInfoTransform = levelInfoUITrans[uiIndex]
            if levelInfoTransform and levelInfoTransform.gameObject then
                -- 确保UI显示
                levelInfoTransform.gameObject:SetActive(true)
                UpdateLevelInfoUI(levelInfoTransform, entry.data, entry.unlocked)
            end
        end
    end
end

-- ==================== 事件监听模块 ====================

--- 注册关卡信息UI事件监听
local function RegisterLevelInfoUIEvents()
    if not GetSys then return end
    local evtSystem = GetSys("EvtMsgSystem")
    if not evtSystem then return end
    evtSystem:On("ActorModel_LevelChange", GenerateLevelInfoUIs)
end

--- 注销关卡信息UI事件监听
local function UnregisterLevelInfoUIEvents()
    if not GetSys then return end
    local evtSystem = GetSys("EvtMsgSystem")
    if not evtSystem then return end
    evtSystem:Off("ActorModel_LevelChange", GenerateLevelInfoUIs)
end

-- ==================== 公共接口 ====================

--- 关卡按钮点击处理
--- @param levelPk string 关卡PK
function OnLevelButtonClicked(levelPk)
    if not levelPk then return end

    local configSystem = GetSys("ConfigSystem")
    if not configSystem then return end
    local levelModelData = configSystem:GetConfigData("LevelModelData")
    if not levelModelData then return end
    local levelData = levelModelData:GetLevelDataByPk(levelPk)
    if not levelData then
        return
    end
    
    local actorModel = GetMol("ActorModel")
    if not actorModel then return end
    local isUnlocked = actorModel:IsLevelUnlocked(levelPk)
    if not isUnlocked then
        local requirement = tonumber(levelData.unlockCondition) or 0
        isUnlocked = requirement <= 0
    end

    if isUnlocked then
        -- 已解锁（传送状态）：选择关卡并通知 GameLogicSystem 开始游戏
        SelectLevel(levelPk)

        -- 关闭关卡选择面板
        CloseLevelChoicePanel()

        -- 通知 GameLogicSystem 开始游戏流程
        local gameLogicSystem = GetSys("GameLogicSystem")
        if gameLogicSystem then
            gameLogicSystem:OnLevelButtonClicked(levelPk)
        end
    else
        TryUnlockLevel(levelData)
    end
end

--- 选择关卡
--- @param levelPk string 关卡PK
function SelectLevel(levelPk)
    if not levelPk then
        return
    end

    if selectedLevelPk == levelPk then
        return
    end

    selectedLevelPk = levelPk
    
    -- 保存选中的关卡到 ActorModel，以便下次启动时恢复
    local actorModel = GetMol("ActorModel")
    if actorModel then
        actorModel:SetDefaultLevel(levelPk, function(success)
        end)
    end
    
    GenerateLevelInfoUIs()
    
    -- 通知 GameLogicSystem 关卡选择已更新
    local gameLogicSystem = GetSys("GameLogicSystem")
    if gameLogicSystem then
        gameLogicSystem:OnLevelSelected(levelPk)
    end
end

-- 解锁状态标志（防止重复点击）
local isUnlocking = false
-- 解锁超时定时器ID（用于清除超时定时器）
local unlockTimeoutTimerId = nil
-- 解锁超时时间（毫秒），默认10秒
local UNLOCK_TIMEOUT_MS = 10000

--- 尝试解锁关卡
--- @param levelData table 关卡数据
function TryUnlockLevel(levelData)
    if not levelData or not levelData.levelPk then
        return
    end

    -- 防重复点击：如果正在解锁中，直接返回
    if isUnlocking then
        CS.DouyinUtility.Toast("正在解锁中，请稍候...")
        return
    end

    local requiredTrophies = tonumber(levelData.unlockCondition) or 0
    if requiredTrophies <= 0 then
        SelectLevel(levelData.levelPk)
        GenerateLevelInfoUIs()
        return
    end

    local bagModel = GetMol("BagModel")
    local currentTrophies = 0
    if bagModel and bagModel.GetGoods then
        local trophyData = bagModel:GetGoods(TROPHY_GOODS_ID)
        if trophyData and trophyData.number then
            currentTrophies = tonumber(trophyData.number) or 0
        end
    end
    
    if currentTrophies < requiredTrophies then
        CS.DouyinUtility.Toast("奖杯数量不足，无法解锁该关卡")
        return
    end
    
    local actorModel = GetMol("ActorModel")
    if not actorModel then
        return
    end

    -- 重置解锁状态的辅助函数
    local function ResetUnlockState()
        if unlockTimeoutTimerId then
            clearTimeout(unlockTimeoutTimerId)
            unlockTimeoutTimerId = nil
        end
        isUnlocking = false
    end

    -- 设置解锁中标志
    isUnlocking = true

    -- 设置超时定时器：如果10秒内没有收到回调，自动重置状态
    unlockTimeoutTimerId = setTimeout(function()
        if isUnlocking then
            -- 超时了，重置状态
            ResetUnlockState()
            CS.DouyinUtility.Toast("解锁请求超时，请检查网络连接后重试")
            -- 刷新 UI 确保状态正确
            GenerateLevelInfoUIs()
        end
    end, UNLOCK_TIMEOUT_MS)

    -- 先消耗奖杯，成功后再解锁关卡
    if bagModel and bagModel.ConsumeGoods and requiredTrophies > 0 then
        bagModel:ConsumeGoods(TROPHY_GOODS_ID, requiredTrophies, function(consumeSuccess)
            if not consumeSuccess then
                ResetUnlockState()  -- 重置标志和清除超时定时器
                CS.DouyinUtility.Toast("消耗奖杯失败，解锁取消")
                -- 刷新 UI 确保状态正确
                GenerateLevelInfoUIs()
                return
            end
            
            -- 埋点：奖杯消耗
                EventTrackingManager:GetInstance():ItemFlowTrophy("use", requiredTrophies, "level_unlock")
            
            -- 消耗成功后，解锁关卡
            actorModel:SetLevelUnlock(levelData.levelPk, function(success)
                if success then
                    ResetUnlockState()  -- 重置标志和清除超时定时器
                    -- 播放解锁成功音效（与购买物品音效相同）
                    local audioSystem = GetSys("AudioSystem")
                    if audioSystem and audioSystem.PlaySFX then
                        audioSystem:PlaySFX("sfx_getcoin_buy")
                    end
                    CS.DouyinUtility.Toast("关卡解锁成功")
                    SelectLevel(levelData.levelPk)
                    -- 刷新 UI 显示解锁状态
                    GenerateLevelInfoUIs()
                else
                    ResetUnlockState()  -- 重置标志和清除超时定时器
                    -- 解锁失败，回滚奖杯消耗
                    if bagModel and bagModel.AddedGoods then
                        bagModel:AddedGoods(TROPHY_GOODS_ID, requiredTrophies, nil, function(rollbackSuccess)
                            -- 无论回滚是否成功，都刷新 UI
                            GenerateLevelInfoUIs()
                        end)
                    else
                        -- 如果无法回滚，至少刷新 UI
                        GenerateLevelInfoUIs()
                    end
                    CS.DouyinUtility.Toast("关卡解锁失败，奖杯已退回，请稍后重试")
                end
            end)
        end)
    else
        -- 不需要消耗奖杯的情况（requiredTrophies <= 0）
        actorModel:SetLevelUnlock(levelData.levelPk, function(success)
            ResetUnlockState()  -- 重置标志和清除超时定时器
            if success then
                -- 播放解锁成功音效（与购买物品音效相同）
                local audioSystem = GetSys("AudioSystem")
                if audioSystem and audioSystem.PlaySFX then
                    audioSystem:PlaySFX("sfx_getcoin_buy")
                end
                CS.DouyinUtility.Toast("关卡解锁成功")
                SelectLevel(levelData.levelPk)
                -- 刷新 UI 显示解锁状态
                GenerateLevelInfoUIs()
            else
                CS.DouyinUtility.Toast("关卡解锁失败，请稍后重试")
                -- 刷新 UI 确保状态正确
                GenerateLevelInfoUIs()
            end
        end)
    end
end

-- ==================== Unity生命周期 ====================

--- 初始化
function Awake()
    -- 尝试加载上次选择的关卡（如果 ActorModel 已就绪）
    local actorModel = GetMol("ActorModel")
    if actorModel then
        local savedLevelPk = actorModel:GetDefaultLevelPK()
        if savedLevelPk then
            selectedLevelPk = savedLevelPk
        end
    end
    
    RegisterLevelInfoUIEvents()
    GenerateLevelInfoUIs()
    
    -- 注册关闭按钮点击事件
    if Btn_CloseLevelChoice1 then
        Btn_CloseLevelChoice1.onClick:AddListener(CloseLevelChoicePanel)
    end
    if Btn_CloseLevelChoice2 then
        Btn_CloseLevelChoice2.onClick:AddListener(CloseLevelChoicePanel)
    end
end

--- 释放
function OnDestroy()
    -- 清除解锁超时定时器
    if unlockTimeoutTimerId then
        clearTimeout(unlockTimeoutTimerId)
        unlockTimeoutTimerId = nil
    end
    -- 重置解锁状态
    isUnlocking = false
    UnregisterLevelInfoUIEvents()
    selectedLevelPk = nil
end