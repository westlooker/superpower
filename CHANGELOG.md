# 版本说明

## 2027-01-02 — superpower v46 性能与慢热维护（晚间构建）

### 变更

- 日间构建（17:11 提交）：`superpower.dll` 朝向修复；`SuperMacro/` 同步 1.14 修复。
- **`superpower.dll`（1,067,520 B）**：
  - op5 重扫分级：按键拾取触发 soft 重扫（仅重建全池快照，毫秒级）；全进程 discover 仅在登录 / 换图（hard）与快照空兜底（SOFT2HARD）时执行，消除每次按键触发全地址空间扫描的卡顿；
  - op8（ScanLoot）改吃后台快照：快照超 150 ms 时后台重建并等待 ≤15 ms，超时才回退主线程全池遍历；快照收录 GO（箱子 / 矿 / 草 / 树）并去重；
  - 诊断日志降载：`dbg_on` 结果缓存 1 s、日志改持久句柄（不再每条开关文件）、高频行（PLCACHE / PCAND / Q / WMSG）采样输出；
  - op1 MISS 时全池直扫节流 500 ms，窗内回退快照；
  - 会话首次 MISS 立即 hard rescan（BOOT_HARD），治开局「没有符合条件的对象」；
  - discover 结果水位校验：读图期间枚举数组数低于历史水位一半时延迟 2.5 s 重试（最多 3 次），治换图 / 炉石后部分单位长时间识别不到；
  - 消息泵降频：fast 10 ms / 空闲 50 ms。
- **`SuperMacro/SPPosition.lua`**：`RequestRescan(cb, hard)` 分级（默认 soft，登录 / 换图显式 hard）；TICKER 0.01 → 0.02；`ZONE_CHANGED_NEW_AREA` 增加 2.5 s 延迟补扫；新增 `LOADING_SCREEN_DISABLED`（读条结束）触发重扫并清缓存。
- **`SuperMacro/SM_Common.lua` / `SuperMacro/SuperMacro.lua`**：备注清理（无逻辑变更）。
- **`superpower接口列表.docx` / `使用说明.txt` / `致逆向者的信.txt`**：随包更新。

### 文件校验

| 文件 | 大小 | MD5 |
| --- | --- | --- |
| `superpower.dll` | 1067520 | `d9b303d91f7cf24c88797f6156fea3af` |
| `superpower接口列表.docx` | 42572 | `be64728c9d2c58d054f300cc4cb116be` |
| `使用说明.txt` | 3180 | `d7451d74c95e448b49b12019a441e62d` |
| `致逆向者的信.txt` | 695 | `8bd4f83147986a5b50d3c49a5d146b98` |
| `SuperMacro/SPPosition.lua` | 31595 | `e12a58d06eaabb59abfe3499411bb27f` |
| `SuperMacro/SM_Common.lua` | 11681 | `885ed064483c599d5e8b66a857f8fff3` |
| `SuperMacro/SuperMacro.lua` | 54922 | `1ca94fe0a680fa9e9d9ce0bd883a6def` |

## 2026-12-27 — superpower v46 维护构建（SPPosition v4）

### 变更

