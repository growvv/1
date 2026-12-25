import ruleEngineTest from './RuleEngine.test';
import boundaryTest from './Boundary.test';
import validationTest from './Validation.test';
import persistenceTest from './Persistence.test';

export default function testsuite() {
  ruleEngineTest();
  boundaryTest();
  validationTest();
  persistenceTest();
}
