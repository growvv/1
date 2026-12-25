import { describe, it, expect } from '@ohos/hypium';
import {
  CompareOp,
  Condition,
  DeviceAction,
  DeviceKind,
  DeviceState,
  EnvironmentState,
  MatchMode,
  MetricKey,
  Rule,
  RuleTrace,
  RunContext,
  RunReport,
  Scenario,
  TraceOutcome
} from '../../../main/ets/model/Types';
import { createDefaultDevices, createDefaultEnvironment, createDefaultRules } from '../../../main/ets/model/Defaults';
import { runEngine, sortRules } from '../../../main/ets/model/RuleEngine';
import { SCENARIOS } from '../../../main/ets/model/Metadata';

function env(temperatureC: number, humidityPct: number, illuminanceLux: number, pm25: number): EnvironmentState {
  return {
    temperatureC: temperatureC,
    humidityPct: humidityPct,
    illuminanceLux: illuminanceLux,
    pm25: pm25
  };
}

function ctx(id: string): RunContext {
  return {
    runId: id,
    at: 1798197000000,
    trigger: '单元测试',
    scenarioId: '',
    scenarioName: '测试环境'
  };
}

function deviceByKind(devices: DeviceState[], kind: DeviceKind): DeviceState {
  for (let i = 0; i < devices.length; i++) {
    if (devices[i].kind === kind) {
      return devices[i];
    }
  }
  return devices[0];
}

function traceById(report: RunReport, ruleId: string): RuleTrace {
  for (let i = 0; i < report.ruleTraces.length; i++) {
    if (report.ruleTraces[i].ruleId === ruleId) {
      return report.ruleTraces[i];
    }
  }
  return report.ruleTraces[0];
}

function lightingRule(id: string, priority: number, level: number): Rule {
  const cond: Condition = { metric: MetricKey.TEMPERATURE, op: CompareOp.GTE, value: 20 };
  const action: DeviceAction = { device: DeviceKind.LIGHT, on: true, level: level };
  return {
    id: id,
    name: '同设备规则_' + id,
    enabled: true,
    priority: priority,
    matchMode: MatchMode.ALL,
    conditions: [cond],
    actions: [action]
  };
}

