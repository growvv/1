import {
  CompareOp,
  Condition,
  ConflictRecord,
  DeviceAction,
  DeviceKind,
  DeviceMeta,
  DeviceState,
  EnvironmentState,
  MatchMode,
  MetricKey,
  MetricMeta,
  Rule,
  Scenario
} from './Types';

export const SCHEMA_VERSION: number = 1;
export const MAX_LOGS: number = 30;
export const MAX_RULE_NAME_LENGTH: number = 20;

export const METRICS: MetricMeta[] = [
  {
    key: MetricKey.TEMPERATURE,
    name: '温度',
    shortName: '温度',
    glyph: '℃',
    unit: '℃',
    min: 16,
    max: 38,
    step: 0.5,
    decimals: 1
  },
  {
    key: MetricKey.HUMIDITY,
    name: '湿度',
    shortName: '湿度',
    glyph: '%',
    unit: '%',
    min: 20,
    max: 90,
    step: 1,
    decimals: 0
  },
  {
    key: MetricKey.ILLUMINANCE,
    name: '光照',
    shortName: '光照',
    glyph: 'lx',
    unit: 'lx',
    min: 0,
    max: 1000,
    step: 10,
    decimals: 0
  },
  {
    key: MetricKey.PM25,
    name: 'PM2.5',
    shortName: 'PM2.5',
    glyph: 'μg',
    unit: ' μg/m³',
    min: 0,
    max: 200,
    step: 1,
    decimals: 0
  }
];

export const DEVICE_METAS: DeviceMeta[] = [
  {
    kind: DeviceKind.LIGHT,
    name: '智能灯',
    glyph: '灯',
    levelLabel: '亮度',
    minLevel: 10,
    maxLevel: 100,
    step: 10,
    unit: '%',
    accent: '#F6C453'
  },
  {
    kind: DeviceKind.AC,
    name: '空调',
    glyph: '空',
    levelLabel: '目标温度',
    minLevel: 16,
    maxLevel: 30,
    step: 1,
    unit: '℃',
    accent: '#61C0F5'
  },
  {
    kind: DeviceKind.FAN,
    name: '循环扇',
    glyph: '风',
    levelLabel: '风速',
    minLevel: 1,
    maxLevel: 3,
    step: 1,
    unit: ' 档',
    accent: '#7CE0B5'
  },
  {
    kind: DeviceKind.PURIFIER,
    name: '净化器',
    glyph: '净',
    levelLabel: '净化档位',
    minLevel: 1,
    maxLevel: 3,
    step: 1,
    unit: ' 档',
    accent: '#B39DFF'
  }
];

export const OP_OPTIONS: CompareOp[] = [CompareOp.GTE, CompareOp.GT, CompareOp.LTE, CompareOp.LT];

export const SCENARIOS: Scenario[] = [
  {
    id: 'summer-night',
    name: '夏夜安睡',
    subtitle: '高温 · 闷湿 · 熄灯',
    accent: '#5EEAD4',
    environment: { temperatureC: 31.0, humidityPct: 72, illuminanceLux: 5, pm25: 82 }
  },
  {
    id: 'rainy-afternoon',
    name: '梅雨午后',
    subtitle: '潮湿 · 阴天 · 偏热',
    accent: '#60A5FA',
    environment: { temperatureC: 28.5, humidityPct: 82, illuminanceLux: 480, pm25: 58 }
  },
  {
    id: 'sunny-noon',
    name: '盛夏晴昼',
    subtitle: '暴晒 · 干燥 · 空气优',
    accent: '#FBBF24',
    environment: { temperatureC: 32.0, humidityPct: 55, illuminanceLux: 720, pm25: 30 }
  },
  {
    id: 'winter-night',
    name: '冬夜归寝',
    subtitle: '微光 · 干冷 · 空气优',
    accent: '#C4B5FD',
    environment: { temperatureC: 16.0, humidityPct: 38, illuminanceLux: 20, pm25: 18 }
  }
];

export function metricMeta(key: MetricKey): MetricMeta {
  for (let i = 0; i < METRICS.length; i++) {
    if (METRICS[i].key === key) {
      return METRICS[i];
    }
  }
  return METRICS[0];
}

export function deviceMeta(kind: DeviceKind): DeviceMeta {
  for (let i = 0; i < DEVICE_METAS.length; i++) {
    if (DEVICE_METAS[i].kind === kind) {
      return DEVICE_METAS[i];
    }
  }
  return DEVICE_METAS[0];
}

export function scenarioById(id: string): Scenario | null {
  for (let i = 0; i < SCENARIOS.length; i++) {
    if (SCENARIOS[i].id === id) {
      return SCENARIOS[i];
    }
  }
  return null;
}

export function metricValue(env: EnvironmentState, key: MetricKey): number {
  switch (key) {
    case MetricKey.TEMPERATURE:
      return env.temperatureC;
    case MetricKey.HUMIDITY:
      return env.humidityPct;
    case MetricKey.ILLUMINANCE:
      return env.illuminanceLux;
    case MetricKey.PM25:
      return env.pm25;
    default:
      return 0;
  }
}

export function withMetricValue(env: EnvironmentState, key: MetricKey, value: number): EnvironmentState {
  const next: EnvironmentState = cloneEnvironment(env);
  switch (key) {
    case MetricKey.TEMPERATURE:
      next.temperatureC = value;
      break;
    case MetricKey.HUMIDITY:
      next.humidityPct = value;
      break;
    case MetricKey.ILLUMINANCE:
      next.illuminanceLux = value;
      break;
    case MetricKey.PM25:
      next.pm25 = value;
      break;
    default:
      break;
  }
  return next;
}

