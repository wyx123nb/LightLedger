import { describe, expect, it } from '@ohos/hypium';
import { TapGuard } from '../main/ets/utils/TapGuard';

export default function tapGuardTest() {
  describe('TapGuardTest', () => {
    it('isWithin_neverMarkedIsOutside', 0, () => {
      // 时间戳为 0 时尚未标记。
      expect(TapGuard.isWithin(0, 0, 500)).assertFalse();
      expect(TapGuard.isWithin(100, 0, 500)).assertFalse();
    });

    it('isWithin_sameInstantIsInside', 0, () => {
      expect(TapGuard.isWithin(1000, 1000, 500)).assertTrue();
    });

    it('isWithin_lastMillisecondOfWindowIsInside', 0, () => {
      expect(TapGuard.isWithin(1499, 1000, 500)).assertTrue();
    });

    it('isWithin_endOfWindowIsOutside', 0, () => {
      // 到达时间窗终点后即可点击。
      expect(TapGuard.isWithin(1500, 1000, 500)).assertFalse();
    });

    it('isWithin_longAfterIsOutside', 0, () => {
      expect(TapGuard.isWithin(61000, 1000, 500)).assertFalse();
    });

    it('isWithin_nowEarlierThanMarkIsOutside', 0, () => {
      // 系统时钟回拨时不能持续拦截。
      expect(TapGuard.isWithin(999, 1000, 500)).assertFalse();
      expect(TapGuard.isWithin(0, 1000, 500)).assertFalse();
    });

    it('isBlocked_trueRightAfterMark', 0, () => {
      TapGuard.mark();
      expect(TapGuard.isBlocked()).assertTrue();
    });
  });
}
