import { CurrencyData } from '../model/CurrencyData';

export class ExchangeConstants {
  // 支持的 12 种外币，界面上按这个顺序排列
  static readonly CURRENCIES: CurrencyData[] = [
    { code: 'USD', name: '美元' },
    { code: 'EUR', name: '欧元' },
    { code: 'JPY', name: '日元' },
    { code: 'HKD', name: '港币' },
    { code: 'GBP', name: '英镑' },
    { code: 'KRW', name: '韩元' },
    { code: 'AUD', name: '澳元' },
    { code: 'CAD', name: '加元' },
    { code: 'SGD', name: '新加坡元' },
    { code: 'THB', name: '泰铢' },
    { code: 'TWD', name: '新台币' },
    { code: 'MOP', name: '澳门元' }
  ];
  // 汇率的加载状态：加载中、已取得最新汇率、加载失败且没有缓存、请求失败但有缓存可以显示
  static readonly STATE_LOADING: number = 0;
  static readonly STATE_SUCCESS: number = 1;
  static readonly STATE_ERROR: number = 2;
  static readonly STATE_CACHED: number = 3;
  static readonly DEFAULT_CURRENCY: string = 'USD';

  // 货币代码区分大小写，找不到时返回 -1。
  static indexOfCode(code: string): number {
    for (let i = 0; i < ExchangeConstants.CURRENCIES.length; i++) {
      if (ExchangeConstants.CURRENCIES[i].code === code) {
        return i;
      }
    }
    return -1;
  }

  // 找不到对应货币时返回空串。
  static nameOfCode(code: string): string {
    const index: number = ExchangeConstants.indexOfCode(code);
    return index < 0 ? '' : ExchangeConstants.CURRENCIES[index].name;
  }
}
