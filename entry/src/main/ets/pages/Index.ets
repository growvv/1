import common from '@ohos.app.ability.common';
import router from '@ohos.router';
import {
  ConflictRecord,
  DeviceState,
  EngineOutcome,
  ExecutionStep,
  LabState,
  LoadOutcome,
  MatchMode,
  MetricKey,
  MetricMeta,
  Rule,
  RuleTrace,
  RunContext,
  RunReport,
  Scenario,
  TraceOutcome
} from '../model/Types';
import { createDefaultState } from '../model/Defaults';
import { cloneState } from '../model/Clone';
import { LabStorage } from '../model/Storage';
import { isRuleMatched, runEngine, sortRules } from '../model/RuleEngine';
import {
  MAX_LOGS,
  METRICS,
  SCENARIOS,
  actionText,
  cloneEnvironment,
  conflictSummary,
  deviceMeta,
  deviceStateText,
  envSummary,
  formatClock,
  formatDateTime,
  formatNumber,
  metricValue,
  ruleActionsSummary,
  ruleConditionsSummary,
  withMetricValue
} from '../model/Metadata';
import { normalizeEnvironment } from '../model/Validation';
import {
  C_AMBER,
  C_BG,
  C_BLUE,
  C_BORDER,
  C_DIM,
  C_HEADER,
  C_MINT,
  C_MINT_DARK,
  C_MUTED,
  C_ON_MINT,
  C_RED,
  C_SURFACE,
  C_SURFACE_2,
  C_TEXT,
  C_VIOLET
} from '../common/Theme';

const TABS: string[] = ['实验台', '规则', '记录', '设置'];

interface PillParam {
  text: string;
  color: string;
}

interface StatParam {
  label: string;
  value: string;
  color: string;
}

interface InfoRowParam {
  label: string;
  value: string;
}

@Entry
@Component
struct Index {
  @State state: LabState = createDefaultState();
  @State activeTab: number = 0;
  @State notice: string = '';
  @State loading: boolean = true;
  @State busy: boolean = false;
  @State expandedRunId: string = '';
  @State showResetConfirm: boolean = false;
  private storage: LabStorage = new LabStorage();
  private scroller: Scroller = new Scroller();
  private booted: boolean = false;

  aboutToAppear(): void {
    this.bootstrap();
  }

  onPageShow(): void {
    if (this.booted) {
      this.reloadQuietly();
    }
  }

  private async bootstrap(): Promise<void> {
    try {
      const context: common.UIAbilityContext = getContext(this) as common.UIAbilityContext;
      await this.storage.init(context);
      const outcome: LoadOutcome = await this.storage.load();
      this.state = outcome.state;
      this.expandedRunId = outcome.state.logs.length > 0 ? outcome.state.logs[0].id : '';
      this.notice = outcome.notice;
    } catch (error) {
      this.notice = '读取本机存储失败，已使用默认配置';
    } finally {
      this.loading = false;
      this.booted = true;
    }
  }

  private async reloadQuietly(): Promise<void> {
    try {
      const outcome: LoadOutcome = await this.storage.load();
      this.state = outcome.state;
      this.expandedRunId = outcome.state.logs.length > 0 ? outcome.state.logs[0].id : '';
      this.notice = '已同步本机最新规则与状态 · ' + formatClock(outcome.state.lastSavedAt);
    } catch (error) {
      this.notice = '同步本机状态失败';
    }
  }

  private async persist(next: LabState, successNotice: string): Promise<boolean> {
    next.lastSavedAt = Date.now();
    this.state = next;
    this.notice = successNotice + ' · ' + formatClock(next.lastSavedAt);
    const result = await this.storage.save(next);
    if (!result.ok) {
      this.notice = result.message;
      return false;
    }
    return true;
  }

  private buildRunId(runNo: number): string {
    let numberText: string = runNo.toString();
    while (numberText.length < 4) {
      numberText = '0' + numberText;
    }
    return 'RUN-' + numberText;
  }

  /**
   * 用当前环境、设备与规则执行一次演练，生成 RUN 编号和报告，
   * 把报告写入日志（最多 MAX_LOGS 条）并持久化。
   */
  private async executeSimulation(trigger: string, scenarioId: string, scenarioName: string,
    successPrefix: string): Promise<void> {
    if (this.busy) {
      return;
    }
    this.busy = true;
    try {
      const next: LabState = cloneState(this.state);
      const runNo: number = next.totalRuns + 1;
      const ctx: RunContext = {
        runId: this.buildRunId(runNo),
        at: Date.now(),
        trigger: trigger,
        scenarioId: scenarioId,
        scenarioName: scenarioName
      };
      const outcome: EngineOutcome = runEngine(next.devices, next.rules, next.environment, ctx);
      next.devices = outcome.devices;
      next.logs.unshift(outcome.report);
      if (next.logs.length > MAX_LOGS) {
        next.logs = next.logs.slice(0, MAX_LOGS);
      }
      next.totalRuns = runNo;
      next.lastScenarioId = scenarioId;
      this.expandedRunId = outcome.report.id;
      await this.persist(next, successPrefix + '：' + outcome.report.summary);
    } finally {
      this.busy = false;
    }
  }

