---@var closeBtn:UnityEngine.UI.Button
---@var content:UnityEngine.Transform
---@var selectIcon:UnityEngine.UI.Image
---@var selectText:UnityEngine.UI.Text
---@var costText:UnityEngine.UI.Text
---@var decText:UnityEngine.UI.Text
---@var buyText:UnityEngine.UI.Text
---@var buyBtn:UnityEngine.UI.Button
---@var itemPrefab:UnityEngine.GameObject
---@var getLotteryGO:UnityEngine.GameObject
---@var getIcon:UnityEngine.UI.Image
---@var getName:UnityEngine.UI.Text
---@var getDec:UnityEngine.UI.Text
---@end
local ActorModel = nil
local BagModel = nil
local EventSystem = nil
local AssetsSystem = nil
local configSystem = nil
---所有实例SHopItemView
local lotteryItems = {}
local currentSelectPK = nil
function Start()
    IOCContainer:RegisterSystem("LotterySystem", self)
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
        evt:Emit("Tutorial_OnBlindBoxOpened")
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

--- 获取 LotteryModelData
--- @return LotteryModelData|nil
local function GetLotteryModelData()
    if not configSystem then return nil end
    return configSystem:GetConfigData("LotteryModelData")
end

--- 获取 GoodsModelData
--- @return GoodsModelData|nil
local function GetGoodsModelData()
    if not configSystem then return nil end
    return configSystem:GetConfigData("GoodsModelData")
end

function RegisterCallBack()
    if EventSystem == nil then
        return nil
    end
    local lotteryModelData = GetLotteryModelData()
    if lotteryModelData then
        EventSystem:On("LotteryModelData_ToConfig", InitShop)
    end
    EventSystem:On("LotteryItemView", OnSelectedGoods)
    buyText.text = "购买"
    buyBtn.onClick:AddListener(BuyGoods)
end

function CancelCallBack()
    if EventSystem == nil then
        return nil
    end
    EventSystem:Off("LotteryModelData_ToConfig", InitShop)
    EventSystem:Off("LotteryItemView", OnSelectedGoods)
    buyBtn.onClick:RemoveAllListeners()
end

---当打开商店刷新数据
function RefreshShop()
    getLotteryGO:SetActive(false)
    local lotteryModelData = GetLotteryModelData()
    if not lotteryModelData then
        return
    end
    local shopData = lotteryModelData:GetSortLotteryData()
    InitShop(nil, shopData)
end

---拿配置表创建LotteryItem
function InitShop(eventName, sortData)
    if sortData == nil then
        return
    end
    if EventSystem == nil then
        return
    end
    for index, value in ipairs(sortData) do
        local PK = value.pk
        if lotteryItems[PK] == nil then
            local go = UnityEngine.GameObject.Instantiate(itemPrefab, content)
            lotteryItems[PK] = go:GetDouyinScript("LotteryItemView").script
            lotteryItems[PK].InitItem(value.icon, value.price1, PK, index)
        end
    end
    EventSystem:Emit("LotteryItemView", sortData[1].pk)


    EventTrackingManager:GetInstance():PageFlow("lottery", "show", 0, 0)
end

---当选择某个物品时
function OnSelectedGoods(eventName, pk)
    currentSelectPK = pk
    local lotteryModelData = GetLotteryModelData()
    local staticData = lotteryModelData and lotteryModelData:GetLotteryData()[pk] or nil
    selectIcon.sprite = AssetsSystem.GetSprite(staticData.icon, false)
    selectText.text = staticData.name
    costText.text = BagModel:ComputeCurrency(staticData.price1)
    decText.text = staticData.desc
end

