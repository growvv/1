# 宿光联动实验室（Suguang Link Lab）

> 《鸿蒙高级应用开发工程师认证》期末大作业 · **独立完成** · **主题三：联动实验室——智能宿舍自动化规则编排 App**

| 项目 | 内容 |
| --- | --- |
| 作者 | 陆雯（学号 20230313141，23物联1，物联网工程（华为班）） |
| 指导教师 | 王旗 |
| GitHub 账号 / 仓库 | [lwww65](https://github.com/lwww65) / <https://github.com/lwww65/1> |
| 开发环境 | DevEco Studio 5.0.13.240；HarmonyOS SDK 5.0.5(17)、API 17；Stage 模型；ArkTS + ArkUI |
| 运行 / 测试环境 | HarmonyOS 5.0.5(17) Huawei_Phone 模拟器（1260×2720，x86_64） |
| 作品版本 | 1.0.0（bundle name：`com.lwww65.linklab`） |
| 需求基线 | [docs/requirements.md](docs/requirements.md) |
| 个人报告 | [鸿蒙高级应用开发工程师认证-20230313141-陆雯-期末大作业报告.docx](docs/report/鸿蒙高级应用开发工程师认证-20230313141-陆雯-期末大作业报告.docx)（[PDF 预览](docs/report/鸿蒙高级应用开发工程师认证-20230313141-陆雯-期末大作业报告-预览.pdf)） |

## 1. 作品简介

**宿光联动实验室**是一个面向智能宿舍的自动化规则编排与模拟演练 App。用户调校温度、湿度、光照、PM2.5 四项 **Mock 环境数据**，新增、修改、启停联动规则，点击“运行联动演练”后，规则引擎就按**真实输入**求值，处理同设备控制冲突，按确定顺序驱动智能灯、空调、循环扇、净化器四类模拟设备，并留下可追溯的执行记录。

作品不接入真实硬件、不联网、不调用云服务；所有核心数据都保存在本机 Preferences 中，**结束应用进程重新打开后仍可恢复**。

## 2. 界面预览

| 实验台 · 默认环境 | 夏夜安睡 · 场景演练 | 最新裁决与设备状态 |
| --- | --- | --- |
| <img src="docs/screenshots/01-first-launch.jpeg" width="240" alt="首次启动" /> | <img src="docs/screenshots/02-summer-night-result.jpeg" width="240" alt="夏夜安睡" /> | <img src="docs/screenshots/04-device-status.jpeg" width="240" alt="设备状态" /> |
| **执行记录 · 命中条件** | **执行顺序与冲突裁决** | **规则编排** |
| <img src="docs/screenshots/05-record-top.jpeg" width="240" alt="执行记录" /> | <img src="docs/screenshots/06-record-steps-conflict.jpeg" width="240" alt="执行顺序与冲突" /> | <img src="docs/screenshots/07-rules-list.jpeg" width="240" alt="规则编排" /> |
| **规则编辑器** | **新增规则 R07 持久化** | **设置与存档** |
| <img src="docs/screenshots/08-rule-editor.jpeg" width="240" alt="规则编辑器" /> | <img src="docs/screenshots/09-new-rule-r07.jpeg" width="240" alt="新增 R07" /> | <img src="docs/screenshots/11-settings-storage.jpeg" width="240" alt="设置与存档" /> |

更多截图见 [docs/screenshots](docs/screenshots/)，真实运行录屏见 [docs/recording/demo-run.mp4](docs/recording/demo-run.mp4)（62.9 秒，630×1360，约 7.3 MB）。

## 3. 核心功能

- **4 项模拟环境数据**：温度 16.0～38.0℃（步长 0.5）、湿度 20～90%（步长 1）、光照 0～1000 lx（步长 10）、PM2.5 0～200 μg/m³（步长 1），滑块实时调整并保存。
- **4 类可控制设备**：智能灯（亮度 10～100%）、空调（目标温度 16～30℃）、循环扇（1～3 档）、净化器（1～3 档），卡片实时显示开关与档位。
- **规则管理**：支持新建、编辑、启停、删除；一条规则可配置 1～2 个条件（AND 全部满足 / OR 任一满足）、1～2 个设备动作、1～10 优先级，保存前逐项校验。
- **规则引擎与冲突裁决**：命中规则产生候选动作；同一设备出现不同目标时，优先级高者胜出；优先级相同时规则编号小者先执行；其余动作按优先级降序 → 规则编号升序 → 规则内动作顺序执行。
- **可追溯执行记录**：每次演练记录环境快照、每条规则的条件原文与真假、生效/覆盖/未命中/停用/去重结果、带序号的前后状态步骤、冲突双方与裁决依据；最多保留最近 30 次。
- **4 组一键场景演练**：夏夜安睡、梅雨午后、盛夏晴昼、冬夜归寝，点击即载入环境并执行。
- **本机持久化**：Preferences 分键保存基础快照、记录索引、每条记录；冷启动恢复；损坏/版本不符回退默认；容量自检。
- **设置与重置**：作品信息、本机状态、保存时间；带二次确认的“恢复默认配置”。

### 3.1 默认 6 条规则

| 编号 | 名称 | 优先级 | 条件 | 动作 |
| --- | --- | --- | --- | --- |
| R01 | 高温制冷 | 9 | 温度 ≥ 30.0℃ | 空调开，制冷 24℃ |
| R02 | 空气净化 | 6 | PM2.5 ≥ 75 μg/m³ | 净化器开，3 档 |
| R03 | 白天节能 | 5 | 光照 ≥ 400 lx **且** 温度 ≥ 28.0℃ | 空调开 26℃；循环扇关 |
| R04 | 暗夜柔光 | 4 | 光照 ≤ 50 lx | 智能灯开，亮 30% |
| R05 | 深夜微光 | 7 | 光照 ≤ 10 lx | 智能灯开，亮 10% |
| R06 | 闷热通风 | 6 | 温度 ≥ 28.0℃ **且** 湿度 ≥ 70% | 循环扇开，2 档风 |

可演示的冲突：夏夜场景 R05（P7）覆盖 R04（P4），最终灯亮 10%；梅雨午后 R06（P6）覆盖 R03（P5）的“循环扇关”，最终开 2 档；盛夏晴昼 R01（P9）覆盖 R03（P5）的“空调 26℃”，但 R03 的“循环扇关”仍然生效。

### 3.2 四组场景的实际演练结果（从恢复默认后的初始状态按顺序执行）

| 顺序 / 记录 | 场景 | 命中 | 生效规则 | 冲突 | 变更项 | 最终新增变化 |
| --- | --- | --- | --- | --- | --- | --- |
| RUN-0001 | 夏夜安睡 | 5 | 4 | 1（灯：R05 胜 R04） | 4 | 空调 24℃、灯 10%、净化器 3 档、循环扇 2 档 |
| RUN-0002 | 梅雨午后 | 2 | 2 | 1（风扇：R06 胜 R03） | 1 | 空调 24→26℃；循环扇已在 2 档 |
| RUN-0003 | 盛夏晴昼 | 2 | 2 | 1（空调：R01 胜 R03） | 2 | 空调 26→24℃；循环扇关 |
| RUN-0004 | 冬夜归寝 | 1 | 1 | 0 | 1 | 智能灯 10→30% |

> “变更项”取决于运行前的设备状态；命中、冲突与执行顺序只由规则和当前环境快照决定。

## 4. 核心设计

### 4.1 规则数据结构

```ts
interface Rule {
  id: string;            // 'R01'、'R02' … 新建时自动取最大编号 +1
  name: string;
  enabled: boolean;
  priority: number;      // 1..10，越大越优先
  matchMode: 'all' | 'any';
  conditions: { metric: MetricKey; op: CompareOp; value: number }[]; // 1..2
  actions: { device: DeviceKind; on: boolean; level: number }[];     // 1..2
}
```

### 4.2 一次演练的执行流程

1. 取 `totalRuns + 1` 生成 `RUN-0001` 形式的编号与时间戳；
2. `runEngine(devices, rules, env, ctx)` 纯函数求值：不改入参，返回新设备数组和完整 `RunReport`；
3. 规则按 **优先级降序 → 编号升序** 排序；停用/未命中写 trace 后跳过；
4. 命中规则的每个动作进入候选列表；每台设备只保留候选列表中最早的一条作为胜出动作；
5. 落败且取值不同的动作进入 `conflicts` 并给出原因（优先级比较或同优先级编号比较）；相同动作去重、不算冲突；
6. 按候选顺序执行胜出动作，记录 `steps[index, ruleId, beforeText, afterText, changed]`；
7. 日志插入队首，超过 30 条截断；`persist()` 把基础快照、索引与记录写入 Preferences 并 `flush()`；
8. 页面重绘最新裁决、设备状态与记录详情。

核心源码：[`entry/src/main/ets/model/RuleEngine.ets`](entry/src/main/ets/model/RuleEngine.ets)。默认规则与场景元数据在 [`Defaults.ets`](entry/src/main/ets/model/Defaults.ets) / [`Metadata.ets`](entry/src/main/ets/model/Metadata.ets)。

### 4.3 Preferences 分键存储

Preferences 是轻量级 Key-Value 存储，官方文档对容量的说明会随 API/文档版本变化：本项目目标 API 17 的本机 SDK 声明中 `MAX_VALUE_LENGTH` 的注释为 8192 字符，而当前官网最新文档显示的值上限已不同（string 16 MB、key 1024 字节）。为避免依赖边界值、也避免把全部历史记录挤进一个大 JSON，本项目仍采用**基础快照 + 单条记录分键**：

| Key | 内容 |
| --- | --- |
| `lab_base_v1` | 不含日志的基础快照：schemaVersion、环境、4 台设备、规则、累计次数、最后场景、保存时间 |
| `lab_log_index_v1` | 记录编号顺序，如 `RUN-0004,RUN-0003,RUN-0002,RUN-0001` |
| `lab_run_RUN-0001` … | 每条 `RunReport` 独立一个键 |

写入前用 `utf8ByteLength()` 自检单值字节数（阈值 8000）；读取时校验 schemaVersion、环境范围、设备结构与每条规则合法性；非法 JSON、缺字段、版本不符或规则非法都会返回 `null` 并回退默认配置；旧日志键会在截断后删除。实现：[`Codec.ets`](entry/src/main/ets/model/Codec.ets)、[`Storage.ets`](entry/src/main/ets/model/Storage.ets)。

### 4.4 异常与边界（示例）

- 条件阈值：`≥`、`≤` 含边界；刚好 30.0℃ / 28.0℃ / 70% / 75 / 50 lx / 10 lx 触发，略低于或高于边界不触发；
- 环境值：低于下限、高于上限、不在步长、`NaN` / `±Infinity` 由 `normalizeEnvironment()` 夹紧/取整/回退到下限；
- 规则校验：空名称、超 20 字、优先级非 1～10 整数、阈值越界、动作档位越界或不对齐步长、重复设备动作、空条件、超过 2 个条件、缺动作、同名规则；
- 数据异常：非法 JSON、空字符串、版本 2、非法规则、环境越界均被 `decodeState()` 拒绝并回退；单条日志损坏时仅跳过该条并提示；
- 重复运行：相同环境再次演练得到相同设备状态（幂等，`changes=0`），但照常记录命中与冲突；
- 同优先级：按规则编号 R 后数字小者胜出（测试用 R10/R11 验证）。

## 5. 工程结构

```text
LinkLab/
├─ AppScope/                              # 应用级配置：bundleName、图标、应用名
├─ entry/
│  ├─ src/main/ets/
│  │  ├─ model/                           # 纯业务层
│  │  │  ├─ Types.ets                     # 枚举/实体/报表类型
│  │  │  ├─ Metadata.ets                  # 指标/设备/场景元数据与文本格式化
│  │  │  ├─ Defaults.ets                  # 默认环境、设备、6 条规则、空状态
│  │  │  ├─ Clone.ets                     # 深拷贝与查找
│  │  │  ├─ RuleEngine.ets                # 条件求值、排序、冲突裁决、steps、report
│  │  │  ├─ Validation.ets                # 环境规范化、规则校验、nextRuleId
│  │  │  ├─ Codec.ets                     # 状态/报告编解码与容量计算
│  │  │  └─ Storage.ets                   # Preferences 分键仓储
│  │  ├─ common/Theme.ets                 # 深色实验台主题色
│  │  ├─ pages/Index.ets                  # 实验台 / 规则 / 记录 / 设置 四页
│  │  ├─ pages/RuleEdit.ets               # 新建/编辑规则表单页
│  │  ├─ entryability/EntryAbility.ets    # Stage UIAbility 入口
│  │  └─ entrybackupability/…
│  ├─ src/main/resources/…                # 字符串、颜色、图标、页面配置
│  └─ src/ohosTest/ets/test/              # Hypium 自动化测试（46 条）
├─ docs/
│  ├─ requirements.md                     # 软件需求说明书（开发前基线）
│  ├─ evidence/                           # 测试原始日志、UI 布局/验收证据
│  ├─ screenshots/                        # 真机模拟器截图
│  ├─ recording/demo-run.mp4              # 真实运行录屏（62.9 秒）
│  └─ report/…docx                        # 个人报告
├─ build-profile.json5 / oh-package.json5 / hvigorfile.ts
└─ README.md
```

## 6. 开发与运行环境

- DevEco Studio **5.0.13.240**（Windows），自带 JBR 17 / Node / Hvigor；
- HarmonyOS SDK **5.0.5(17)**，`targetSdkVersion` / `compatibleSdkVersion` 均为 `5.0.5(17)`；
- Stage 模型，ArkTS + ArkUI 声明式开发，`@Entry` 页面 `pages/Index`、`pages/RuleEdit`；
- 测试：`@ohos/hypium 1.0.21`（ohosTest 设备侧测试）；
- 模拟器：Huawei_Phone（HarmonyOS 5.0.5(17)，API 17，1260×2720，x86_64，4 vCPU / 4 GB）。

## 7. 运行方法

### 7.1 使用 DevEco Studio（推荐）

1. 用 DevEco Studio 打开仓库根目录（`File → Open…`），等待 Hvigor 同步完成；
2. `Tools → Device Manager` 启动 **HarmonyOS 5.0.5(17)** 的 Phone 模拟器（本机使用 Huawei_Phone）；
3. 选择模块 `entry` 与刚启动的模拟器，点击 **Run**（或 `entry` 右键 Run `'entry'`）；
4. 首次启动显示默认环境（26.5℃ / 58% / 320 lx / PM2.5 42）、4 台设备关闭、6 条默认规则；
5. 在“实验台”点击“夏夜安睡”即可看到冲突裁决、设备变化；切到底部标签可查看规则、记录与设置。

> DevEco 会自动完成调试签名并安装。未配置签名时生成的是 unsigned HAP；本地模拟器可直接通过 `hdc install` 安装（见下）。

### 7.2 命令行构建（本机实际使用的方式）

本机 DevEco 安装目录为 `C:\Program Files\Huawei\DevEco Studio`。在 PowerShell 中：

```powershell
$env:DEVECO_SDK_HOME = "C:\Program Files\Huawei\DevEco Studio\sdk"
$env:JAVA_HOME = "C:\Program Files\Huawei\DevEco Studio\jbr"
$env:Path = "C:\Program Files\Huawei\DevEco Studio\jbr\bin;C:\Program Files\Huawei\DevEco Studio\tools\node;" + $env:Path
Set-Location <本仓库路径>

# 主应用 HAP
node "C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js" `
  --mode module -p module=entry@default -p product=default -p requiredDeviceType=phone `
  assembleHap --analyze=normal --parallel --incremental --no-daemon

# 测试 HAP（ohosTest）
node "C:\Program Files\Huawei\DevEco Studio\tools\hvigor\bin\hvigorw.js" `
  --mode module -p module=entry@ohosTest -p isOhosTest=true -p buildMode=test `
  assembleHap --analyze=normal --parallel --incremental --no-daemon
```

产物：
- 主应用：`entry/build/default/outputs/default/entry-default-unsigned.hap`
- 测试包：`entry/build/default/outputs/ohosTest/entry-ohosTest-unsigned.hap`

安装、启动（模拟器需已启动且 `hdc list targets` 能看到设备）：

```powershell
$hdc = "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
& $hdc list targets
& $hdc install -r entry/build/default/outputs/default/entry-default-unsigned.hap
& $hdc shell aa start -a EntryAbility -b com.lwww65.linklab
```

验证冷启动恢复：在应用内演练后执行 `hdc shell aa force-stop com.lwww65.linklab`，再 `aa start -a EntryAbility -b com.lwww65.linklab`；环境、设备、规则与记录均从本机恢复。

## 8. 自动化测试

- 测试框架：Hypium 1.0.21（ohosTest，运行于 API 17 模拟器）；
- 入口：`entry/src/ohosTest/ets/test/List.test.ets`，分 4 个 suite；
- 实际结果（2026-12-25）：**Tests run: 46, Failure: 0, Error: 0, Pass: 46, Ignore: 0**；`TestFinished-ResultCode: 0`；
- 构建结果：主 HAP 与 ohosTest HAP 均 `BUILD SUCCESSFUL`。

| Suite | 条数 | 通过 | 覆盖重点 |
| --- | ---: | ---: | --- |
| `RuleEngineNormal` | 12 | 12 | 正常命中、AND/OR、双动作、同设备冲突高优先级胜出、同优先级小编号胜出、同值去重、执行顺序、停用规则、幂等 |
| `RuleEngineBoundary` | 10 | 10 | 阈值含等号（30.0/28.0/70/75/50/10）、刚越过边界不命中、上下限夹紧、步长取整、等值比较 |
| `ValidationExceptions` | 14 | 14 | 空名、超长名、优先级越界/小数、阈值越界、动作档位越界、重复设备动作、空条件、超 2 条件、缺动作、同名、编号分配、非有限环境值回退 |
| `PersistenceCodec` | 10 | 10 | 状态/报告往返、损坏 JSON/空串、版本不符、非法规则/环境拒绝、基础快照不含日志、UTF-8 字节容量预算验证 |

在模拟器上重放测试：

```powershell
& $hdc install -r entry/build/default/outputs/default/entry-default-unsigned.hap
& $hdc install -r entry/build/default/outputs/ohosTest/entry-ohosTest-unsigned.hap
& $hdc shell "aa test -b com.lwww65.linklab -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 120000"
```

原始输出：[docs/evidence/test-run-all.log](docs/evidence/test-run-all.log)、各 suite 日志与[测试结果摘要](docs/evidence/test-summary.md)。手工验收记录见 [docs/evidence/manual-checks.md](docs/evidence/manual-checks.md)。

## 9. 演示录屏

- 文件：[docs/recording/demo-run.mp4](docs/recording/demo-run.mp4)（62.9 s / 630×1360 / 10 fps / 约 7.3 MB）
- 内容：安装后首次启动 → 点击“夏夜安睡” → 滚到最新裁决与设备状态 → 展开执行记录（命中条件、执行顺序、冲突）→ 规则页启停 R01 → 进入新建规则编辑器 → 返回 → **强制结束应用进程并重新启动** → 再次进入记录页确认数据恢复。
- 封面帧：[docs/recording/demo-poster.jpeg](docs/recording/demo-poster.jpeg)
- 录制方式：在 API 17 模拟器上以 `hdc shell snapshot_display` 连续抓帧（约 2.6 帧/秒，共 166 帧）并按原始时间间隔用 OpenCV 合成实时 MP4；所有点击/滑动均通过 `uitest uiInput` 注入到模拟器，是实际运行画面而非静态拼接。

## 10. 文档与提交材料

- 软件需求说明书：[docs/requirements.md](docs/requirements.md)（开发前基线；实现中按滑块取值范围将“冬夜归寝”的光照/温度调整到 16.0℃ / 20 lx，见变更记录）
- 个人报告：[docs/report/鸿蒙高级应用开发工程师认证-20230313141-陆雯-期末大作业报告.docx](docs/report/鸿蒙高级应用开发工程师认证-20230313141-陆雯-期末大作业报告.docx)
- 个人报告 PDF 预览（仅便于阅读，正式提交用 Word）：[docs/report/…-预览.pdf](docs/report/鸿蒙高级应用开发工程师认证-20230313141-陆雯-期末大作业报告-预览.pdf)
- 测试与验收证据：[docs/evidence](docs/evidence)
- 运行截图：[docs/screenshots](docs/screenshots)
- 运行录屏：[docs/recording/demo-run.mp4](docs/recording/demo-run.mp4)

## 11. 仓库与提交说明

- 独立完成，所有代码、测试、文档、截图与录屏由本人任务中的开发过程产生；
- Git 提交者：`lwww65 <373516772+lwww65@users.noreply.github.com>`（与 GitHub 账号 lwww65 对应）；
- 提交历史按需求基线 → 工程骨架 → 模型/引擎/存储 → ArkUI 界面 → 自动化测试 → 文档与报告逐步提交。
