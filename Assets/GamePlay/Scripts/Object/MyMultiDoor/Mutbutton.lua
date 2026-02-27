--@@@ 按钮类 可通用 @@@

-- 使用btn的主体
---@var MainObject :UnityEngine.GameObject

-- 进入按钮音效
---@var EnterClip :UnityEngine.AudioClip

-- 离开按钮音效
---@var ExitClip :UnityEngine.AudioClip

local _mainScript = nil          -- 主脚本引用
local _enterCount = 0            -- 进入本按钮的人数
local _statusCannel = nil        -- 未选中状态节点
local _statusSelect = nil        -- 选中状态节点
local _text = nil                -- 文本组件引用

-- 初始化：获取主脚本和状态节点
function Start()
    -- 校验主体对象
    if not MainObject then
        print("错误：需要将btn跟使用btn的主体绑定")
        return
    end

    -- 初始化状态节点
    InitStatusNodes()

    -- 初始化文本组件
    InitTextComponent()

    -- 初始化主脚本引用
    InitMainScript()

    -- 同步初始状态
    SetBtnStatus()
end

-- 初始化状态节点
function InitStatusNodes()
    _statusSelect = self.gameObject.transform:Find("button_enter").gameObject
    _statusCannel = self.gameObject.transform:Find("button_exit").gameObject

    -- 校验状态节点
    if not _statusCannel or not _statusSelect then
        print("警告：按钮状态节点未找到（button_enter 或 button_exit）")
    end
end

-- 初始化文本组件
function InitTextComponent()
    local textObj = self.gameObject.transform:Find("Canvas/Text").gameObject
    if not textObj then
        print("警告：未找到文本对象，文字功能可能失效")
        return
    end

    _text = textObj:GetComponent(typeof(UnityEngine.UI.Text))
    if not _text then
        print("警告：文本对象上未找到Text组件")
    end
end

-- 初始化主脚本引用
function InitMainScript()
    _mainScript = GetMainScript()

    if not _mainScript then
        print("警告：未找到主脚本，交互功能可能失效")
        return
    end
    
    -- 同步文本内容
    if _text then  -- 先确保文本组件存在
        -- 检查 GetText 是一个函数
        if type(_mainScript.GetText) == "function" then
            -- 调用方法并处理可能的返回值（确保返回字符串）
            local textContent = _mainScript.GetText()
            _text.text = textContent and tostring(textContent) or ""
        else
            -- 方法不存在时显示空文本
            _text.text = ""
        end
    end
end

-- 玩家进入按钮触发区
function OnActorTriggerEnter(actor)
    if not actor then return end

    PlayAudioClip(EnterClip, actor.isLocal)
    _enterCount = math.max(0, _enterCount + 1)
    if _enterCount == 1 then
      _mainScript.AddEnterNumber()
    end
    SetBtnStatus()


end

-- 玩家离开按钮触发区
function OnActorTriggerExit(actor)
    if not actor then return end

    PlayAudioClip(ExitClip, actor.isLocal)
    _enterCount = math.max(0, _enterCount - 1)
    
    SetBtnStatus()

    if _enterCount == 0 then
        _mainScript.SubtractEnterNumber()
    end
end

-- 播放按钮音效
function PlayAudioClip(clip, isLocal)
    local audioSource = self.gameObject:GetComponent(typeof(UnityEngine.AudioSource))
    if audioSource and isLocal and clip then
        audioSource.clip = clip
        audioSource:Play()
    end
end

-- 更新按钮显示状态
function SetBtnStatus()
    if _statusCannel then
        _statusCannel:SetActive(_enterCount == 0)
    end
    if _statusSelect then
        _statusSelect:SetActive(_enterCount > 0)
    end
end

-- 获取主脚本（从主体对象）
function GetMainScript()
    local scriptComp = MainObject:GetComponent(typeof(DouyinScript))
    return scriptComp and scriptComp.script or nil
end

-- 每帧更新
function Update()
    UpdateDescriptionFacing()
end

-- 更新描述文本朝向相机
function UpdateDescriptionFacing()
    if not _text then return end

    local camera = DouyinCameraService.GetCamera()
    if camera then
        local direction = _text.transform.position - camera.transform.position
        direction.y = 0  -- 锁定Y轴，避免上下翻转
        _text.transform.forward = direction.normalized
    end
end