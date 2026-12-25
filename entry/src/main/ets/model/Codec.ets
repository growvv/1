import { DeviceState, LabState, RunReport } from './Types';
import { SCHEMA_VERSION, deviceMeta } from './Metadata';
import { isEnvironmentInRange, isKnownDevice, isKnownMetric, validateRule } from './Validation';

export function encodeState(state: LabState): string {
  return JSON.stringify(state);
}

/** 基础快照不含执行记录：每条记录另存一个键，避免单个 Preferences 值超过大小上限。 */
export function encodeBaseSnapshot(state: LabState): string {
  const base: LabState = {
    schemaVersion: state.schemaVersion,
    environment: state.environment,
    devices: state.devices,
    rules: state.rules,
    logs: [],
    totalRuns: state.totalRuns,
    lastScenarioId: state.lastScenarioId,
    lastSavedAt: state.lastSavedAt
  };
  return JSON.stringify(base);
}

function isValidDevice(device: DeviceState): boolean {
  if (!isKnownDevice(device.kind)) {
    return false;
  }
  if (typeof device.on !== 'boolean' || !Number.isFinite(device.level)) {
    return false;
  }
  const meta = deviceMeta(device.kind);
  return device.level >= meta.minLevel && device.level <= meta.maxLevel;
}

/**
 * 解析并检查基础状态。
 * 返回 null 时调用方应回退默认配置；任何字段缺失、类型不符、版本不符或规则非法都返回 null。
 */
export function decodeState(raw: string): LabState | null {
  if (typeof raw !== 'string' || raw.length === 0) {
    return null;
  }
  try {
    const parsed: LabState = JSON.parse(raw) as LabState;
    if (parsed === null || parsed === undefined) {
      return null;
    }
    if (parsed.schemaVersion !== SCHEMA_VERSION) {
      return null;
    }
    if (parsed.environment === null || parsed.environment === undefined || !isEnvironmentInRange(parsed.environment)) {
      return null;
    }
    if (!Array.isArray(parsed.devices) || parsed.devices.length !== 4) {
      return null;
    }
    for (let i = 0; i < parsed.devices.length; i++) {
      if (!isValidDevice(parsed.devices[i])) {
        return null;
      }
    }
    if (!Array.isArray(parsed.rules) || !Array.isArray(parsed.logs)) {
      return null;
    }
    for (let i = 0; i < parsed.rules.length; i++) {
      if (validateRule(parsed.rules[i]).length > 0) {
        return null;
      }
    }
    if (!Number.isInteger(parsed.totalRuns) || parsed.totalRuns < 0) {
      return null;
    }
    if (typeof parsed.lastScenarioId !== 'string' || typeof parsed.lastSavedAt !== 'number') {
      return null;
    }
    return parsed;
  } catch (error) {
    return null;
  }
}

export function encodeReport(report: RunReport): string {
  return JSON.stringify(report);
}

export function decodeReport(raw: string): RunReport | null {
  if (typeof raw !== 'string' || raw.length === 0) {
    return null;
  }
  try {
    const report: RunReport = JSON.parse(raw) as RunReport;
    if (report === null || report === undefined) {
      return null;
    }
    if (typeof report.id !== 'string' || report.id.length === 0) {
      return null;
    }
    if (typeof report.at !== 'number' || !Number.isFinite(report.at)) {
      return null;
    }
    if (typeof report.summary !== 'string' || typeof report.trigger !== 'string') {
      return null;
    }
    if (!Array.isArray(report.ruleTraces) || !Array.isArray(report.steps) ||
      !Array.isArray(report.conflicts)) {
      return null;
    }
    if (report.environment === null || report.environment === undefined ||
      !isEnvironmentInRange(report.environment)) {
      return null;
    }
    if (!Number.isInteger(report.matchedCount) || !Number.isInteger(report.appliedCount) ||
      !Number.isInteger(report.changes)) {
      return null;
    }
    for (let i = 0; i < report.ruleTraces.length; i++) {
      const t = report.ruleTraces[i];
      if (typeof t.ruleId !== 'string' || typeof t.ruleName !== 'string' ||
        typeof t.conditionText !== 'string' || typeof t.outcomeText !== 'string' ||
        typeof t.matched !== 'boolean') {
        return null;
      }
    }
    for (let i = 0; i < report.steps.length; i++) {
      const s = report.steps[i];
      if (typeof s.index !== 'number' || typeof s.ruleId !== 'string' ||
        typeof s.beforeText !== 'string' || typeof s.afterText !== 'string' ||
        typeof s.changed !== 'boolean') {
        return null;
      }
    }
    return report;
  } catch (error) {
    return null;
  }
}

export function isMetricValueAvailable(value: number): boolean {
  return Number.isFinite(value);
}

/** 计算 UTF-8 字节数，用于核对 Preferences 单值约 8 KB 的容量边界。 */
export function utf8ByteLength(text: string): number {
  let bytes: number = 0;
  for (let i = 0; i < text.length; i++) {
    const code: number = text.charCodeAt(i);
    if (code <= 0x7F) {
      bytes += 1;
    } else if (code <= 0x7FF) {
      bytes += 2;
    } else if (code >= 0xD800 && code <= 0xDBFF) {
      bytes += 4;
      i++;
    } else {
      bytes += 3;
    }
  }
  return bytes;
}
