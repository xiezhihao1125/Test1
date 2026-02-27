

-- 配置数据（必须在 ConfigSystem 之前加载）
require "Config.LevelModelData"
require "Config.GameModelData"
require "Config.BuffModelData"
require "Config.GameEventModelData"
require "Config.GoodsModelData"
require "Config.LotteryModelData"
require "Config.ShopModelData"
require "Config.ActivityModelData"
require "Config.ExampleConfigData"


-- 业务 Model（数据持久化）
require "DataStore.SocialModel"
require "DataStore.BagModel"
require "DataStore.ActorModel"
require "DataStore.RankingModel"
require "DataStore.ExampleModel"