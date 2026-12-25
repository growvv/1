# 《宿光联动实验室》软件需求说明书

| 项目 | 内容 |
| --- | --- |
| 作品名称 | 宿光联动实验室（Suguang Link Lab） |
| 指定主题 | 主题三：联动实验室——智能宿舍自动化规则编排 App |
| 完成方式 | 独立完成 |
| 姓名（学号） | 陆雯（20230313141） |
| 班级 / 专业 | 23物联1 / 物联网工程（华为班） |
| 指导教师 | 王旗 |
| 仓库 | https://github.com/lwww65/1 |
| 版本 | v1.0（开发前基线，2026-12-25） |
| 开发环境 | DevEco Studio 5.0.13.240；HarmonyOS SDK 5.0.5(17)，API 17；Stage 模型；ArkTS + ArkUI |
| 演练环境 | HarmonyOS 5.0.5(17) Huawei_Phone 模拟器；不连接真实硬件或云平台 |

## 1. 背景与目标

宿舍里同时存在照明、空调、循环扇、空气净化器等可控设备，温度、湿度、光照和 PM2.5 又同时影响舒适度与能耗。如果每条规则只能看一个数据、各管各的设备，就容易出现“高温开空调、白天又要求节能降温”“熄灯后两盏夜灯规则同时下达不同亮度”这类相互冲突的控制。

**宿光联动实验室**面向宿舍成员和宿舍管理者，提供一个可反复演练的自动化规则实验室：用户调整 Mock 环境数据，新增、修改、启停联动规则，点击“运行联动演练”，应用就按照真实输入计算命中的规则，按公开的优先级裁决冲突，驱动设备状态变化，并把触发条件、设备前后状态、执行顺序和冲突裁决写入执行记录。所有规则、设备状态、环境快照与记录都保存在本机，结束应用进程后重新打开仍可恢复。

本项目不接入真实硬件、不联网、不调用云平台，环境数据和设备均为可验证的 Mock/模拟对象。

## 2. 用户与典型场景

- **宿舍成员**：晚上睡前调低灯光，或梅雨天感到闷热时，希望看看哪些自动化规则会被触发。
- **宿舍管理者 / 任课教师**：通过场景演练与执行记录核对规则是否符合预期，检查冲突是否被明确裁决，考核后可重启应用验证数据是否恢复。

典型操作路径：

1. 打开应用进入“实验台”，查看当前环境与设备状态；
2. 点击“一键场景演练”中的“夏夜安睡”，观察命中的规则、冲突与设备变化；
3. 拖动环境滑块改变温度/湿度/光照/PM2.5，手动运行演练，观察同一设备的竞争动作；
4. 到“规则”页新建、编辑或停用规则，设置条件与动作；
5. 到“记录”页展开执行记录，核对触发条件、执行顺序与冲突原因；
6. 结束应用进程并重新打开，确认规则、设备设置、环境与执行记录均已恢复。

## 3. 范围

### 3.1 纳入范围

- 4 项可调整的模拟环境数据：温度、湿度、光照、PM2.5；
- 4 类可控制设备：智能灯、空调、循环扇、净化器；
- 规则的新增、修改、启停与删除；支持 1～2 个条件、AND/OR 组合、1～2 个设备动作、1～10 优先级；
- 规则引擎：按实际输入求值、同设备冲突裁决、确定性执行顺序、可追踪的执行结果；
- 4 组预设环境场景的模拟演练；
- Preferences 本机持久化与冷启动恢复、异常存档回退；
- 实验台、规则编排、执行记录、设置四个页面与规则编辑页；
- 正常、边界、异常三类自动化测试与可核验的运行证据。

### 3.2 不纳入范围

- 不接入真实智能设备、不进行网络请求、不依赖云端；
- 不实现用户账号、多租户同步、远程控制；
- 不实现真实温控曲线、硬件驱动或真实电气控制；
- 不要求 3D 或复杂物理仿真。

## 4. 术语与规则语义

