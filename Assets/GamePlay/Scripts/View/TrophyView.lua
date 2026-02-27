---@var TrophyViewText:UnityEngine.UI.Text
---@var addTrophyBtn:UnityEngine.UI.Button
---@var delectBtn:UnityEngine.UI.Button
---@end
function Awake()
    addTrophyBtn.onClick:AddListener(function()
        local BagModel = GetMol("BagModel")
        if not BagModel then
            return
        end
        BagModel:AddedGoods("trophy", 100000, nil, function(succeed)
        end)
    end)
    delectBtn.onClick:AddListener(function()
        local ActorModel = GetMol("ActorModel")
        local BagModel = GetMol("BagModel")
        if ActorModel == nil or BagModel == nil then
            return
        end
        BagModel:ClearData()
        ActorModel:ClearData()
    end)
    BagModel = GetMol("BagModel")
    Init(BagModel)
end

-- 由 BagModel 在构造完成后调用，直接传入实例
function Init(model)
    local EventSystem = GetSys("EvtMsgSystem")
    if not BagModel or not EventSystem then
        return
    end
    -- 从 model 获取当前的 trophy 值，用于初始化 UI
    local trophyNumber = BagModel:GetTrophyNumber()
    local trophy = BagModel:ComputeCurrency(trophyNumber)
    TrophyViewText.text = trophy
    
    EventSystem:On("BagModel_" .. BagModel.event_name.BagChange, function(eventName, value)
        -- value 是 self._data.goods，即整个物品表
        if value["trophy"] == nil then
            TrophyViewText.text = BagModel:ComputeCurrency(0)
            return
        end
        -- 使用事件回调中的 value 参数
        local trophyNumber = value["trophy"].number or 0
        local trophy = BagModel:ComputeCurrency(trophyNumber)
        TrophyViewText.text = trophy
    end)
end

