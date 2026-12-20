# SPCompat / superpower

面向经典版客户端（`_classic_era_`）的第三方接口兼容层。通过向游戏进程注入 DLL，补齐单位枚举、实时属性、视线遮挡（LOS）与施法通道，并以 Lua 接口形式提供给插件调用。

发布日期：2026-12-19　最近更新：2026-12-20

> 使用前请阅读 [DISCLAIMER.md](DISCLAIMER.md)。本项目为非官方研究性质，可能违反游戏服务条款。

---

## 功能特性

- **按需计算（demand）**：DLL 不注册任何 Lua 侧函数，不做周期性扫描。Lua 只写请求序号与参数入队，游戏窗口线程在下一个消息滴答中执行所问的那一个操作并写回结果。空闲时只读一个序号，不触发引擎调用。
- **单位枚举与属性**：按单位类 vtable 白名单过滤，返回 GUID、坐标、朝向、敌对关系、存活状态、血量/最大血量。结果按 GUID 缓存，属性 3 次引擎调用。
- **真实 LOS**：引擎射线检测静态几何遮挡，只返回 `1`（通畅）/ `0`（遮挡或射线未轮到）/ `nil`（无目标或不在枚举范围），没有 `-1`。一次查询 1 次射线，缓存 100~180ms（带随机抖动）。
- **施法通道**：在窗口线程直调引擎的 `CastSpellByName` / `CastSpellByID`，规避受保护函数的调用限制。
- **统一 SP 前缀**：DLL 全局 `SP_*`，Lua 主函数 `SPunit`，数据层 `SPCompat.Units`。旧名已停用，不提供任何第三方旧名兼容入口。
- **接口自测**：`SPCompatTest.lua` 检测到 DLL 就绪后自动运行，118 项检查，结果写入 `SavedVariables`，也可 `/sptest` 手动重跑。

## 包内文件

| 文件 | 说明 | 大小 | MD5 |
| --- | --- | --- | --- |
| `superpower.dll` | 异步 demand 版 DLL，strip 符号 + UPX 加壳，含自定义图标 | 408,064 | `c9bb9edd124088c586a8d09fe48cc329` |
| `superpower_inject.exe` | 常驻伴生注入器，Rust 原生单文件，无 Python 依赖，UPX 加壳 | 391,168 | `e4769c3a3880c1f2db57a4eb08ea5a14` |
| `superpower_stop.exe` | 关闭伴生，无窗口，只结束注入器进程，UPX 加壳 | 380,416 | `3ddcb51ed59f448ae8be1756a6cd3ab9` |
| `开机启动注入.bat` | 注入控制菜单：启动/停止注入、开启/关闭开机自启、状态与最近日志；支持 `start \| stop \| install \| uninstall \| status` 参数 | 3,375 | `36965f2282e4e209aa6bef6aa4c786d6` |
| `SPCompat/` | 插件目录，7 个文件（见下） | — | — |
| `使用说明.txt` | 详细安装、使用、口径说明 | — | — |
| `接口清单.docx` | 接口三列清单（接口名称 / 作用 / 返回值），98 条 | — | — |

`SPCompat/` 内含：`SPCompat.toc`、`SpellDBC.lua`、`Compat.lua`、`SPPosition.lua`、`SPUnit.lua`、`SelfTest.lua`、`SPCompatTest.lua`。

## 安装

1. 将 `SPCompat` 整个文件夹复制到 `<客户端>/_classic_era_/Interface/AddOns/SPCompat`。覆盖旧版时替换 `.lua` 与 `.toc` 即可，`.bak-*` 备份文件可删。
2. 将 `superpower.dll`、`superpower_inject.exe`、`superpower_stop.exe`、`开机启动注入.bat` 放在 `<客户端>/_classic_era_/` 下，与 `WowClassic.exe` 同级。注入器优先使用自身同目录的 DLL，找不到时再查找游戏目录。`开机启动注入.bat` 按自身所在目录（`%~dp0`）定位同目录 exe，不含绝对路径；整体搬家后需重新开启一次开机自启。

## 使用

每次游戏新进程只需注入一次：

1. 先双击 `superpower_inject.exe`。常驻伴生，无窗口，每 0.5 秒轮询游戏窗口/进程；游戏未启动也没关系，启动后自动注入。运行日志写在 exe 同目录的 `superpower_inject.log`，DLL 日志在 `%TEMP%\superpower.log`。
2. 启动游戏。伴生检测到客户端窗口后注入 DLL，日志出现 `pid=xxxx injected` 与 `wnd hooked` 即成功。游戏退出后伴生自动复位，下次启动会再注入。同一进程只能注入一次；换 DLL 必须重启游戏和伴生。
3. 游戏内执行 `/reload`（或重新登录）。
4. 接口自测：DLL 就绪后 3 秒自动运行一次，结果写入 `WTF/Account/<账号>/SavedVariables/SPCompat.lua` 的 `SPCompatTestResults`，并自动 `ReloadUI` 一次让存档落盘。也可输入 `/sptest` 手动重跑，聊天框以中文打印通过/失败汇总。注意：`SPCompat.toc` 带 `## DefaultState: disabled`，默认不启用，首次需在角色选择界面的插件列表里手动勾选。
5. 关闭伴生：双击 `superpower_stop.exe`，只杀伴生进程，不影响正在运行的游戏。也可用 `开机启动注入.bat` 菜单 2，或在任务管理器结束 `superpower_inject.exe`。