| 术语 | 定义 |
| --- | --- |
| 环境快照 | 温度（temperatureC，℃）、湿度（humidityPct，%）、光照（illuminanceLux，lx）、PM2.5（pm25，μg/m³）四个数值的集合 |
| 条件 | `{ metric, op, value }`，对某项环境数据做 `≥ / > / ≤ / <` 比较；`≥、≤` 含边界 |
| 动作 | `{ device, on, level }`，把某类设备置于开/关并设置档位或目标值 |
| 命中 | 已启用的规则按组合方式（AND：全部条件为真；OR：任一条件为真）求值为真 |
| 候选动作 | 命中规则给出的动作 |
| 冲突 | 同一设备被多条命中规则要求不同的动作（on 或 level 不同） |
| 裁决 | 冲突时优先级高者胜出；同优先级时规则编号字典序小者胜出；同规则内动作按列表顺序执行 |
| 执行顺序 | 胜出动作按“优先级降序 → 规则编号升序 → 规则内动作顺序”依次执行 |

**不变量：**用户看到的一条“生效”动作一定来自某条已启用且命中的规则；被覆盖的规则仍保留在命中明细中，不会静默丢弃。

## 5. 功能需求

### FR-01 模拟环境

- 提供温度 16.0～38.0 ℃（步长 0.5）、湿度 20～90 %（步长 1）、光照 0～1000 lx（步长 10）、PM2.5 0～200 μg/m³（步长 1）四个滑块。
- 拖动即更新界面显示；数值经 `normalizeEnvironment()` 舍入、夹紧到合法范围与步长，负数、超上限、非有限值均被纠正。
- 环境快照参与规则求值并随状态持久化。

### FR-02 设备状态

- 设备共 4 类：智能灯（档位为亮度 10～100 %）、空调（档位为目标温度 16～30 ℃）、循环扇（1～3 档）、净化器（1～3 档）。
- 每类设备保存 `on: boolean` 与 `level: number`；关闭时保留最后档位记忆。
- 设备卡片显示名称、开/关、当前档位语义；动作由规则引擎统一应用，状态变化后立即刷新并持久化。

### FR-03 规则管理

- 应用首次启动提供 6 条默认规则（含 R03、R06 两条双条件规则；R03 含两个动作），全部可编辑。
- 规则字段：`id, name, enabled, priority(1～10 的整数), matchMode(ALL/ANY), conditions[1～2], actions[1～2]`。
- “规则”页列出每条规则的优先级、名称、启停状态、条件与动作摘要，支持开关启停、进入编辑、新建与删除（删除前有确认）。
- 规则编辑器支持：名称、启用与否、优先级滑块、1/2 个条件（指标、运算符、阈值滑块）、第二条件开关、AND/OR、1/2 个动作（设备、开关、档位）、删除、保存等。
- 保存前校验：名称非空且不超过 20 字；优先级为 1～10 的整数；条件数与动作数各为 1～2；阈值在该指标范围内；动作档位在该设备范围内并对齐步长；同一规则不得对同一设备重复下动作；规则名称不得重复。

### FR-04 规则引擎

- `runEngine(devices, rules, env, context)` 为纯函数式业务入口：不修改入参，返回新的设备数组和一份完整的 `RunReport`。
- 对每条规则按 `enabled → 条件组合 → 候选动作` 求值；未命中、停用、覆盖、生效都在 `ruleTraces` 中有记录。
- 条件比较只看实际环境数值；`ALL` 必须全部为真，`ANY` 至少一条为真；条件为空视为不命中。
- 对每个设备收集全部候选动作，按第 4 节裁决规则产生唯一胜出动作；相同值的候选不构成冲突并去重。
- 按“优先级降序 → 规则编号升序 → 规则内动作顺序”生成 `steps`，记录每一步的前后状态与是否实际变更。
- 记录 `conflicts`：设备、胜出/落败规则、双方优先级、双方动作、裁决原因。
- 生成 `summary`：命中数、生效规则数、冲突数、实际变更项数。

### FR-05 冲突与执行顺序

- 冲突定义：同一设备上候选动作的 on 或 level 不同。
- 裁决：优先级数值大者胜；优先级相同时规则编号 R 后数字小者胜（字典序与数字序一致）；落败动作不出现在 `steps` 中，只出现在 `ruleTraces` 的覆盖说明与 `conflicts` 中。
- 执行顺序：所有胜出动作按优先级降序，其次按规则编号升序，最后按规则内动作顺序；`steps.index` 从 1 连续编号。
- 已验证的默认冲突：夏夜场景中 R05（P7，灯 10%）胜 R04（P4，灯 30%）；梅雨午后 R06（P6，扇 2 档）胜 R03（P5，扇关）；盛夏晴昼 R01（P9，空调 24℃）胜 R03（P5，空调 26℃），但 R03 的“风扇关”仍生效。

