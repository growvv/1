# 自动化测试结果摘要

| 项目 | 内容 |
| --- | --- |
| 被测应用 | 宿光联动实验室 1.0.0，`com.lwww65.linklab` |
| 测试框架 | Hypium 1.0.21，ohosTest（设备侧） |
| 运行设备 | Huawei_Phone 模拟器，HarmonyOS 5.0.5(17)，API 17，`hdc` 目标 `127.0.0.1:5555` |
| 运行日期 | 2026-12-25 |
| 构建结果 | 主应用 HAP 与 ohosTest HAP 均 `BUILD SUCCESSFUL`（见 `build-main.log`、`build-test.log`） |
| 测试入口 | `entry/src/ohosTest/ets/test/List.test.ets` |

## 全量运行命令与结果

```powershell
$hdc = "C:\Program Files\Huawei\DevEco Studio\sdk\default\openharmony\toolchains\hdc.exe"
& $hdc install -r entry/build/default/outputs/default/entry-default-unsigned.hap
& $hdc install -r entry/build/default/outputs/ohosTest/entry-ohosTest-unsigned.hap
& $hdc shell "aa test -b com.lwww65.linklab -m entry_test -s unittest OpenHarmonyTestRunner -s timeout 120000"
```

原始日志中的汇总行（详见 [test-run-all.log](test-run-all.log)）：

```text
OHOS_REPORT_RESULT: stream=Tests run: 46, Failure: 0, Error: 0, Pass: 46, Ignore: 0
TestFinished-ResultCode: 0
TestFinished-ResultMsg: your test finished!!!
```

## 分组结果

| Suite | 条数 | 通过 | 失败 | 原始日志 |
| --- | ---: | ---: | ---: | --- |
| RuleEngineNormal | 12 | 12 | 0 | [test-RuleEngineNormal.log](test-RuleEngineNormal.log) |
| RuleEngineBoundary | 10 | 10 | 0 | [test-RuleEngineBoundary.log](test-RuleEngineBoundary.log) |
| ValidationExceptions | 14 | 14 | 0 | [test-ValidationExceptions.log](test-ValidationExceptions.log) |
| PersistenceCodec | 10 | 10 | 0 | [test-PersistenceCodec.log](test-PersistenceCodec.log) |
| **合计** | **46** | **46** | **0** | [test-run-all.log](test-run-all.log) |

## 覆盖说明

- **正常流程（12 条 `normal_*`）**：高温规则命中、夏日夜晚 5 条规则命中与 1 处冲突、梅雨午后冲突、盛夏晴昼部分覆盖、冬夜柔光、OR 组合、停用规则跳过、同优先级编号裁决、相同动作去重、二次运行幂等、默认环境无命中、排序结果。
- **边界（11 条 `boundary_*`）**：温度/湿度组合的等号边界、光照 10/11/50/51 与 0 点的双侧边界、PM2.5=75、四种比较符的等值语义、环境上下限夹紧、滑块步长取整、优先级 1 与 10、编号空集/默认/跳号。
- **异常（11 条 `invalid_*`）**：空或超长规则名、优先级越界/小数、阈值越界、动作越界/不对齐步长、重复设备动作、空条件、超过 2 个条件、缺动作、同名规则、非有限环境值；编解码测试中的损坏 JSON、空串、版本不符、非法规则、非法环境也按异常处理。
- **持久化与容量（6 条 `codec_*` / 相关正向用例，另含边界报告容量测试）**：状态与报告往返、基础快照不含日志但保留计数、UTF-8 字节容量预算内、非法内容返回 `null`。

> 所有 46 条测试均在 emulator 上真实执行并通过；日志中的每条 `test=` 与本仓库 `entry/src/ohosTest/ets/test/` 中的 `it(...)` 一一对应。