  private applyScenario(scenario: Scenario): void {
    if (this.busy) {
      return;
    }
    const next: LabState = cloneState(this.state);
    next.environment = cloneEnvironment(scenario.environment);
    this.state = next;
    this.executeSimulation('场景演练', scenario.id, scenario.name, '「' + scenario.name + '」演练完成');
  }

  private runCurrent(): void {
    if (this.busy) {
      return;
    }
    this.executeSimulation('手动演练', '', '自定义环境', '手动演练完成');
  }

  private changeMetric(key: MetricKey, value: number): void {
    if (this.busy) {
      return;
    }
    const next: LabState = cloneState(this.state);
    next.environment = normalizeEnvironment(withMetricValue(next.environment, key, value));
    next.lastScenarioId = '';
    this.persist(next, '环境已调整并保存');
  }

  private scenarioHitCount(scenario: Scenario): number {
    let count: number = 0;
    for (let i = 0; i < this.state.rules.length; i++) {
      if (this.state.rules[i].enabled && isRuleMatched(this.state.rules[i], scenario.environment)) {
        count++;
      }
    }
    return count;
  }

  private enabledRuleCount(): number {
    let count: number = 0;
    for (let i = 0; i < this.state.rules.length; i++) {
      if (this.state.rules[i].enabled) {
        count++;
      }
    }
    return count;
  }

  private toggleRule(ruleId: string, enabled: boolean): void {
    const next: LabState = cloneState(this.state);
    let found: boolean = false;
    let ruleName: string = '';
    for (let i = 0; i < next.rules.length; i++) {
      if (next.rules[i].id === ruleId) {
        next.rules[i].enabled = enabled;
        ruleName = next.rules[i].name;
        found = true;
      }
    }
    if (!found) {
      return;
    }
    this.persist(next, (enabled ? '已启用规则 ' : '已停用规则 ') + ruleId + ' ' + ruleName);
  }

  private openEditor(ruleId: string): void {
    AppStorage.setOrCreate('linklabEditingRuleId', ruleId);
    router.pushUrl({ url: 'pages/RuleEdit' }).catch(() => {
      this.notice = '无法打开规则编辑器，请稍后再试';
    });
  }

  private toggleRunExpanded(id: string): void {
    this.expandedRunId = this.expandedRunId === id ? '' : id;
  }

  private switchTab(index: number): void {
    this.activeTab = index;
    this.scroller.scrollTo({ xOffset: 0, yOffset: 0, animation: false });
  }

  private async resetDefaults(): Promise<void> {
    this.showResetConfirm = false;
    const fresh: LabState = createDefaultState();
    this.expandedRunId = '';
    await this.persist(fresh, '已恢复默认配置');
    this.switchTab(0);
  }

  private outcomeLabel(trace: RuleTrace): string {
    switch (trace.outcome) {
      case TraceOutcome.APPLIED:
        return '生效';
      case TraceOutcome.OVERRIDDEN:
        return '被覆盖';
      case TraceOutcome.DISABLED:
        return '停用';
      case TraceOutcome.NOT_MATCHED:
        return '未命中';
      case TraceOutcome.REDUNDANT:
        return '去重';
      default:
        return '—';
    }
  }

  private outcomeColor(trace: RuleTrace): string {
    switch (trace.outcome) {
      case TraceOutcome.APPLIED:
        return C_MINT;
      case TraceOutcome.OVERRIDDEN:
        return C_AMBER;
      case TraceOutcome.REDUNDANT:
        return C_BLUE;
      default:
        return C_DIM;
    }
  }

  private outcomeBg(trace: RuleTrace): string {
    switch (trace.outcome) {
      case TraceOutcome.APPLIED:
        return '#0E2D2C';
      case TraceOutcome.OVERRIDDEN:
        return '#2E240E';
      case TraceOutcome.REDUNDANT:
        return '#11243E';
      default:
        return '#15263A';
    }
  }

  @Builder
  statusPill(pill: PillParam) {
    Text(pill.text)
      .fontSize(10)
      .fontColor(pill.color)
      .padding({ left: 8, right: 8, top: 4, bottom: 4 })
      .backgroundColor('#0D1D2D')
      .borderRadius(8)
  }

  @Builder
  header() {
    Row() {
      Column({ space: 2 }) {
        Text('SUGUANG LINK LAB')
          .fontSize(10)
          .letterSpacing(1.6)
          .fontColor(C_MINT)
        Text('宿光联动实验室')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_TEXT)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Column({ space: 3 }) {
        Text(this.loading ? '读取存档中' : (this.state.lastSavedAt > 0 ? '● 本机已保存' : '● 等待首次保存'))
          .fontSize(10)
          .fontColor(this.loading ? C_DIM : C_MINT)
        Text(this.loading ? '请稍候' : (this.state.lastSavedAt > 0 ? formatClock(this.state.lastSavedAt) : '尚未保存'))
          .fontSize(10)
          .fontColor(C_MUTED)
      }
      .alignItems(HorizontalAlign.End)
    }
    .width('100%')
    .padding({ left: 18, right: 18, top: 12, bottom: 10 })
    .backgroundColor(C_HEADER)
    .border({ width: { bottom: 1 }, color: C_BORDER })
  }

