import {
  Condition,
  ConflictRecord,
  DeviceAction,
  DeviceState,
  ExecutionStep,
  LabState,
  Rule,
  RuleTrace,
  RunReport
} from './Types';

export function cloneCondition(cond: Condition): Condition {
  return { metric: cond.metric, op: cond.op, value: cond.value };
}

export function cloneAction(action: DeviceAction): DeviceAction {
  return { device: action.device, on: action.on, level: action.level };
}

export function cloneDevice(device: DeviceState): DeviceState {
  return { kind: device.kind, on: device.on, level: device.level };
}

export function cloneRule(rule: Rule): Rule {
  const conditions: Condition[] = [];
  for (let i = 0; i < rule.conditions.length; i++) {
    conditions.push(cloneCondition(rule.conditions[i]));
  }
  const actions: DeviceAction[] = [];
  for (let i = 0; i < rule.actions.length; i++) {
    actions.push(cloneAction(rule.actions[i]));
  }
  return {
    id: rule.id,
    name: rule.name,
    enabled: rule.enabled,
    priority: rule.priority,
    matchMode: rule.matchMode,
    conditions: conditions,
    actions: actions
  };
}

export function cloneTrace(trace: RuleTrace): RuleTrace {
  return {
    ruleId: trace.ruleId,
    ruleName: trace.ruleName,
    priority: trace.priority,
    enabled: trace.enabled,
    matched: trace.matched,
    conditionText: trace.conditionText,
    outcome: trace.outcome,
    outcomeText: trace.outcomeText
  };
}

export function cloneStep(step: ExecutionStep): ExecutionStep {
  return {
    index: step.index,
    ruleId: step.ruleId,
    ruleName: step.ruleName,
    priority: step.priority,
    device: step.device,
    deviceName: step.deviceName,
    beforeText: step.beforeText,
    afterText: step.afterText,
    changed: step.changed
  };
}

export function cloneConflict(conflict: ConflictRecord): ConflictRecord {
  return {
    device: conflict.device,
    deviceName: conflict.deviceName,
    winnerRuleId: conflict.winnerRuleId,
    winnerRuleName: conflict.winnerRuleName,
    winnerPriority: conflict.winnerPriority,
    winnerActionText: conflict.winnerActionText,
    loserRuleId: conflict.loserRuleId,
    loserRuleName: conflict.loserRuleName,
    loserPriority: conflict.loserPriority,
    loserActionText: conflict.loserActionText,
    reason: conflict.reason
  };
}

export function cloneReport(report: RunReport): RunReport {
  const traces: RuleTrace[] = [];
  for (let i = 0; i < report.ruleTraces.length; i++) {
    traces.push(cloneTrace(report.ruleTraces[i]));
  }
  const steps: ExecutionStep[] = [];
  for (let i = 0; i < report.steps.length; i++) {
    steps.push(cloneStep(report.steps[i]));
  }
  const conflicts: ConflictRecord[] = [];
  for (let i = 0; i < report.conflicts.length; i++) {
    conflicts.push(cloneConflict(report.conflicts[i]));
  }
  return {
    id: report.id,
    at: report.at,
    trigger: report.trigger,
    scenarioId: report.scenarioId,
    scenarioName: report.scenarioName,
    environment: {
      temperatureC: report.environment.temperatureC,
      humidityPct: report.environment.humidityPct,
      illuminanceLux: report.environment.illuminanceLux,
      pm25: report.environment.pm25
    },
    ruleTraces: traces,
    steps: steps,
    conflicts: conflicts,
    matchedCount: report.matchedCount,
    appliedCount: report.appliedCount,
    changes: report.changes,
    summary: report.summary
  };
}

export function cloneState(state: LabState): LabState {
  const devices: DeviceState[] = [];
  for (let i = 0; i < state.devices.length; i++) {
    devices.push(cloneDevice(state.devices[i]));
  }
  const rules: Rule[] = [];
  for (let i = 0; i < state.rules.length; i++) {
    rules.push(cloneRule(state.rules[i]));
  }
  const logs: RunReport[] = [];
  for (let i = 0; i < state.logs.length; i++) {
    logs.push(cloneReport(state.logs[i]));
  }
  return {
    schemaVersion: state.schemaVersion,
    environment: {
      temperatureC: state.environment.temperatureC,
      humidityPct: state.environment.humidityPct,
      illuminanceLux: state.environment.illuminanceLux,
      pm25: state.environment.pm25
    },
    devices: devices,
    rules: rules,
    logs: logs,
    totalRuns: state.totalRuns,
    lastScenarioId: state.lastScenarioId,
    lastSavedAt: state.lastSavedAt
  };
}

export function findRule(rules: Rule[], id: string): Rule | null {
  for (let i = 0; i < rules.length; i++) {
    if (rules[i].id === id) {
      return rules[i];
    }
  }
  return null;
}
