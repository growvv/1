import { describe, it, expect } from '@ohos/hypium';
import {
  CompareOp,
  Condition,
  DeviceAction,
  DeviceKind,
  EnvironmentState,
  MetricKey,
  Rule
} from '../../../main/ets/model/Types';
import { createDefaultRules } from '../../../main/ets/model/Defaults';
import { cloneRule } from '../../../main/ets/model/Clone';
import {
  hasDuplicateRuleName,
  nextRuleId,
  normalizeEnvironment,
  validateRule
} from '../../../main/ets/model/Validation';

function defaultRule(index: number): Rule {
  return cloneRule(createDefaultRules()[index]);
}

export default function validationTest() {
  describe('ValidationExceptions', () => {
    it('valid_default_rules_all_pass', 0, () => {
      const rules: Rule[] = createDefaultRules();
      for (let i = 0; i < rules.length; i++) {
        expect(validateRule(rules[i])).assertEqual('');
      }
    });

    it('invalid_empty_rule_name_rejected', 0, () => {
      const rule: Rule = defaultRule(0);
      rule.name = '   ';
      expect(validateRule(rule)).assertContain('规则名称不能为空');
    });

    it('invalid_too_long_rule_name_rejected', 0, () => {
      const rule: Rule = defaultRule(0);
      rule.name = '123456789012345678901';
      expect(validateRule(rule)).assertContain('不能超过 20');
    });

    it('invalid_priority_out_of_range_or_fraction_rejected', 0, () => {
      const zero: Rule = defaultRule(0);
      zero.priority = 0;
      expect(validateRule(zero)).assertContain('优先级必须是 1～10 的整数');
      const eleven: Rule = defaultRule(0);
      eleven.priority = 11;
      expect(validateRule(eleven)).assertContain('优先级必须是 1～10 的整数');
      const fraction: Rule = defaultRule(0);
      fraction.priority = 5.5;
      expect(validateRule(fraction)).assertContain('优先级必须是 1～10 的整数');
    });

    it('boundary_priority_1_and_10_are_valid', 0, () => {
      const one: Rule = defaultRule(0);
      one.priority = 1;
      expect(validateRule(one)).assertEqual('');
      const ten: Rule = defaultRule(0);
      ten.priority = 10;
      expect(validateRule(ten)).assertEqual('');
    });

    it('invalid_condition_threshold_out_of_metric_range_rejected', 0, () => {
      const high: Rule = defaultRule(0);
      high.conditions[0].value = 50;
      expect(validateRule(high)).assertContain('温度阈值需在');
      const low: Rule = defaultRule(0);
      low.conditions[0].value = 15;
      expect(validateRule(low)).assertContain('温度阈值需在');
    });

    it('invalid_action_level_out_of_device_range_rejected', 0, () => {
      const ac: Rule = defaultRule(0);
      ac.actions[0].level = 31;
      expect(validateRule(ac)).assertContain('空调档位需在');
      const light: Rule = defaultRule(3);
      light.actions[0].level = 25;
      expect(validateRule(light)).assertContain('智能灯档位需在');
    });

    it('invalid_duplicate_device_actions_rejected', 0, () => {
      const rule: Rule = defaultRule(0);
      const second: DeviceAction = { device: DeviceKind.AC, on: false, level: 26 };
      rule.actions.push(second);
      expect(validateRule(rule)).assertContain('同一规则不能对同一设备重复设置动作');
    });

    it('invalid_empty_conditions_rejected', 0, () => {
      const rule: Rule = defaultRule(0);
      rule.conditions = [];
      expect(validateRule(rule)).assertContain('至少需要 1 个条件');
    });

    it('invalid_more_than_two_conditions_rejected', 0, () => {
      const rule: Rule = defaultRule(0);
      const c2: Condition = { metric: MetricKey.HUMIDITY, op: CompareOp.GTE, value: 40 };
      const c3: Condition = { metric: MetricKey.PM25, op: CompareOp.LTE, value: 100 };
      rule.conditions.push(c2);
      rule.conditions.push(c3);
      expect(validateRule(rule)).assertContain('最多支持 2 个条件');
    });

    it('invalid_missing_actions_rejected', 0, () => {
      const rule: Rule = defaultRule(0);
      rule.actions = [];
      expect(validateRule(rule)).assertContain('至少需要 1 个设备动作');
    });

    it('invalid_duplicate_rule_name_detected_except_self', 0, () => {
      const rules: Rule[] = createDefaultRules();
      expect(hasDuplicateRuleName(rules, '高温制冷', 'R02')).assertTrue();
      expect(hasDuplicateRuleName(rules, '高温制冷', 'R01')).assertEqual(false);
      expect(hasDuplicateRuleName(rules, '一个全新的名字', '')).assertEqual(false);
    });

    it('next_rule_id_handles_empty_default_and_gaps', 0, () => {
      expect(nextRuleId([])).assertEqual('R01');
      expect(nextRuleId(createDefaultRules())).assertEqual('R07');
      const rules: Rule[] = createDefaultRules();
      const extra: Rule = cloneRule(rules[0]);
      extra.id = 'R10';
      rules.push(extra);
      expect(nextRuleId(rules)).assertEqual('R11');
    });

    it('invalid_non_finite_environment_falls_back_to_lower_bound', 0, () => {
      const bad: EnvironmentState = {
        temperatureC: Number.NaN,
        humidityPct: Number.POSITIVE_INFINITY,
        illuminanceLux: Number.NEGATIVE_INFINITY,
        pm25: Number.NaN
      };
      const result: EnvironmentState = normalizeEnvironment(bad);
      expect(result.temperatureC).assertEqual(16);
      expect(result.humidityPct).assertEqual(20);
      expect(result.illuminanceLux).assertEqual(0);
      expect(result.pm25).assertEqual(0);
    });
  });
}