- **`superpower.dll`（360,800 B）**：worker 节拍改为活跃 6 ms / 空闲 25 ms；op8（ScanLoot）增加距离过滤提前剪枝、对象内存区缓存复用、150 ms 结果缓存（键含半径与快照代次），`SP_REQ_B` 非 0 时按掩码在扫描中预选最近目标；op9（TargetG）优先复用 op8 记录的「GUID → 对象地址」提示，未命中才全数组重扫。
- **同步 Lua 函数尝试**：新增 `SP.ScanLootNow`、`SP.TargetGNow`，入口经主模块 `.text` 填充区跳板绕开「函数指针必须在主模块 .text 内」校验。本客户端主模块页为不可写保护映射，跳板安装失败，`SP_SYNC = "0"`，自动回退异步通道；运行时 `SP` 表仍为 6 个函数。
- **`SuperMacro/SPPosition.lua`（31,960 B，830 → 1008 行）**：
  - 同 `(op, a, b)` 的在途 / 排队请求合并回调，只发一次 DLL 调用；
  - 新增短 TTL 缓存（pos 80 ms / sight 100 ms / sightP 120 ms / attr 120 ms / bulk 150 ms），统一经 `fresh()` 判断，时钟回退即失效；
  - 新增 `P.ClearCache()` 与能力表 `P.Caps`（version = 4）；`ScanLoot(cb, radius [, mask])` 增加可选掩码参数；
  - 同步接口缓存期 0.5 s → 0.15 s；玩家 z 缺失时以 op4 快照中水平最近单位的 z 兜底；
  - 登录 / 登出 / 进入世界 / 读条清空缓存并排空挂起回调；`PLAYER_ENTERING_WORLD` 立即重扫；`ZONE_CHANGED_NEW_AREA` 不再清缓存，改为触发重扫（1 秒节流）。
- **`superpower接口列表.docx`（29,013 B）**：更新 DLL 大小与 MD5、worker 节拍、op8 / op9 说明；`SP_REQ_B` 改记为 op8 预选掩码；新增 `SP_SYNC` 全局（全局 23 → 24）；新增 `ClearCache`、`P.Caps`、`ScanLoot` 第 3 参数（P 表 48 → 49）；追加第八章修订记录。
- **`使用说明.txt`**：更新 `superpower.dll` 与 `superpower接口列表.docx` 的大小和 MD5。

### 文件校验

| 文件 | 大小 | MD5 |
| --- | --- | --- |
| `superpower.dll` | 360,800 | `ccd59c75f6b08a0db534681d9cab9e72` |
| `superpower注入器.exe` | 402,432 | `e7fa0868ca26ffbcc68f975967e8601c` |
| `superpower接口列表.docx` | 29,013 | `5489ead5904eef107a5ad1142617361c` |

## 2026-12-24 — superpower v46 · 超级宏插件随包发布

### 新增

- **超级宏（SuperMacro）插件**：发布包新增 `SuperMacro/` 目录（20 个文件），整个文件夹放进 `Interface/AddOns/` 即用；SP 兼容层并入插件、随插件一起加载，不再单独放 SPCompat 文件夹。
- **玩家视线（op6）**：以玩家坐标为起点的遮挡判定，结果与镜头朝向无关；相机视角的可见性仍由 op2 提供。
- **范围查询（op7）**：按半径返回周围单位，写入 `SP_RANGE_UNITS`（11 列，第 11 列为到玩家的 3D 距离）与 `SP_RANGE_COUNT`。
- **战利品 / 附近对象查询（op8）**：按半径（1~200 码，缺省 8 码）返回附近对象，写入 `SP_LOOT`（9 列）与 `SP_LOOT_COUNT`。
- **按 GUID 定位并执行（op9）**：按 GUID 计数器在对象数组里定位单位并调用引擎函数。
- **Lua 接口扩展**：`SPCompat.Units` 新增 `SightP`、`RequestSightP`、`ScanRange`、`ScanLoot`、`TargetG`（共 48 个函数）；`SP` 表 6 个函数；全局变量 17 → 23 个，新增 `SP_REQ_PX`、`SP_REQ_PY`、`SP_RANGE_UNITS`、`SP_RANGE_COUNT`、`SP_LOOT`、`SP_LOOT_COUNT`。

### 变更

- 内存读取安全化：候选扫描与反向回溯按内存区域校验后再读，跨页或不可读页即中止。
- 诊断日志：新增耗时统计（≥5ms 才记一行）与 `PLCACHE` / `PCAND` / `OP8P` 诊断。
- `superpower接口列表.docx` 按 v46 重写：卷首为 v33 版勘误；op2 更正为「相机 → 目标」，玩家 → 目标改记在 op6；补入 op6~op9 及相关接口与记录格式。

