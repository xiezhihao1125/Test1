-- 持有系统实例，避免重复创建
local exampleSystem = nil

function Awake()
    print("[ExampleSystemRegister] Awake")

    if exampleSystem ~= nil then
        -- 确保UI系统只被创建一次，实现单例模式
        return
    end

    -- 创建系统实例
    exampleSystem = ExampleSystem.New()

    -- 注册到 IOC 容器，外部可通过 GetSys("ExampleSystem") 获取
    IOCContainer:Register("ExampleSystem", exampleSystem)

    pp = 10;
end

function Update()
    -- 1.如果 ExampleSystem 里有 Update 方法，可以转发：
    if CS.UnityEngine.Input.GetKeyDown("1") then
        local exampleSystem = GetSys("ExampleSystem")
        if exampleSystem ~= nil then
            exampleSystem:DoSomething("ExampleSystemRegister Update 被调用")
        end
    end

    -- 2.尝试获取配置表中的内容
    if CS.UnityEngine.Input.GetKeyDown("2") then
        local configSystem = GetSys("ConfigSystem")
        if configSystem ~= nil then
            local data = configSystem:GetConfigData("ExampleConfigData")

            print("测试开始data:" .. tprint(data))

            print("测试开始data._data:" .. tprint(data._data))
 


            for _, value in ipairs(data) do
                print("测试data中类型")
            end


            for _, value in ipairs(data._data) do
                print("测试data_data中类型")

                print("测试打印数据的名字为：" .. value.name)
                print("测试打印数据的值为：" .. value.value)
            end
        end
    end

    -- 3 数据库类相关
    if CS.UnityEngine.Input.GetKeyDown("3") then
        local exampleModel = GetMol("ExampleModel")
        if exampleModel ~= nil then
            print("ExampleModel GetCount:", exampleModel:GetCount())
        end
    end

    if CS.UnityEngine.Input.GetKeyDown("4") then
        local exampleModel = GetMol("ExampleModel")
        if exampleModel ~= nil then
            exampleModel:AddCount()
        end
    end

    --4 状态机相关
end

function OnDestroy()
    print("[ExampleSystemRegister] OnDestroy")

    if exampleSystem ~= nil then
        -- 从 IOC 中移除
        IOCContainer:RemoveSystem("ExampleSystem")

        -- 调用 BaseClass 的 Delete，触发 __delete
        if exampleSystem.Delete then
            exampleSystem:Delete()
        end

        exampleSystem = nil
    end
end