export function cloneEnvironment(env: EnvironmentState): EnvironmentState {
  return {
    temperatureC: env.temperatureC,
    humidityPct: env.humidityPct,
    illuminanceLux: env.illuminanceLux,
    pm25: env.pm25
  };
}

export function compareSymbol(op: CompareOp): string {
  switch (op) {
    case CompareOp.GTE:
      return '≥';
    case CompareOp.GT:
      return '>';
    case CompareOp.LTE:
      return '≤';
    case CompareOp.LT:
      return '<';
    default:
      return '?';
  }
}

export function compareWord(op: CompareOp): string {
  switch (op) {
    case CompareOp.GTE:
      return '大于或等于';
    case CompareOp.GT:
      return '大于';
    case CompareOp.LTE:
      return '小于或等于';
    case CompareOp.LT:
      return '小于';
    default:
      return '未知比较';
  }
}

export function formatNumber(value: number, decimals: number): string {
  return value.toFixed(decimals);
}

/** 条件表达式，例如“温度 ≥ 30.0 ℃”。 */
export function describeCondition(cond: Condition): string {
  const meta: MetricMeta = metricMeta(cond.metric);
  return meta.name + ' ' + compareSymbol(cond.op) + ' ' + formatNumber(cond.value, meta.decimals) + meta.unit;
}

/** 带实际值和真假标记的条件求值文本，例如“温度 31.0 ℃ ≥ 30.0 ℃ ✓”。 */
export function conditionTraceText(cond: Condition, env: EnvironmentState, passed: boolean): string {
  const meta: MetricMeta = metricMeta(cond.metric);
  const actual: number = metricValue(env, cond.metric);
  return meta.name + ' ' + formatNumber(actual, meta.decimals) + meta.unit + ' ' +
    compareSymbol(cond.op) + ' ' + formatNumber(cond.value, meta.decimals) + meta.unit +
    (passed ? ' ✓' : ' ✗');
}

/** 设备当前档位的可读语义。 */
export function deviceValueText(kind: DeviceKind, level: number): string {
  switch (kind) {
    case DeviceKind.LIGHT:
      return '亮 ' + level.toString() + '%';
    case DeviceKind.AC:
      return '制冷 ' + level.toString() + '℃';
    case DeviceKind.FAN:
      return level.toString() + ' 档风';
    case DeviceKind.PURIFIER:
      return level.toString() + ' 档净化';
    default:
      return level.toString();
  }
}

export function deviceStateText(kind: DeviceKind, on: boolean, level: number): string {
  if (!on) {
    return '关闭';
  }
  return deviceValueText(kind, level);
}

/** 一个动作的完整文本，例如“空调 → 制冷 24℃”或“循环扇 → 关闭”。 */
export function actionText(action: DeviceAction): string {
  const meta: DeviceMeta = deviceMeta(action.device);
  if (!action.on) {
    return meta.name + ' → 关闭';
  }
  return meta.name + ' → ' + deviceValueText(action.device, action.level);
}

/** 规则页的短动作文本，例如“空调 24℃；循环扇 关”。 */
export function ruleActionSummary(action: DeviceAction): string {
  const meta: DeviceMeta = deviceMeta(action.device);
  if (!action.on) {
    return meta.name + ' 关';
  }
  return meta.name + ' ' + action.level.toString() + meta.unit;
}

export function ruleConditionsSummary(rule: Rule): string {
  let text: string = '';
  for (let i = 0; i < rule.conditions.length; i++) {
    if (i > 0) {
      text += rule.matchMode === MatchMode.ALL ? '  且  ' : '  或  ';
    }
    text += describeCondition(rule.conditions[i]);
  }
  return text;
}

export function ruleActionsSummary(rule: Rule): string {
  let text: string = '';
  for (let i = 0; i < rule.actions.length; i++) {
    if (i > 0) {
      text += '；';
    }
    text += ruleActionSummary(rule.actions[i]);
  }
  return text;
}

export function envSummary(env: EnvironmentState): string {
  return formatNumber(env.temperatureC, 1) + '℃ · ' + formatNumber(env.humidityPct, 0) + '% · ' +
    formatNumber(env.illuminanceLux, 0) + ' lx · PM2.5 ' + formatNumber(env.pm25, 0);
}

/** 冲突卡片的一句话说明。 */
export function conflictSummary(conflict: ConflictRecord): string {
  return conflict.deviceName + ' → ' + conflict.winnerRuleId + ' ' + conflict.winnerRuleName +
    '（P' + conflict.winnerPriority.toString() + '）胜出：' + conflict.winnerActionText +
    '；' + conflict.loserRuleId + ' ' + conflict.loserRuleName +
    '（P' + conflict.loserPriority.toString() + '）被覆盖：' + conflict.loserActionText;
}

export function allDeviceKinds(): DeviceKind[] {
  return [DeviceKind.LIGHT, DeviceKind.AC, DeviceKind.FAN, DeviceKind.PURIFIER];
}

export function deviceStateById(devices: DeviceState[], kind: DeviceKind): DeviceState | null {
  for (let i = 0; i < devices.length; i++) {
    if (devices[i].kind === kind) {
      return devices[i];
    }
  }
  return null;
}

function pad2(value: number): string {
  return value < 10 ? '0' + value.toString() : value.toString();
}

export function formatClock(at: number): string {
  if (at <= 0) {
    return '尚未保存';
  }
  const d: Date = new Date(at);
  return pad2(d.getHours()) + ':' + pad2(d.getMinutes()) + ':' + pad2(d.getSeconds());
}

export function formatDateTime(at: number): string {
  if (at <= 0) {
    return '—';
  }
  const d: Date = new Date(at);
  return (d.getMonth() + 1).toString() + '月' + d.getDate().toString() + '日 ' +
    pad2(d.getHours()) + ':' + pad2(d.getMinutes()) + ':' + pad2(d.getSeconds());
}
