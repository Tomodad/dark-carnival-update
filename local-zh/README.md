# Dark Carnival · DevBuild 4.1.7 中文补丁版

基于 [int3re 上游 4.1.7](https://github.com/int3re/dark-carnival-update/releases/tag/dark-carnival-v4.1.7) 的独立部署快照。本目录保留了中文词库、商店与纪念品识别补丁、独立加载入口及关闭自动更新的设置。仓库根目录为上游原版，**不要与本目录的入口同时使用**。

## 恢复到已有环境

1. 退出游戏，备份原入口和模块。保留宿主提供的 `assets/JSON.lua`、数据和个人设置。
2. 仅将本目录 `assets/data/` 中的 117 个 Lua 文件复制到宿主的 `assets/data/`，保持文件名不变。旧版模块不是依赖。
3. 将 `scripts/Dark_Carnival_4.0.6_zh_patched_single.lua` 放入宿主的 `scripts/`。文件名沿用历史名称，实际启动的是 **4.1.7**。只保留一个生效的 Dark Carnival 入口。
4. 启动后检查菜单版本和日志 `scripts -> assets.data.dc_local_4_1_7_zh`。本快照不含 4.1.3；若未另行安装旧模块，入口不能自动回退到旧版。

`SHA256SUMS` 覆盖 117 个模块及 1 个入口。在本目录运行 `sha256sum -c SHA256SUMS` 可校验原始字节。此快照不含个人配置、日志、缓存、战绩或旧版备份。
