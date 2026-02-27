-- 定义对象池类
local objectPool = {}
objectPool.__index = objectPool

-- 创建一个新的对象池
function objectPool.new(createObject, onGet, onRelease)
    local pool = setmetatable({}, objectPool)
    pool.pool = {}
    pool.createObject = createObject
    pool.onGet = onGet
    pool.onRelease = onRelease
    return pool
end

-- 从对象池中获取一个对象
function objectPool:get()
    local object
    if #self.pool > 0 then
        object = table.remove(self.pool)
    else
        object = self.createObject()
    end

    if self.onGet ~= nil then
        self.onGet(object)
    end
    
    return object
end

-- 将对象返回到对象池中
function objectPool:release(object)
    if self.onRelease ~= nil then
        self.onRelease(object)
    end

    table.insert(self.pool, object)
end

ObjectPool = objectPool