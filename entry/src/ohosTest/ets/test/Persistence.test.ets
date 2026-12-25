import { describe, it, expect } from '@ohos/hypium';
import { DeviceKind, LabState, RunContext, RunReport } from '../../../main/ets/model/Types';
import { createDefaultEnvironment, createDefaultRules, createDefaultState } from '../../../main/ets/model/Defaults';
import { runEngine } from '../../../main/ets/model/RuleEngine';
import { SCENARIOS } from '../../../main/ets/model/Metadata';
import {
  decodeReport,
  decodeState,
  encodeBaseSnapshot,
  encodeReport,
  encodeState,
  utf8ByteLength
} from '../../../main/ets/model/Codec';

function sampleReport(): RunReport {
  const ctx: RunContext = {
    runId: 'RUN-0001',
    at: 1798197000000,
    trigger: '单元测试',
    scenarioId: SCENARIOS[0].id,
    scenarioName: SCENARIOS[0].name
  };
  const outcome = runEngine(createDefaultState().devices, createDefaultRules(), SCENARIOS[0].environment, ctx);
  return outcome.report;
}

export default function persistenceTest() {
  describe('PersistenceCodec', () => {
    it('codec_state_roundtrip_keeps_rules_devices_and_report', 0, () => {
      const state: LabState = createDefaultState();
      const report: RunReport = sampleReport();
      state.logs.push(report);
      state.totalRuns = 1;
      state.lastSavedAt = 1798197000123;
      const raw: string = encodeState(state);
      const decoded: LabState | null = decodeState(raw);
      expect(decoded !== null).assertTrue();
      if (decoded !== null) {
        expect(decoded.rules.length).assertEqual(6);
        expect(decoded.rules[0].name).assertEqual('高温制冷');
        expect(decoded.devices.length).assertEqual(4);
        expect(decoded.totalRuns).assertEqual(1);
        expect(decoded.logs.length).assertEqual(1);
        expect(decoded.logs[0].id).assertEqual('RUN-0001');
        expect(decoded.logs[0].conflicts.length).assertEqual(1);
        expect(decoded.lastSavedAt).assertEqual(1798197000123);
      }
    });

    it('codec_report_roundtrip_keeps_steps_conflicts_and_traces', 0, () => {
      const report: RunReport = sampleReport();
      const raw: string = encodeReport(report);
      const decoded: RunReport | null = decodeReport(raw);
      expect(decoded !== null).assertTrue();
      if (decoded !== null) {
        expect(decoded.id).assertEqual('RUN-0001');
        expect(decoded.matchedCount).assertEqual(5);
        expect(decoded.appliedCount).assertEqual(4);
        expect(decoded.conflicts.length).assertEqual(1);
        expect(decoded.conflicts[0].winnerRuleId).assertEqual('R05');
        expect(decoded.steps.length).assertEqual(4);
        expect(decoded.steps[3].device).assertEqual(DeviceKind.FAN);
        expect(decoded.ruleTraces.length).assertEqual(6);
        expect(decoded.summary).assertContain('冲突 1 处');
      }
    });

    it('codec_rejects_corrupt_json_and_empty_input', 0, () => {
      expect(decodeState('')).assertEqual(null);
      expect(decodeState('{not-json')).assertEqual(null);
      expect(decodeState('{}')).assertEqual(null);
      expect(decodeState('null')).assertEqual(null);
      expect(decodeReport('')).assertEqual(null);
      expect(decodeReport('{not-json')).assertEqual(null);
      expect(decodeReport('{"id":""}')).assertEqual(null);
    });

    it('codec_rejects_unsupported_schema_version', 0, () => {
      const state: LabState = createDefaultState();
      state.schemaVersion = 2;
      const decoded: LabState | null = decodeState(encodeState(state));
      expect(decoded).assertEqual(null);
    });

    it('codec_rejects_state_with_invalid_rule', 0, () => {
      const state: LabState = createDefaultState();
      state.rules[0].priority = 99;
      expect(decodeState(encodeState(state))).assertEqual(null);
    });

    it('codec_rejects_invalid_environment_values', 0, () => {
      const state: LabState = createDefaultState();
      state.environment.temperatureC = 99;
      expect(decodeState(encodeState(state))).assertEqual(null);
      const state2: LabState = createDefaultState();
      state2.environment.humidityPct = 0;
      expect(decodeState(encodeState(state2))).assertEqual(null);
    });

    it('base_snapshot_excludes_logs_and_keeps_counters', 0, () => {
      const state: LabState = createDefaultState();
      state.logs.push(sampleReport());
      state.totalRuns = 1;
      state.lastSavedAt = 1798197000999;
      const raw: string = encodeBaseSnapshot(state);
      const decoded: LabState | null = decodeState(raw);
      expect(decoded !== null).assertTrue();
      if (decoded !== null) {
        expect(decoded.logs.length).assertEqual(0);
        expect(decoded.totalRuns).assertEqual(1);
        expect(decoded.rules.length).assertEqual(6);
        expect(decoded.lastSavedAt).assertEqual(1798197000999);
      }
    });

    it('base_snapshot_stays_under_preferences_value_budget', 0, () => {
      const baseRaw: string = encodeBaseSnapshot(createDefaultState());
      const bytes: number = utf8ByteLength(baseRaw);
      expect(bytes > 0).assertTrue();
      expect(bytes < 8000).assertTrue();
      // 自定义环境与默认规则是最大的 6 条规则情形。
      const state: LabState = createDefaultState();
      state.environment = createDefaultEnvironment();
      expect(utf8ByteLength(encodeBaseSnapshot(state))).assertEqual(bytes);
    });

    it('scenario_reports_fit_one_preferences_value', 0, () => {
      for (let i = 0; i < SCENARIOS.length; i++) {
        const ctx: RunContext = {
          runId: 'RUN-' + (i + 1).toString(),
          at: 1798197000000 + i,
          trigger: '场景演练',
          scenarioId: SCENARIOS[i].id,
          scenarioName: SCENARIOS[i].name
        };
        const outcome = runEngine(createDefaultState().devices, createDefaultRules(), SCENARIOS[i].environment, ctx);
        const bytes: number = utf8ByteLength(encodeReport(outcome.report));
        expect(bytes < 8000).assertTrue();
      }
    });

    it('utf8_byte_length_counts_chinese_and_ascii', 0, () => {
      expect(utf8ByteLength('abc')).assertEqual(3);
      expect(utf8ByteLength('中')).assertEqual(3);
      expect(utf8ByteLength('A中')).assertEqual(4);
      expect(utf8ByteLength('')).assertEqual(0);
    });
  });
}
