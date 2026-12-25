import {
  CompareOp,
  Condition,
  DeviceAction,
  DeviceKind,
  DeviceMeta,
  EnvironmentState,
  MatchMode,
  MetricKey,
  MetricMeta,
  Rule
} from './Types';
import { DEVICE_METAS, METRICS, MAX_RULE_NAME_LENGTH, deviceMeta, metricMeta } from './Metadata';

export function clampNumber(value: number, min: number, max: number): number {
  if (value < min) {
    return min;
  }
  if (value > max) {
    return max;
  }
  return value;
}

function roundToStep(value: number, min: number, step: number, decimals: number): number {
  const steps: number = Math.round((value - min) / step);
  const rounded: number = min + steps * step;
  return Number(rounded.toFixed(decimals));
}

function normalizeMetric(value: number, meta: MetricMeta): number {
  if (!Number.isFinite(value)) {
    return meta.min;
  }
  const clamped: number = clampNumber(value, meta.min, meta.max);
  return roundToStep(clamped, meta.min, meta.step, meta.decimals);
}

/** 将任意输入夹紧到滑块范围与步长，非法数值回退到该指标下限。 */
export function normalizeEnvironment(env: EnvironmentState): EnvironmentState {
  const t: MetricMeta = metricMeta(MetricKey.TEMPERATURE);
  const h: MetricMeta = metricMeta(MetricKey.HUMIDITY);
  const l: MetricMeta = metricMeta(MetricKey.ILLUMINANCE);
  const p: MetricMeta = metricMeta(MetricKey.PM25);
  return {
    temperatureC: normalizeMetric(env.temperatureC, t),
    humidityPct: normalizeMetric(env.humidityPct, h),
    illuminanceLux: normalizeMetric(env.illuminanceLux, l),
    pm25: normalizeMetric(env.pm25, p)
  };
}

export function isEnvironmentInRange(env: EnvironmentState): boolean {
  if (!env) {
    return false;
  }
  const values: number[] = [env.temperatureC, env.humidityPct, env.illuminanceLux, env.pm25];
  for (let i = 0; i < values.length; i++) {
    if (!Number.isFinite(values[i])) {
      return false;
    }
  }
  const t: MetricMeta = metricMeta(MetricKey.TEMPERATURE);
  const h: MetricMeta = metricMeta(MetricKey.HUMIDITY);
  const l: MetricMeta = metricMeta(MetricKey.ILLUMINANCE);
  const p: MetricMeta = metricMeta(MetricKey.PM25);
  return env.temperatureC >= t.min && env.temperatureC <= t.max &&
    env.humidityPct >= h.min && env.humidityPct <= h.max &&
    env.illuminanceLux >= l.min && env.illuminanceLux <= l.max &&
    env.pm25 >= p.min && env.pm25 <= p.max;
}

export function isKnownMetric(metric: MetricKey): boolean {
  for (let i = 0; i < METRICS.length; i++) {
    if (METRICS[i].key === metric) {
      return true;
    }
  }
  return false;
}

export function isKnownDevice(kind: DeviceKind): boolean {
  for (let i = 0; i < DEVICE_METAS.length; i++) {
    if (DEVICE_METAS[i].kind === kind) {
      return true;
    }
  }
  return false;
}

function isKnownOp(op: CompareOp): boolean {
  return op === CompareOp.GTE || op === CompareOp.GT || op === CompareOp.LTE || op === CompareOp.LT;
}

function isKnownMatchMode(mode: MatchMode): boolean {
  return mode === MatchMode.ALL || mode === MatchMode.ANY;
}

function isLevelValid(meta: DeviceMeta, level: number): boolean {
  if (!Number.isFinite(level)) {
    return false;
  }
  if (level < meta.minLevel || level > meta.maxLevel) {
    return false;
  }
  const steps: number = (level - meta.minLevel) / meta.step;
  return Math.abs(steps - Math.round(steps)) < 0.000001;
}

function levelRuleText(meta: DeviceMeta): string {
  return meta.name + '档位需在 ' + meta.minLevel.toString() + '～' + meta.maxLevel.toString() + meta.unit +
    ' 内，且步长为 ' + meta.step.toString();
}