  @Builder
  noticeBanner() {
    Row({ space: 8 }) {
      Text('●')
        .fontSize(9)
        .fontColor(C_MINT)
      Text(this.notice)
        .fontSize(11)
        .fontColor(C_MUTED)
        .lineHeight(16)
        .layoutWeight(1)
        .maxLines(3)
    }
    .width('100%')
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor('#0D1D2D')
    .borderRadius(10)
    .border({ width: 1, color: '#16364A' })
  }

  @Builder
  heroCard() {
    Column({ space: 8 }) {
      Row() {
        Text('DORM AUTOMATION · MOCK LAB')
          .fontSize(10)
          .letterSpacing(1.1)
          .fontColor(C_MINT)
        Blank()
        this.statusPill({ text: '主题三 · 联动实验室', color: C_MINT })
      }
      .width('100%')

      Text('让环境说话，让设备回应')
        .fontSize(24)
        .fontWeight(FontWeight.Bold)
        .fontColor(C_TEXT)
      Text('调校温度、湿度、光照与 PM2.5，点一下即可看到规则命中、优先级冲突和设备联动。')
        .fontSize(12)
        .fontColor(C_MUTED)
        .lineHeight(19)
      Row({ space: 8 }) {
        this.statusPill({ text: '4 类设备', color: C_BLUE })
        this.statusPill({ text: '4 项环境', color: C_VIOLET })
        this.statusPill({ text: '本机持久化', color: C_AMBER })
      }
    }
    .alignItems(HorizontalAlign.Start)
    .padding(16)
    .borderRadius(20)
    .backgroundColor(C_SURFACE)
    .border({ width: 1, color: C_BORDER })
  }

