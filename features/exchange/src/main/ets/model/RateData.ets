// 接口用 Unix 时间戳（秒）表示汇率更新时间

export interface RateResponse {
  result: string;
  base_code: string;
  time_last_update_unix: number;
  // 每单位基准货币可兑换的各币种金额
  rates: Record<string, number>;
}

export class RateItem {
  code: string = '';
  // 1 元人民币可以兑换多少该外币
  rate: number = 0;
}

export class RateCache {
  // 本地取回时间（毫秒），用于判断缓存是否过期
  fetchTime: number = 0;
  // 汇率更新时间（秒），接口未提供有效时间时用取回时间
  updateTimeUnix: number = 0;
  baseCode: string = 'CNY';
  // 按 CURRENCIES 的顺序保存，可能缺少部分币种
  rates: RateItem[] = [];
}

// 成功时读取 cache，失败时可直接向用户显示 message
export class RateFetchResult {
  success: boolean = false;
  cache: RateCache | null = null;
  message: string = '';
}