### 修复

- 内存读取改走 `ReadProcessMemory(GetCurrentProcess())`，对象扫描分块缩小，降低扫描期崩溃。
- 修复 `SP_UNITS` 末尾脏数据导致的长度漂移、条数多 1。
- 超级宏插件 1.14 适配：替换已移除的界面 API（图标、声音、文字色、背景），修复标签页切换、滚动条、宏槽位串显等问题。

### 已知问题

- 视线遮挡只判断静态几何，不处理游戏内物体。
- 遮挡返回"否"时无法区分"确实被挡住"与"本轮尚未计算到"。
- op6 在极端贴脸（斜后方）时可能误判不可见。
- v34~v46 的 DLL 改动未留存自测记录；最近一次整套自测记录是 2026-12-22 的 v33。
- 动态链接库注入可能违反游戏服务条款。

### 文件校验

| 文件 | 大小 | MD5 |
| --- | --- | --- |
| `superpower.dll` | 353,120 | `899562b0ea33817550acc1b7bd99098f` |
| `superpower注入器.exe` | 402,432 | `e7fa0868ca26ffbcc68f975967e8601c` |
| `superpower接口列表.docx` | 26,917 | `e2bb5dbc06301040671506a1496af625` |

## 2026-12-19 — 首个对外发布版

面向经典版客户端（`_classic_era_`）的 SPCompat / superpower 发布包。

### 新增

- **按需计算**：只在插件发起查询时执行对应的数据读取，空闲状态下不扫描、不轮询、不产生额外开销。
- **单位枚举与实时属性**：提供周围单位的坐标、朝向、敌对关系、存活状态与血量信息，结果带短时缓存。
- **视线遮挡（LOS）**：基于引擎射线判断目标是否被静态几何遮挡，返回通畅 / 遮挡 / 无数据三种状态。
- **施法通道**：提供受保护施法函数的可用调用入口。
- **接口自测**：内置 118 项检查，加载后自动运行一次，也可随时手动重跑，结果写入角色存档。
- **伴生工具**：提供常驻注入器与关闭器，游戏启动后自动完成加载，退出后可一键结束伴生进程。
- **图标**：三个可执行文件使用同一套自定义图标。

### 变更

- 对外接口统一为 `SP` 前缀。
- 精简兼容接口：移除仅返回固定占位值的项目，保留有实际行为的接口。
- 发布版脚本去除注释。
- 查询频率改为按是否有请求自动调节，降低空闲占用。

### 修复

- 修复部分环境下进入游戏后接口偶尔不可用的问题。
- 修复同类组件并存时的冲突问题，最终收敛为单一组件。
- 修复高密度场景下客户端卡顿的问题。
- 修复抗性查询导致脚本报错的问题。
- 修复伴生工具误识别非游戏进程的问题。

### 已知问题

- 视线遮挡只判断静态几何，不处理游戏内物体。
- 遮挡返回"否"时无法区分"确实被挡住"与"本轮尚未计算到"。
- `ClosestUnit` 只对当前带 token 的单位有效（目标、鼠标指向、姓名板、队友）。
- 离线模拟环境下 118 项自测有 4 项失败，原因是缺少运行中的组件与测试模块，属预期。
- 动态链接库注入可能违反游戏服务条款。详见 [DISCLAIMER.md](../SP发布/DISCLAIMER.md)。

### 文件校验

| 文件 | 大小 | MD5 |
| --- | --- | --- |
| `superpower.dll` | 406,016 | `2d9b45e3595426674fdb7176fb99a1ad` |
| `superpower_inject.exe` | 391,168 | `e4769c3a3880c1f2db57a4eb08ea5a14` |
| `superpower_stop.exe` | 380,416 | `3ddcb51ed59f448ae8be1756a6cd3ab9` |
