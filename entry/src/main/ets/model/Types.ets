/**
 * 宿光联动实验室：全局业务类型。
 * 规则引擎、校验、存储和页面共用这一组强类型定义。
 */

export enum MetricKey {
  TEMPERATURE = 'temperatureC',
  HUMIDITY = 'humidityPct',
  ILLUMINANCE = 'illuminanceLux',
  PM25 = 'pm25'
}

export enum CompareOp {
  GTE = 'gte',
  GT = 'gt',
  LTE = 'lte',
  LT = 'lt'
}

export enum MatchMode {
  ALL = 'all',
  ANY = 'any'
}

export enum DeviceKind {
  LIGHT = 'light',
  AC = 'ac',
  FAN = 'fan',
  PURIFIER = 'purifier'
}

export enum TraceOutcome {
  DISABLED = 'disabled',
  NOT_MATCHED = 'notMatched',
  APPLIED = 'applied',
  OVERRIDDEN = 'overridden',
  REDUNDANT = 'redundant'
}

export interface EnvironmentState {
  temperatureC: number;
  humidityPct: number;
  illuminanceLux: number;
  pm25: number;
}

export interface DeviceState {
  kind: DeviceKind;
  on: boolean;
  level: number;
}

export interface Condition {
  metric: MetricKey;
  op: CompareOp;
  value: number;
}

export interface DeviceAction {
  device: DeviceKind;
  on: boolean;
  level: number;
}

export interface Rule {
  id: string;
  name: string;
  enabled: boolean;
  priority: number;
  matchMode: MatchMode;
  conditions: Condition[];
  actions: DeviceAction[];
}

export interface RuleTrace {
  ruleId: string;
  ruleName: string;
  priority: number;
  enabled: boolean;
  matched: boolean;
  conditionText: string;
  outcome: TraceOutcome;
  outcomeText: string;
}

export interface ExecutionStep {
  index: number;
  ruleId: string;
  ruleName: string;
  priority: number;
  device: DeviceKind;
  deviceName: string;
  beforeText: string;
  afterText: string;
  changed: boolean;
}

export interface ConflictRecord {
  device: DeviceKind;
  deviceName: string;
  winnerRuleId: string;
  winnerRuleName: string;
  winnerPriority: number;
  winnerActionText: string;
  loserRuleId: string;
  loserRuleName: string;
  loserPriority: number;
  loserActionText: string;
  reason: string;
}

export interface RunReport {
  id: string;
  at: number;
  trigger: string;
  scenarioId: string;
  scenarioName: string;
  environment: EnvironmentState;
  ruleTraces: RuleTrace[];
  steps: ExecutionStep[];
  conflicts: ConflictRecord[];
  matchedCount: number;
  appliedCount: number;
  changes: number;
  summary: string;
}

export interface LabState {
  schemaVersion: number;
  environment: EnvironmentState;
  devices: DeviceState[];
  rules: Rule[];
  logs: RunReport[];
  totalRuns: number;
  lastScenarioId: string;
  lastSavedAt: number;
}

export interface MetricMeta {
  key: MetricKey;
  name: string;
  shortName: string;
  glyph: string;
  unit: string;
  min: number;
  max: number;
  step: number;
  decimals: number;
}

export interface DeviceMeta {
  kind: DeviceKind;
  name: string;
  glyph: string;
  levelLabel: string;
  minLevel: number;
  maxLevel: number;
  step: number;
  unit: string;
  accent: string;
}

export interface Scenario {
  id: string;
  name: string;
  subtitle: string;
  accent: string;
  environment: EnvironmentState;
}

export interface RunContext {
  runId: string;
  at: number;
  trigger: string;
  scenarioId: string;
  scenarioName: string;
}

export interface EngineOutcome {
  devices: DeviceState[];
  report: RunReport;
}

export interface LoadOutcome {
  state: LabState;
  restored: boolean;
  notice: string;
}

export interface SaveResult {
  ok: boolean;
  message: string;
}
