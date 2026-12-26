import { describe, expect, it } from '@ohos/hypium';
import { BillConstants } from '../main/ets/constants/BillConstants';

export default function billConstantsTest() {
  describe('BillConstantsTest', () => {
    it('billTypes_equalTheirSegmentIndexes', 0, () => {
      // 统计页和记账页直接用选项下标作为类型，支出为 0，收入为 1。
      expect(BillConstants.TYPE_EXPENSE).assertEqual(0);
      expect(BillConstants.TYPE_INCOME).assertEqual(1);
    });
  });
}
