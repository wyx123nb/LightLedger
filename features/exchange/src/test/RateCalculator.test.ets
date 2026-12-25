import { describe, expect, it } from '@ohos/hypium';
import { BillConstants, MoneyUtil } from '@ohos/base';
import { RateItem } from '../main/ets/model/RateData';
import { RateCalculator } from '../main/ets/viewmodel/RateCalculator';

// 缓存有效期（毫秒），与应用里使用的 60 分钟一致
const VALID_MS: number = 3600000;
// 一个取回汇率的时间（毫秒）
const FETCH_TIME: number = 1796378400000;
// 账单金额的上限（分），换算结果超过它就不能填入记账金额
const MAX_FEN: number = BillConstants.MAX_AMOUNT_FEN;
// 美元的汇率：1 元人民币兑 0.149848 美元
const USD_RATE: number = 0.149848;

// 外币换算页上“填入金额”能不能点，算法与页面一致：
// 输入的金额文本先解析成它的 100 倍，再按汇率换算成人民币，最后判断结果能否填入
function canFill(foreignText: string, rate: number): boolean {
  return RateCalculator.isFillable(
    RateCalculator.foreignFenToCnyFen(MoneyUtil.parseToFen(foreignText), rate), MAX_FEN);
}

// 两个数是否足够接近：浮点运算的结果与期望值之间允许有极小的误差
function isClose(actual: number, expected: number): boolean {
  return Math.abs(actual - expected) < 1e-9;
}

// 三种外币的汇率
function sampleItems(): RateItem[] {
  const usd: RateItem = { code: 'USD', rate: 0.149848 };
  const jpy: RateItem = { code: 'JPY', rate: 24.08922 };
  const krw: RateItem = { code: 'KRW', rate: 198.530872 };
  return [usd, jpy, krw];
}

