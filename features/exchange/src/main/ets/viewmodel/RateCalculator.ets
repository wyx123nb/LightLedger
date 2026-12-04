import { RateItem } from '../model/RateData';

// rate 表示 1 元人民币可兑换的外币金额
export class RateCalculator {
  // 按汇率折算成人民币，四舍五入到分。汇率非正时返回 0
  static foreignToCnyFen(foreignAmount: number, rate: number): number {
    if (rate <= 0) {
      return 0;
    }
    return Math.round(foreignAmount / rate * 100);
  }

  static cnyToForeign(cnyYuan: number, rate: number): number {
    if (rate <= 0) {
      return 0;
    }
    return cnyYuan * rate;
  }

  static formatRate(rate: number): string {
    return rate.toFixed(4);
  }

  static formatForeign(value: number): string {
    return value.toFixed(2);
  }

  // 从取回时刻起满 validMs 毫秒即过期。若系统时钟回拨到取回时间之前，也按过期处理
  static isCacheFresh(fetchTime: number, now: number, validMs: number): boolean {
    const age: number = now - fetchTime;
    return age >= 0 && age < validMs;
  }

  // 缺少该币种的汇率时返回 0
  static findRate(items: RateItem[], code: string): number {
    for (let i = 0; i < items.length; i++) {
      if (items[i].code === code) {
        return items[i].rate;
      }
    }
    return 0;
  }

  // foreignFen 是外币金额的 100 倍，负数表示输入无效
  // 换算结果以人民币分为单位。输入无效或汇率非正时返回 -1，以区别于舍入后的 0 分
  static foreignFenToCnyFen(foreignFen: number, rate: number): number {
    if (foreignFen < 0 || rate <= 0) {
      return -1;
    }
    return RateCalculator.foreignToCnyFen(foreignFen / 100, rate);
  }

  // 换算结果四舍五入后为 0 分也不能填入账单
  static isFillable(cnyFen: number, maxFen: number): boolean {
    return cnyFen > 0 && cnyFen <= maxFen;
  }
}
