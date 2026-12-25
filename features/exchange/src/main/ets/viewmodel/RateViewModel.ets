import { CommonConstants, HttpResult, HttpUtil, Logger, PreferencesUtil } from '@ohos/base';
import { ExchangeConstants } from '../constants/ExchangeConstants';
import { CurrencyData } from '../model/CurrencyData';
import { RateCache, RateFetchResult } from '../model/RateData';
import { RateParser } from './RateParser';

export class RateViewModel {
  // 读取本地缓存的汇率；没有缓存、或缓存的内容已经无法使用时返回 null
  async loadCache(): Promise<RateCache | null> {
    const text: string = await PreferencesUtil.getString(CommonConstants.KEY_RATE_CACHE, '');
    return RateParser.parseCache(text);
  }

  // 演示网络异常时请求不可达地址。正常请求成功后更新本地缓存。
  async fetchRemote(simulateError: boolean): Promise<RateFetchResult> {
    const result: RateFetchResult = new RateFetchResult();
    const url: string = simulateError ? CommonConstants.RATE_API_URL_UNREACHABLE : CommonConstants.RATE_API_URL;
    Logger.info(`请求汇率：${url}`);
    const response: HttpResult = await HttpUtil.get(url);
    if (!response.success) {
      result.message = response.message;
      return result;
    }
    const codes: string[] = ExchangeConstants.CURRENCIES.map((currency: CurrencyData) => currency.code);
    const cache: RateCache | null = RateParser.parse(response.data, Date.now(), codes);
    if (cache === null) {
      result.message = '汇率数据解析失败';
      Logger.error(`汇率数据解析失败：响应共 ${response.data.length} 个字符`);
      return result;
    }
    const saved: boolean =
      await PreferencesUtil.putString(CommonConstants.KEY_RATE_CACHE, RateParser.stringifyCache(cache));
    if (!saved) {
      Logger.warn('汇率缓存写入失败，本次取回的汇率照常使用');
    }
    result.success = true;
    result.cache = cache;
    Logger.info(`汇率请求成功：取得 ${cache.rates.length} 种货币的汇率`);
    return result;
  }

  // 上次选择的货币不再受支持时改用默认货币。
  async getLastCurrency(): Promise<string> {
    const code: string =
      await PreferencesUtil.getString(CommonConstants.KEY_LAST_CURRENCY, ExchangeConstants.DEFAULT_CURRENCY);
    return ExchangeConstants.indexOfCode(code) >= 0 ? code : ExchangeConstants.DEFAULT_CURRENCY;
  }

  // 记住本次选择，供下次换算使用。
  async saveLastCurrency(code: string): Promise<boolean> {
    return PreferencesUtil.putString(CommonConstants.KEY_LAST_CURRENCY, code);
  }
}
