---@var closeBtn:UnityEngine.UI.Button
---@var content:UnityEngine.Transform
---@var selectIcon:UnityEngine.UI.Image
---@var selectText:UnityEngine.UI.Text
---@var costText:UnityEngine.UI.Text
---@var decText:UnityEngine.UI.Text
---@var buyText:UnityEngine.UI.Text
---@var buyBtn:UnityEngine.UI.Button
---@var itemPrefab:UnityEngine.GameObject
---@end
local ActorModel = nil
local BagModel = nil
local EventSystem = nil
local AssetsSystem = nil
local configSystem = nil
---所有实例SHopItemView
local shopItems = {}
local currentGoodsPK = nil
local currentShopPK = nil

---记录变量是否可以操作，购买装备卸下走的都是数据存储异步操作；
local isOperation = true
function Start()
    IOCContainer:RegisterSystem("ShopSystem", self)
    closeBtn.onClick:AddListener(function()
        self.gameObject:SetActive(false)
        CS.DouyinUIService.ShowNativeUI(_G["NativeUI"])
    end)
end

function OnEnable()
    GetSystemAndModel()
    RegisterCallBack()
    RefreshShop()
    local evt = EventSystem or GetSys("EvtMsgSystem") or nil
    if evt then
        evt:Emit("Tutorial_OnShopOpened")
    end
end

function OnDisable()
    CancelCallBack()
end

function GetSystemAndModel()
    ActorModel = GetMol("ActorModel")
    BagModel = GetMol("BagModel")
    EventSystem = GetSys("EvtMsgSystem")
    AssetsSystem = GetSys("AssetsSystem")
    configSystem = GetSys("ConfigSystem")
end

--- 获取 ShopModelData
--- @return ShopModelData|nil
local function GetShopModelData()
    if not configSystem then return nil end
    return configSystem:GetConfigData("ShopModelData")
end

--- 获取 GoodsModelData
--- @return GoodsModelData|nil
local function GetGoodsModelData()
    if not configSystem then return nil end
    return configSystem:GetConfigData("GoodsModelData")
end

function RegisterCallBack()
    CancelCallBack()
    if EventSystem == nil then
        return nil
    end
    local shopModelData = GetShopModelData()
    if shopModelData then
        EventSystem:On("ShopModelData_ToConfig", InitShop)
    end
    EventSystem:On("ShopItemView", OnSelectedGoods)
end

function CancelCallBack()
    if EventSystem == nil then
        return nil
    end
    EventSystem:Off("ShopModelData_ToConfig", InitShop)
    EventSystem:Off("ShopItemView", OnSelectedGoods)
end

---当打开商店刷新数据
function RefreshShop()
    local shopModelData = GetShopModelData()
    if not shopModelData then
        return
    end
    local shopData = shopModelData:GetSortShopData()
    InitShop(nil, shopData)
end

---拿配置表创建商店Item
function InitShop(eventName, sortData)
    if sortData == nil then
        return
    end
    local goodsModelData = GetGoodsModelData()
    if goodsModelData == nil or EventSystem == nil then
        return
    end
    for index, value in ipairs(sortData) do
        local PK = value.pk
        if shopItems[PK] == nil then
            local goodsData = goodsModelData:Get(value.goodsPK)
            local go = UnityEngine.GameObject.Instantiate(itemPrefab, content)
            shopItems[PK] = go:GetDouyinScript("ShopItemView").script
            shopItems[PK].InitItem(goodsData.icon, value.price1, goodsData.buffValue, PK, value.goodsPK, index)
        end
    end
    local number = BagModel:GetAircraftNumber()
    local lastBuyData = sortData[number + 1]
    if lastBuyData == nil then
        lastBuyData = sortData[number]
    end
    EventSystem:Emit("ShopItemView", lastBuyData.pk, lastBuyData.goodsPK)


    EventTrackingManager:GetInstance():PageFlow("shop", "show", 0, 0)
end

