--@@@ 多重显隐门 @@@

-- 实体门
---@var obj_real :UnityEngine.GameObject
---@-- 开门描述文本
---@var door_des :string = "需要4个精灵才能打开前面的门哦"

---@require(DouyinObjectSync)
---@end

local _enterCount = 0 -- 进入按钮的总人数
local isDoorOpen = false

function Start()
    _enterCount = 0
    local isDoorOpen = false
    -- 初始化门的显示状态
    SetObjStatus()
end

-- 增加进入按钮的人数
function AddEnterNumber()
    _enterCount = _enterCount + 1
    SetObjStatus()
    print("当前进入人数：" .. _enterCount)
end

-- 减少进入按钮的人数
function SubtractEnterNumber()
    _enterCount = math.max(0, _enterCount - 1) -- 负数处理
end

-- 设置门的显隐状态
function SetObjStatus()
    -- 安全处理：判断对象是否存在，避免空引用错误
    if obj_real then
        if  not isDoorOpen then
            if _enterCount >= 2 then
                obj_real:SetActive(false)
                isDoorOpen = true

                
            else
                obj_real:SetActive(true)
            end
        end
    end
end

-- 获取配置文字（供MultiBtn调用）
function GetText()
    return door_des
end