## 开机自启

双击 `开机启动注入.bat` 打开控制菜单：

1. 启动注入（静默常驻，游戏启动后自动注入）
2. 停止注入（只结束伴生注入器，不影响游戏）
3. 开启开机自启（登录后静默启动注入器）
4. 关闭开机自启
5. 查看状态与最近日志
0. 退出

选 3 会在 Windows 启动文件夹（`%APPDATA%\Microsoft\Windows\Start Menu\Programs\Startup\superpower_inject.lnk`）生成快捷方式，指向同目录的 `superpower_inject.exe`，之后登录 Windows 自动静默启动常驻伴生；选 4 删除该快捷方式。命令行用法：`开机启动注入.bat start | stop | install | uninstall | status`（不弹菜单、不暂停）。

## 接口概览

- **异步请求**：`RequestAll` / `RequestPosition` / `RequestSight` / `RequestAttr` / `RequestUnits` / `RequestTarget`，带回调。
- **同步读缓存**：`Position` / `Units` / `Sight` / `Attr` / `SPunit` 等，返回最近一次查询结果；缓存过期时自动发起刷新，下一帧就绪。
- **目标通道**：`SPunit("target", mode)` 只触发一次"选中最近敌人"，各 mode 同义，调用时同步执行。
- **ClosestUnit**：`SPCompat.Units.ClosestUnit` 只对当前带 token 的单位有效（目标、鼠标指向、姓名板、队友）。
- 完整清单及每个接口的返回类型与取值含义见 `接口清单.docx`。

## 已知限制

- LOS 只处理静态几何遮挡，不处理 GameObject。
- 查询按 GUID 缓存，结果有 100~180ms 的陈旧窗口；LOS 返回 0 时无法区分"确实被遮挡"与"射线本轮未轮到"。
- 离线 mock 环境下 118 项自测有 4 项失败，原因是 mock 无 DLL 的 SP 表且未加载 `SelfTest.lua`，属预期。
- 加壳仅用于减小体积与防止静态查看：UPX 是可逆压缩壳（`upx -d` 可脱），不防运行时内存 dump。详见 `使用说明.txt`。
- 首次进世界若游戏重建 Lua state 且内存地址被复用，旧逻辑会漏注册导致 SP 表为 nil；当前版本每次滴答校验 SP 表存在性，缺失即重新注册。

## 验证状态

- Lua 5.1 语法检查：`Compat.lua`、`SPPosition.lua`、`SPUnit.lua`、`SelfTest.lua`、`SPCompatTest.lua` 全部通过。
- 离线 mock 冒烟：`SPCompatTestRun` 118 项中 114 项通过，4 项为预期失败。
- 注入器：`--once` 无游戏时返回 1 并记日志；常驻模式保持运行，重复启动被互斥拦截。
- 真机：游戏内运行 `SPCompatTestRun` 的通过/失败汇总见发布时的测试记录。

## 致谢与灵感来源

本项目的设计与实现，受到以下作者及其作品的启发：

- **Balake**（GitHub：`balakethelock`）— 作品《SuperWoW》：面向 1.12.1 客户端的 API 扩展与 DLL 注入方案，展示了在旧客户端上扩展 Lua 接口的一条可行路径。
- **namreeb**（GitHub：`namreeb`）— 作品《NamPower》：针对 1.12.1 客户端施法延迟问题的内存修改方案，为本项目施法通道的实现提供了参考。
- **allfox**（GitHub：`allfoxwy`）— 作品《UnitXP SP3》：面向 1.12 客户端的现代接口扩展，其距离、视线与目标相关接口是本项目最直接的灵感来源。
- **Goubayu_wuteng** — SuperCleveRoidMacros 作者之一，完善了大量宏语法与条件执行内容，为本项目的施法与宏兼容设计提供了重要参考。
- **12345** — UnitXP SP3 作者之一，完善了大量客户端接口内容，为本项目的接口设计提供了重要参考。

本项目为独立实现，未使用上述作品的源代码，也不隶属于这些项目。

开发过程中，WorkBuddy 与 DeepSeek 模型帮我节约了大概 99% 的工作量，在此致谢。

## 相关文档

- [DISCLAIMER.md](DISCLAIMER.md) — 免责声明与风险提示
- [CHANGELOG.md](CHANGELOG.md) — 版本说明与技术演进
- `使用说明.txt` — 完整安装与口径说明
- `接口清单.docx` — 98 条接口清单
