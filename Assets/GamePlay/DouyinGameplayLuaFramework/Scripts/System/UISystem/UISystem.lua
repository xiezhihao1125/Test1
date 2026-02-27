--[[
UI系统：UISystem
用途：统一管理所有UI的显示、隐藏和生命周期

使用方式：
1. 通过 GetSys("UISystem") 访问

特性：
- 支持多层级 UI 管理
- 支持官方 UI 和自定义 UI
- 支持 UI 缓存和重复利用
]]

UISystem = BaseClass:DefineClass("UISystem", BaseSystem)

-- UI 层级定义
UISystem.UILayers = {
    layer1 = 0,
    layer2 = 50,
    layer3 = 100,
    layer4 = 150,
    layer5 = 200,
    layer6 = 250,
}

-- 系统内部状态（模块级变量，在 Awake 中注册前初始化）
local _cacheList = {}  -- 存放所有 UI 的 GameObject
local _uiObject = nil  -- 存放所有官方 UI 的 GameObject
local _officialUIHandles = {}  -- 所有操作官方 UI 的 handle 引用

-- 实现 BaseSystem 接口
function UISystem:__init(uiRegistry)
    -- 系统初始化
    print("[UISystem] 初始化完成")
    self.uiRegistry = uiRegistry
end

function UISystem:__delete()
    -- 清理所有 UI
    _cacheList = {}
    _uiObject = nil
    _officialUIHandles = {}
    print("[UISystem] 系统释放")
end

-- 公共 API：打开 UI
-- @param key: UI 标识
-- @param layer: UI 层级（可选）
function UISystem:OpenUI(key, layer)
    if not self:ContainsKey(key) then
        self:CreateUI(key)
    end
    
    if layer ~= nil then
        local canvas = _cacheList[key]:GetComponent(typeof(UnityEngine.Canvas))
        if canvas then
            canvas.sortingOrder = layer
        end
    end
    
    _cacheList[key]:SetActive(true)
    print(string.format("[UISystem] 打开 UI：%s", key))
end

-- 公共 API：关闭 UI
-- @param key: UI 标识
function UISystem:CloseUI(key)
    if not self:ContainsKey(key) then
        print(string.format("[UISystem] 关闭失败：未找到 UI %s", key))
        return
    end
    
    _cacheList[key]:SetActive(false)
    print(string.format("[UISystem] 关闭 UI：%s", key))
end

-- 公共 API：关闭所有 UI
function UISystem:CloseAllUI()
    for key, value in pairs(_cacheList) do
        value:SetActive(false)
    end
    print("[UISystem] 关闭所有 UI")
end

-- 公共 API：获取 UI
-- @param key: UI 标识
function UISystem:GetUI(key)
    if not self:ContainsKey(key) then
        self:CreateUI(key)
    end
    return _cacheList[key]
end

-- 公共 API：设置 UI 层级
-- @param key: UI 标识
-- @param layer: UI 层级
function UISystem:SetLayer(key, layer)
    if not self:ContainsKey(key) then
        print(string.format("[UISystem] 设置层级失败：未找到 UI %s", key))
        return
    end
    
    local canvas = _cacheList[key]:GetComponent(typeof(UnityEngine.Canvas))
    if canvas then
        canvas.sortingOrder = layer
        print(string.format("[UISystem] 设置 UI %s 层级：%d", key, layer))
    end
end

-- 公共 API：显示官方 UI
-- @param key: UI 标识
-- @param state: 是否显示
function UISystem:ShowUI(key, state)
    local uiObject = self:GetUIObject()
    uiObject[key].gameObject:SetActive(state)
    print(string.format("[UISystem] 显示官方 UI %s：%s", key, tostring(state)))
end

-- 公共 API：获取官方 UI
-- @param key: UI 标识
function UISystem:GetOfficialUI(key)
    local uiObject = self:GetUIObject()
    return uiObject[key]
end

