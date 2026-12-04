import { CommonConstants, HttpResult, HttpUtil, Logger, PreferencesUtil } from '@ohos/base';
import { ExchangeConstants } from '../constants/ExchangeConstants';
import { CurrencyData } from '../model/CurrencyData';
import { RateCache, RateFetchResult } from '../model/RateData';
import { RateParser } from './RateParser';

export class RateViewModel {
  async loadCache(): Promise<RateCache | null> {
    const text: string = await PreferencesUtil.getString(CommonConstants.KEY_RATE_CACHE, '');
    return RateParser.parseCache(text);
  }

  // 开启网络异常演示时改用不可达地址，仍走正常的请求和错误处理流程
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

  // 上次保存的币种可能已不再支持，此时改用默认币种
  async getLastCurrency(): Promise<string> {
    const code: string =
      await PreferencesUtil.getString(CommonConstants.KEY_LAST_CURRENCY, ExchangeConstants.DEFAULT_CURRENCY);
    return ExchangeConstants.indexOfCode(code) >= 0 ? code : ExchangeConstants.DEFAULT_CURRENCY;
  }

  async saveLastCurrency(code: string): Promise<boolean> {
    return PreferencesUtil.putString(CommonConstants.KEY_LAST_CURRENCY, code);
  }
}