/**
 * 校验一条规则；返回空字符串表示合法，否则返回可以直接展示给用户的中文错误原因。
 * 规则引擎假定已经通过本校验，因此编辑器保存和存档加载都会调用它。
 */
export function validateRule(rule: Rule): string {
  if (rule === null || rule === undefined) {
    return '规则不能为空';
  }
  if (typeof rule.id !== 'string' || rule.id.length === 0) {
    return '规则编号不能为空';
  }
  if (typeof rule.name !== 'string' || rule.name.trim().length === 0) {
    return '规则名称不能为空';
  }
  if (rule.name.trim().length > MAX_RULE_NAME_LENGTH) {
    return '规则名称不能超过 ' + MAX_RULE_NAME_LENGTH.toString() + ' 个字符';
  }
  if (!Number.isInteger(rule.priority) || rule.priority < 1 || rule.priority > 10) {
    return '优先级必须是 1～10 的整数';
  }
  if (!isKnownMatchMode(rule.matchMode)) {
    return '条件组合方式只能是全部满足或任一满足';
  }
  if (!Array.isArray(rule.conditions) || rule.conditions.length < 1) {
    return '至少需要 1 个条件';
  }
  if (rule.conditions.length > 2) {
    return '最多支持 2 个条件';
  }
  for (let i = 0; i < rule.conditions.length; i++) {
    const c: Condition = rule.conditions[i];
    if (!isKnownMetric(c.metric)) {
      return '第 ' + (i + 1).toString() + ' 个条件使用了未知的指标';
    }
    if (!isKnownOp(c.op)) {
      return '第 ' + (i + 1).toString() + ' 个条件使用了未知的比较符';
    }
    const meta: MetricMeta = metricMeta(c.metric);
    if (!Number.isFinite(c.value)) {
      return meta.name + '阈值必须是有效数字';
    }
    if (c.value < meta.min || c.value > meta.max) {
      return meta.name + '阈值需在 ' + meta.min.toString() + '～' + meta.max.toString() + meta.unit + ' 之间';
    }
  }
  if (!Array.isArray(rule.actions) || rule.actions.length < 1) {
    return '至少需要 1 个设备动作';
  }
  if (rule.actions.length > 2) {
    return '最多支持 2 个设备动作';
  }
  const usedDevices: DeviceKind[] = [];
  for (let i = 0; i < rule.actions.length; i++) {
    const a: DeviceAction = rule.actions[i];
    if (!isKnownDevice(a.device)) {
      return '第 ' + (i + 1).toString() + ' 个动作使用了未知的设备';
    }
    for (let j = 0; j < usedDevices.length; j++) {
      if (usedDevices[j] === a.device) {
        return '同一规则不能对同一设备重复设置动作';
      }
    }
    usedDevices.push(a.device);
    const meta: DeviceMeta = deviceMeta(a.device);
    if (!isLevelValid(meta, a.level)) {
      return levelRuleText(meta);
    }
  }
  return '';
}

/** 供编辑器使用：规则名称不能与同仓库中的其它规则重名。 */
export function hasDuplicateRuleName(rules: Rule[], name: string, exceptRuleId: string): boolean {
  const normalized: string = name.trim();
  for (let i = 0; i < rules.length; i++) {
    if (rules[i].id !== exceptRuleId && rules[i].name.trim() === normalized) {
      return true;
    }
  }
  return false;
}

/** 规则编号最小可用值：R01、R02… 取当前最大数字 + 1。 */
export function nextRuleId(rules: Rule[]): string {
  let max: number = 0;
  for (let i = 0; i < rules.length; i++) {
    const id: string = rules[i].id;
    if (id.length >= 2 && id.charAt(0) === 'R') {
      const parsed: number = Number.parseInt(id.substring(1), 10);
      if (Number.isInteger(parsed) && parsed > max) {
        max = parsed;
      }
    }
  }
  const next: number = max + 1;
  if (next < 10) {
    return 'R0' + next.toString();
  }
  return 'R' + next.toString();
}