### FR-06 执行记录

- 每次“手动演练”或“场景演练”都生成一条 `RunReport`，最新在前，最多保留最近 30 条。
- 每条记录可展开查看：环境快照、规则命中/未命中的条件原文、每条命中规则的裁决结果、按序号的执行步骤、冲突详情。
- 记录中包含运行编号（RUN-0001 起）、触发方式、场景名（若有）、时间戳（ms）与摘要。
- “记录”页显示总次数；最新一条默认展开。

### FR-07 场景演练

提供 4 组一键场景（点击后载入环境并立即运行）：

| 场景 | 温度 ℃ | 湿度 % | 光照 lx | PM2.5 | 预期 |
| --- | --- | --- | --- | --- | --- |
| 夏夜安睡 | 31.0 | 72 | 5 | 82 | R01、R02、R04、R05、R06 命中；灯冲突 R05 胜；最终空调 24℃、灯 10%、净化器 3 档、风扇 2 档 |
| 梅雨午后 | 28.5 | 82 | 480 | 58 | R03、R06 命中；风扇冲突 R06 胜；最终空调 26℃、风扇 2 档 |
| 盛夏晴昼 | 32.0 | 55 | 720 | 30 | R01、R03 命中；空调冲突 R01 胜；最终空调 24℃、风扇关 |
| 冬夜归寝 | 16.0 | 38 | 20 | 18 | 仅 R04 命中；灯 30% 开启 |

### FR-08 持久化与恢复

- 使用 `@ohos.data.preferences` 保存在应用私有目录，文件名 `suguang_link_lab`；无需联网。
- Preferences 是轻量级 Key-Value（API 17 本机 SDK 声明 `MAX_VALUE_LENGTH` 为 8192 字符；官网当前文档的口径已随版本变化），因此仍采用**基础快照 + 单条记录分键**：`lab_base_v1` 保存版本化基础状态（环境、设备、规则、计数），`lab_log_index_v1` 保存记录编号顺序，`lab_run_RUN-xxxx` 独立保存每条记录；读回时按索引重组，并以 UTF-8 字节数做 8000 字节的保守自检。
- 任何会影响业务状态的用户操作（场景/手动演练、滑块、启停规则、保存/删除规则、恢复默认）完成后都调用 `save()` 并 `flush()`；页面显示最近保存时间。
- 应用重启（`aboutToAppear`）从本机读取；校验 `schemaVersion`、字段类型与规则合法性；空存档为首次使用；存档损坏或版本不符时回退默认状态并提示。
- 记录超过 30 条时丢弃最旧并删除对应键；写入失败时保留内存状态并提示“保存失败”，不崩溃。

### FR-09 设置与重置

- 设置页显示：作品与环境信息、启用规则数、累计演练次数、最近保存时间、数据存储说明。
- “恢复默认配置”有二次确认：重置环境、设备、6 条默认规则、清空执行记录与计数；确认后持久化。

### FR-10 界面与反馈

- 采用深色实验台主题：顶部品牌栏 + 中部可滚动内容 + 底部四标签导航（实验台 / 规则 / 记录 / 设置）。
- 反馈包括：规则启停状态、优先级徽标、最新裁决统计（命中/生效/冲突/变更）、冲突行、保存提示、表单错误文案、空状态提示。
- 文字与背景对比度清晰；主要按钮高度不小于 44 vp，滑块行程充分；避免仅用颜色表达状态（同时有 ON/OFF 文字、✓/✗、标签）。

## 6. 数据模型

