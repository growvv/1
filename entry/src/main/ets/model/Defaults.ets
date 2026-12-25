import {
  CompareOp,
  Condition,
  DeviceAction,
  DeviceKind,
  DeviceState,
  EnvironmentState,
  LabState,
  MatchMode,
  MetricKey,
  Rule
} from './Types';
import { SCHEMA_VERSION } from './Metadata';

/** 默认环境刻意选在没有任何规则命中的区间，方便用户从“无命中”开始体验。 */
export function createDefaultEnvironment(): EnvironmentState {
  return { temperatureC: 26.5, humidityPct: 58, illuminanceLux: 320, pm25: 42 };
}

export function createDefaultDevices(): DeviceState[] {
  return [
    { kind: DeviceKind.LIGHT, on: false, level: 30 },
    { kind: DeviceKind.AC, on: false, level: 26 },
    { kind: DeviceKind.FAN, on: false, level: 2 },
    { kind: DeviceKind.PURIFIER, on: false, level: 2 }
  ];
}

function cond(metric: MetricKey, op: CompareOp, value: number): Condition {
  return { metric: metric, op: op, value: value };
}

function act(device: DeviceKind, on: boolean, level: number): DeviceAction {
  return { device: device, on: on, level: level };
}

/**
 * 6 条默认联动规则：
 * R01 高温制冷（单条件）、R02 空气净化（单条件）、R03 白天节能（双条件、双动作）、
 * R04 暗夜柔光（单条件）、R05 深夜微光（单条件）、R06 闷热通风（双条件）。
 * 其中 R04 与 R05、R03 与 R06、R03 与 R01 构成可演示的冲突场景。
 */
export function createDefaultRules(): Rule[] {
  return [
    {
      id: 'R01',
      name: '高温制冷',
      enabled: true,
      priority: 9,
      matchMode: MatchMode.ALL,
      conditions: [cond(MetricKey.TEMPERATURE, CompareOp.GTE, 30.0)],
      actions: [act(DeviceKind.AC, true, 24)]
    },
    {
      id: 'R02',
      name: '空气净化',
      enabled: true,
      priority: 6,
      matchMode: MatchMode.ALL,
      conditions: [cond(MetricKey.PM25, CompareOp.GTE, 75)],
      actions: [act(DeviceKind.PURIFIER, true, 3)]
    },
    {
      id: 'R03',
      name: '白天节能',
      enabled: true,
      priority: 5,
      matchMode: MatchMode.ALL,
      conditions: [
        cond(MetricKey.ILLUMINANCE, CompareOp.GTE, 400),
        cond(MetricKey.TEMPERATURE, CompareOp.GTE, 28.0)
      ],
      actions: [act(DeviceKind.AC, true, 26), act(DeviceKind.FAN, false, 2)]
    },
    {
      id: 'R04',
      name: '暗夜柔光',
      enabled: true,
      priority: 4,
      matchMode: MatchMode.ALL,
      conditions: [cond(MetricKey.ILLUMINANCE, CompareOp.LTE, 50)],
      actions: [act(DeviceKind.LIGHT, true, 30)]
    },
    {
      id: 'R05',
      name: '深夜微光',
      enabled: true,
      priority: 7,
      matchMode: MatchMode.ALL,
      conditions: [cond(MetricKey.ILLUMINANCE, CompareOp.LTE, 10)],
      actions: [act(DeviceKind.LIGHT, true, 10)]
    },
    {
      id: 'R06',
      name: '闷热通风',
      enabled: true,
      priority: 6,
      matchMode: MatchMode.ALL,
      conditions: [
        cond(MetricKey.TEMPERATURE, CompareOp.GTE, 28.0),
        cond(MetricKey.HUMIDITY, CompareOp.GTE, 70)
      ],
      actions: [act(DeviceKind.FAN, true, 2)]
    }
  ];
}

export function createDefaultState(): LabState {
  return {
    schemaVersion: SCHEMA_VERSION,
    environment: createDefaultEnvironment(),
    devices: createDefaultDevices(),
    rules: createDefaultRules(),
    logs: [],
    totalRuns: 0,
    lastScenarioId: '',
    lastSavedAt: 0
  };
}
