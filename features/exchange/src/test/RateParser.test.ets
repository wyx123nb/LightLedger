import { describe, expect, it } from '@ohos/hypium';
import { ExchangeConstants } from '../main/ets/constants/ExchangeConstants';
import { CurrencyData } from '../main/ets/model/CurrencyData';
import { RateCache, RateItem } from '../main/ets/model/RateData';
import { RateParser } from '../main/ets/viewmodel/RateParser';

// 取回汇率的时间（毫秒），即北京时间 2026-12-04 18:00:00
const FETCH_TIME: number = 1796378400000;
// 接口给出的汇率更新时间（秒），即北京时间 2026-12-04 08:02:32
const UPDATE_TIME_UNIX: number = 1796342552;

// 一份成功的响应，内容取自接口真实返回的数据：汇率按字母顺序排列，
// 除了本应用支持的 12 种外币，还有人民币自身和别的货币
const SUCCESS_JSON: string = '{"result":"success","provider":"https://www.exchangerate-api.com",' +
  '"time_last_update_unix":1796342552,"time_last_update_utc":"Fri, 04 Dec 2026 00:02:32 +0000",' +
  '"base_code":"CNY","rates":{"CNY":1,"AED":0.550313,"AUD":0.226451,"CAD":0.21369,"CHF":0.127598,' +
  '"EUR":0.138563,"GBP":0.115556,"HKD":1.173849,"JPY":24.08922,"KRW":198.530872,"MOP":1.209056,' +
  '"SGD":0.193896,"THB":5.079403,"TWD":4.950495,"USD":0.149848,"ZAR":2.597487}}';

// 本应用支持的 12 种外币的代码，按界面上的排列顺序；以及上面那份响应里它们各自的汇率
const OUR_CODES: string = 'USD,EUR,JPY,HKD,GBP,KRW,AUD,CAD,SGD,THB,TWD,MOP';
const OUR_RATES: string = '0.149848,0.138563,24.08922,1.173849,0.115556,198.530872,' +
  '0.226451,0.21369,0.193896,5.079403,4.950495,1.209056';

// 本应用支持的外币代码，取自常量表
function ourCodes(): string[] {
  return ExchangeConstants.CURRENCIES.map((currency: CurrencyData) => currency.code);
}

// 一份成功的响应，rates 里的内容由参数给出
function successJson(ratesBody: string): string {
  return '{"result":"success","time_last_update_unix":1796342552,"base_code":"CNY","rates":{' + ratesBody + '}}';
}

// 解析结果不应为空；为空时当前用例失败
function nonNull(cache: RateCache | null): RateCache {
  expect(cache).not().assertNull();
  return cache as RateCache;
}

// 以下两个函数把各项的代码、汇率写成逗号分隔的文本，便于同时断言内容与顺序
function codesOf(cache: RateCache): string {
  return cache.rates.map((item: RateItem) => item.code).join(',');
}

function ratesOf(cache: RateCache): string {
  return cache.rates.map((item: RateItem) => item.rate.toString()).join(',');
}

// 一份手工构造的汇率，用来测试缓存的保存与读取
function sampleCache(): RateCache {
  const usd: RateItem = { code: 'USD', rate: 0.149848 };
  const jpy: RateItem = { code: 'JPY', rate: 24.08922 };
  const krw: RateItem = { code: 'KRW', rate: 198.530872 };
  const cache: RateCache = {
    fetchTime: FETCH_TIME,
    updateTimeUnix: UPDATE_TIME_UNIX,
    baseCode: 'CNY',
    rates: [usd, jpy, krw]
  };
  return cache;
}

