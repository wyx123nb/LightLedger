import { BillConstants } from '../constants/BillConstants';

// 金额以整数分存储。
export class MoneyUtil {
  private static readonly INVALID_FEN: number = -1;

  // 去掉首尾空白后解析为分，格式有误或超过上限时返回 -1。
  // 只接受数字和一个可选的小数点，整数部分不能为空，小数最多两位。
  // 0 是有效数值，是否允许由调用方决定。
  static parseToFen(text: string): number {
    const fen: number = MoneyUtil.parseUnlimited(text);
    return fen > BillConstants.MAX_AMOUNT_FEN ? MoneyUtil.INVALID_FEN : fen;
  }

  // 仅在格式正确且金额超限时返回 true，便于区分两种输入错误。
  static isAboveMax(text: string): boolean {
    return MoneyUtil.parseUnlimited(text) > BillConstants.MAX_AMOUNT_FEN;
  }

  // 忽略金额上限，格式有误仍返回 -1。
  // 超长输入可能丢失精度或得到 Infinity，超限值只用于比较。
  private static parseUnlimited(text: string): number {
    const value: string = text.trim();
    let dotCount: number = 0;
    for (let i = 0; i < value.length; i++) {
      const ch: string = value.charAt(i);
      if (ch === '.') {
        dotCount++;
      } else if (ch < '0' || ch > '9') {
        return MoneyUtil.INVALID_FEN;
      }
    }
    if (dotCount > 1) {
      return MoneyUtil.INVALID_FEN;
    }
    const parts: string[] = value.split('.');
    const yuanText: string = parts[0];
    const centText: string = parts.length > 1 ? parts[1] : '';
    if (yuanText.length === 0 || centText.length > 2) {
      return MoneyUtil.INVALID_FEN;
    }
    // 分别解析元和分，避免浮点乘法误差。小数只有一位时在右侧补 0。
    const cents: number = parseInt((centText + '00').substring(0, 2), 10);
    return parseInt(yuanText, 10) * 100 + cents;
  }

  // 分 -> 不带千分位的金额文本，如 1250 -> '12.50'，可回填到输入框
  static fenToText(fen: number): string {
    const abs: number = Math.abs(fen);
    const yuan: number = Math.floor(abs / 100);
    const cents: number = abs % 100;
    return (fen < 0 ? '-' : '') + yuan.toString() + '.' + (cents < 10 ? '0' : '') + cents.toString();
  }

  // 分 -> 带千分位的金额文本，如 123456 -> '1,234.56'，负数为 '-1,234.56'
  static format(fen: number): string {
    const parts: string[] = MoneyUtil.fenToText(Math.abs(fen)).split('.');
    let yuanText: string = parts[0];
    let grouped: string = '';
    while (yuanText.length > 3) {
      grouped = ',' + yuanText.substring(yuanText.length - 3) + grouped;
      yuanText = yuanText.substring(0, yuanText.length - 3);
    }
    return (fen < 0 ? '-' : '') + yuanText + grouped + '.' + parts[1];
  }

  // 符号由收支类型决定，忽略传入金额的符号。零金额不加符号。
  static formatWithSign(fen: number, type: number): string {
    if (fen === 0) {
      return MoneyUtil.format(0);
    }
    const sign: string = type === BillConstants.TYPE_INCOME ? '+' : '-';
    return sign + MoneyUtil.format(Math.abs(fen));
  }

  static mask(text: string, hide: boolean): string {
    return hide ? '****' : text;
  }

  static fenToYuan(fen: number): number {
    return fen / 100;
  }
}
