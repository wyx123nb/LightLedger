import { RateCache, RateItem, RateResponse } from '../model/RateData';

export class RateParser {
  // 按 codes 的顺序保留汇率为正数的币种，响应无效或没有可用汇率时返回 null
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
    // 接口更新时间缺失或无效时，用本地取回时间代替，毫秒转为秒
    cache.updateTimeUnix =
      typeof resp.time_last_update_unix === 'number' && resp.time_last_update_unix > 0 ?
      resp.time_last_update_unix : Math.floor(fetchTime / 1000);
    if (typeof resp.base_code === 'string') {
      cache.baseCode = resp.base_code;
    }
    cache.rates = items;
    return cache;
  }

  // 缓存中损坏的条目单独跳过。时间戳不是数值或没有可用条目时，整份缓存作废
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
