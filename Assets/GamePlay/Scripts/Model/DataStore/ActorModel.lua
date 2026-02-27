--[[
玩家数据模型：ActorModel
用途：持久化玩家相关数据（装备、关卡、引导等）
]]

ActorModel = BaseClass:DefineClass("ActorModel", BaseModelData)

ActorModel.event_name = {
    EquipAircraftChange = "EquipAircraftChange",
    EquipPartnerChange = "EquipPartnerChange",
    LevelChange = "LevelChange",
    ShareDateChange = "ShareDateChange",
}

local function InitDefaultData(model)
    local configSystem = GetSys("ConfigSystem")
    local levelData = {}
    if configSystem then
        local levelModelData = configSystem:GetConfigData("LevelModelData")
        if levelModelData then
            local sortData = levelModelData:GetSortLevelsData()
            if sortData then
                for _, value in ipairs(sortData) do
                    if value.levelPk then
                        levelData[value.levelPk] = false
                    end
                end
            end
        end
    end
    levelData["level1"] = true
    
    local gameModelData = configSystem and configSystem:GetConfigData("GameModelData") or nil
    model._data = {
        equipAircraftPK = gameModelData and gameModelData:Get("defaultVehicle") or nil,
        equipPartnersPK = { gameModelData and gameModelData:Get("defaultPartner") or nil },
        levelData = levelData,
        defaultLevelPK = "level1",
        shareDate = { year = 0, month = 0, day = 0 },
        playTimeData = { playDay = 0, playTime = 0, eventAmount = 0 },
        levelRewardRecord = {},
        noviceGuid = 0,
        isGuidEvent = 0,
    }
end

function ActorModel:__init(data)
    BaseModelData.__init(self, nil, nil)
    self._modelName = "ActorModel"
    self.event_name = {
        EquipAircraftChange = "EquipAircraftChange",
        EquipPartnerChange = "EquipPartnerChange",
        LevelChange = "LevelChange",
        ShareDateChange = "ShareDateChange",
    }
    
    local localPlayer = DouyinPlayerService.GetLocalPlayer()
    self.playerOpenID = localPlayer and localPlayer.playerOpenID or nil
    
    if data ~= nil then
        -- 只在真正读到存档后修正结构
        self._data = data
        if not self._data.levelData then
            self._data.levelData = {}
        end
        if not self._data.shareDate then
            self._data.shareDate = { year = 0, month = 0, day = 0 }
        end
        if not self._data.playTimeData then
            self._data.playTimeData = { playDay = 0, playTime = 0, eventAmount = 0 }
        end
        if not self._data.levelRewardRecord then
            self._data.levelRewardRecord = {}
        end
        if self._data.noviceGuid == nil then
            self._data.noviceGuid = 0
        end
        if self._data.isGuidEvent == nil then
            self._data.isGuidEvent = 0
        end
    else
        InitDefaultData(self)
        self:SyncSave()
    end
    
    local actorSystem = GetSys("ActorSystem")
    if actorSystem then
        actorSystem:GetSystemAndModel()
    end
    
    self:EmitEvent(self.event_name.EquipAircraftChange, self._data.equipAircraftPK)
    self:EmitEvent(self.event_name.EquipPartnerChange, self._data.equipPartnersPK)
    self:EmitEvent(self.event_name.LevelChange, self._data.levelData)
    self:EmitEvent(self.event_name.ShareDateChange, self._data.shareDate)
end

function ActorModel:__delete()
    BaseModelData.__delete(self)
    self.playerOpenID = nil
end

function ActorModel:ClearData()
    InitDefaultData(self)
    self:SyncSave()
    self:EmitEvent(self.event_name.EquipAircraftChange, self._data.equipAircraftPK)
    self:EmitEvent(self.event_name.EquipPartnerChange, self._data.equipPartnersPK)
    self:EmitEvent(self.event_name.LevelChange, self._data.levelData)
    self:EmitEvent(self.event_name.ShareDateChange, self._data.shareDate)
end

function ActorModel:SetEquipAircraftPK(pk, action)
    if not self._data then
        if action then action(false, pk) end
        return
    end
    if pk == self._data.equipAircraftPK then
        if action then action(true, pk) end
        return
    end
    
    self._data.equipAircraftPK = pk
    self:SyncSave()
    self:EmitEvent(self.event_name.EquipAircraftChange, self._data.equipAircraftPK)
    if action then
        action(true, pk)
    end
end

