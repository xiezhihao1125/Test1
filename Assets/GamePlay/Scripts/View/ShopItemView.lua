---@var icon:UnityEngine.UI.Image
---@var costText:UnityEngine.UI.Text
---@var growthText:UnityEngine.UI.Text
---@var selectedBg:UnityEngine.GameObject
---@var maskBG:UnityEngine.GameObject
---@var clickBtn:UnityEngine.UI.Button
---@end
local ActorModel = nil
local BagModel = nil
local EventSystem = nil
local shopPK = nil -- 该物品的商品pk
local goodsPK = nil -- 该物品的PK
local index = 0
function Awake()
    clickBtn.onClick:AddListener(OnSelected)
end

function OnEnable()
    GetSystemAndModel()
    if EventSystem ~= nil then
        EventSystem:On("ShopItemView", OnCancelSelected)
        EventSystem:On("BagModel_" .. BagModel.event_name.BagChange, OnBagChange)
    end
    SetSelectBgLastActive()
end

function OnDisable()
    if EventSystem ~= nil then
        EventSystem:Off("ShopItemView", OnCancelSelected)
        EventSystem:Off("BagModel_" .. BagModel.event_name.BagChange, OnBagChange)
    end
end

function GetSystemAndModel()
    ActorModel = GetMol("ActorModel")
    BagModel = GetMol("BagModel")
    EventSystem = GetSys("EvtMsgSystem")
end

---选中框设置为可以购买的飞行器
function SetSelectBgLastActive()
    if ActorModel == nil then
        return
    end
    local lastIndex = BagModel:GetAircraftNumber() + 1
    if index == lastIndex then
        OnSelected()
    end
end

---刷新数据
function InitItem(iconPath, cost, growth, tempPk, tempGoodsPK, tempIndex)
    local configSystem = GetSys("ConfigSystem")
    local gameModelData = configSystem and configSystem:GetConfigData("GameModelData") or nil
    local defaultVehicle = gameModelData and gameModelData:Get("defaultVehicle") or ""
    if defaultVehicle == tempGoodsPK then
        costText.text = "免费"
    else
        costText.text = BagModel:ComputeCurrency(cost)
    end
    growthText.text = growth
    local spriteSystem = GetSys("AssetsSystem")
    if spriteSystem == nil then
        return
    end
    icon.sprite = spriteSystem.GetSprite(iconPath, true)
    shopPK = tempPk
    goodsPK = tempGoodsPK
    index = tempIndex
    local haveGoods = BagModel:GetAircraftNumber() + 1 <= index
    -- maskBG:SetActive(haveGoods)
end

---当选中该物品
function OnSelected()
    if BagModel == nil then
        return
    end
    local buyShopIndex = BagModel:GetAircraftNumber()
    if buyShopIndex + 1 < index then
        CS.DouyinUtility.Toast("还未达到解锁条件！")
        return
    end

    selectedBg:SetActive(true)
    EventSystem:Emit("ShopItemView", shopPK,goodsPK)
end

---当取消该物品
function OnCancelSelected(eventName, tempPk,goodsPK)
    if shopPK == tempPk then
        selectedBg:SetActive(true)
        return
    end
    selectedBg:SetActive(false)
end

---当背包数据发生变化
function OnBagChange(eventName, goodsData)
    -- local number = BagModel:GetAircraftNumber()
    -- ---遮罩隐藏
    -- local haveGoods = (number + 1) <= index
    -- maskBG:SetActive(haveGoods)
end