  @Builder
  scenarioSection() {
    Column({ space: 8 }) {
      Row() {
        Text('一键场景演练')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_TEXT)
        Blank()
        Text('点选即载入环境并执行')
          .fontSize(10)
          .fontColor(C_DIM)
      }
      .width('100%')

      Grid() {
        ForEach(SCENARIOS, (scenario: Scenario) => {
          GridItem() {
            Column({ space: 4 }) {
              Row() {
                Text(scenario.name)
                  .fontSize(13)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(C_TEXT)
                Blank()
                Text('→')
                  .fontSize(12)
                  .fontColor(scenario.accent)
              }
              .width('100%')

              Text(scenario.subtitle)
                .fontSize(9)
                .fontColor(C_MUTED)
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .width('100%')
              Text(this.scenarioHitCount(scenario).toString() + ' 条规则命中')
                .fontSize(9)
                .fontColor(scenario.accent)
                .width('100%')
            }
            .alignItems(HorizontalAlign.Start)
            .padding(10)
            .width('100%')
            .height(78)
            .backgroundColor(C_SURFACE_2)
            .borderRadius(14)
            .border({
              width: this.state.lastScenarioId === scenario.id ? 1.5 : 1,
              color: this.state.lastScenarioId === scenario.id ? scenario.accent : C_BORDER
            })
            .onClick(() => {
              this.applyScenario(scenario);
            })
          }
        }, (scenario: Scenario) => scenario.id + '_' + this.state.lastScenarioId + '_' +
          this.scenarioHitCount(scenario).toString())
      }
      .columnsTemplate('1fr 1fr')
      .columnsGap(8)
      .rowsGap(8)
      .width('100%')
      .height(164)
    }
    .width('100%')
  }

  @Builder
  environmentCard() {
    Column({ space: 6 }) {
      Row() {
        Text('① 模拟环境')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_TEXT)
        Text('  MOCK INPUT')
          .fontSize(9)
          .letterSpacing(1)
          .fontColor(C_DIM)
        Blank()
        Text('拖动即调整')
          .fontSize(10)
          .fontColor(C_DIM)
      }
      .width('100%')
      .margin({ bottom: 2 })

      ForEach(METRICS, (meta: MetricMeta) => {
        Column({ space: 1 }) {
          Row() {
            Text(meta.name)
              .fontSize(13)
              .fontColor(C_TEXT)
            Text('  ' + meta.glyph)
              .fontSize(9)
              .fontColor(C_DIM)
            Blank()
            Text(formatNumber(metricValue(this.state.environment, meta.key), meta.decimals) + meta.unit)
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(C_MINT)
          }
          .width('100%')

          Slider({
            value: metricValue(this.state.environment, meta.key),
            min: meta.min,
            max: meta.max,
            step: meta.step
          })
            .width('100%')
            .selectedColor(C_MINT)
            .trackColor('#1B3148')
            .blockColor(C_MINT)
            .trackThickness(3)
            .enabled(!this.busy)
            .onChange((value: number) => {
              this.changeMetric(meta.key, value);
            })
        }
        .width('100%')
      }, (meta: MetricMeta) => meta.key)
    }
    .width('100%')
    .padding(14)
    .borderRadius(18)
    .backgroundColor(C_SURFACE)
    .border({ width: 1, color: C_BORDER })
  }

  @Builder
  statTile(tile: StatParam) {
    Column({ space: 2 }) {
      Text(tile.value)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(tile.color)
      Text(tile.label)
        .fontSize(10)
        .fontColor(C_MUTED)
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  latestResultCard() {
    Column({ space: 8 }) {
      Row() {
        Text('最新裁决')
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_TEXT)
        Text('  ' + this.state.logs[0].id)
          .fontSize(10)
          .fontColor(C_DIM)
        Blank()
        Text('查看记录 →')
          .fontSize(11)
          .fontColor(C_MINT)
          .padding({ top: 4, bottom: 4 })
          .onClick(() => {
            this.expandedRunId = this.state.logs[0].id;
            this.switchTab(2);
          })
      }
      .width('100%')

      Row() {
        this.statTile({
          label: '命中规则',
          value: this.state.logs[0].matchedCount.toString(),
          color: C_MINT
        })
        this.statTile({
          label: '生效规则',
          value: this.state.logs[0].appliedCount.toString(),
          color: C_BLUE
        })
        this.statTile({
          label: '冲突',
          value: this.state.logs[0].conflicts.length.toString(),
          color: this.state.logs[0].conflicts.length > 0 ? C_AMBER : C_MUTED
        })
        this.statTile({
          label: '变更项',
          value: this.state.logs[0].changes.toString(),
          color: C_VIOLET
        })
      }
      .width('100%')
      .padding({ top: 6, bottom: 6 })
      .backgroundColor('#0B1727')
      .borderRadius(12)

      Text(this.state.logs[0].summary)
        .fontSize(11)
        .fontColor(C_MUTED)
        .lineHeight(16)

      if (this.state.logs[0].conflicts.length > 0) {
        Column({ space: 4 }) {
          Row() {
            Text('冲突已裁决')
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontColor(C_AMBER)
            Blank()
            Text(this.state.logs[0].conflicts[0].winnerRuleId + ' 胜出')
              .fontSize(10)
              .fontColor(C_AMBER)
          }
          .width('100%')

          Text(conflictSummary(this.state.logs[0].conflicts[0]))
            .fontSize(11)
            .fontColor(C_TEXT)
            .lineHeight(17)
          if (this.state.logs[0].conflicts.length > 1) {
            Text('另有 ' + (this.state.logs[0].conflicts.length - 1).toString() + ' 处冲突，请到“记录”查看全部')
              .fontSize(10)
              .fontColor(C_DIM)
          }
        }
        .width('100%')
        .padding(10)
        .borderRadius(12)
        .backgroundColor('#241C0E')
        .border({ width: 1, color: '#5C4616' })
        .alignItems(HorizontalAlign.Start)
      } else {
        Text('本次没有冲突：每个设备只有一个胜出动作，或各规则的目标一致。')
          .fontSize(10)
          .fontColor(C_DIM)
          .lineHeight(15)
      }
    }
    .width('100%')
    .padding(14)
    .borderRadius(18)
    .backgroundColor(C_SURFACE)
    .border({ width: 1, color: C_BORDER })
  }

  @Builder
  deviceCard(device: DeviceState) {
    Column({ space: 5 }) {
      Row() {
        Text(deviceMeta(device.kind).glyph)
          .width(32)
          .height(32)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(device.on ? deviceMeta(device.kind).accent : C_DIM)
          .textAlign(TextAlign.Center)
          .backgroundColor(device.on ? '#172C3E' : '#0D1A2A')
          .borderRadius(10)
        Blank()
        Text(device.on ? 'ON' : 'OFF')
          .fontSize(9)
          .fontColor(device.on ? C_MINT : C_DIM)
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .backgroundColor(device.on ? '#0E2D2C' : '#0D1A2A')
          .borderRadius(6)
      }
      .width('100%')

      Text(deviceMeta(device.kind).name)
        .fontSize(12)
        .fontColor(C_MUTED)
        .width('100%')
      Text(deviceStateText(device.kind, device.on, device.level))
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(device.on ? C_TEXT : C_DIM)
        .width('100%')
      Text(deviceMeta(device.kind).levelLabel + ' ' + device.level.toString() + deviceMeta(device.kind).unit)
        .fontSize(9)
        .fontColor(C_DIM)
        .width('100%')
    }
    .alignItems(HorizontalAlign.Start)
    .padding(12)
    .width('100%')
    .height(125)
    .borderRadius(16)
    .backgroundColor(C_SURFACE)
    .border({ width: 1, color: device.on ? deviceMeta(device.kind).accent : C_BORDER })
  }

  @Builder
  deviceSection() {
    Column({ space: 8 }) {
      Row() {
        Text('② 设备实时状态')
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_TEXT)
        Blank()
        Text('规则执行后自动更新')
          .fontSize(10)
          .fontColor(C_DIM)
      }
      .width('100%')

      Grid() {
        ForEach(this.state.devices, (device: DeviceState) => {
          GridItem() {
            this.deviceCard(device)
          }
        }, (device: DeviceState) => device.kind + '_' + (device.on ? '1' : '0') + '_' + device.level.toString())
      }
      .columnsTemplate('1fr 1fr')
      .columnsGap(10)
      .rowsGap(10)
      .width('100%')
      .height(260)
    }
    .width('100%')
  }

  @Builder
  dashboard() {
    Column({ space: 12 }) {
      this.heroCard()
      this.scenarioSection()
      this.environmentCard()
      Button(this.busy ? '正在裁决并保存…' : '▶  运行联动演练')
        .width('100%')
        .height(50)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(C_ON_MINT)
        .backgroundColor(C_MINT)
        .borderRadius(16)
        .enabled(!this.busy)
        .onClick(() => {
          this.runCurrent();
        })
      if (this.state.logs.length > 0) {
        this.latestResultCard()
      } else {
        Column({ space: 4 }) {
          Text('还没有演练记录')
            .fontSize(13)
            .fontColor(C_TEXT)
          Text('点一下任一场景卡，或先拖动滑块再点“运行联动演练”。规则引擎会给出命中、冲突与设备变化。')
            .fontSize(11)
            .fontColor(C_MUTED)
            .lineHeight(17)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding(14)
        .borderRadius(16)
        .backgroundColor(C_SURFACE)
        .border({ width: 1, color: C_BORDER })
      }
      this.deviceSection()
    }
    .width('100%')
  }

  @Builder
  ruleCard(rule: Rule) {
    Column({ space: 8 }) {
      Row({ space: 8 }) {
        Text('P' + rule.priority.toString())
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor(rule.enabled ? C_ON_MINT : C_DIM)
          .backgroundColor(rule.enabled ? C_MINT : C_SURFACE_2)
          .padding({ left: 8, right: 8, top: 5, bottom: 5 })
          .borderRadius(8)
        Column({ space: 2 }) {
          Row({ space: 6 }) {
            Text(rule.id)
              .fontSize(10)
              .fontColor(C_DIM)
            Text(rule.name)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(rule.enabled ? C_TEXT : C_DIM)
          }

          Text(rule.conditions.length > 1
            ? (rule.matchMode === MatchMode.ALL ? '双条件 · 全部满足 (AND)' : '双条件 · 任一满足 (OR)')
            : '单条件')
            .fontSize(10)
            .fontColor(C_DIM)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Toggle({ type: ToggleType.Switch, isOn: rule.enabled })
          .selectedColor(C_MINT)
          .onChange((isOn: boolean) => {
            this.toggleRule(rule.id, isOn);
          })
      }
      .width('100%')

      Column({ space: 4 }) {
        Row({ space: 6 }) {
          Text('当')
            .fontSize(10)
            .fontColor(C_MINT)
            .backgroundColor('#0E2D2C')
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .borderRadius(5)
          Text(ruleConditionsSummary(rule))
            .fontSize(12)
            .fontColor(rule.enabled ? C_TEXT : C_MUTED)
            .lineHeight(18)
            .layoutWeight(1)
        }
        .alignItems(VerticalAlign.Top)
        .width('100%')

        Row({ space: 6 }) {
          Text('则')
            .fontSize(10)
            .fontColor(C_AMBER)
            .backgroundColor('#2E240E')
            .padding({ left: 5, right: 5, top: 2, bottom: 2 })
            .borderRadius(5)
          Text(ruleActionsSummary(rule))
            .fontSize(12)
            .fontColor(rule.enabled ? C_TEXT : C_MUTED)
            .lineHeight(18)
            .layoutWeight(1)
        }
        .alignItems(VerticalAlign.Top)
        .width('100%')
      }
      .width('100%')

      Row() {
        Text('规则编号 ' + rule.id + ' · 改动将立即保存')
          .fontSize(10)
          .fontColor(C_DIM)
        Blank()
        Text('编辑规则  ›')
          .fontSize(12)
          .fontColor(C_MINT)
          .padding({ left: 10, top: 4, bottom: 4 })
          .onClick(() => {
            this.openEditor(rule.id);
          })
      }
      .width('100%')
    }
    .width('100%')
    .padding(13)
    .borderRadius(16)
    .backgroundColor(C_SURFACE)
    .border({ width: 1, color: rule.enabled ? C_BORDER : '#1A2A3C' })
    .opacity(rule.enabled ? 1 : 0.78)
  }

  @Builder
  rulesTab() {
    Column({ space: 12 }) {
      Column({ space: 4 }) {
        Text('规则编排')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_TEXT)
        Text('命中条件后执行动作。每条规则可独立启停，改动保存到本机。')
          .fontSize(12)
          .fontColor(C_MUTED)
          .lineHeight(18)
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')

      Row({ space: 8 }) {
        this.statusPill({ text: '共 ' + this.state.rules.length.toString() + ' 条', color: C_BLUE })
        this.statusPill({ text: '启用 ' + this.enabledRuleCount().toString() + ' 条', color: C_MINT })
        this.statusPill({ text: '上限优先级 P10', color: C_AMBER })
      }

      Column({ space: 4 }) {
        Text('冲突裁决策略')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_TEXT)
        Text('① 同一设备被多条命中规则要求不同动作时，优先级数值大者胜出；② 优先级相同，规则编号小者先执行；③ 其余胜出动作按优先级从高到低依次执行。')
          .fontSize(11)
          .fontColor(C_MUTED)
          .lineHeight(18)
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
      .padding(12)
      .backgroundColor(C_SURFACE)
      .borderRadius(14)
      .border({ width: 1, color: C_BORDER })

      Button('＋  新建规则')
        .width('100%')
        .height(46)
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor(C_ON_MINT)
        .backgroundColor(C_MINT)
        .borderRadius(14)
        .onClick(() => {
          this.openEditor('');
        })

      if (this.state.rules.length === 0) {
        Text('目前没有规则。保存一条新规则，或到“设置”恢复默认配置。')
          .fontSize(12)
          .fontColor(C_MUTED)
          .padding(16)
          .width('100%')
          .backgroundColor(C_SURFACE)
          .borderRadius(14)
      }

      ForEach(sortRules(this.state.rules), (rule: Rule) => {
        this.ruleCard(rule)
      }, (rule: Rule) => JSON.stringify(rule))
    }
    .width('100%')
  }

  @Builder
  traceRow(trace: RuleTrace) {
    Column({ space: 3 }) {
      Row({ space: 6 }) {
        Text(trace.ruleId + ' ' + trace.ruleName)
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(trace.matched ? C_TEXT : C_MUTED)
          .layoutWeight(1)
        Text(this.outcomeLabel(trace))
          .fontSize(9)
          .fontColor(this.outcomeColor(trace))
          .backgroundColor(this.outcomeBg(trace))
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .borderRadius(5)
      }
      .width('100%')

      Text(trace.conditionText)
        .fontSize(10)
        .fontColor(C_MUTED)
        .lineHeight(15)
        .width('100%')
      if (trace.matched) {
        Text(trace.outcomeText)
          .fontSize(10)
          .fontColor(this.outcomeColor(trace))
          .lineHeight(15)
          .width('100%')
      }
    }
    .width('100%')
    .padding(8)
    .backgroundColor('#0C1828')
    .borderRadius(10)
  }

  @Builder
  stepRow(step: ExecutionStep) {
    Row({ space: 8 }) {
      Text('#' + step.index.toString())
        .fontSize(10)
        .fontColor(C_ON_MINT)
        .backgroundColor(C_MINT)
        .padding({ left: 6, right: 6, top: 3, bottom: 3 })
        .borderRadius(6)
      Column({ space: 2 }) {
        Text(step.ruleId + ' ' + step.ruleName + ' · P' + step.priority.toString())
          .fontSize(11)
          .fontColor(C_TEXT)
          .width('100%')
        Text(step.deviceName + '：' + step.beforeText + ' → ' + step.afterText +
          (step.changed ? '' : '（状态未变）'))
          .fontSize(10)
          .fontColor(step.changed ? C_MINT : C_DIM)
          .lineHeight(15)
          .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
    .padding(8)
    .backgroundColor('#0C1828')
    .borderRadius(10)
  }

  @Builder
  conflictRow(conflict: ConflictRecord) {
    Column({ space: 3 }) {
      Text(conflict.deviceName + ' 冲突 · ' + conflict.winnerRuleId + ' 胜出')
        .fontSize(11)
        .fontWeight(FontWeight.Medium)
        .fontColor(C_AMBER)
        .width('100%')
      Text(conflictSummary(conflict))
        .fontSize(10)
        .fontColor(C_TEXT)
        .lineHeight(15)
        .width('100%')
      Text('裁决依据：' + conflict.reason)
        .fontSize(10)
        .fontColor(C_MUTED)
        .lineHeight(15)
        .width('100%')
    }
    .width('100%')
    .padding(8)
    .backgroundColor('#241C0E')
    .borderRadius(10)
    .border({ width: 1, color: '#5C4616' })
  }

  @Builder
  recordCard(report: RunReport) {
    Column({ space: 8 }) {
      Row({ space: 6 }) {
        Column({ space: 3 }) {
          Row({ space: 6 }) {
            Text(report.id)
              .fontSize(11)
              .fontWeight(FontWeight.Medium)
              .fontColor(C_MINT)
            Text(report.scenarioName.length > 0 ? report.scenarioName : '自定义环境')
              .fontSize(13)
              .fontWeight(FontWeight.Medium)
              .fontColor(C_TEXT)
          }

          Text(formatDateTime(report.at) + ' · ' + report.trigger)
            .fontSize(10)
            .fontColor(C_DIM)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(this.expandedRunId === report.id ? '收起 ▲' : '展开 ▼')
          .fontSize(11)
          .fontColor(C_MINT)
          .padding({ left: 6, top: 4, bottom: 4 })
          .onClick(() => {
            this.toggleRunExpanded(report.id);
          })
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Text(report.summary)
        .fontSize(12)
        .fontColor(C_TEXT)
        .lineHeight(18)
        .width('100%')

      if (this.expandedRunId === report.id) {
        Text('环境快照  ' + envSummary(report.environment))
          .fontSize(10)
          .fontColor(C_MUTED)
          .lineHeight(15)
          .width('100%')
          .padding({ top: 2, bottom: 2 })

        Text('命中条件与裁决 · ' + report.ruleTraces.length.toString() + ' 条规则')
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_MINT)
          .width('100%')
          .margin({ top: 4 })

        ForEach(report.ruleTraces, (trace: RuleTrace) => {
          this.traceRow(trace)
        }, (trace: RuleTrace) => trace.ruleId + '_' + trace.outcome)

        if (report.steps.length > 0) {
          Text('执行顺序 · ' + report.steps.length.toString() + ' 个胜出动作')
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor(C_MINT)
            .width('100%')
            .margin({ top: 4 })
          ForEach(report.steps, (step: ExecutionStep) => {
            this.stepRow(step)
          }, (step: ExecutionStep) => step.index.toString() + '_' + step.ruleId + '_' + step.device + '_' + step.changed)
        }

        if (report.conflicts.length > 0) {
          Text('冲突裁决 · ' + report.conflicts.length.toString() + ' 处')
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor(C_AMBER)
            .width('100%')
            .margin({ top: 4 })
          ForEach(report.conflicts, (conflict: ConflictRecord) => {
            this.conflictRow(conflict)
          }, (conflict: ConflictRecord) => conflict.device + '_' + conflict.loserRuleId + '_' + conflict.winnerRuleId)
        }
      }
    }
    .width('100%')
    .padding(13)
    .borderRadius(16)
    .backgroundColor(C_SURFACE)
    .border({ width: 1, color: this.expandedRunId === report.id ? C_MINT_DARK : C_BORDER })
  }

  @Builder
  recordsTab() {
    Column({ space: 12 }) {
      Column({ space: 4 }) {
        Text('执行记录')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_TEXT)
        Text('每次演练都记录触发条件、裁决结论、执行顺序与设备前后状态。最多保留最近 ' +
          MAX_LOGS.toString() + ' 次。')
          .fontSize(12)
          .fontColor(C_MUTED)
          .lineHeight(18)
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')

      Row({ space: 8 }) {
        this.statusPill({ text: '已保留 ' + this.state.logs.length.toString() + ' 条', color: C_BLUE })
        this.statusPill({ text: '累计演练 ' + this.state.totalRuns.toString() + ' 次', color: C_VIOLET })
      }

      if (this.state.logs.length === 0) {
        Column({ space: 6 }) {
          Text('暂无演练记录')
            .fontSize(15)
            .fontColor(C_TEXT)
          Text('到“实验台”选择一个场景或拖动环境滑块后运行演练，这里就会留下可追溯的记录。')
            .fontSize(12)
            .fontColor(C_MUTED)
            .lineHeight(18)
        }
        .alignItems(HorizontalAlign.Start)
        .width('100%')
        .padding(16)
        .borderRadius(16)
        .backgroundColor(C_SURFACE)
        .border({ width: 1, color: C_BORDER })
      }

      ForEach(this.state.logs, (report: RunReport) => {
        this.recordCard(report)
      }, (report: RunReport) => report.id + '_' + this.expandedRunId + '_' + report.summary)
    }
    .width('100%')
  }

  @Builder
  infoRow(row: InfoRowParam) {
    Row() {
      Text(row.label)
        .fontSize(11)
        .fontColor(C_DIM)
        .width(78)
      Text(row.value)
        .fontSize(12)
        .fontColor(C_TEXT)
        .lineHeight(18)
        .layoutWeight(1)
    }
    .width('100%')
    .alignItems(VerticalAlign.Top)
  }

  @Builder
  settingsTab() {
    Column({ space: 12 }) {
      Column({ space: 4 }) {
        Text('设置与存档')
          .fontSize(22)
          .fontWeight(FontWeight.Bold)
          .fontColor(C_TEXT)
        Text('本地规则实验室 · 只保存到本机应用私有目录，不联网、不接真实设备。')
          .fontSize(12)
          .fontColor(C_MUTED)
          .lineHeight(18)
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')

      Column({ space: 8 }) {
        Text('作品信息')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_MINT)
          .width('100%')
        this.infoRow({ label: '作品名称', value: '宿光联动实验室' })
        this.infoRow({ label: '选题', value: '主题三 · 联动实验室' })
        this.infoRow({ label: '完成方式', value: '独立完成' })
        this.infoRow({ label: '作者', value: '陆雯 · 20230313141 · 23物联1' })
        this.infoRow({ label: 'GitHub', value: 'lwww65' })
        this.infoRow({ label: '开发环境', value: 'DevEco Studio 5.0.13.240 · HarmonyOS SDK 5.0.5(17)' })
        this.infoRow({ label: '运行环境', value: 'HarmonyOS 5.0.5(17) Huawei_Phone 模拟器' })
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
      .padding(14)
      .borderRadius(16)
      .backgroundColor(C_SURFACE)
      .border({ width: 1, color: C_BORDER })

      Column({ space: 8 }) {
        Text('本机状态')
          .fontSize(12)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_MINT)
          .width('100%')
        this.infoRow({
          label: '规则',
          value: '共 ' + this.state.rules.length.toString() + ' 条，启用 ' +
            this.enabledRuleCount().toString() + ' 条'
        })
        this.infoRow({ label: '设备', value: '4 类 · 智能灯 / 空调 / 循环扇 / 净化器' })
        this.infoRow({
          label: '累计演练',
          value: this.state.totalRuns.toString() + ' 次（保留最近 ' +
            this.state.logs.length.toString() + ' 条记录）'
        })
        this.infoRow({
          label: '保存时间',
          value: this.state.lastSavedAt > 0 ? formatDateTime(this.state.lastSavedAt) : '尚未保存'
        })
        this.infoRow({ label: '存储文件', value: 'suguang_link_lab（Preferences）' })
        this.infoRow({
          label: '存储结构',
          value: 'lab_base_v1 基础快照 + lab_log_index_v1 索引 + lab_run_RUN-xxxx 单条记录'
        })
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
      .padding(14)
      .borderRadius(16)
      .backgroundColor(C_SURFACE)
      .border({ width: 1, color: C_BORDER })

      Column({ space: 8 }) {
        Text('恢复默认配置')
          .fontSize(13)
          .fontWeight(FontWeight.Medium)
          .fontColor(C_TEXT)
          .width('100%')
        Text('将环境恢复为默认值，设备全部关闭，规则恢复为 6 条默认规则，并清空全部执行记录与累计次数。此操作不可撤销。')
          .fontSize(11)
          .fontColor(C_MUTED)
          .lineHeight(17)
          .width('100%')

        if (!this.showResetConfirm) {
          Button('恢复默认配置')
            .width('100%')
            .height(44)
            .fontSize(14)
            .fontColor(C_RED)
            .backgroundColor('#2B1822')
            .borderRadius(12)
            .onClick(() => {
              this.showResetConfirm = true;
            })
        } else {
          Text('确认恢复默认配置？所有规则修改、设备状态与执行记录都将被清除。')
            .fontSize(12)
            .fontColor(C_AMBER)
            .lineHeight(18)
            .width('100%')
          Row({ space: 8 }) {
            Button('取消')
              .layoutWeight(1)
              .height(42)
              .fontSize(14)
              .fontColor(C_TEXT)
              .backgroundColor(C_SURFACE_2)
              .borderRadius(12)
              .onClick(() => {
                this.showResetConfirm = false;
              })
            Button('确认重置')
              .layoutWeight(1)
              .height(42)
              .fontSize(14)
              .fontColor(C_BG)
              .backgroundColor(C_AMBER)
              .borderRadius(12)
              .onClick(() => {
                this.resetDefaults();
              })
          }
          .width('100%')
        }
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
      .padding(14)
      .borderRadius(16)
      .backgroundColor(C_SURFACE)
      .border({ width: 1, color: C_BORDER })
    }
    .width('100%')
  }

  @Builder
  navItem(index: number, label: string) {
    Column({ space: 4 }) {
      Row()
        .width(18)
        .height(3)
        .borderRadius(2)
        .backgroundColor(this.activeTab === index ? C_MINT : Color.Transparent)
      Text(label)
        .fontSize(12)
        .fontWeight(this.activeTab === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.activeTab === index ? C_MINT : C_DIM)
    }
    .layoutWeight(1)
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .onClick(() => {
      this.switchTab(index);
    })
  }

  @Builder
  bottomNav() {
    Row() {
      ForEach(TABS, (label: string, index: number) => {
        this.navItem(index, label)
      }, (label: string, index: number) => label + '_' + index.toString())
    }
    .width('100%')
    .height(62)
    .backgroundColor(C_SURFACE)
    .border({ width: { top: 1 }, color: C_BORDER })
  }

  build() {
    Column() {
      this.header()
      if (this.loading) {
        Column({ space: 12 }) {
          LoadingProgress()
            .width(36)
            .height(36)
            .color(C_MINT)
          Text('正在读取本机存档…')
            .fontSize(13)
            .fontColor(C_MUTED)
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll(this.scroller) {
          Column({ space: 12 }) {
            if (this.notice.length > 0) {
              this.noticeBanner()
            }
            if (this.activeTab === 0) {
              this.dashboard()
            } else if (this.activeTab === 1) {
              this.rulesTab()
            } else if (this.activeTab === 2) {
              this.recordsTab()
            } else {
              this.settingsTab()
            }
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 8, bottom: 24 })
          .alignItems(HorizontalAlign.Start)
        }
        .layoutWeight(1)
        .scrollBar(BarState.Off)
      }
      this.bottomNav()
    }
    .width('100%')
    .height('100%')
    .backgroundColor(C_BG)
  }
}
