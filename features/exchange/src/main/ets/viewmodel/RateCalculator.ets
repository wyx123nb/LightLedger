import { RateItem } from '../model/RateData';

// rate 表示 1 元人民币可兑换的外币金额。
export class RateCalculator {
  // 外币金额换算成人民币，结果以分为单位并四舍五入；汇率不是正数时无法换算，返回 0
  static foreignToCnyFen(foreignAmount: number, rate: number): number {
    if (rate <= 0) {
      return 0;
    }
    return Math.round(foreignAmount / rate * 100);
  }

  // 人民币金额（元）换算成外币金额；汇率不是正数时返回 0
  static cnyToForeign(cnyYuan: number, rate: number): number {
    if (rate <= 0) {
      return 0;
    }
    return cnyYuan * rate;
  }

  // 汇率的显示文本：保留四位小数，如 0.1498、151.2000
  static formatRate(rate: number): string {
    return rate.toFixed(4);
  }

  // 外币金额的显示文本：保留两位小数，不加千分位，如 14.98
  static formatForeign(value: number): string {
    return value.toFixed(2);
  }

  // 仅当缓存年龄在 [0, validMs) 内时有效。系统时钟回调导致的负值按过期处理。
  static isCacheFresh(fetchTime: number, now: number, validMs: number): boolean {
    const age: number = now - fetchTime;
    return age >= 0 && age < validMs;
  }

  // 在汇率列表里按货币代码查汇率；找不到时返回 0
  static findRate(items: RateItem[], code: string): number {
    for (let i = 0; i < items.length; i++) {
      if (items[i].code === code) {
        return items[i].rate;
      }
    }
    return 0;
  }

  // foreignFen 是外币金额的 100 倍，结果是人民币分值。无效输入或无可用汇率时返回 -1。
  static foreignFenToCnyFen(foreignFen: number, rate: number): number {
    if (foreignFen < 0 || rate <= 0) {
      return -1;
    }
    return RateCalculator.foreignToCnyFen(foreignFen / 100, rate);
  }

  // 舍入结果为零或超出单笔上限时不能填入。
  static isFillable(cnyFen: number, maxFen: number): boolean {
    return cnyFen > 0 && cnyFen <= maxFen;
  }
}
