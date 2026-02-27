# ConfigGenWindow

在 UnityEditor 中使用 [Luban](https://www.datable.cn/) 工具生成数据或代码文件。

## 说明

- 此项目已内置 Luban 4.5.0，位于：SUBMODULE/Editor/LubanConfig~（使用隐藏文件夹避免导入 Unity 减慢项目加载速度）；
  - SUBMODULE：Assets/{你的子模块路径}
- 此项目默认生成 Json 和 Lua 数据文件，参考 [生成代码和数据](https://www.datable.cn/docs/beginner/generatecodeanddata#同时生成代码和数据) 修改批处理代码实现你需要的功能；

## 使用

- 首次使用
  - 需要在设备上安装 .Net SDK；
    - 安装：点击 “安装.Net SDK” 打开浏览器，下载并安装 .Net SDK；
    - 验证：安装完成后，**重新打开**命令行工具，输入 `dotnet --version` 验证安装是否成功；
  - 需要定位脚本文件，因为无法确定你的 SUBMODULE 位置；
    - 点击 “定位脚本文件” 打开文件选择窗口，选择 bat 或 sh 文件，位于 SUBMODULE/Editor/LubanConfig~/DataTables
    - 脚本文件选择后，会自动激活以下功能；

- ConfigGenWindow 提供了快捷操作：
  - 点击 “去编辑” 打开文件窗口：
    - 配置表文件夹：SUBMODULE/Editor/LubanConfig~/DataTables/Datas
    - 批处理脚本文件：SUBMODULE/Editor/LubanConfig~/DataTables/gen.bat 或 gen.sh
  - 点击 “执行” 执行批处理脚本。

## 更新Luban

- 更新Release版本
  - 下载 [luban_examples项目](https://github.com/focus-creative-games/luban_examples)，将 `luban_examples/Tools` 文件夹替换到 `SUBMODULE/Editor/LubanConfig~/Tools` 文件夹。
- 手动编译
  - 参考 [编译Luban](https://www.datable.cn/docs/beginner/integratetoproject#编译luban可选)，手动编译后将 `luban_examples/Tools` 文件夹替换到 `SUBMODULE/Editor/LubanConfig~/Tools` 文件夹。
