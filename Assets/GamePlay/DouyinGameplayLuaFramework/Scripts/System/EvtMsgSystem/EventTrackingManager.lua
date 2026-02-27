--数据埋点管理脚本(埋点详情：https://bytedance.larkoffice.com/sheets/SpWmsX0C0hxkqktBOxycsff0nsf?sheet=BGlMZI)

EventTrackingManager = {}

local instance = nil
function EventTrackingManager:GetInstance()
    if not instance then
        instance = setmetatable({}, { __index = self })
    end
    return instance
end

function EventTrackingManager:AppLog(key, value)
    if type(key) ~= "string" then
        print("EventTrackingManager:AppLog failed with error key : ", key)
        return
    end
    if type(value) == "nil" then
        print("EventTrackingManager:AppLog failed with nil value")
        return
    end
    if type(value) == "string" then
        CS.DouyinUtility.AppLog(key, value)
        print("EventTrackingManager:AppLogString", key, value)
    elseif type(value) == "table" then
        local json = Json.encode(value)
        CS.DouyinUtility.AppLog(key, json)
        print("EventTrackingManager:AppLogJson", key, json)
    else
        CS.DouyinUtility.AppLog(key, tostring(value))
        print("EventTrackingManager:AppLog", key, value)
    end
end
---世界游戏玩法新手引导
function EventTrackingManager:GuideFlow(guide_type,action_type)
    local applog = {
        guide_type = guide_type,
        action_type = action_type,
    }
    self:AppLog("hamlet_world_game_guide_flow", applog)
end
---世界游戏玩法大厅展示
function EventTrackingManager:LobbyShow(enter_source)
    self:GetModel()
    if not self.BagModel then
        return
    end
    local equip_info =self:GetEquipInfo()
    local applog = {
        enter_source = enter_source,
        coin_amount = self.BagModel:GetCurrency(),
        cup_amount = self.BagModel:GetTrophyNumber(),
        equip_info = equip_info,
    }
    self:AppLog("hamlet_world_game_lobby_show", applog)
end

---世界游戏玩法页面流水
function EventTrackingManager:PageFlow(page_name,action_type,is_success,purchase_amount,item_id,lottery_id)
    self:GetModel()
    if not self.BagModel then
        return
    end
    local equip_info = self:GetEquipInfo()
    local applog = {
        page_name = page_name,
        coin_amount = self.BagModel:GetCurrency(),
        cup_amount = self.BagModel:GetTrophyNumber(),
        equip_info = equip_info,
        action_type = action_type,
        is_success = is_success,
        purchase_amount = purchase_amount,
        item_id = item_id,
        lottery_id = lottery_id,
    }
    self:AppLog("hamlet_world_game_page_flow", applog)
end

---世界游戏玩法进入关卡
function EventTrackingManager:LevelStart(level_id,enter_source,level_unlock_amount)
    self:GetModel()
    if not self.BagModel then
        return
    end
    local equip_info = self:GetEquipInfo()
    local applog = {
        level_id = level_id,
        enter_source = enter_source,
        level_unlock_amount = level_unlock_amount,
        coin_amount = self.BagModel:GetCurrency(),
        cup_amount = self.BagModel:GetTrophyNumber(),
        equip_info = equip_info,
    }
    self:AppLog("hamlet_world_game_level_start", applog)
end
---世界游戏玩法关卡完成
function EventTrackingManager:LevelEnd(level_id,enter_source,exit_type,coin_amount_get,is_clear,flight_distance)
    self:GetModel()
    if not self.BagModel then
        return
    end
    local equip_info = self:GetEquipInfo()
    local applog = {
        level_id = level_id,
        enter_source = enter_source,
        exit_type = exit_type,
        coin_amount = self.BagModel:GetCurrency(),
        coin_amount_get = coin_amount_get,
        cup_amount = self.BagModel:GetTrophyNumber(),
        equip_info = equip_info,
        flight_distance = flight_distance,
        is_clear = is_clear
    }
    self:AppLog("hamlet_world_game_level_end", applog)
end
---世界内游戏玩法游戏操作
function EventTrackingManager:PlayAction(level_id)
    local applog = {
        level_id = level_id,
        action_type = "fly_auto",
    }
    self:AppLog("hamlet_world_game_play_action", applog)
end
---世界游戏玩法随机事件投放
function EventTrackingManager:RadomEventPush(event_id)
    local applog = {
        event_id = event_id,
    }
    self:AppLog("hamlet_world_game_radom_event_push", applog)
end
---世界游戏玩法关卡货币流水
function EventTrackingManager:MoneyFlow(action_type,amount,reason)
    self:GetModel()
    if not self.BagModel then
        return
    end
    local applog = {
        action_type = action_type,
        amount = amount,
        balance = self.BagModel:GetCurrency(),
        reason = reason,
    }
    self:AppLog("hamlet_world_game_money_flow", applog)
end
---世界游戏玩法道具流水
function EventTrackingManager:ItemFlow(item_type,item_id,item_name,action_type,amount,reason)
    local applog = {
        item_type = item_type,
        item_id = item_id,
        item_name = item_name,
        action_type = action_type,
        amount = amount,
        reason = reason,
    }
    self:AppLog("hamlet_world_game_item_flow", applog)
end
---世界游戏玩法道具流水（奖杯）
function EventTrackingManager:ItemFlowTrophy(action_type,amount,reason)
    local configSystem = GetSys("ConfigSystem")
    local goodsModelData = configSystem and configSystem:GetConfigData("GoodsModelData") or nil
    local trophyData = goodsModelData and goodsModelData:Get("trophy") or nil
    self:ItemFlow(trophyData.buffcategory,trophyData.id,trophyData.name,action_type,amount,reason)
end
---世界游戏玩法模版请求（系统初始化时上报）
---@param template_frame_version string 模版框架版本号
---@param template_game_name string 模版玩法名称
---@param template_game_version string 模版玩法版本号
---@param template_system_name string 模版系统名称
function EventTrackingManager:TemplateRequest(template_frame_version, template_game_name, template_game_version, template_system_name)
    local applog = {
        template_frame_version = template_frame_version or "",
        template_game_name = template_game_name or "",
        template_game_version = template_game_version or "",
        template_system_name = template_system_name or "",
    }
    self:AppLog("hamlet_world_game_template_request", applog)
end
---获取Model层
function EventTrackingManager:GetModel()
    self.ActorModel = GetMol("ActorModel")
    self.BagModel = GetMol("BagModel")
    local configSystem = GetSys("ConfigSystem")
    self.GoodsModelData = configSystem and configSystem:GetConfigData("GoodsModelData") or nil
    if not self.ActorModel or not self.BagModel then
        print("[EventTrackingManager] WARN: ActorModel/BagModel 未就绪，跳过埋点")
    end
end

---获取Model层
function EventTrackingManager:GetEquipInfo()
    self:GetModel()
    if not self.ActorModel then
        return nil
    end
    local equip_info = self.ActorModel:GetEquipAircraftPK()
    if equip_info ~= nil and self.GoodsModelData then
        local goodsData = self.GoodsModelData:Get(equip_info)
        if goodsData then
            equip_info = goodsData.id
        end
    end
    if equip_info ~= nil then
        local partnerPKs = self.ActorModel:GetEquipPartnerPK()
        if partnerPKs ~= nil and self.GoodsModelData then
            for key, value in pairs(partnerPKs) do
                local goodsData = self.GoodsModelData:Get(value)
                local id = goodsData and goodsData.id or nil
                equip_info = equip_info .. "," .. id
            end
        end
    end
    return equip_info
end

return EventTrackingManager
