import {
  CompareOp,
  Condition,
  ConflictRecord,
  DeviceAction,
  DeviceKind,
  DeviceState,
  EngineOutcome,
  EnvironmentState,
  ExecutionStep,
  MatchMode,
  Rule,
  RuleTrace,
  RunContext,
  RunReport,
  TraceOutcome
} from './Types';
import {
  actionText,
  cloneEnvironment,
  conditionTraceText,
  deviceMeta,
  deviceStateText,
  metricValue
} from './Metadata';

interface Candidate {
  rule: Rule;
  action: DeviceAction;
}

/** 单个阈值比较；四种运算均包含常规数学语义，其中 ≥、≤ 含边界。 */
export function compareValue(actual: number, op: CompareOp, threshold: number): boolean {
  switch (op) {
    case CompareOp.GTE:
      return actual >= threshold;
    case CompareOp.GT:
      return actual > threshold;
    case CompareOp.LTE:
      return actual <= threshold;
    case CompareOp.LT:
      return actual < threshold;
    default:
      return false;
  }
}

export function evaluateCondition(cond: Condition, env: EnvironmentState): boolean {
  return compareValue(metricValue(env, cond.metric), cond.op, cond.value);
}

/** 一条规则的启用状态与条件组合是否命中；空条件视为不命中。 */
export function isRuleMatched(rule: Rule, env: EnvironmentState): boolean {
  if (rule.conditions.length === 0) {
    return false;
  }
  let passed: number = 0;
  for (let i = 0; i < rule.conditions.length; i++) {
    if (evaluateCondition(rule.conditions[i], env)) {
      passed++;
    }
  }
  if (rule.matchMode === MatchMode.ANY) {
    return passed > 0;
  }
  return passed === rule.conditions.length;
}

/** 执行顺序与裁决顺序：优先级降序，其次规则编号升序。返回新数组，不改入参。 */
export function sortRules(rules: Rule[]): Rule[] {
  const ordered: Rule[] = [];
  for (let i = 0; i < rules.length; i++) {
    ordered.push(rules[i]);
  }
  ordered.sort((a: Rule, b: Rule): number => {
    if (a.priority !== b.priority) {
      return b.priority - a.priority;
    }
    if (a.id < b.id) {
      return -1;
    }
    if (a.id > b.id) {
      return 1;
    }
    return 0;
  });
  return ordered;
}

function sameAction(a: DeviceAction, b: DeviceAction): boolean {
  return a.on === b.on && a.level === b.level;
}

function findDeviceIndex(devices: DeviceState[], kind: DeviceKind): number {
  for (let i = 0; i < devices.length; i++) {
    if (devices[i].kind === kind) {
      return i;
    }
  }
  return -1;
}

function buildConditionText(rule: Rule, env: EnvironmentState): string {
  let text: string = '';
  for (let i = 0; i < rule.conditions.length; i++) {
    if (i > 0) {
      text += rule.matchMode === MatchMode.ANY ? '  /  ' : '  ·  ';
    }
    const cond: Condition = rule.conditions[i];
    text += conditionTraceText(cond, env, evaluateCondition(cond, env));
  }
  return text;
}

/**
 * 宿光联动实验室的核心规则引擎。
 *
 * 纯函数：不修改传入的设备、规则或环境；返回一份新的设备数组与一份完整可持久化的 RunReport。
 * 1) 按优先级降序、规则编号升序对规则排序；
 * 2) 对启用规则求值条件，把命中规则的每个动作放入候选列表；
 * 3) 每台设备只取候选列表中排列最靠前的动作作为胜出动作；
 * 4) 落败且取值不同的动作写入 conflicts 与覆盖说明；
 * 5) 胜出动作按同一顺序执行并生成编号连续的 steps。
 */
