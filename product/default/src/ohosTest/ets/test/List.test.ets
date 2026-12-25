import baseUtilsTest from './BaseUtils.test';
import billFlowTest from './BillFlow.test';
import billTableTest from './BillTable.test';

// 界面流程会启动应用，放在数据层和工具类测试之后。
export default function testsuite() {
  billTableTest();
  baseUtilsTest();
  billFlowTest();
}
