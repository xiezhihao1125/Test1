---@var aircrafts_ResDict:Dictionary<string,UnityEngine.GameObject>
---@var partners_ResDict:Dictionary<string,UnityEngine.GameObject>
---@var spritesResDict_Item:Dictionary<string,UnityEngine.Sprite>
---@var spritesResDict_Lottery:Dictionary<string,UnityEngine.Sprite>

---@end
function Awake()
    IOCContainer:RegisterSystem("AssetsSystem", self.script)
end

----获取图片
function GetSprite(key, isAircraft)
    if isAircraft then
        if spritesResDict_Item == nil then
            return
        end
        if spritesResDict_Item:ContainsKey(key) then
            return spritesResDict_Item:GetValue(key)
        end
        return nil
    else
        if spritesResDict_Lottery == nil then
            return
        end
        if spritesResDict_Lottery:ContainsKey(key) then
            return spritesResDict_Lottery:GetValue(key)
        end
        return nil
    end
end

---获取飞行器
function GetAircraft(key)
    if aircrafts_ResDict == nil then
        return
    end
    if aircrafts_ResDict:ContainsKey(key) then
        return aircrafts_ResDict:GetValue(key)
    end
    return nil
end

---获取飞行伙伴
function GetPartners(key)
    if partners_ResDict == nil then
        return
    end
    if partners_ResDict:ContainsKey(key) then
        return partners_ResDict:GetValue(key)
    end
    return nil
end
