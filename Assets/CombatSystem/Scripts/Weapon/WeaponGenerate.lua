--手枪生成概率
---@var GunProbability:float
--刀生成概率
---@var KnifeProbability:float
--剑生成概率
---@var SwordProbability:float
--当前已生成的武器DouyinObject.UID
---@varSync WeaponID:int
---@end

--当前所有武器类型和其生成概率
local probabilityTab={}
local maxProbability

function Awake()
    local lowProbability=0
    if GunProbability>0 then
        probabilityTab["Gun"]={lowProbability=lowProbability,heightProbability=lowProbability+GunProbability}
        lowProbability=probabilityTab["Gun"].heightProbability
    end
    if KnifeProbability>0 then
        probabilityTab["Knife"]={lowProbability=lowProbability,heightProbability=lowProbability+KnifeProbability}
        lowProbability=probabilityTab["Knife"].heightProbability
    end
    if SwordProbability>0 then
        probabilityTab["Sword"]={lowProbability=lowProbability,heightProbability=lowProbability+SwordProbability}
        maxProbability=probabilityTab["Sword"].heightProbability
    end
    math.randomseed(os.time())
end

function OnNetSpawned()
    if self:HasOwnership() then
        if DouyinObjectService.GetDouyinObject(WeaponID:GetValue())==nil then
            local weaponName = GetWeaponName()
            local douyinScript=DouyinObjectService.NetSpawn(weaponName,self.transform.position):GetDouyinScript(weaponName=="Gun" and "Gun" or "Weapon")
            WeaponID:SetValue(douyinScript.douyinObject.UID)
            douyinScript.script.Init(self.douyinObject.UID)
        end
    end
end

--生成武器
function GenerateWeapon()
    if self:HasOwnership() then
        local weaponName = GetWeaponName()
        local douyinScript=DouyinObjectService.NetSpawn(weaponName,self.transform.position):GetDouyinScript(weaponName=="Gun" and "Gun" or "Weapon")
        WeaponID:SetValue(douyinScript.douyinObject.UID)
        douyinScript.script.Init(self.douyinObject.UID)
    end
end

--获取武器名字
function GetWeaponName()
    local probability=math.random()*maxProbability
    for key, value in pairs(probabilityTab) do
        if probability>=value.lowProbability and probability<=value.heightProbability then
            return key
        end
    end
end