export function runEngine(
  devices: DeviceState[],
  rules: Rule[],
  env: EnvironmentState,
  ctx: RunContext
): EngineOutcome {
  const working: DeviceState[] = [];
  for (let i = 0; i < devices.length; i++) {
    working.push({ kind: devices[i].kind, on: devices[i].on, level: devices[i].level });
  }

  const ordered: Rule[] = sortRules(rules);
  const traces: RuleTrace[] = [];
  const candidates: Candidate[] = [];

  for (let r = 0; r < ordered.length; r++) {
    const rule: Rule = ordered[r];
    if (!rule.enabled) {
      traces.push({
        ruleId: rule.id,
        ruleName: rule.name,
        priority: rule.priority,
        enabled: false,
        matched: false,
        conditionText: '规则已停用',
        outcome: TraceOutcome.DISABLED,
        outcomeText: '已停用，不参与本次演练'
      });
      continue;
    }

    let passed: number = 0;
    for (let c = 0; c < rule.conditions.length; c++) {
      if (evaluateCondition(rule.conditions[c], env)) {
        passed++;
      }
    }
    const matched: boolean = rule.conditions.length > 0 &&
      (rule.matchMode === MatchMode.ANY ? passed > 0 : passed === rule.conditions.length);
    const conditionText: string = buildConditionText(rule, env);
    if (!matched) {
      traces.push({
        ruleId: rule.id,
        ruleName: rule.name,
        priority: rule.priority,
        enabled: true,
        matched: false,
        conditionText: conditionText,
        outcome: TraceOutcome.NOT_MATCHED,
        outcomeText: '条件未满足'
      });
      continue;
    }
    traces.push({
      ruleId: rule.id,
      ruleName: rule.name,
      priority: rule.priority,
      enabled: true,
      matched: true,
      conditionText: conditionText,
      outcome: TraceOutcome.APPLIED,
      outcomeText: ''
    });
    for (let a = 0; a < rule.actions.length; a++) {
      candidates.push({ rule: rule, action: rule.actions[a] });
    }
  }

  // 每台设备的胜出候选 = 候选列表中最早的（优先级最高 / 同优先级编号最小）动作。
  const winners: Map<string, Candidate> = new Map();
  for (let i = 0; i < candidates.length; i++) {
    const candidate: Candidate = candidates[i];
    const key: string = candidate.action.device;
    if (!winners.has(key)) {
      winners.set(key, candidate);
    }
  }

  const conflicts: ConflictRecord[] = [];
  const conflictCountByRule: Map<string, number> = new Map();
  const firstConflictByRule: Map<string, ConflictRecord> = new Map();
  for (let i = 0; i < candidates.length; i++) {
    const candidate: Candidate = candidates[i];
    const winner: Candidate | undefined = winners.get(candidate.action.device);
    if (winner === undefined || winner.rule.id === candidate.rule.id) {
      continue;
    }
    if (sameAction(winner.action, candidate.action)) {
      continue;
    }
    const meta = deviceMeta(candidate.action.device);
    const reason: string = winner.rule.priority > candidate.rule.priority
      ? '优先级 ' + winner.rule.priority.toString() + ' > ' + candidate.rule.priority.toString() + '，高优先级规则胜出'
      : '同优先级，规则编号 ' + winner.rule.id + ' 小于 ' + candidate.rule.id + '，编号小者先执行';
    const conflict: ConflictRecord = {
      device: candidate.action.device,
      deviceName: meta.name,
      winnerRuleId: winner.rule.id,
      winnerRuleName: winner.rule.name,
      winnerPriority: winner.rule.priority,
      winnerActionText: actionText(winner.action),
      loserRuleId: candidate.rule.id,
      loserRuleName: candidate.rule.name,
      loserPriority: candidate.rule.priority,
      loserActionText: actionText(candidate.action),
      reason: reason
    };
    conflicts.push(conflict);
    const prev: number | undefined = conflictCountByRule.get(candidate.rule.id);
    conflictCountByRule.set(candidate.rule.id, prev === undefined ? 1 : prev + 1);
    if (!firstConflictByRule.has(candidate.rule.id)) {
      firstConflictByRule.set(candidate.rule.id, conflict);
    }
  }

  // 胜出动作按候选顺序（优先级降序 → 编号升序 → 规则内动作顺序）执行。
  const steps: ExecutionStep[] = [];
  for (let i = 0; i < candidates.length; i++) {
    const candidate: Candidate = candidates[i];
    const winner: Candidate | undefined = winners.get(candidate.action.device);
    if (winner === undefined || winner.rule.id !== candidate.rule.id) {
      continue;
    }
    const index: number = findDeviceIndex(working, candidate.action.device);
    if (index < 0) {
      continue;
    }
    const before: DeviceState = working[index];
    const beforeText: string = deviceStateText(before.kind, before.on, before.level);
    const afterText: string = deviceStateText(candidate.action.device, candidate.action.on, candidate.action.level);
    const changed: boolean = before.on !== candidate.action.on || before.level !== candidate.action.level;
    if (changed) {
      working[index] = {
        kind: before.kind,
        on: candidate.action.on,
        level: candidate.action.level
      };
    }
    steps.push({
      index: steps.length + 1,
      ruleId: candidate.rule.id,
      ruleName: candidate.rule.name,
      priority: candidate.rule.priority,
      device: candidate.action.device,
      deviceName: deviceMeta(candidate.action.device).name,
      beforeText: beforeText,
      afterText: afterText,
      changed: changed
    });
  }

  let matchedCount: number = 0;
  let appliedCount: number = 0;
  let changes: number = 0;
  for (let s = 0; s < steps.length; s++) {
    if (steps[s].changed) {
      changes++;
    }
  }
  for (let t = 0; t < traces.length; t++) {
    const trace: RuleTrace = traces[t];
    if (!trace.matched) {
      continue;
    }
    matchedCount++;
    let winActions: number = 0;
    for (let s = 0; s < steps.length; s++) {
      if (steps[s].ruleId === trace.ruleId) {
        winActions++;
      }
    }
    const conflictCount: number = conflictCountByRule.get(trace.ruleId) === undefined
      ? 0 : conflictCountByRule.get(trace.ruleId) as number;
    if (winActions > 0) {
      trace.outcome = TraceOutcome.APPLIED;
      trace.outcomeText = winActions.toString() + ' 个动作生效' +
        (conflictCount > 0 ? '，' + conflictCount.toString() + ' 个动作被覆盖' : '');
      appliedCount++;
    } else if (conflictCount > 0) {
      trace.outcome = TraceOutcome.OVERRIDDEN;
      const cf: ConflictRecord | undefined = firstConflictByRule.get(trace.ruleId);
      if (cf !== undefined) {
        trace.outcomeText = '被 ' + cf.winnerRuleId + ' ' + cf.winnerRuleName + '（P' +
          cf.winnerPriority.toString() + '）覆盖，本次不下发';
      } else {
        trace.outcomeText = '被高优先级或小编号规则覆盖，本次不下发';
      }
    } else {
      trace.outcome = TraceOutcome.REDUNDANT;
      trace.outcomeText = '候选动作与胜出动作相同，已去重';
    }
  }

  let summary: string = '';
  if (matchedCount === 0) {
    summary = '本次没有规则命中，设备保持原状';
  } else {
    summary = '命中 ' + matchedCount.toString() + ' 条 · 生效 ' + appliedCount.toString() +
      ' 条 · 冲突 ' + conflicts.length.toString() + ' 处 · 变更 ' + changes.toString() + ' 项';
  }

  const report: RunReport = {
    id: ctx.runId,
    at: ctx.at,
    trigger: ctx.trigger,
    scenarioId: ctx.scenarioId,
    scenarioName: ctx.scenarioName,
    environment: cloneEnvironment(env),
    ruleTraces: traces,
    steps: steps,
    conflicts: conflicts,
    matchedCount: matchedCount,
    appliedCount: appliedCount,
    changes: changes,
    summary: summary
  };
  return { devices: working, report: report };
}
