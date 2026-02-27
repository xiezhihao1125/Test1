--[[
游戏奖杯：GameTrophy
用途：检测玩家触碰奖杯并触发游戏结束

核心职责：
1. 检测本地玩家进入触发区域
2. 触发游戏结束逻辑
3. 销毁奖杯GameObject
]]

---end

function Awake()
end

-- 玩家进入触发区域
function OnPlayerTriggerEnter(player)
    -- 只处理本地玩家
    if not player then
        return
    end
    
    -- 检查是否是本地玩家
    if not player.isLocal then
        return
    end
    
    -- 播放获得奖杯音效
    local audioSystem = GetSys("AudioSystem")
    if audioSystem and audioSystem.PlaySFX then
        audioSystem:PlaySFX("sfx_getcoin_clear")
        audioSystem:PlaySFX("sfx_getcoin_win")
    end
    
    -- 获取当前关卡配置并发放奖杯奖励
    local gameLogicSystem = GetSys("GameLogicSystem")
    if not gameLogicSystem then
        return
    end
    local levelConfig = gameLogicSystem:GetCurrentLevelConfig()
        if levelConfig and levelConfig.levelPk then
            -- 判断是否是第一次解锁（与 PrepareLevelReward 中的逻辑保持一致）
            local isFirstClear = true
            local actorModel = GetMol and GetMol("ActorModel") or nil
            if actorModel and actorModel.IsLevelFirstReward then
                local hasRecord = actorModel._data and actorModel._data.levelRewardRecord and actorModel._data.levelRewardRecord[levelConfig.levelPk]
                if hasRecord == true then
                    isFirstClear = false  -- 已经领取过第一次奖励，不是第一次
                else
                    isFirstClear = true   -- 没有记录或记录为 false，是第一次
                end
            end
            
            -- 根据是否第一次解锁获取对应的奖杯数量
            local trophyAmount = 0
            if isFirstClear then
                trophyAmount = tonumber(levelConfig.rewardQuantity1) or 0
            else
                trophyAmount = tonumber(levelConfig.rewardQuantity2) or 0
            end
            
            -- 检查是否为第一关
            local isFirstLevel = false
            local configSystem = GetSys("ConfigSystem")
            if configSystem then
                local levelModelData = configSystem:GetConfigData("LevelModelData")
                if levelModelData and levelModelData.GetSortLevelsData then
                    local sortData = levelModelData:GetSortLevelsData()
                if sortData and sortData[1] and sortData[1].levelPk then
                    isFirstLevel = tostring(sortData[1].levelPk) == tostring(levelConfig.levelPk)
                end
            end
            end
            
            -- 添加奖杯到背包
            if trophyAmount > 0 then
                local trophyGo = self and self.gameObject or nil
                local bagModel = GetMol and GetMol("BagModel") or nil
                if bagModel and bagModel.AddedGoods then
                    bagModel:AddedGoods("trophy", trophyAmount, nil, function(success)
                        if success then
                            -- print(string.format("[GameTrophy] 奖杯奖励发放成功 level:%s amount:%s isFirst:%s",
                            --     tostring(levelConfig.levelPk), tostring(trophyAmount), tostring(isFirstClear)))
                            
                            -- 显示 toast（与 CoinCreator 中的逻辑保持一致）
                            local toastMsg = (isFirstClear and isFirstLevel)
                                and "恭喜获得用于解锁关卡的奖杯！"
                                or string.format("获得奖杯 x%s", tostring(trophyAmount))
                            CS.DouyinUtility.Toast(toastMsg)
                            
                            -- 如果是第一次通关，标记为已领取第一次奖励
                            if isFirstClear and actorModel and actorModel.MarkLevelFirstReward then
                                actorModel:MarkLevelFirstReward(levelConfig.levelPk)
                            end
                            
                            -- 埋点：奖杯获取
                            EventTrackingManager:GetInstance():ItemFlowTrophy("get", trophyAmount, "game_reward")

                            -- 通知 GameLevelChoice 刷新关卡信息和按钮特效（例如：奖杯数量达到10个时显示第二关按钮特效）
                            local eventSystem = GetSys("EvtMsgSystem")
                            if eventSystem then
                                eventSystem:Emit("ActorModel_LevelChange")
                            end

                            -- 直接销毁奖杯GameObject（若仍然存在）
                            if trophyGo and not CS.UnityEngine.Object.ReferenceEquals(trophyGo, nil) then
                                CS.UnityEngine.Object.Destroy(trophyGo)
                            end
                        end
                    end)
                end
            end
        end
        
    -- 移除游戏入口Buff
    gameLogicSystem:RemoveGameEntryBuff()

    -- 触发游戏结束
    gameLogicSystem:EnterLobby("trophy")
    -- gameLogicSystem:EndGame()
    
    -- 生成特效（共享对象池）
    if self and self.gameObject then
        gameLogicSystem:PlayPickupEffect(self.gameObject.transform.position)
    end
end