-- 公共 API：隐藏官方 UI
-- @param key: UI 标识
function UISystem:HideOfficialUI(key)
    local uiObject = self:GetUIObject()
    
    local handle = {}
    if _officialUIHandles[key] == nil then
        local handleList = {}
        handleList[handle] = 1
        _officialUIHandles[key] = handleList
    else
        local handleList = _officialUIHandles[key]
        handleList[handle] = 1
    end
    
    uiObject[key].gameObject:SetActive(false)
    return handle
end

-- 公共 API：显示官方 UI
-- @param handle: 隐藏时返回的 handle
-- @param key: UI 标识
function UISystem:ShowOfficialUI(handle, key)
    if handle == nil then
        return
    end
    
    local uiObject = self:GetUIObject()
    local handleList = _officialUIHandles[key]
    if handleList then
        handleList[handle] = nil
        if self:GetTableLength(handleList) <= 0 then
            uiObject[key].gameObject:SetActive(true)
        end
    end
end

-- Douyin 生命周期事件
function UISystem:GetUIObject()
    if _uiObject ~= nil then
        return _uiObject
    end
    local UIType = CS.UIType
    _uiObject = {}
    _uiObject[UIType.Main] = DouyinUIService.GetInteractionButton(HandType.Right, UIType.Main)
    _uiObject[UIType.Assist] = DouyinUIService.GetInteractionButton(HandType.Right, UIType.Assist)
    _uiObject[UIType.SubFirst] = DouyinUIService.GetInteractionButton(HandType.Right, UIType.SubFirst)
    _uiObject[UIType.Throw] = DouyinUIService.GetInteractionButton(HandType.Right, UIType.Throw)
    _uiObject[UIType.Jump] = DouyinUIService.GetInteractionButton(HandType.Right, UIType.Jump)
    _uiObject[UIType.Pickup] = DouyinUIService.GetInteractionButton(HandType.Right, UIType.Pickup)
    _uiObject[UIType.Interactive] = DouyinUIService.GetInteractionButton(HandType.Right, UIType.Interactive)
    _uiObject[UIType.CancelInteractive] = DouyinUIService.GetInteractionButton(HandType.Right, UIType.CancelInteractive)
    _uiObject[UIType.Fly] = DouyinUIService.GetInteractionButton(HandType.Right, UIType.Fly)
    _uiObject["MainJoyStick"] = DouyinUIService.GetJoyStickControl(HandType.Right, UIType.Main)
    
    print("[UISystem] 网络生成完成，官方 UI 已加载")
end

-- 私有方法：创建 UI
-- @param key: UI 标识
function UISystem:CreateUI(key)
    if self.uiRegistry == nil or not self.uiRegistry:ContainsKey(key) then
        print(string.format("[UISystem] 创建失败：未找到 UI 资源 %s", key))
        return
    end
    
    if self:ContainsKey(key) then
        return
    end
    
    local ui = UnityEngine.Object.Instantiate(self.uiRegistry:GetValue(key))
    self:AddCache(key, ui)
    print(string.format("[UISystem] 创建 UI：%s", key))
end

-- 私有方法：添加缓存
-- @param key: UI 标识
-- @param UIGO: UI GameObject
function UISystem:AddCache(key, UIGO)
    if self:ContainsKey(key) then
        self:RemoveCache(key)
    end
    _cacheList[key] = UIGO
end

-- 私有方法：移除缓存
-- @param key: UI 标识
function UISystem:RemoveCache(key)
    if not self:ContainsKey(key) then
        print(string.format("[UISystem] 移除失败：未找到缓存 %s", key))
        return
    end
    
    _cacheList[key] = nil
end

-- 私有方法：检查键是否存在
-- @param key: UI 标识
function UISystem:ContainsKey(key)
    return _cacheList[key] ~= nil
end

-- 私有方法：计算表长度
-- @param t: 表
function UISystem:GetTableLength(t)
    local count = 0
    for _ in pairs(t) do
        count = count + 1
    end
    return count
end