---当选择某个物品时
function OnSelectedGoods(eventName, shopPK, goodsPK)
    isOperation = true
    currentShopPK = shopPK
    currentGoodsPK = goodsPK
    local shopModelData = GetShopModelData()
    local goodsModelData = GetGoodsModelData()
    local shopGoodsStaticData = shopModelData and shopModelData:GetShopData()[currentShopPK] or nil
    local goodsStaticData = goodsModelData and goodsModelData:Get(currentGoodsPK) or nil
    local bagData = BagModel:GetBagData()
    local goodsDynamicData = bagData.goods[currentGoodsPK]
    buyBtn.onClick:RemoveAllListeners()
    ---没有当前道具
    if goodsDynamicData == nil then
        buyText.text = "购买"
        buyBtn.onClick:AddListener(BuyGoods)
    else
        local equipAircraftPK = ActorModel:GetEquipAircraftPK()
        ---当拥有该装备，并且未穿戴飞行器
        if equipAircraftPK == nil or equipAircraftPK ~= currentGoodsPK then
            buyText.text = "装备"
            buyBtn.onClick:AddListener(EquipAircraft)
        else
            buyText.text = "卸下"
            buyBtn.onClick:AddListener(UnfixAircraft)
        end
    end
    selectIcon.sprite = AssetsSystem.GetSprite(goodsStaticData.icon, true)
    selectText.text = goodsStaticData.name
    if shopGoodsStaticData.price1 == 0 then
        costText.text = "免费"
    else
        costText.text = BagModel:ComputeCurrency(shopGoodsStaticData.price1)
    end
    decText.text = goodsStaticData.desc
end

---购买商品
function BuyGoods()
    if not isOperation then
        return
    end
    isOperation = false
    local currency = BagModel:GetCurrency()
    local shopModelData = GetShopModelData()
    local shopGoodsStaticData = shopModelData and shopModelData:GetShopData()[currentShopPK] or nil
    if currency >= shopGoodsStaticData.price1 then
        ---播放购买音效
        local audioSystem = GetSys("AudioSystem")
        if audioSystem and audioSystem.PlaySFX then
            audioSystem:PlaySFX("sfx_getcoin_buy")
        end

        ---更改商店可购买物品的下标
        ---更改货币并添加物品并装备
        BagModel:AddedGoods(currentGoodsPK, nil, shopGoodsStaticData.price1, function(succeed)
            isOperation = true
            if succeed then
                CS.DouyinUtility.Toast("购买成功，已装备")
                ActorModel:SetEquipAircraftPK(currentGoodsPK)
                local number = BagModel:GetAircraftNumber()
                local shopModelData = GetShopModelData()
                local sortData = shopModelData and shopModelData:GetSortShopData() or {}
                local lastBuyData = sortData[number + 1]
                if lastBuyData ~= nil then
                    EventSystem:Emit("ShopItemView", lastBuyData.pk, lastBuyData.goodsPK)
                else
                    EventSystem:Emit("ShopItemView", currentShopPK, currentGoodsPK)
                end

                EventTrackingManager:GetInstance():PageFlow("shop", "purchase", 1, shopGoodsStaticData.price1,
                    shopGoodsStaticData.id)
                EventTrackingManager:GetInstance():MoneyFlow("use", shopGoodsStaticData.price1, "shop")

                local goodsModelData = GetGoodsModelData()
                local currentGoodsData = goodsModelData and goodsModelData:Get(currentGoodsPK) or nil
                EventTrackingManager:GetInstance():ItemFlow(currentGoodsData.buffcategory, currentGoodsData.id,
                    currentGoodsData.name, "get", 1, "shop")
            else
                EventTrackingManager:GetInstance():PageFlow("shop", "purchase", 0, shopGoodsStaticData.price1,
                    shopGoodsStaticData.id)
            end
        end)
    else
        CS.DouyinUtility.Toast("金币不足")
    end
end

---装备飞行器
function EquipAircraft()
    if not isOperation then
        return
    end
    isOperation = false
    ActorModel:SetEquipAircraftPK(currentGoodsPK, function(succeed)
        isOperation = true
        if succeed then
            --TODO装备飞行器表现层
            buyBtn.onClick:RemoveAllListeners()
            buyBtn.onClick:AddListener(UnfixAircraft)
            buyText.text = "卸下"
        end
    end)
end

---卸下飞行器
function UnfixAircraft()
    if not isOperation then
        return
    end
    isOperation = false
    local configSystem = GetSys("ConfigSystem")
    local gameModelData = configSystem and configSystem:GetConfigData("GameModelData") or nil
    local defaultVehicle = gameModelData and gameModelData:Get("defaultVehicle") or ""
    ActorModel:SetEquipAircraftPK(defaultVehicle, function(succeed)
        isOperation = true
        if succeed then
            --TODO卸载飞行器表现层
            if currentGoodsPK == defaultVehicle then
                return
            end
            buyBtn.onClick:RemoveAllListeners()
            buyBtn.onClick:AddListener(EquipAircraft)
            buyText.text = "装备"
        end
    end)
end