export default function ruleEngineTest() {
  describe('RuleEngineNormal', () => {
    it('normal_high_temperature_cools_at_30', 0, () => {
      const outcome = runEngine(createDefaultDevices(), createDefaultRules(), env(30.0, 20, 320, 0), ctx('RUN-T01'));
      const ac = deviceByKind(outcome.devices, DeviceKind.AC);
      expect(ac.on).assertTrue();
      expect(ac.level).assertEqual(24);
      expect(outcome.report.matchedCount).assertEqual(1);
      expect(outcome.report.appliedCount).assertEqual(1);
      expect(outcome.report.conflicts.length).assertEqual(0);
      expect(outcome.report.steps.length).assertEqual(1);
      expect(outcome.report.steps[0].ruleId).assertEqual('R01');
    });

    it('normal_summer_night_scenario_conflict_and_order', 0, () => {
      const night: Scenario = SCENARIOS[0];
      const outcome = runEngine(createDefaultDevices(), createDefaultRules(), night.environment, ctx('RUN-T02'));
      const report: RunReport = outcome.report;
      expect(deviceByKind(outcome.devices, DeviceKind.AC).on).assertTrue();
      expect(deviceByKind(outcome.devices, DeviceKind.AC).level).assertEqual(24);
      expect(deviceByKind(outcome.devices, DeviceKind.LIGHT).on).assertTrue();
      expect(deviceByKind(outcome.devices, DeviceKind.LIGHT).level).assertEqual(10);
      expect(deviceByKind(outcome.devices, DeviceKind.PURIFIER).on).assertTrue();
      expect(deviceByKind(outcome.devices, DeviceKind.PURIFIER).level).assertEqual(3);
      expect(deviceByKind(outcome.devices, DeviceKind.FAN).on).assertTrue();
      expect(deviceByKind(outcome.devices, DeviceKind.FAN).level).assertEqual(2);
      expect(report.matchedCount).assertEqual(5);
      expect(report.appliedCount).assertEqual(4);
      expect(report.changes).assertEqual(4);
      expect(report.conflicts.length).assertEqual(1);
      expect(report.conflicts[0].winnerRuleId).assertEqual('R05');
      expect(report.conflicts[0].loserRuleId).assertEqual('R04');
      expect(report.steps[0].ruleId).assertEqual('R01');
      expect(report.steps[1].ruleId).assertEqual('R05');
      expect(report.steps[2].ruleId).assertEqual('R02');
      expect(report.steps[3].ruleId).assertEqual('R06');
      expect(traceById(report, 'R04').outcome).assertEqual(TraceOutcome.OVERRIDDEN);
    });

    it('normal_rainy_afternoon_fan_conflict', 0, () => {
      const outcome = runEngine(createDefaultDevices(), createDefaultRules(), env(28.5, 82, 480, 58), ctx('RUN-T03'));
      const report: RunReport = outcome.report;
      expect(report.matchedCount).assertEqual(2);
      expect(report.appliedCount).assertEqual(2);
      expect(report.conflicts.length).assertEqual(1);
      expect(report.conflicts[0].winnerRuleId).assertEqual('R06');
      expect(report.conflicts[0].loserRuleId).assertEqual('R03');
      expect(report.conflicts[0].device).assertEqual(DeviceKind.FAN);
      expect(report.steps.length).assertEqual(2);
      expect(report.steps[0].ruleId).assertEqual('R06');
      expect(report.steps[1].ruleId).assertEqual('R03');
      expect(report.changes).assertEqual(2);
      const ac = deviceByKind(outcome.devices, DeviceKind.AC);
      expect(ac.on).assertTrue();
      expect(ac.level).assertEqual(26);
      const fan = deviceByKind(outcome.devices, DeviceKind.FAN);
      expect(fan.on).assertTrue();
      expect(fan.level).assertEqual(2);
    });

    it('normal_sunny_noon_partial_override_keeps_other_action', 0, () => {
      const sunny: Scenario = SCENARIOS[2];
      const outcome = runEngine(createDefaultDevices(), createDefaultRules(), sunny.environment, ctx('RUN-T04'));
      const report: RunReport = outcome.report;
      expect(report.matchedCount).assertEqual(2);
      expect(report.appliedCount).assertEqual(2);
      expect(report.conflicts.length).assertEqual(1);
      expect(report.conflicts[0].winnerRuleId).assertEqual('R01');
      expect(report.conflicts[0].loserRuleId).assertEqual('R03');
      expect(report.conflicts[0].device).assertEqual(DeviceKind.AC);
      expect(report.steps.length).assertEqual(2);
      expect(report.steps[0].ruleId).assertEqual('R01');
      expect(report.steps[1].ruleId).assertEqual('R03');
      expect(report.changes).assertEqual(1);
      expect(deviceByKind(outcome.devices, DeviceKind.AC).level).assertEqual(24);
      expect(deviceByKind(outcome.devices, DeviceKind.AC).on).assertTrue();
      expect(deviceByKind(outcome.devices, DeviceKind.FAN).on).assertEqual(false);
      const trace03 = traceById(report, 'R03');
      expect(trace03.outcome).assertEqual(TraceOutcome.APPLIED);
      expect(trace03.outcomeText).assertContain('被覆盖');
    });

    it('normal_winter_night_only_soft_light', 0, () => {
      const winter: Scenario = SCENARIOS[3];
      const outcome = runEngine(createDefaultDevices(), createDefaultRules(), winter.environment, ctx('RUN-T05'));
      expect(outcome.report.matchedCount).assertEqual(1);
      expect(outcome.report.appliedCount).assertEqual(1);
      expect(outcome.report.conflicts.length).assertEqual(0);
      expect(outcome.report.changes).assertEqual(1);
      expect(outcome.report.steps[0].ruleId).assertEqual('R04');
      const light = deviceByKind(outcome.devices, DeviceKind.LIGHT);
      expect(light.on).assertTrue();
      expect(light.level).assertEqual(30);
    });

    it('normal_any_mode_accepts_one_of_two_conditions', 0, () => {
      const condA: Condition = { metric: MetricKey.TEMPERATURE, op: CompareOp.GTE, value: 35 };
      const condB: Condition = { metric: MetricKey.HUMIDITY, op: CompareOp.GTE, value: 70 };
      const action: DeviceAction = { device: DeviceKind.FAN, on: true, level: 1 };
      const rule: Rule = {
        id: 'R90',
        name: '任一条件通风',
        enabled: true,
        priority: 5,
        matchMode: MatchMode.ANY,
        conditions: [condA, condB],
        actions: [action]
      };
      const outcome = runEngine(createDefaultDevices(), [rule], env(25.0, 80, 0, 0), ctx('RUN-T06'));
      expect(outcome.report.matchedCount).assertEqual(1);
      expect(deviceByKind(outcome.devices, DeviceKind.FAN).on).assertTrue();
      expect(deviceByKind(outcome.devices, DeviceKind.FAN).level).assertEqual(1);
    });

    it('normal_disabled_rule_is_skipped_and_traced', 0, () => {
      const rules: Rule[] = createDefaultRules();
      rules[0].enabled = false;
      const outcome = runEngine(createDefaultDevices(), rules, env(30.0, 20, 320, 0), ctx('RUN-T07'));
      expect(outcome.report.matchedCount).assertEqual(0);
      expect(outcome.report.steps.length).assertEqual(0);
      expect(deviceByKind(outcome.devices, DeviceKind.AC).on).assertEqual(false);
      const trace = traceById(outcome.report, 'R01');
      expect(trace.outcome).assertEqual(TraceOutcome.DISABLED);
      expect(trace.enabled).assertEqual(false);
    });

    it('normal_equal_priority_smaller_id_wins', 0, () => {
      const rules: Rule[] = [lightingRule('R10', 5, 40), lightingRule('R11', 5, 60)];
      const outcome = runEngine(createDefaultDevices(), rules, env(25.0, 20, 320, 0), ctx('RUN-T08'));
      expect(outcome.report.conflicts.length).assertEqual(1);
      expect(outcome.report.conflicts[0].winnerRuleId).assertEqual('R10');
      expect(outcome.report.conflicts[0].loserRuleId).assertEqual('R11');
      const light = deviceByKind(outcome.devices, DeviceKind.LIGHT);
      expect(light.on).assertTrue();
      expect(light.level).assertEqual(40);
      expect(outcome.report.steps.length).assertEqual(1);
      expect(traceById(outcome.report, 'R11').outcome).assertEqual(TraceOutcome.OVERRIDDEN);
    });

    it('normal_same_action_is_deduplicated_without_conflict', 0, () => {
      const rules: Rule[] = [lightingRule('R20', 5, 40), lightingRule('R21', 3, 40)];
      const outcome = runEngine(createDefaultDevices(), rules, env(25.0, 20, 320, 0), ctx('RUN-T09'));
      expect(outcome.report.conflicts.length).assertEqual(0);
      expect(outcome.report.steps.length).assertEqual(1);
      expect(outcome.report.steps[0].ruleId).assertEqual('R20');
      expect(traceById(outcome.report, 'R21').outcome).assertEqual(TraceOutcome.REDUNDANT);
      expect(deviceByKind(outcome.devices, DeviceKind.LIGHT).level).assertEqual(40);
    });

    it('normal_second_run_is_idempotent', 0, () => {
      const night: Scenario = SCENARIOS[0];
      const first = runEngine(createDefaultDevices(), createDefaultRules(), night.environment, ctx('RUN-T10'));
      const second = runEngine(first.devices, createDefaultRules(), night.environment, ctx('RUN-T11'));
      expect(second.report.matchedCount).assertEqual(5);
      expect(second.report.conflicts.length).assertEqual(1);
      expect(second.report.changes).assertEqual(0);
      expect(JSON.stringify(second.devices)).assertEqual(JSON.stringify(first.devices));
    });

    it('normal_default_environment_matches_none', 0, () => {
      const outcome = runEngine(createDefaultDevices(), createDefaultRules(), createDefaultEnvironment(),
        ctx('RUN-T12'));
      expect(outcome.report.matchedCount).assertEqual(0);
      expect(outcome.report.steps.length).assertEqual(0);
      expect(outcome.report.conflicts.length).assertEqual(0);
      expect(outcome.report.summary).assertContain('没有规则命中');
      expect(JSON.stringify(outcome.devices)).assertEqual(JSON.stringify(createDefaultDevices()));
    });

    it('normal_sort_rules_priority_desc_then_id_asc', 0, () => {
      const ordered: Rule[] = sortRules(createDefaultRules());
      const ids: string[] = [];
      for (let i = 0; i < ordered.length; i++) {
        ids.push(ordered[i].id);
      }
      expect(ids).assertDeepEquals(['R01', 'R05', 'R02', 'R06', 'R03', 'R04']);
    });
  });
}
