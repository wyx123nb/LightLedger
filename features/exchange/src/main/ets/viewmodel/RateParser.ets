import { RateCache, RateItem, RateResponse } from '../model/RateData';

// 解析网络响应和本地缓存。跳过无效条目，没有可用汇率时返回 null。
export class RateParser {
  // fetchTime 以毫秒计。按 codes 的顺序提取有效汇率。
  static parse(text: string, fetchTime: number, codes: string[]): RateCache | null {
    let resp: RateResponse | null = null;
    try {
      resp = JSON.parse(text) as RateResponse | null;
    } catch (err) {
      return null;
    }
    if (resp === null || resp.result !== 'success') {
      return null;
    }
    if (typeof resp.rates !== 'object' || resp.rates === null) {
      return null;
    }
    const items: RateItem[] = [];
    for (let i = 0; i < codes.length; i++) {
      const rate: number | undefined = resp.rates[codes[i]];
      if (typeof rate === 'number' && rate > 0) {
        const item: RateItem = { code: codes[i], rate: rate };
        items.push(item);
      }
    }
    if (items.length === 0) {
      return null;
    }
    const cache: RateCache = new RateCache();
    cache.fetchTime = fetchTime;
    // 接口没有给出更新时间（或给出的不是正数）时，用取回数据的时间代替，单位换算成秒
    cache.updateTimeUnix =
      typeof resp.time_last_update_unix === 'number' && resp.time_last_update_unix > 0 ?
      resp.time_last_update_unix : Math.floor(fetchTime / 1000);
    if (typeof resp.base_code === 'string') {
      cache.baseCode = resp.base_code;
    }
    cache.rates = items;
    return cache;
  }

  // 空串、损坏的 JSON、缺少时间或有效条目的缓存都不能使用。
  static parseCache(text: string): RateCache | null {
    let stored: RateCache | null = null;
    try {
      stored = JSON.parse(text) as RateCache | null;
    } catch (err) {
      return null;
    }
    if (stored === null || typeof stored.fetchTime !== 'number' || typeof stored.updateTimeUnix !== 'number' ||
      !Array.isArray(stored.rates)) {
      return null;
    }
    const items: RateItem[] = [];
    for (let i = 0; i < stored.rates.length; i++) {
      // 逐项检查缓存中的货币代码和汇率。
      const source: RateItem | null = stored.rates[i];
      if (source !== null && typeof source === 'object' && typeof source.code === 'string' &&
        typeof source.rate === 'number' && source.rate > 0) {
        const item: RateItem = { code: source.code, rate: source.rate };
        items.push(item);
      }
    }
    if (items.length === 0) {
      return null;
    }
    const cache: RateCache = new RateCache();
    cache.fetchTime = stored.fetchTime;
    cache.updateTimeUnix = stored.updateTimeUnix;
    if (typeof stored.baseCode === 'string') {
      cache.baseCode = stored.baseCode;
    }
    cache.rates = items;
    return cache;
  }

  static stringifyCache(cache: RateCache): string {
    return JSON.stringify(cache);
  }
}