| 类 / 数据对象 | 关键字段与类型 | 业务含义 | 存储与读取 |
| --- | --- | --- | --- |
| `EnvironmentState` | `temperatureC/humidityPct/illuminanceLux/pm25: number` | 一次演练的输入快照 | 基础快照 JSON → `env` |
| `DeviceState` | `kind: DeviceKind; on: boolean; level: number` | 四类设备的可控状态 | 基础快照 JSON → `devices` |
| `Condition` | `metric: MetricKey; op: CompareOp; value: number` | 单条阈值条件 | 嵌套在 Rule 中 |
| `DeviceAction` | `device: DeviceKind; on: boolean; level: number` | 对一台设备的控制目标 | 嵌套在 Rule 中 |
| `Rule` | `id/name/enabled/priority/matchMode/conditions/actions` | 自动化规则（`R01` 起） | 基础快照 JSON → `rules` |
| `RuleTrace` | `ruleId/ruleName/priority/enabled/matched/conditionText/outcome/outcomeText` | 每次演练对一条规则的条件与裁决说明 | 单条 RunReport 分键 |
| `ExecutionStep` | `index/ruleId/ruleName/priority/device/beforeText/afterText/changed` | 胜出动作的按序执行步骤 | 单条 RunReport 分键 |
| `ConflictRecord` | `device/winnerRuleId/winnerPriority/winnerActionText/loserRuleId/loserPriority/loserActionText/reason` | 同设备冲突的胜者与败者 | 单条 RunReport 分键 |
| `RunReport` | `id/at/trigger/scenarioName/environment/ruleTraces/steps/conflicts/summary…` | 一次演练的可追溯记录 | `lab_run_RUN-xxxx` |
| `LabState` | `schemaVersion/environment/devices/rules/logs[≤30]/totalRuns/lastSavedAt` | 全局状态聚合 | base + index + 分键日志 |

枚举：`MetricKey`（四指标）、`CompareOp`（gte/gt/lte/lt）、`MatchMode`（all/any）、`DeviceKind`（light/ac/fan/purifier）、`TraceOutcome`（DISABLED / NOT_MATCHED / APPLIED / OVERRIDDEN / REDUNDANT）。

## 7. 系统模块与接口

| 模块（文件） | 主要职责 | 关键输入 → 输出 |
| --- | --- | --- |
| `model/Types.ets` | 枚举、实体、报表结构 | 全局类型约束 |
| `model/Metadata.ets` | 指标/设备/场景元数据、数值格式化、摘要文本 | `Condition/DeviceAction` → 可读文本 |
| `model/Defaults.ets` | 生成默认环境、设备、6 条规则与空状态 | → 新的 `LabState` |
| `model/RuleEngine.ets` | 条件求值、排序、冲突裁决、执行步骤、报告生成 | `(devices, rules, env, RunContext)` → `{ devices, report }` |
| `model/Validation.ets` | 环境规范化与夹紧、规则合法性校验、下一规则编号 | `Rule/Environment → string` 错误信息或规范化值 |
| `model/Codec.ets` | 状态/报告序列化、版本与结构校验、损坏数据判定 | JSON 字符串 ⇄ `LabState/RunReport/null` |
| `model/Storage.ets` | Preferences 初始化、分键读写、flush、损坏回退、清理旧记录 | `LabState → Promise<SaveResult>`；`→ Promise<LoadOutcome>` |
| `pages/Index.ets` | 实验台、场景、规则列表、记录、设置四页交互与状态保存 | 用户事件 → 调用引擎与仓储 → UI 刷新 |
| `pages/RuleEdit.ets` | 新建/编辑规则表单、校验、保存/删除 | 表单 → 校验后的 `Rule` → 仓储 |

对外关键接口（均为 ArkTS 强类型函数）：

- `runEngine(devices: DeviceState[], rules: Rule[], env: EnvironmentState, ctx: RunContext): EngineOutcome`
- `validateRule(rule: Rule): string`（返回空串表示通过）
- `normalizeEnvironment(env: EnvironmentState): EnvironmentState`
- `encodeState(state: LabState): string` / `decodeState(raw: string): LabState | null`
- `encodeReport(report: RunReport): string` / `decodeReport(raw: string): RunReport | null`
- `LabStorage.init(context)` / `load(): Promise<LoadOutcome>` / `save(state: LabState): Promise<SaveResult>`
- `nextRuleId(rules: Rule[]): string`

## 8. 数据流（一次演练）

`实验台滑块/场景` → 更新 `environment` → 点击“运行联动演练” → 由 `nextRuleId`/`totalRuns+1` 生成 RUN 编号，`runEngine(state.devices, state.rules, state.environment, ctx)` → 新的 `devices` + `RunReport` → `logs = [report, ...old].slice(0,30)`、`totalRuns+1`、`lastSavedAt` → `this.state = nextState`（界面刷新）→ `LabStorage.save(nextState)` → Preferences：base、index、单条 report 分键 `put` + `flush` → 页面提示“已保存”。

冷启动：`LabStorage.load()` → 读取 base → 读取 index → 逐条读取报告 → 校验/容错 → 还原 `LabState` → 实验台显示上次的环境、设备、规则与记录；若 base 损坏，回退默认并提示。

## 9. 测试与验收方式

