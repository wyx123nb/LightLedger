import { describe, expect, it } from '@ohos/hypium';
import { BillConstants } from '../main/ets/constants/BillConstants';
import { MoneyUtil } from '../main/ets/utils/MoneyUtil';

export default function moneyUtilTest() {
  describe('MoneyUtilTest', () => {
    it('parseToFen_integerYuan', 0, () => {
      expect(MoneyUtil.parseToFen('1')).assertEqual(100);
      expect(MoneyUtil.parseToFen('12')).assertEqual(1200);
      expect(MoneyUtil.parseToFen('3000')).assertEqual(300000);
    });

    it('parseToFen_oneDecimal', 0, () => {
      expect(MoneyUtil.parseToFen('12.5')).assertEqual(1250);
      expect(MoneyUtil.parseToFen('0.5')).assertEqual(50);
      expect(MoneyUtil.parseToFen('3.0')).assertEqual(300);
    });

    it('parseToFen_twoDecimals', 0, () => {
      expect(MoneyUtil.parseToFen('0.01')).assertEqual(1);
      expect(MoneyUtil.parseToFen('0.07')).assertEqual(7);
      expect(MoneyUtil.parseToFen('0.10')).assertEqual(10);
      expect(MoneyUtil.parseToFen('12.05')).assertEqual(1205);
      expect(MoneyUtil.parseToFen('12.34')).assertEqual(1234);
    });

    it('parseToFen_trailingDot', 0, () => {
      expect(MoneyUtil.parseToFen('5.')).assertEqual(500);
      expect(MoneyUtil.parseToFen('0.')).assertEqual(0);
    });

    it('parseToFen_zeroParsesAsZero', 0, () => {
      // 0 是合法解析结果（预算输入 0 表示清除）；记账页要自行拒绝 <= 0 的金额
      expect(MoneyUtil.parseToFen('0')).assertEqual(0);
      expect(MoneyUtil.parseToFen('0.0')).assertEqual(0);
      expect(MoneyUtil.parseToFen('0.00')).assertEqual(0);
    });

    it('parseToFen_leadingZeros', 0, () => {
      expect(MoneyUtil.parseToFen('0.50')).assertEqual(50);
      expect(MoneyUtil.parseToFen('00.50')).assertEqual(50);
      expect(MoneyUtil.parseToFen('007')).assertEqual(700);
    });

    it('parseToFen_trimsWhitespace', 0, () => {
      expect(MoneyUtil.parseToFen(' 12.5 ')).assertEqual(1250);
      expect(MoneyUtil.parseToFen('  7')).assertEqual(700);
      expect(MoneyUtil.parseToFen('7  ')).assertEqual(700);
    });

    it('parseToFen_hasNoFloatError', 0, () => {
      // 这些值用浮点乘 100 会得到 28.999…、114.999… 等，必须按整数运算
      expect(MoneyUtil.parseToFen('0.29')).assertEqual(29);
      expect(MoneyUtil.parseToFen('0.57')).assertEqual(57);
      expect(MoneyUtil.parseToFen('1.15')).assertEqual(115);
      expect(MoneyUtil.parseToFen('4.35')).assertEqual(435);
      expect(MoneyUtil.parseToFen('8.2')).assertEqual(820);
      expect(MoneyUtil.parseToFen('9.95')).assertEqual(995);
      expect(MoneyUtil.parseToFen('16.9')).assertEqual(1690);
      expect(MoneyUtil.parseToFen('19.99')).assertEqual(1999);
    });

    it('parseToFen_acceptsMaxAmount', 0, () => {
      expect(MoneyUtil.parseToFen('99999999')).assertEqual(9999999900);
      expect(MoneyUtil.parseToFen('99999999.99')).assertEqual(9999999999);
    });

    it('parseToFen_rejectsAboveMaxAmount', 0, () => {
      expect(MoneyUtil.parseToFen('100000000')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('100000000.00')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('123456789012345678901234567890')).assertEqual(-1);
      // 位数多到超出 number 表示范围
      expect(MoneyUtil.parseToFen('9'.repeat(400))).assertEqual(-1);
    });

    it('parseToFen_rejectsEmpty', 0, () => {
      expect(MoneyUtil.parseToFen('')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('   ')).assertEqual(-1);
    });

    it('parseToFen_rejectsNonDigits', 0, () => {
      expect(MoneyUtil.parseToFen('abc')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('12a')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('a12')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('1e3')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('1,234')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('12 34')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('¥12')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('12元')).assertEqual(-1);
      // 全角数字不是合法输入
      expect(MoneyUtil.parseToFen('１２')).assertEqual(-1);
    });

    it('parseToFen_rejectsSigns', 0, () => {
      expect(MoneyUtil.parseToFen('-5')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('+5')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('-0.01')).assertEqual(-1);
    });

    it('parseToFen_rejectsLeadingDot', 0, () => {
      expect(MoneyUtil.parseToFen('.5')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('.50')).assertEqual(-1);
      expect(MoneyUtil.parseToFen(' .5')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('.')).assertEqual(-1);
    });

    it('parseToFen_rejectsMoreThanOneDot', 0, () => {
      expect(MoneyUtil.parseToFen('1.2.3')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('1..2')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('1.2.')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('..')).assertEqual(-1);
    });

    it('parseToFen_rejectsMoreThanTwoDecimals', 0, () => {
      expect(MoneyUtil.parseToFen('1.234')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('0.001')).assertEqual(-1);
      expect(MoneyUtil.parseToFen('12.500')).assertEqual(-1);
    });

    it('isAboveMax_wellFormedAmountAboveTheLimit', 0, () => {
      expect(MoneyUtil.isAboveMax('100000000')).assertTrue();
      expect(MoneyUtil.isAboveMax('100000000.00')).assertTrue();
      expect(MoneyUtil.isAboveMax('100000000.')).assertTrue();
      // 预算输入框最多能输入 11 位
      expect(MoneyUtil.isAboveMax('99999999999')).assertTrue();
      // 位数多到超出 number 表示范围
      expect(MoneyUtil.isAboveMax('9'.repeat(400))).assertTrue();
    });

    it('isAboveMax_trimsWhitespaceLikeParseToFen', 0, () => {
      expect(MoneyUtil.isAboveMax(' 100000000 ')).assertTrue();
      expect(MoneyUtil.isAboveMax(' 99999999.99 ')).assertFalse();
    });

    it('isAboveMax_amountUpToTheLimitIsNotAbove', 0, () => {
      expect(MoneyUtil.isAboveMax('99999999.99')).assertFalse();
      expect(MoneyUtil.isAboveMax('99999999')).assertFalse();
      expect(MoneyUtil.isAboveMax('5000')).assertFalse();
      expect(MoneyUtil.isAboveMax('12.5')).assertFalse();
      expect(MoneyUtil.isAboveMax('0')).assertFalse();
    });

    it('isAboveMax_malformedTextIsNotAbove', 0, () => {
      // 即使数值超限，格式错误的输入也不归为金额过大。
      expect(MoneyUtil.isAboveMax('')).assertFalse();
      expect(MoneyUtil.isAboveMax('   ')).assertFalse();
      expect(MoneyUtil.isAboveMax('100000000.123')).assertFalse();
      expect(MoneyUtil.isAboveMax('100000000.0.0')).assertFalse();
      expect(MoneyUtil.isAboveMax('.99999999999')).assertFalse();
      expect(MoneyUtil.isAboveMax('100000000a')).assertFalse();
      expect(MoneyUtil.isAboveMax('-100000000')).assertFalse();
      expect(MoneyUtil.isAboveMax('1e30')).assertFalse();
    });

    it('isAboveMax_onlyTextRejectedByParseToFenCanBeAbove', 0, () => {
      // 超限的金额不能通过 parseToFen。
      const samples: string[] = ['0', '12.5', '99999999.99', '100000000', '99999999999', '1.234', '', 'abc'];
      const expected: string[] = ['no', 'no', 'no', 'above', 'above', 'no', 'no', 'no'];
      const actual: string[] = [];
      for (let i = 0; i < samples.length; i++) {
        const above: boolean = MoneyUtil.isAboveMax(samples[i]);
        actual.push(above && MoneyUtil.parseToFen(samples[i]) >= 0 ? 'conflict' : (above ? 'above' : 'no'));
      }
      expect(actual.join(',')).assertEqual(expected.join(','));
    });

    it('fenToText_keepsTwoDecimalsWithoutSeparator', 0, () => {
      expect(MoneyUtil.fenToText(0)).assertEqual('0.00');
      expect(MoneyUtil.fenToText(5)).assertEqual('0.05');
      expect(MoneyUtil.fenToText(10)).assertEqual('0.10');
      expect(MoneyUtil.fenToText(100)).assertEqual('1.00');
      expect(MoneyUtil.fenToText(1250)).assertEqual('12.50');
      expect(MoneyUtil.fenToText(1205)).assertEqual('12.05');
      expect(MoneyUtil.fenToText(123456)).assertEqual('1234.56');
      expect(MoneyUtil.fenToText(9999999999)).assertEqual('99999999.99');
    });

    it('fenToText_negativeKeepsSignInFront', 0, () => {
      expect(MoneyUtil.fenToText(-1250)).assertEqual('-12.50');
      expect(MoneyUtil.fenToText(-5)).assertEqual('-0.05');
    });

    it('fenToText_roundTripsThroughParseToFen', 0, () => {
      // 编辑账单、回填换算结果时，fenToText 的输出会再交给 parseToFen
      const values: number[] = [0, 1, 5, 10, 99, 100, 1205, 123456, 9999999999];
      for (let i = 0; i < values.length; i++) {
        expect(MoneyUtil.parseToFen(MoneyUtil.fenToText(values[i]))).assertEqual(values[i]);
      }
    });

    it('format_addsThousandsSeparator', 0, () => {
      expect(MoneyUtil.format(123456)).assertEqual('1,234.56');
      expect(MoneyUtil.format(123450)).assertEqual('1,234.50');
      expect(MoneyUtil.format(100000)).assertEqual('1,000.00');
      expect(MoneyUtil.format(100000000)).assertEqual('1,000,000.00');
      expect(MoneyUtil.format(9999999999)).assertEqual('99,999,999.99');
      expect(MoneyUtil.format(123456789012)).assertEqual('1,234,567,890.12');
    });

    it('format_belowThousandHasNoSeparator', 0, () => {
      expect(MoneyUtil.format(0)).assertEqual('0.00');
      expect(MoneyUtil.format(5)).assertEqual('0.05');
      expect(MoneyUtil.format(50)).assertEqual('0.50');
      expect(MoneyUtil.format(1250)).assertEqual('12.50');
      expect(MoneyUtil.format(99999)).assertEqual('999.99');
    });

    it('format_negativeKeepsSignInFront', 0, () => {
      expect(MoneyUtil.format(-5)).assertEqual('-0.05');
      expect(MoneyUtil.format(-1250)).assertEqual('-12.50');
      expect(MoneyUtil.format(-100000)).assertEqual('-1,000.00');
      expect(MoneyUtil.format(-123456)).assertEqual('-1,234.56');
    });

    it('formatWithSign_expenseGetsMinus', 0, () => {
      expect(MoneyUtil.formatWithSign(1250, BillConstants.TYPE_EXPENSE)).assertEqual('-12.50');
      expect(MoneyUtil.formatWithSign(123456, BillConstants.TYPE_EXPENSE)).assertEqual('-1,234.56');
    });

    it('formatWithSign_incomeGetsPlus', 0, () => {
      expect(MoneyUtil.formatWithSign(1250, BillConstants.TYPE_INCOME)).assertEqual('+12.50');
      expect(MoneyUtil.formatWithSign(300000, BillConstants.TYPE_INCOME)).assertEqual('+3,000.00');
    });

    it('formatWithSign_zeroHasNoSign', 0, () => {
      expect(MoneyUtil.formatWithSign(0, BillConstants.TYPE_EXPENSE)).assertEqual('0.00');
      expect(MoneyUtil.formatWithSign(0, BillConstants.TYPE_INCOME)).assertEqual('0.00');
    });

    it('formatWithSign_negativeAmountUsesMagnitude', 0, () => {
      // 符号只由类型决定，金额取绝对值，不会出现 '--12.50'
      expect(MoneyUtil.formatWithSign(-1250, BillConstants.TYPE_EXPENSE)).assertEqual('-12.50');
      expect(MoneyUtil.formatWithSign(-1250, BillConstants.TYPE_INCOME)).assertEqual('+12.50');
    });

    it('mask_hidesTextWhenHideIsOn', 0, () => {
      expect(MoneyUtil.mask('1,234.56', true)).assertEqual('****');
      expect(MoneyUtil.mask('', true)).assertEqual('****');
    });

    it('mask_keepsTextWhenHideIsOff', 0, () => {
      expect(MoneyUtil.mask('1,234.56', false)).assertEqual('1,234.56');
      expect(MoneyUtil.mask('-12.50', false)).assertEqual('-12.50');
    });

    it('fenToYuan_dividesByHundred', 0, () => {
      expect(MoneyUtil.fenToYuan(0)).assertEqual(0);
      expect(MoneyUtil.fenToYuan(5)).assertEqual(0.05);
      expect(MoneyUtil.fenToYuan(1250)).assertEqual(12.5);
      expect(MoneyUtil.fenToYuan(123456)).assertEqual(1234.56);
      expect(MoneyUtil.fenToYuan(-1250)).assertEqual(-12.5);
    });
  });
}
