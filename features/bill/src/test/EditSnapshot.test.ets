import { describe, expect, it } from '@ohos/hypium';
import { EditSnapshot } from '../main/ets/model/EditSnapshot';

// 每次创建独立的表单，防止修改影响对照。
function filledSnapshot(): EditSnapshot {
  const snapshot: EditSnapshot = new EditSnapshot();
  snapshot.amountText = '12.50';
  snapshot.type = 0;
  snapshot.categoryId = 3;
  snapshot.billDate = '2026-12-04';
  snapshot.note = '午餐';
  snapshot.imageName = 'receipt_1796347715520.png';
  return snapshot;
}

export default function editSnapshotTest() {
  describe('EditSnapshotTest', () => {
    it('sameAs_twoFreshSnapshotsAreTheSame', 0, () => {
      expect(new EditSnapshot().sameAs(new EditSnapshot())).assertTrue();
    });

    it('sameAs_amountTextAloneMakesThemDiffer', 0, () => {
      const first: EditSnapshot = filledSnapshot();
      const second: EditSnapshot = filledSnapshot();
      expect(first.sameAs(second)).assertTrue();
      second.amountText = '12.51';
      expect(first.sameAs(second)).assertFalse();
    });

    it('sameAs_typeAloneMakesThemDiffer', 0, () => {
      const first: EditSnapshot = filledSnapshot();
      const second: EditSnapshot = filledSnapshot();
      expect(first.sameAs(second)).assertTrue();
      second.type = 1;
      expect(first.sameAs(second)).assertFalse();
    });

    it('sameAs_categoryIdAloneMakesThemDiffer', 0, () => {
      const first: EditSnapshot = filledSnapshot();
      const second: EditSnapshot = filledSnapshot();
      expect(first.sameAs(second)).assertTrue();
      second.categoryId = 4;
      expect(first.sameAs(second)).assertFalse();
    });

    it('sameAs_billDateAloneMakesThemDiffer', 0, () => {
      const first: EditSnapshot = filledSnapshot();
      const second: EditSnapshot = filledSnapshot();
      expect(first.sameAs(second)).assertTrue();
      second.billDate = '2026-12-03';
      expect(first.sameAs(second)).assertFalse();
    });

    it('sameAs_noteAloneMakesThemDiffer', 0, () => {
      const first: EditSnapshot = filledSnapshot();
      const second: EditSnapshot = filledSnapshot();
      expect(first.sameAs(second)).assertTrue();
      second.note = '晚餐';
      expect(first.sameAs(second)).assertFalse();
    });

    it('sameAs_imageNameAloneMakesThemDiffer', 0, () => {
      const first: EditSnapshot = filledSnapshot();
      const second: EditSnapshot = filledSnapshot();
      expect(first.sameAs(second)).assertTrue();
      second.imageName = '';
      expect(first.sameAs(second)).assertFalse();
    });

    it('sameAs_receiptReplacedByAnotherMakesThemDiffer', 0, () => {
      const first: EditSnapshot = filledSnapshot();
      const second: EditSnapshot = filledSnapshot();
      expect(first.sameAs(second)).assertTrue();
      // 两份都有票据，仅文件名不同。
      second.imageName = 'receipt_1796347799999.png';
      expect(first.sameAs(second)).assertFalse();
    });

    it('sameAs_valueChangedAndChangedBackIsTheSameAgain', 0, () => {
      const initial: EditSnapshot = filledSnapshot();
      const current: EditSnapshot = filledSnapshot();
      current.categoryId = 5;
      expect(initial.sameAs(current)).assertFalse();
      current.categoryId = 3;
      expect(initial.sameAs(current)).assertTrue();
    });

    it('sameAs_emptyAmountDiffersFromZero', 0, () => {
      // 金额按输入的文本原样比较：没有输入和输入了 0 是两回事
      const empty: EditSnapshot = new EditSnapshot();
      const zero: EditSnapshot = new EditSnapshot();
      expect(empty.sameAs(zero)).assertTrue();
      zero.amountText = '0';
      expect(empty.sameAs(zero)).assertFalse();
    });

    it('sameAs_isSymmetric', 0, () => {
      const first: EditSnapshot = filledSnapshot();
      const second: EditSnapshot = filledSnapshot();
      expect(first.sameAs(second)).assertTrue();
      expect(second.sameAs(first)).assertTrue();
      second.note = '';
      expect(first.sameAs(second)).assertFalse();
      expect(second.sameAs(first)).assertFalse();
    });
  });
}
