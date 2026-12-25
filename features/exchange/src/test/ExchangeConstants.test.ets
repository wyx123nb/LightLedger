import { describe, expect, it } from '@ohos/hypium';
import { ExchangeConstants } from '../main/ets/constants/ExchangeConstants';

export default function exchangeConstantsTest() {
  describe('ExchangeConstantsTest', () => {
    it('currencies_hasTwelveEntriesWithDistinctCodes', 0, () => {
      expect(ExchangeConstants.CURRENCIES.length).assertEqual(12);
      // 代码重复的话，按代码查到的只会是排在前面的那一个
      const codes: Set<string> = new Set();
      for (let i = 0; i < ExchangeConstants.CURRENCIES.length; i++) {
        codes.add(ExchangeConstants.CURRENCIES[i].code);
      }
      expect(codes.size).assertEqual(12);
    });

    it('indexOfCode_everyCodeIsFoundAtItsOwnIndex', 0, () => {
      for (let i = 0; i < ExchangeConstants.CURRENCIES.length; i++) {
        expect(ExchangeConstants.indexOfCode(ExchangeConstants.CURRENCIES[i].code)).assertEqual(i);
      }
    });

    it('nameOfCode_everyCodeGivesItsOwnName', 0, () => {
      for (let i = 0; i < ExchangeConstants.CURRENCIES.length; i++) {
        expect(ExchangeConstants.nameOfCode(ExchangeConstants.CURRENCIES[i].code))
          .assertEqual(ExchangeConstants.CURRENCIES[i].name);
      }
    });

    it('indexOfCode_usdIsTheFirstCurrency', 0, () => {
      expect(ExchangeConstants.indexOfCode('USD')).assertEqual(0);
    });

    it('nameOfCode_usdIsDollar', 0, () => {
      expect(ExchangeConstants.nameOfCode('USD')).assertEqual('美元');
    });

    it('indexOfCode_lastCurrencyIsFoundAtTheEnd', 0, () => {
      expect(ExchangeConstants.indexOfCode('MOP')).assertEqual(11);
      expect(ExchangeConstants.nameOfCode('MOP')).assertEqual('澳门元');
    });

    it('indexOfCode_unknownCodeGivesMinusOne', 0, () => {
      expect(ExchangeConstants.indexOfCode('XYZ')).assertEqual(-1);
      // 人民币是换算的基准货币，不在外币列表里
      expect(ExchangeConstants.indexOfCode('CNY')).assertEqual(-1);
      // 中文名称不是代码
      expect(ExchangeConstants.indexOfCode('美元')).assertEqual(-1);
    });

    it('indexOfCode_lowerCaseCodeGivesMinusOne', 0, () => {
      // 代码区分大小写
      expect(ExchangeConstants.indexOfCode('usd')).assertEqual(-1);
      expect(ExchangeConstants.indexOfCode('Usd')).assertEqual(-1);
    });

    it('indexOfCode_emptyCodeGivesMinusOne', 0, () => {
      expect(ExchangeConstants.indexOfCode('')).assertEqual(-1);
    });

    it('nameOfCode_unknownCodeGivesEmptyText', 0, () => {
      expect(ExchangeConstants.nameOfCode('XYZ')).assertEqual('');
      expect(ExchangeConstants.nameOfCode('CNY')).assertEqual('');
    });

    it('nameOfCode_lowerCaseCodeGivesEmptyText', 0, () => {
      expect(ExchangeConstants.nameOfCode('usd')).assertEqual('');
    });

    it('nameOfCode_emptyCodeGivesEmptyText', 0, () => {
      expect(ExchangeConstants.nameOfCode('')).assertEqual('');
    });

    it('defaultCurrency_isASupportedCurrency', 0, () => {
      // 读不到上次选择的货币时退回默认货币，所以默认货币必须能在列表里找到
      expect(ExchangeConstants.indexOfCode(ExchangeConstants.DEFAULT_CURRENCY)).assertEqual(0);
      expect(ExchangeConstants.nameOfCode(ExchangeConstants.DEFAULT_CURRENCY)).assertEqual('美元');
    });
  });
}
