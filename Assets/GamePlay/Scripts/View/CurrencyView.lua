---@var currencyText:UnityEngine.UI.Text
---@var addCurrencyBtn:UnityEngine.UI.Button
---@var animation:UnityEngine.Animation
---@end
local BagModel = nil
local EventSystem = nil
function Awake()
    addCurrencyBtn.onClick:AddListener(function()
        local model = GetMol("BagModel")
        if not model then
            return
        end
        model:AddCurrency(1e16, function(succeed)
        end)
    end)

    BagModel = GetMol("BagModel")
    Init(BagModel)
end

-- 由 BagModel 在构造完成后调用，直接传入实例，避免注册顺序问题
function Init(model)
    BagModel = model
    EventSystem = GetSys("EvtMsgSystem")
    if not BagModel or not EventSystem then
        return
    end
    -- 从 model 获取当前的 currency 值，用于初始化 UI
    local currencyValue = BagModel:GetCurrency()
    local currency = BagModel:ComputeCurrency(currencyValue)
    currencyText.text = currency

    EventSystem:On("BagModel_" .. BagModel.event_name.CurrencyChange, function(eventName, value)
        -- value 是新的 currency 值
        local currency = BagModel:ComputeCurrency(value)
        currencyText.text = currency
    end)
    EventSystem:On("SetCurrencyText", SetCurrencyText)
end

function SetCurrencyText(eventName, value)
    if not BagModel then
        return
    end
    local currency = BagModel:GetCurrency()
    currencyText.text = BagModel:ComputeCurrency(currency + value)
    animation.gameObject:SetActive(true)
    animation:Rewind()
    animation:Play()
end