function ActorModel:SetEquipPartnerPK(pk, action)
    if not self._data then
        if action then action(false, pk) end
        return
    end
    self._data.equipPartnersPK = pk
    self:SyncSave()
    self:EmitEvent(self.event_name.EquipPartnerChange, self._data.equipPartnersPK)
    if action then
        action(true, pk)
    end
end

function ActorModel:SetLevelUnlock(levelPK, action)
    if not self._data or not self._data.levelData then
        if action then action(false, nil) end
        return
    end
    
    self._data.levelData[levelPK] = true
    self:SyncSave()
    self:EmitEvent(self.event_name.LevelChange, self._data.levelData)
    if action then
        action(true, self._data.levelData)
    end
end

function ActorModel:SetDefaultLevel(levelPK, action)
    if not self._data then
        if action then action(false, nil) end
        return
    end
    self._data.defaultLevelPK = levelPK
    self:SyncSave()
    if action then
        action(true, self._data.defaultLevelPK)
    end
end

function ActorModel:MarkLevelFirstReward(levelPK, action)
    if not self._data or not self._data.levelRewardRecord then
        if action then action(false) end
        return
    end
    
    self._data.levelRewardRecord[levelPK] = true
    self:SyncSave()
    if action then
        action(true)
    end
end

function ActorModel:SetShareDate(year, month, day, action)
    if not self._data or not self._data.shareDate then
        if action then action(false, nil) end
        return
    end
    self._data.shareDate.year = year
    self._data.shareDate.month = month
    self._data.shareDate.day = day
    self:SyncSave()
    self:EmitEvent(self.event_name.ShareDateChange, self._data.shareDate)
    if action then
        action(true, self._data.shareDate)
    end
end

function ActorModel:SetPlayTimeData(playTime, playDay, eventAmount, action)
    if not self._data or not self._data.playTimeData then
        if action then action(false, nil) end
        return
    end
    self._data.playTimeData.playDay = playDay
    self._data.playTimeData.playTime = playTime
    self._data.playTimeData.eventAmount = eventAmount
    self:SyncSave()
    if action then
        action(true, self._data.playTimeData)
    end
end

function ActorModel:SetNoviceGuid(step, action)
    if not self._data then
        if action then action(false, nil) end
        return
    end
    self._data.noviceGuid = step
    self:SyncSave()
    if action then
        action(true, self._data.noviceGuid)
    end
end

function ActorModel:SetIsGuidEvent(value, action)
    if not self._data then
        if action then action(false, nil) end
        return
    end
    self._data.isGuidEvent = value
    self:SyncSave()
    if action then
        action(true, self._data.isGuidEvent)
    end
end

function ActorModel:SyncSave()
    local dataStoreService = GetSys("DataStoreSystem")
    if dataStoreService and dataStoreService.SaveDataAsync and self.playerOpenID then
        dataStoreService:SaveDataAsync("sim_game", "player_" .. self.playerOpenID, "player_data", self._data)
    end
end

function ActorModel:GetEquipAircraftPK()
    return self._data and self._data.equipAircraftPK or nil
end

function ActorModel:GetEquipPartnerPK()
    return self._data and self._data.equipPartnersPK or nil
end

function ActorModel:GetLevelUnLockInfo()
    return self._data and self._data.levelData or {}
end

function ActorModel:GetDefaultLevelPK()
    return self._data and self._data.defaultLevelPK or "level1"
end

function ActorModel:GetShareDate()
    return self._data and self._data.shareDate or { year = 0, month = 0, day = 0 }
end

function ActorModel:GetPlayTimeData()
    return self._data and self._data.playTimeData or { playDay = 0, playTime = 0, eventAmount = 0 }
end

function ActorModel:IsLevelFirstReward(levelPK)
    return self._data and self._data.levelRewardRecord and self._data.levelRewardRecord[levelPK] == true
end

function ActorModel:GetNoviceGuid()
    return self._data and self._data.noviceGuid or 0
end

function ActorModel:GetIsGuidEvent()
    return self._data and self._data.isGuidEvent or 0
end


--- 检查关卡是否已解锁
--- @param levelPk string 关卡PK
--- @return boolean 是否已解锁
function ActorModel:IsLevelUnlocked(levelPk)
    if not levelPk then return false end
    local info = self:GetLevelUnLockInfo()
    if not info then return false end
    local state = info[levelPk] or info[tostring(levelPk)]
    return state == true or state == 1 or state == "1" or state == "true"
end