export default function rateParserTest() {
  describe('RateParserTest', () => {
    it('parse_successGivesTwelveItemsInOurOrder', 0, () => {
      const cache: RateCache = nonNull(RateParser.parse(SUCCESS_JSON, FETCH_TIME, ourCodes()));
      expect(cache.rates.length).assertEqual(12);
      // 顺序跟随本应用的货币表，而不是响应里的字母顺序；人民币自身和别的货币不在其中
      expect(codesOf(cache)).assertEqual(OUR_CODES);
      expect(ratesOf(cache)).assertEqual(OUR_RATES);
    });

    it('parse_successKeepsUpdateTimeFetchTimeAndBaseCode', 0, () => {
      const cache: RateCache = nonNull(RateParser.parse(SUCCESS_JSON, FETCH_TIME, ourCodes()));
      expect(cache.updateTimeUnix).assertEqual(UPDATE_TIME_UNIX);
      expect(cache.fetchTime).assertEqual(FETCH_TIME);
      expect(cache.baseCode).assertEqual('CNY');
    });

    it('parse_readsOnlyTheGivenCodesInTheGivenOrder', 0, () => {
      const cache: RateCache = nonNull(RateParser.parse(SUCCESS_JSON, FETCH_TIME, ['JPY', 'USD']));
      expect(codesOf(cache)).assertEqual('JPY,USD');
      expect(ratesOf(cache)).assertEqual('24.08922,0.149848');
    });

    it('parse_errorResponseGivesNull', 0, () => {
      expect(RateParser.parse('{"result":"error","error-type":"unsupported-code"}', FETCH_TIME, ourCodes()))
        .assertNull();
    });

    it('parse_resultOtherThanSuccessGivesNull', 0, () => {
      // 带着汇率，但 result 不是 'success'，或者根本没有 result
      expect(RateParser.parse('{"result":"error","rates":{"USD":0.149848}}', FETCH_TIME, ourCodes())).assertNull();
      expect(RateParser.parse('{"rates":{"USD":0.149848}}', FETCH_TIME, ourCodes())).assertNull();
    });

    it('parse_garbageTextGivesNull', 0, () => {
      expect(RateParser.parse('<html><body>502 Bad Gateway</body></html>', FETCH_TIME, ourCodes())).assertNull();
      expect(RateParser.parse('', FETCH_TIME, ourCodes())).assertNull();
      // 只收到一半的 JSON
      expect(RateParser.parse('{"result":"success","rates":{"USD":0.1498', FETCH_TIME, ourCodes())).assertNull();
    });

    it('parse_jsonThatIsNotAnObjectGivesNull', 0, () => {
      expect(RateParser.parse('null', FETCH_TIME, ourCodes())).assertNull();
      expect(RateParser.parse('123', FETCH_TIME, ourCodes())).assertNull();
      expect(RateParser.parse('"success"', FETCH_TIME, ourCodes())).assertNull();
      expect(RateParser.parse('[]', FETCH_TIME, ourCodes())).assertNull();
      expect(RateParser.parse('true', FETCH_TIME, ourCodes())).assertNull();
    });

    it('parse_missingCodeIsSkipped', 0, () => {
      // 响应里没有日元：其余 11 种照常解析，顺序不变
      const body: string = '"CNY":1,"AUD":0.226451,"CAD":0.21369,"EUR":0.138563,"GBP":0.115556,"HKD":1.173849,' +
        '"KRW":198.530872,"MOP":1.209056,"SGD":0.193896,"THB":5.079403,"TWD":4.950495,"USD":0.149848';
      const cache: RateCache = nonNull(RateParser.parse(successJson(body), FETCH_TIME, ourCodes()));
      expect(cache.rates.length).assertEqual(11);
      expect(codesOf(cache)).assertEqual('USD,EUR,HKD,GBP,KRW,AUD,CAD,SGD,THB,TWD,MOP');
    });

    it('parse_zeroRateIsSkipped', 0, () => {
      const cache: RateCache =
        nonNull(RateParser.parse(successJson('"USD":0,"EUR":0.138563,"JPY":24.08922'), FETCH_TIME, ourCodes()));
      expect(codesOf(cache)).assertEqual('EUR,JPY');
      expect(ratesOf(cache)).assertEqual('0.138563,24.08922');
    });

    it('parse_negativeRateIsSkipped', 0, () => {
      const cache: RateCache =
        nonNull(RateParser.parse(successJson('"USD":0.149848,"EUR":-0.138563,"JPY":24.08922'), FETCH_TIME, ourCodes()));
      expect(codesOf(cache)).assertEqual('USD,JPY');
      expect(ratesOf(cache)).assertEqual('0.149848,24.08922');
    });

    it('parse_rateThatIsNotANumberIsSkipped', 0, () => {
      // 汇率写成了字符串、null、布尔值或对象：都不能当作数值使用
      const body: string = '"USD":"0.149848","EUR":null,"JPY":true,"HKD":{"value":1.173849},"GBP":0.115556';
      const cache: RateCache = nonNull(RateParser.parse(successJson(body), FETCH_TIME, ourCodes()));
      expect(codesOf(cache)).assertEqual('GBP');
      expect(ratesOf(cache)).assertEqual('0.115556');
    });

    it('parse_noUsableRateGivesNull', 0, () => {
      // 一种本应用支持的外币都没有
      expect(RateParser.parse(successJson('"CNY":1,"AED":0.550313,"ZAR":2.597487'), FETCH_TIME, ourCodes()))
        .assertNull();
      // 有，但汇率全都不可用
      expect(RateParser.parse(successJson('"USD":0,"EUR":-1,"JPY":"24.08922"'), FETCH_TIME, ourCodes())).assertNull();
      expect(RateParser.parse(successJson(''), FETCH_TIME, ourCodes())).assertNull();
    });

    it('parse_successWithoutRatesGivesNull', 0, () => {
      expect(RateParser.parse('{"result":"success","time_last_update_unix":1796342552,"base_code":"CNY"}',
        FETCH_TIME, ourCodes())).assertNull();
    });

    it('parse_ratesThatIsNotAnObjectGivesNull', 0, () => {
      expect(RateParser.parse('{"result":"success","rates":null}', FETCH_TIME, ourCodes())).assertNull();
      expect(RateParser.parse('{"result":"success","rates":"USD"}', FETCH_TIME, ourCodes())).assertNull();
      expect(RateParser.parse('{"result":"success","rates":5}', FETCH_TIME, ourCodes())).assertNull();
      expect(RateParser.parse('{"result":"success","rates":[0.149848]}', FETCH_TIME, ourCodes())).assertNull();
    });

    it('parse_missingUpdateTimeFallsBackToFetchTime', 0, () => {
      // 接口没有给出更新时间，或给出的不是正数：用取回数据的时间（换算成秒）代替
      const withoutTime: RateCache =
        nonNull(RateParser.parse('{"result":"success","rates":{"USD":0.149848}}', FETCH_TIME, ourCodes()));
      expect(withoutTime.updateTimeUnix).assertEqual(1796378400);
      const textTime: RateCache = nonNull(RateParser.parse(
        '{"result":"success","time_last_update_unix":"1796342552","rates":{"USD":0.149848}}', FETCH_TIME, ourCodes()));
      expect(textTime.updateTimeUnix).assertEqual(1796378400);
      const zeroTime: RateCache = nonNull(RateParser.parse(
        '{"result":"success","time_last_update_unix":0,"rates":{"USD":0.149848}}', FETCH_TIME, ourCodes()));
      expect(zeroTime.updateTimeUnix).assertEqual(1796378400);
      // 没有给出基准货币时按人民币处理
      expect(withoutTime.baseCode).assertEqual('CNY');
    });

    it('cache_roundTripKeepsEveryField', 0, () => {
      const cache: RateCache = sampleCache();
      const restored: RateCache = nonNull(RateParser.parseCache(RateParser.stringifyCache(cache)));
      expect(restored.fetchTime).assertEqual(FETCH_TIME);
      expect(restored.updateTimeUnix).assertEqual(UPDATE_TIME_UNIX);
      expect(restored.baseCode).assertEqual('CNY');
      expect(restored.rates.length).assertEqual(3);
      expect(codesOf(restored)).assertEqual('USD,JPY,KRW');
      expect(ratesOf(restored)).assertEqual('0.149848,24.08922,198.530872');
      // 再保存一次，得到的文本与第一次完全相同
      expect(RateParser.stringifyCache(restored)).assertEqual(RateParser.stringifyCache(cache));
    });

    it('cache_roundTripOfParsedResponse', 0, () => {
      // 实际的使用方式：解析响应 -> 保存 -> 读回
      const cache: RateCache = nonNull(RateParser.parse(SUCCESS_JSON, FETCH_TIME, ourCodes()));
      const restored: RateCache = nonNull(RateParser.parseCache(RateParser.stringifyCache(cache)));
      expect(restored.fetchTime).assertEqual(FETCH_TIME);
      expect(restored.updateTimeUnix).assertEqual(UPDATE_TIME_UNIX);
      expect(restored.baseCode).assertEqual('CNY');
      expect(codesOf(restored)).assertEqual(OUR_CODES);
      expect(ratesOf(restored)).assertEqual(OUR_RATES);
    });

    it('stringifyCache_givesJsonTextWithTheCacheFields', 0, () => {
      expect(RateParser.stringifyCache(sampleCache())).assertEqual(
        '{"fetchTime":1796378400000,"updateTimeUnix":1796342552,"baseCode":"CNY","rates":[' +
          '{"code":"USD","rate":0.149848},{"code":"JPY","rate":24.08922},{"code":"KRW","rate":198.530872}]}');
    });

    it('parseCache_emptyTextAndEmptyObjectGiveNull', 0, () => {
      // 从未保存过缓存时读到的是空字符串
      expect(RateParser.parseCache('')).assertNull();
      expect(RateParser.parseCache('{}')).assertNull();
    });

    it('parseCache_textThatIsNotACacheGivesNull', 0, () => {
      expect(RateParser.parseCache('not json')).assertNull();
      expect(RateParser.parseCache('null')).assertNull();
      expect(RateParser.parseCache('123')).assertNull();
      expect(RateParser.parseCache('[]')).assertNull();
      // 只保存了一半
      expect(RateParser.parseCache('{"fetchTime":1796378400000,"updateTimeUnix":1796342552,"rates":[{"code":"US'))
        .assertNull();
    });

    it('parseCache_cacheWithoutRatesGivesNull', 0, () => {
      expect(RateParser.parseCache('{"fetchTime":1796378400000,"updateTimeUnix":1796342552,"baseCode":"CNY"}'))
        .assertNull();
      expect(RateParser.parseCache(
        '{"fetchTime":1796378400000,"updateTimeUnix":1796342552,"baseCode":"CNY","rates":[]}')).assertNull();
      expect(RateParser.parseCache(
        '{"fetchTime":1796378400000,"updateTimeUnix":1796342552,"baseCode":"CNY","rates":"USD"}')).assertNull();
    });

    it('parseCache_cacheWithoutTimesGivesNull', 0, () => {
      // 没有取回时间就无法判断缓存是否过期，这样的缓存不能用
      expect(RateParser.parseCache('{"updateTimeUnix":1796342552,"rates":[{"code":"USD","rate":0.149848}]}'))
        .assertNull();
      expect(RateParser.parseCache(
        '{"fetchTime":"1796378400000","updateTimeUnix":1796342552,"rates":[{"code":"USD","rate":0.149848}]}'))
        .assertNull();
      expect(RateParser.parseCache('{"fetchTime":1796378400000,"rates":[{"code":"USD","rate":0.149848}]}'))
        .assertNull();
    });

    it('parseCache_damagedItemsAreDropped', 0, () => {
      // 列表里混着不成样子的项：只留下代码是文本、汇率是正数的那些
      const restored: RateCache = nonNull(RateParser.parseCache(
        '{"fetchTime":1796378400000,"updateTimeUnix":1796342552,"baseCode":"CNY","rates":[' +
          '{"code":"USD","rate":0.149848},null,{"code":"EUR"},{"code":"JPY","rate":"24.08922"},' +
          '{"code":5,"rate":1.2},{"code":"HKD","rate":0},{"code":"GBP","rate":-0.1},"KRW",' +
          '{"code":"MOP","rate":1.209056}]}'));
      expect(codesOf(restored)).assertEqual('USD,MOP');
      expect(ratesOf(restored)).assertEqual('0.149848,1.209056');
      // 一项可用的都没有
      expect(RateParser.parseCache(
        '{"fetchTime":1796378400000,"updateTimeUnix":1796342552,"baseCode":"CNY","rates":[null,{"code":"EUR"}]}'))
        .assertNull();
    });
  });
}
