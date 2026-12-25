
// 只列出应用读取的接口字段。
export interface RateResponse {
  result: string;
  base_code: string;
  // 汇率的更新时间（秒）
  time_last_update_unix: number;
  // 货币代码 -> 1 个基准货币可以兑换多少该货币
  rates: Record<string, number>;
}

export class RateItem {
  code: string = '';
  // 1 元人民币可以兑换多少该外币
  rate: number = 0;
}

// 请求成功后将这份汇率存入本地。
export class RateCache {
  // 本地取回时间（毫秒），用于判断缓存是否过期。
  fetchTime: number = 0;
  // 接口给出的汇率更新时间（秒）
  updateTimeUnix: number = 0;
  baseCode: string = 'CNY';
  // 各种外币的汇率，顺序与 ExchangeConstants.CURRENCIES 一致
  rates: RateItem[] = [];
}

// 请求汇率的结果：成功时 cache 是取回的汇率，失败时 message 是给用户看的原因
export class RateFetchResult {
  success: boolean = false;
  cache: RateCache | null = null;
  message: string = '';
}