### 9.1 自动化测试（Hypium，ohosTest，模拟器真实运行）

至少 6 条；本项目计划 20+ 条，按正常/边界/异常分类，测试入口 `entry/src/ohosTest/ets/test/List.test.ets`：

| 编号范围 | 文件/组 | 覆盖 |
| --- | --- | --- |
| T-N01～N08 | `RuleEngine.test.ets` | 正常命中、AND/OR、多动作、同设备冲突的高优先级胜出、同优先级编号裁决、同值去重、执行顺序、停用规则 |
| T-B01～B08 | `Boundary.test.ets` | 阈值含等号（30.0/28.0/70/75/50/10）、刚低于阈值不命中、光照双侧边界、夹紧到上下限、重复运行幂等 |
| T-E01～E08 | `Validation.test.ets` | 空名、超长名、优先级越界、阈值越界、动作档位越界、重复设备动作、空条件、环境 NaN/越界 |
| T-P01～P06 | `Persistence.test.ets` | 状态编码往返、报告编码往返、非法 JSON 返回 null、版本不符返回 null、结构缺失返回 null、默认状态可编码且基础快照 < 8 KB |

验收证据：在模拟器上通过 `hdc shell aa test -b com.lwww65.linklab -m entry_test -s unittest OpenHarmonyTestRunner ...` 实际运行，保存原始输出日志到 `docs/evidence/`，并在报告中给出实际通过数、失败数与截图。

### 9.2 手工验收清单

| 编号 | 操作 | 预期 |
| --- | --- | --- |
| AC-01 | 首次打开 | 实验台显示默认环境、4 台设备均为关闭、6 条默认规则 |
| AC-02 | 点“夏夜安睡” | 命中 5 条、生效 4 条、冲突 1 处；AC 24℃、灯 10%、净化器 3 档、风扇 2 档；记录出现 RUN-0001 |
| AC-03 | 展开记录 | 可看到温度等条件原文、每步前后状态、R05>R04 冲突原因 |
| AC-04 | 规则页停用 R01 后再演练夏夜 | 空调不再被 R01 驱动，记录中 R01 标记为已停用 |
| AC-05 | 新建/编辑规则 | 非法输入出现具体错误文案；合法保存后列表与记录按新规则执行 |
| AC-06 | 结束应用进程后重新打开 | 环境、设备、规则（含启停改动）、记录均恢复，保存时间仍在 |
| AC-07 | 设置页恢复默认配置 | 二次确认后重置；再次重启仍是默认 |
| AC-08 | 4 组场景逐一运行 | 结果与 5.7 表一致 |

### 9.3 验收完成条件

- `assembleHap` 构建成功并生成 HAP；
- 在 HarmonyOS 5.0.5(17) 模拟器上安装、启动、完成 AC-01～AC-08；
- 自动化测试实际运行全部通过，并保存可核验日志；
- README、截图、录屏、需求说明书与个人报告齐全；
- GitHub 仓库 lwww65/1 有真实提交历史；学习通答案中填写仓库链接与 lwww65。

## 10. 分工与开发计划（独立完成）

| 阶段 | 内容 | 负责人 | 计划日期 |
| --- | --- | --- | --- |
| P0 | 需求分析与需求说明书（本文件）、验收标准 | 陆雯 | 2026-12-25 |
| P1 | 数据模型、默认规则、规则引擎与冲突裁决 | 陆雯 | 2026-12-26 |
| P2 | 校验、编解码、Preferences 仓储 | 陆雯 | 2026-12-26 |
| P3 | 实验台 / 规则 / 记录 / 设置 / 规则编辑界面与交互 | 陆雯 | 2026-12-27 |
| P4 | 模拟器运行、自动化测试、截图与录屏 | 陆雯 | 2026-12-28 |
| P5 | README、个人报告、提交与复核 | 陆雯 | 2026-12-29 |

## 11. 变更记录

| 版本 | 日期 | 说明 | 作者 |
| --- | --- | --- | --- |
| v1.0 | 2026-12-25 | 开发前基线：确定 4 指标、4 设备、6 条默认规则、4 组场景、优先级冲突裁决与 Preferences 分键存储方案 | 陆雯 |
| v1.1 | 2026-12-25 | 实现中核对滑块取值范围：将“冬夜归寝”的模拟值由 14.0℃/15 lx 修订为滑块可取的 16.0℃/20 lx；规则命中与预期结果不变 | 陆雯 |
