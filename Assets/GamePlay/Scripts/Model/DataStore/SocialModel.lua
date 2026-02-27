--[[
社交数据模型：SocialModel
用途：持久化社交相关的玩家数据（每日分享等）
]]

SocialModel = BaseClass:DefineClass("SocialModel", BaseModelData)

SocialModel.event_name = {
    ShareDataChange = "ShareDataChange",
}

-- data 由 SocialModelRegister 里的 LoadData 回调传入，可能为 nil（新玩家）
function SocialModel:__init(data)
    BaseModelData.__init(self, nil, nil)
    self._modelName = "SocialModel"
    self.event_name = { ShareDataChange = "ShareDataChange" }
    
    local localPlayer = DouyinPlayerService.GetLocalPlayer()
    self.playerOpenID = localPlayer and localPlayer.playerOpenID or nil
    
    if data ~= nil then
        -- 使用存档数据，并做一次字段兜底（只在真正加载到数据后修正结构）
        self._data = data
        local sd = self._data.shareData or {}
        sd.lastShareDate = sd.lastShareDate or ""
        sd.totalShareCount = tonumber(sd.totalShareCount) or 0
        self._data.shareData = sd
    else
        -- 首次没有任何存档的情况，在真正确认“没有数据”后初始化一份默认 shareData
        self._data = {
            shareData = {
                lastShareDate = "",
                totalShareCount = 0,
            }
        }
    end
    
    self:EmitEvent(self.event_name.ShareDataChange, self._data.shareData)
end

function SocialModel:__delete()
    BaseModelData.__delete(self)
    self.playerOpenID = nil
end

function SocialModel:GetShareData()
    return self._data and self._data.shareData or nil
end

function SocialModel:SetShareData(lastShareDate)
    if not self._data then
        self._data = {}
    end
    if not self._data.shareData then
        self._data.shareData = {
            lastShareDate = "",
            totalShareCount = 0,
        }
    end

    self._data.shareData.lastShareDate = lastShareDate or ""
    self._data.shareData.totalShareCount = (self._data.shareData.totalShareCount or 0) + 1
    
    if self.playerOpenID then
        self:SyncSave()
    end
    
    self:EmitEvent(self.event_name.ShareDataChange, self._data.shareData)
end

function SocialModel:SyncSave()
    local dataStoreService = GetSys("DataStoreSystem")
    if dataStoreService and dataStoreService.SaveDataAsync and self.playerOpenID then
        dataStoreService:SaveDataAsync("sim", "social_" .. self.playerOpenID, "social_data", self._data)
    end
end
