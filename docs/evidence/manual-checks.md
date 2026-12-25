# 手工验收记录

运行设备：Huawei_Phone 模拟器（HarmonyOS 5.0.5(17)，API 17），`hdc` 目标 `127.0.0.1:5555`。
日期：2026-12-25。
以下操作均通过 `uitest uiInput click/swipe` 在模拟器真实 UI 上执行，截图由 `hdc shell snapshot_display` 采集。

| 编号 | 操作 | 实际观察 / 结果 | 证据 | 结论 |
| --- | --- | --- | --- | --- |
| AC-01 | 卸载安装后的首次打开 | 环境 26.5℃ / 58% / 320 lx / 42；4 台设备 OFF；6 条默认规则；提示“首次启动：已载入默认规则与设备” | [01-first-launch.jpeg](../screenshots/01-first-launch.jpeg)、[layout-home.json](layout-home.json) | 通过 |
| AC-02 | 点击“夏夜安睡”场景 | 提示“命中 5 条 · 生效 4 条 · 冲突 1 处 · 变更 4 项”；设备：空调 24℃、智能灯 10%、净化器 3 档、循环扇 2 档；灯冲突 R05（P7）胜 R04（P4） | [02-summer-night-result.jpeg](../screenshots/02-summer-night-result.jpeg)、[03-latest-result.jpeg](../screenshots/03-latest-result.jpeg)、[04-device-status.jpeg](../screenshots/04-device-status.jpeg) | 通过 |
| AC-03 | 打开“记录”页并展开 RUN-0001 | 可见 6 条规则 trace（R01 生效、R05 生效、R02 生效、R06 生效、R03 未命中、R04 被覆盖）；执行顺序 #1 R01→空调 24℃、#2 R05→灯 10%、#3 R02→净化器 3 档、#4 R06→风扇 2 档；冲突区给出双方优先级与裁决依据 | [05-record-top.jpeg](../screenshots/05-record-top.jpeg)、[06-record-steps-conflict.jpeg](../screenshots/06-record-steps-conflict.jpeg)、[layout-records.json](layout-records.json) | 通过 |
| AC-04 | 规则页启停 R01；由编辑器将 R01 优先级 9 改为 8 并保存 | 关闭 R01 后列表立即从“共 7 条 启用 7 条”变为“启用 6 条”、卡片置灰、提示“已停用规则 R01 高温制冷”；再次打开为 7/7。编辑已有规则把 P9 改为 P8：编辑器滑块读到 8，保存后列表显示 P8，Preferences 中 R01 `priority:8`。之后在设置页恢复默认，R01 回到 P9 | [10-rule-toggled-off.jpeg](../screenshots/10-rule-toggled-off.jpeg)、[layout-rules.json](layout-rules.json)；停用后不命中的逻辑由 `normal_disabled_rule_is_skipped_and_traced` 自动测试验证 | 通过 |
| AC-05 | 新建规则并验证持久化 | “新建规则”默认 R07；输入名称“高温备选”，条件 温度≥30℃、动作 空调 26℃、优先级 5；保存回列表“共 7 条”，重启后规则仍为 7 条并出现 R07；Preferences 基础快照中含 R07。之后重置回 6 条 | [08-rule-editor.jpeg](../screenshots/08-rule-editor.jpeg)、[09-new-rule-r07.jpeg](../screenshots/09-new-rule-r07.jpeg)、[layout-editor.json](layout-editor.json) | 通过 |
| AC-06 | 演练后强制结束进程再启动 | `hdc shell aa force-stop com.lwww65.linklab` 后 `aa start ...`：界面提示“已从上一次本机状态恢复：…”，环境 31.0℃/72%/5lx/82、设备保持、RUN-0001 仍在；录屏 0:46~0:59 包含此过程 | [13-restored-after-restart.jpeg](../screenshots/13-restored-after-restart.jpeg)、[layout-after-restart.json](layout-after-restart.json)、[demo-run.mp4](../recording/demo-run.mp4) | 通过 |
| AC-07 | 设置页 → 恢复默认配置 → 确认重置 | 出现二次确认文案；确认后回到“实验台”顶部，环境恢复默认、设备全关、6 条默认规则、记录清空（Preferences `totalRuns:0`、`lab_log_index_v1` 为空）；页面提示“已恢复默认配置” | [12-reset-confirm.jpeg](../screenshots/12-reset-confirm.jpeg)、[16-after-reset-top.jpeg](../screenshots/16-after-reset-top.jpeg) | 通过 |
| AC-08 | 从默认状态依次点击 4 个场景 | 4 次场景演练分别生成 RUN-0001..0004；记录摘要依次为 5/4/1/4、2/2/1/1、2/2/1/2、1/1/0/1（命中/生效/冲突/变更）；最终 Preferences `totalRuns:4`，4 条记录均在 | [14-four-scenarios.jpeg](../screenshots/14-four-scenarios.jpeg)、[15-rainy-afternoon.jpeg](../screenshots/15-rainy-afternoon.jpeg) | 通过 |
| AC-09 | 非法编辑输入（名称、优先级、阈值、动作档位、重复设备、空条件等） | 规则编辑器在保存前给出具体中文错误，不写入存档；另由 14 条 ValidationExceptions 自动测试逐项验证边界 1/10 与非法值 | `test-ValidationExceptions.log`（见 [test-summary.md](test-summary.md)） | 通过 |

> 说明：为保持最终交付为干净初始状态，AC-05 新增的 R07 在确认后通过“恢复默认配置”清除；仓库规则源码默认仍为 6 条，截图记录了新增规则当时的真实界面。
