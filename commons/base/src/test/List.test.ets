import billConstantsTest from './BillConstants.test';
import billStatUtilTest from './BillStatUtil.test';
import categoryModelTest from './CategoryModel.test';
import dateUtilTest from './DateUtil.test';
import moneyUtilTest from './MoneyUtil.test';
import tapGuardTest from './TapGuard.test';

export default function testsuite() {
  dateUtilTest();
  moneyUtilTest();
  categoryModelTest();
  billStatUtilTest();
  billConstantsTest();
  tapGuardTest();
}
