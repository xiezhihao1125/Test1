---@var icon:UnityEngine.UI.Image
---@var costText:UnityEngine.UI.Text
---@var growthText:UnityEngine.UI.Text
---@var selectedBg:UnityEngine.GameObject
---@var clickBtn:UnityEngine.UI.Button
---@end
local ActorModel = nil
local EventSystem = nil
local BagModel = nil
local pk = nil -- 该物品的pk
local index = 0
function Awake()
    clickBtn.onClick:AddListener(OnSelected)
end

function OnEnable()
    GetSystemAndModel()
    if EventSystem ~= nil then
        EventSystem:On("LotteryItemView", OnCancelSelected)
    end
    if index == 1 then
        selectedBg:SetActive(true)
    else
        selectedBg:SetActive(false)
    end
end

function OnDisable()
    if EventSystem ~= nil then
        EventSystem:Off("LotteryItemView", OnCancelSelected)
    end
end

function GetSystemAndModel()
    ActorModel = GetMol("ActorModel")
    BagModel = GetMol("BagModel")
    EventSystem = GetSys("EvtMsgSystem")
end

---刷新数据
function InitItem(iconPath, cost, tempPk, tempIndex)
    local spriteSystem = GetSys("AssetsSystem")
    if spriteSystem == nil or BagModel == nil then
        return
    end
    costText.text = BagModel:ComputeCurrency(cost)
    icon.sprite = spriteSystem.GetSprite(iconPath,false)
    pk = tempPk
    index = tempIndex
end

---当选中该物品
function OnSelected()
    if ActorModel == nil then
        return
    end
    selectedBg:SetActive(true)
    EventSystem:Emit("LotteryItemView", pk)
end

---当取消该物品
function OnCancelSelected(eventName, tempPk)
    if pk == tempPk then
        selectedBg:SetActive(true)
        return
    end
    selectedBg:SetActive(false)
end
