import { describe, it, expect } from '@ohos/hypium';
import { CompareOp, DeviceKind, EnvironmentState, Rule } from '../../../main/ets/model/Types';
import { createDefaultRules } from '../../../main/ets/model/Defaults';
import { compareValue, isRuleMatched } from '../../../main/ets/model/RuleEngine';
import { normalizeEnvironment } from '../../../main/ets/model/Validation';

function env(temperatureC: number, humidityPct: number, illuminanceLux: number, pm25: number): EnvironmentState {
  return {
    temperatureC: temperatureC,
    humidityPct: humidityPct,
    illuminanceLux: illuminanceLux,
    pm25: pm25
  };
}

export default function boundaryTest() {
  describe('RuleEngineBoundary', () => {
    it('boundary_temperature_gte_30_is_inclusive', 0, () => {
      const r01: Rule = createDefaultRules()[0];
      expect(isRuleMatched(r01, env(30.0, 20, 320, 0))).assertTrue();
      expect(isRuleMatched(r01, env(29.5, 20, 320, 0))).assertEqual(false);
      expect(isRuleMatched(r01, env(38.0, 20, 320, 0))).assertTrue();
    });

    it('boundary_r06_needs_both_conditions_at_their_edges', 0, () => {
      const r06: Rule = createDefaultRules()[5];
      expect(isRuleMatched(r06, env(28.0, 70, 0, 0))).assertTrue();
      expect(isRuleMatched(r06, env(27.5, 70, 0, 0))).assertEqual(false);
      expect(isRuleMatched(r06, env(28.0, 69, 0, 0))).assertEqual(false);
      expect(isRuleMatched(r06, env(28.0, 69.9, 0, 0))).assertEqual(false);
    });

    it('boundary_illuminance_edges_for_light_rules', 0, () => {
      const r04: Rule = createDefaultRules()[3];
      const r05: Rule = createDefaultRules()[4];
      expect(isRuleMatched(r04, env(25.0, 20, 50, 0))).assertTrue();
      expect(isRuleMatched(r04, env(25.0, 20, 51, 0))).assertEqual(false);
      expect(isRuleMatched(r05, env(25.0, 20, 10, 0))).assertTrue();
      expect(isRuleMatched(r05, env(25.0, 20, 11, 0))).assertEqual(false);
      expect(isRuleMatched(r04, env(25.0, 20, 10, 0))).assertTrue();
      expect(isRuleMatched(r04, env(25.0, 20, 0, 0))).assertTrue();
      expect(isRuleMatched(r05, env(25.0, 20, 0, 0))).assertTrue();
    });

    it('boundary_pm25_75_triggers_purifier', 0, () => {
      const r02: Rule = createDefaultRules()[1];
      expect(isRuleMatched(r02, env(25.0, 20, 320, 75))).assertTrue();
      expect(isRuleMatched(r02, env(25.0, 20, 320, 74))).assertEqual(false);
    });

    it('boundary_compare_operators_respect_equality', 0, () => {
      expect(compareValue(30, CompareOp.GTE, 30)).assertTrue();
      expect(compareValue(30, CompareOp.GT, 30)).assertEqual(false);
      expect(compareValue(30, CompareOp.LTE, 30)).assertTrue();
      expect(compareValue(30, CompareOp.LT, 30)).assertEqual(false);
      expect(compareValue(29.99, CompareOp.GTE, 30)).assertEqual(false);
      expect(compareValue(30.01, CompareOp.GT, 30)).assertTrue();
    });

    it('boundary_normalize_clamps_upper_limits', 0, () => {
      const result: EnvironmentState = normalizeEnvironment(env(99, 999, 99999, 999));
      expect(result.temperatureC).assertEqual(38);
      expect(result.humidityPct).assertEqual(90);
      expect(result.illuminanceLux).assertEqual(1000);
      expect(result.pm25).assertEqual(200);
    });

    it('boundary_normalize_clamps_lower_limits', 0, () => {
      const result: EnvironmentState = normalizeEnvironment(env(-5, 0, -1, -9));
      expect(result.temperatureC).assertEqual(16);
      expect(result.humidityPct).assertEqual(20);
      expect(result.illuminanceLux).assertEqual(0);
      expect(result.pm25).assertEqual(0);
    });

    it('boundary_normalize_rounds_to_slider_step', 0, () => {
      const result: EnvironmentState = normalizeEnvironment(env(26.3, 55.6, 324, 42.9));
      expect(result.temperatureC).assertEqual(26.5);
      expect(result.humidityPct).assertEqual(56);
      expect(result.illuminanceLux).assertEqual(320);
      expect(result.pm25).assertEqual(43);
      const second: EnvironmentState = normalizeEnvironment(env(26.2, 55.4, 326, 42.1));
      expect(second.temperatureC).assertEqual(26.0);
      expect(second.humidityPct).assertEqual(55);
      expect(second.illuminanceLux).assertEqual(330);
      expect(second.pm25).assertEqual(42);
    });

    it('boundary_normalize_keeps_exact_bounds', 0, () => {
      const low: EnvironmentState = normalizeEnvironment(env(16, 20, 0, 0));
      expect(low.temperatureC).assertEqual(16);
      expect(low.humidityPct).assertEqual(20);
      expect(low.illuminanceLux).assertEqual(0);
      expect(low.pm25).assertEqual(0);
      const high: EnvironmentState = normalizeEnvironment(env(38, 90, 1000, 200));
      expect(high.temperatureC).assertEqual(38);
      expect(high.humidityPct).assertEqual(90);
      expect(high.illuminanceLux).assertEqual(1000);
      expect(high.pm25).assertEqual(200);
    });

    it('boundary_winter_scenario_exact_soft_light_threshold', 0, () => {
      const r04: Rule = createDefaultRules()[3];
      // 冬夜场景光照 20 lx：在 ≤50 内但在 ≤10 之外，因此只有 R04 命中。
      expect(isRuleMatched(r04, env(16.0, 38, 20, 18))).assertTrue();
      const r05: Rule = createDefaultRules()[4];
      expect(isRuleMatched(r05, env(16.0, 38, 20, 18))).assertEqual(false);
      expect(DeviceKind.LIGHT).assertEqual('light');
    });
  });
}