export default function rateCalculatorTest() {
  describe('RateCalculatorTest', () => {
    it('foreignToCnyFen_dividesByRateAndRoundsToFen', 0, () => {
      // 100 美元，1 元人民币兑 0.1498 美元：100 / 0.1498 = 667.5567… 元，四舍五入到分
      expect(RateCalculator.foreignToCnyFen(100, 0.1498)).assertEqual(66756);
      // 1000 日元，1 元人民币兑 24.08922 日元：41.5123… 元
      expect(RateCalculator.foreignToCnyFen(1000, 24.08922)).assertEqual(4151);
      // 汇率为 1 时金额不变
      expect(RateCalculator.foreignToCnyFen(12.34, 1)).assertEqual(1234);
    });

    it('foreignToCnyFen_roundsHalfUp', 0, () => {
      // 1 / 8 = 0.125 元，正好是半分，进位成 13 分
      expect(RateCalculator.foreignToCnyFen(1, 8)).assertEqual(13);
      // 1 / 3 = 0.3333… 元，舍去成 33 分；2 / 3 = 0.6666… 元，进位成 67 分
      expect(RateCalculator.foreignToCnyFen(1, 3)).assertEqual(33);
      expect(RateCalculator.foreignToCnyFen(2, 3)).assertEqual(67);
    });

    it('foreignToCnyFen_zeroAmountGivesZero', 0, () => {
      expect(RateCalculator.foreignToCnyFen(0, 0.1498)).assertEqual(0);
    });

    it('foreignToCnyFen_zeroRateGivesZero', 0, () => {
      expect(RateCalculator.foreignToCnyFen(100, 0)).assertEqual(0);
    });

    it('foreignToCnyFen_negativeRateGivesZero', 0, () => {
      expect(RateCalculator.foreignToCnyFen(100, -0.1498)).assertEqual(0);
      expect(RateCalculator.foreignToCnyFen(100, -1)).assertEqual(0);
    });

    it('cnyToForeign_multipliesByRate', 0, () => {
      expect(isClose(RateCalculator.cnyToForeign(100, 0.1498), 14.98)).assertTrue();
      expect(isClose(RateCalculator.cnyToForeign(250.5, 0.149848), 37.536924)).assertTrue();
      expect(isClose(RateCalculator.cnyToForeign(1, 198.530872), 198.530872)).assertTrue();
      expect(RateCalculator.cnyToForeign(0, 0.1498)).assertEqual(0);
    });

    it('cnyToForeign_zeroOrNegativeRateGivesZero', 0, () => {
      expect(RateCalculator.cnyToForeign(100, 0)).assertEqual(0);
      expect(RateCalculator.cnyToForeign(100, -0.1498)).assertEqual(0);
    });

    it('formatRate_keepsFourDecimals', 0, () => {
      expect(RateCalculator.formatRate(0.1498)).assertEqual('0.1498');
      // 小数不足四位时补 0
      expect(RateCalculator.formatRate(151.2)).assertEqual('151.2000');
      expect(RateCalculator.formatRate(1)).assertEqual('1.0000');
    });

    it('formatRate_roundsToFourDecimals', 0, () => {
      expect(RateCalculator.formatRate(0.149848)).assertEqual('0.1498');
      expect(RateCalculator.formatRate(24.08922)).assertEqual('24.0892');
      expect(RateCalculator.formatRate(198.530872)).assertEqual('198.5309');
      expect(RateCalculator.formatRate(0.115556)).assertEqual('0.1156');
    });

    it('formatForeign_keepsTwoDecimals', 0, () => {
      expect(RateCalculator.formatForeign(14.98)).assertEqual('14.98');
      // 小数不足两位时补 0
      expect(RateCalculator.formatForeign(0)).assertEqual('0.00');
      expect(RateCalculator.formatForeign(7)).assertEqual('7.00');
      expect(RateCalculator.formatForeign(2408.9)).assertEqual('2408.90');
    });

    it('formatForeign_roundsToTwoDecimals', 0, () => {
      expect(RateCalculator.formatForeign(37.536924)).assertEqual('37.54');
      expect(RateCalculator.formatForeign(19853.0872)).assertEqual('19853.09');
      expect(RateCalculator.formatForeign(0.004)).assertEqual('0.00');
    });

    it('formatForeign_largeValueHasNoThousandsSeparator', 0, () => {
      expect(RateCalculator.formatForeign(1234567.891)).assertEqual('1234567.89');
    });

    it('formatForeign_ofConvertedAmount', 0, () => {
      // 界面上的用法：100 元人民币按汇率换算后显示两位小数
      expect(RateCalculator.formatForeign(RateCalculator.cnyToForeign(100, 0.1498))).assertEqual('14.98');
      expect(RateCalculator.formatForeign(RateCalculator.cnyToForeign(100, 198.530872))).assertEqual('19853.09');
    });

    it('isCacheFresh_exactlyValidMsOldIsStale', 0, () => {
      expect(RateCalculator.isCacheFresh(FETCH_TIME, FETCH_TIME + VALID_MS, VALID_MS)).assertFalse();
      expect(RateCalculator.isCacheFresh(FETCH_TIME, FETCH_TIME + VALID_MS + 1, VALID_MS)).assertFalse();
    });

    it('isCacheFresh_oneMsYoungerThanValidMsIsFresh', 0, () => {
      expect(RateCalculator.isCacheFresh(FETCH_TIME, FETCH_TIME + VALID_MS - 1, VALID_MS)).assertTrue();
    });

    it('isCacheFresh_justFetchedIsFresh', 0, () => {
      expect(RateCalculator.isCacheFresh(FETCH_TIME, FETCH_TIME, VALID_MS)).assertTrue();
      expect(RateCalculator.isCacheFresh(FETCH_TIME, FETCH_TIME + 1, VALID_MS)).assertTrue();
    });

    it('isCacheFresh_fetchTimeInTheFutureIsStale', 0, () => {
      // 取回时间比现在还晚（如系统时间被往回调过）：不能当作新鲜的缓存
      expect(RateCalculator.isCacheFresh(FETCH_TIME + 1, FETCH_TIME, VALID_MS)).assertFalse();
      expect(RateCalculator.isCacheFresh(FETCH_TIME + VALID_MS, FETCH_TIME, VALID_MS)).assertFalse();
    });

    it('findRate_hitGivesTheRateOfThatCode', 0, () => {
      expect(RateCalculator.findRate(sampleItems(), 'USD')).assertEqual(0.149848);
      expect(RateCalculator.findRate(sampleItems(), 'JPY')).assertEqual(24.08922);
      expect(RateCalculator.findRate(sampleItems(), 'KRW')).assertEqual(198.530872);
    });

    it('findRate_missGivesZero', 0, () => {
      expect(RateCalculator.findRate(sampleItems(), 'EUR')).assertEqual(0);
      // 代码区分大小写
      expect(RateCalculator.findRate(sampleItems(), 'usd')).assertEqual(0);
      expect(RateCalculator.findRate(sampleItems(), '')).assertEqual(0);
      expect(RateCalculator.findRate([], 'USD')).assertEqual(0);
    });

    it('findRate_missMakesTheConversionZero', 0, () => {
      // 找不到汇率时得到 0，换算结果随之为 0，而不是除以 0 得到无穷大
      expect(RateCalculator.foreignToCnyFen(100, RateCalculator.findRate(sampleItems(), 'EUR'))).assertEqual(0);
    });

    it('foreignFenToCnyFen_convertsTheHundredfoldAmount', 0, () => {
      // 10000 即 100.00 美元，1 元人民币兑 0.1498 美元：667.5567… 元，四舍五入到分
      expect(RateCalculator.foreignFenToCnyFen(10000, 0.1498)).assertEqual(66756);
      // 100000 即 1000.00 日元
      expect(RateCalculator.foreignFenToCnyFen(100000, 24.08922)).assertEqual(4151);
      // 带小数的金额：10050 即 100.50 美元
      expect(RateCalculator.foreignFenToCnyFen(10050, USD_RATE)).assertEqual(67068);
      // 汇率为 1 时金额不变
      expect(RateCalculator.foreignFenToCnyFen(1234, 1)).assertEqual(1234);
    });

    it('foreignFenToCnyFen_agreesWithForeignToCnyFen', 0, () => {
      // 与“先除以 100 再换算”的结果一致
      expect(RateCalculator.foreignFenToCnyFen(10050, USD_RATE))
        .assertEqual(RateCalculator.foreignToCnyFen(100.5, USD_RATE));
      expect(RateCalculator.foreignFenToCnyFen(10000, USD_RATE))
        .assertEqual(RateCalculator.foreignToCnyFen(100, USD_RATE));
    });

    it('foreignFenToCnyFen_roundsHalfUp', 0, () => {
      // 1.00 / 8 = 0.125 元，正好是半分，进位成 13 分
      expect(RateCalculator.foreignFenToCnyFen(100, 8)).assertEqual(13);
      // 0.01 / 2 = 0.005 元，进位成 1 分；0.01 / 3 = 0.0033… 元，舍去成 0 分
      expect(RateCalculator.foreignFenToCnyFen(1, 2)).assertEqual(1);
      expect(RateCalculator.foreignFenToCnyFen(1, 3)).assertEqual(0);
    });

    it('foreignFenToCnyFen_zeroAmountGivesZero', 0, () => {
      // 0 是合法的金额，换算结果是 0，不是“无法换算”
      expect(RateCalculator.foreignFenToCnyFen(0, 0.1498)).assertEqual(0);
    });

    it('foreignFenToCnyFen_tinyAmountRoundsToZero', 0, () => {
      // 0.01 韩元不足半分人民币
      expect(RateCalculator.foreignFenToCnyFen(1, 198.530872)).assertEqual(0);
    });

    it('foreignFenToCnyFen_invalidAmountGivesMinusOne', 0, () => {
      // 金额文本不合法时解析结果是 -1：无法换算，而不是换算出一个负的金额
      expect(RateCalculator.foreignFenToCnyFen(-1, 0.1498)).assertEqual(-1);
      expect(RateCalculator.foreignFenToCnyFen(-1, 1)).assertEqual(-1);
    });

    it('foreignFenToCnyFen_zeroOrNegativeRateGivesMinusOne', 0, () => {
      // 没有这种货币的汇率时无法换算，而不是换算出 0
      expect(RateCalculator.foreignFenToCnyFen(10000, 0)).assertEqual(-1);
      expect(RateCalculator.foreignFenToCnyFen(10000, -0.1498)).assertEqual(-1);
      expect(RateCalculator.foreignFenToCnyFen(0, 0)).assertEqual(-1);
      expect(RateCalculator.foreignFenToCnyFen(10000, RateCalculator.findRate(sampleItems(), 'EUR'))).assertEqual(-1);
    });

    it('foreignFenToCnyFen_largestInputExceedsTheBillMaximum', 0, () => {
      // 能输入的最大金额 99,999,999.99 美元约合 6.67 亿元人民币，照常算出结果，能否填入另行判断
      expect(RateCalculator.foreignFenToCnyFen(9999999999, USD_RATE)).assertEqual(66734290741);
    });

    it('isFillable_positiveResultUpToTheMaximumIsFillable', 0, () => {
      expect(RateCalculator.isFillable(1, MAX_FEN)).assertTrue();
      expect(RateCalculator.isFillable(66756, MAX_FEN)).assertTrue();
      // 正好等于上限时可以填入
      expect(RateCalculator.isFillable(9999999999, MAX_FEN)).assertTrue();
    });

    it('isFillable_zeroIsNotFillable', 0, () => {
      expect(RateCalculator.isFillable(0, MAX_FEN)).assertFalse();
    });

    it('isFillable_noResultIsNotFillable', 0, () => {
      // -1 表示无法换算
      expect(RateCalculator.isFillable(-1, MAX_FEN)).assertFalse();
    });

    it('isFillable_aboveTheMaximumIsNotFillable', 0, () => {
      expect(RateCalculator.isFillable(10000000000, MAX_FEN)).assertFalse();
      expect(RateCalculator.isFillable(66734290741, MAX_FEN)).assertFalse();
      // 汇率小到离谱时结果会是无穷大，同样不能填入
      expect(RateCalculator.isFillable(Infinity, MAX_FEN)).assertFalse();
      expect(RateCalculator.isFillable(NaN, MAX_FEN)).assertFalse();
    });

    it('fill_validAmountWithARateIsFillable', 0, () => {
      expect(canFill('100', USD_RATE)).assertTrue();
      expect(canFill('100.5', USD_RATE)).assertTrue();
      expect(canFill('0.01', USD_RATE)).assertTrue();
      expect(canFill('1000', 24.08922)).assertTrue();
    });

    it('fill_emptyOrZeroAmountIsNotFillable', 0, () => {
      expect(canFill('', USD_RATE)).assertFalse();
      expect(canFill('0', USD_RATE)).assertFalse();
      expect(canFill('0.00', USD_RATE)).assertFalse();
      expect(canFill('0.', USD_RATE)).assertFalse();
    });

    it('fill_malformedAmountIsNotFillable', 0, () => {
      expect(canFill('.5', USD_RATE)).assertFalse();
      expect(canFill('1.234', USD_RATE)).assertFalse();
      expect(canFill('1.2.3', USD_RATE)).assertFalse();
      expect(canFill('abc', USD_RATE)).assertFalse();
      expect(canFill('-5', USD_RATE)).assertFalse();
    });

    it('fill_resultRoundedToZeroIsNotFillable', 0, () => {
      // 0.01 韩元折合不到半分人民币，结果是 0.00
      expect(canFill('0.01', 198.530872)).assertFalse();
    });

    it('fill_resultAboveTheBillMaximumIsNotFillable', 0, () => {
      // 14,984,800 美元正好折合 1 亿元人民币，比账单金额的上限多 1 分
      expect(canFill('14984800', USD_RATE)).assertFalse();
      expect(canFill('99999999.99', USD_RATE)).assertFalse();
      // 少 1 美分就在上限以内了（折合 99,999,999.93 元）
      expect(canFill('14984799.99', USD_RATE)).assertTrue();
    });

    it('fill_amountAboveTheInputMaximumIsNotFillable', 0, () => {
      // 金额文本本身超过 99,999,999.99 时解析不出金额，即使折合成人民币并不多
      expect(canFill('100000000', 198.530872)).assertFalse();
    });

    it('fill_missingRateIsNotFillable', 0, () => {
      expect(canFill('100', 0)).assertFalse();
      expect(canFill('100', RateCalculator.findRate(sampleItems(), 'EUR'))).assertFalse();
      expect(canFill('100', RateCalculator.findRate([], 'USD'))).assertFalse();
    });
  });
}