---购买商品
function BuyGoods()
    local currency = BagModel:GetCurrency()
    local lotteryModelData = GetLotteryModelData()
    local staticData = lotteryModelData and lotteryModelData:GetLotteryData()[currentSelectPK] or nil
    if currency >= staticData.price1 then
        ---播放盲盒开启音效
        local audioSystem = GetSys("AudioSystem")
        if audioSystem and audioSystem.PlaySFX then
            audioSystem:PlaySFX("sfx_getcoin_gacha")
        end

        ---TODO随机飞行伙伴,随机逻辑需要重新写
        local configSystem = GetSys("ConfigSystem")
        local gameModelData = configSystem and configSystem:GetConfigData("GameModelData") or nil
        local r = math.random()
        local goodsPK = nil
        local cPoolOdds = gameModelData and gameModelData:Get("cPoolOdds") or 0
        local ucPoolOdds = (gameModelData and gameModelData:Get("ucPoolOdds") or 0) + cPoolOdds
        local rPoolOdds = (gameModelData and gameModelData:Get("rPoolOdds") or 0) + ucPoolOdds
        local srPoolOdds = (gameModelData and gameModelData:Get("srPoolOdds") or 0) + rPoolOdds
        local ssrPoolOdds = (gameModelData and gameModelData:Get("ssrPoolOdds") or 0) + srPoolOdds
        if r <= cPoolOdds then       ---常见奖池
            goodsPK = staticData.cPool
        elseif r <= ucPoolOdds then  ---不常见奖池
            goodsPK = staticData.ucPool
        elseif r <= rPoolOdds then   ---普通奖池
            goodsPK = staticData.rPool
        elseif r <= srPoolOdds then  ---稀有奖池
            goodsPK = staticData.srPool
        elseif r <= ssrPoolOdds then ---超稀有奖池
            goodsPK = staticData.ssrPool
        end
        ---更改货币并添加物品并装备
        BagModel:AddedGoods(goodsPK, nil, staticData.price1, function(succeed)
            if succeed then
                ---购买成功，判断自动装备
                local equipPartnerPK = ActorModel:GetEquipPartnerPK()
                if equipPartnerPK == nil then
                    equipPartnerPK = {}
                end
                local goodsModelData = GetGoodsModelData()
                local goodsData = goodsModelData and goodsModelData:Get(goodsPK) or nil
                if #equipPartnerPK >= 3 then ---TODO随机飞行伙伴最大数量
                    local miniPK = nil
                    local maxValue = 99999
                    for key, value in pairs(equipPartnerPK) do
                        local tempData = goodsModelData and goodsModelData:Get(value) or nil
                        if tempData and maxValue > tempData.buffValue and value ~= goodsData.pk then
                            maxValue = tempData.buffValue
                            miniPK = value
                        end
                    end
                    if miniPK ~= nil then
                        local miniData = goodsModelData and goodsModelData:Get(miniPK) or nil
                        if miniData.buffValue < goodsData.buffValue then
                            local isReplace = true
                            local miniIndex = 0
                            for index, value in ipairs(equipPartnerPK) do
                                if isReplace and value == miniPK then
                                    isReplace = false
                                    miniIndex = index
                                end
                            end
                            equipPartnerPK[miniIndex] = goodsPK
                            CS.DouyinUtility.Toast("获得更好的" .. goodsData.name..","..miniData.name.."离开了")
                            ActorModel:SetEquipPartnerPK(equipPartnerPK)
                        end
                    end
                else
                    local isAdd = true
                    for index, value in ipairs(equipPartnerPK) do
                        if value == goodsPK then
                            isAdd = false
                        end
                    end
                    if isAdd then
                        table.insert(equipPartnerPK, goodsPK)
                        CS.DouyinUtility.Toast("获得更好的" .. goodsData.name)
                        ActorModel:SetEquipPartnerPK(equipPartnerPK)
                    end
                end
                ---展示获得的飞行伙伴
                getLotteryGO:SetActive(true)
                getIcon.sprite = AssetsSystem.GetSprite(goodsData.icon, true)
                getName.text = goodsData.name
                getDec.text = goodsData.desc

                EventTrackingManager:GetInstance():PageFlow("lottery", "purchase", 1, staticData.price1, nil,
                    staticData.id)

                EventTrackingManager:GetInstance():MoneyFlow("use", staticData.price1, "lottery")

                EventTrackingManager:GetInstance():ItemFlow(goodsData.buffcategory, goodsData.id, goodsData.name, "get",
                    1, "lottery")
            else
                EventTrackingManager:GetInstance():PageFlow("lottery", "purchase", 0, staticData.price1, nil,
                    staticData.id)
            end
        end)
    else
        CS.DouyinUtility.Toast("金币不足")
    end
end
