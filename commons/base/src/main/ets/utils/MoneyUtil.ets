import { BillConstants } from '../constants/BillConstants';

// 账单金额按整数分存储。
export class MoneyUtil {
  private static readonly INVALID_FEN: number = -1;

  // 把输入的金额文本解析成分（先去掉首尾空白），非法时返回 -1
  // 非法：空串、含数字和小数点以外的字符、多于一个小数点、以小数点开头、小数超过两位、超过金额上限
  // 注意 '0' 解析为 0，是否允许 0 由调用方决定
  static parseToFen(text: string): number {
    const fen: number = MoneyUtil.parseUnlimited(text);
    return fen > BillConstants.MAX_AMOUNT_FEN ? MoneyUtil.INVALID_FEN : fen;
  }

  // 单独识别格式正确但数值超限的金额。
  static isAboveMax(text: string): boolean {
    return MoneyUtil.parseUnlimited(text) > BillConstants.MAX_AMOUNT_FEN;
  }

  // 这里只检查格式。极大金额可能失去精度，调用方先与上限比较再使用。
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
    // 整数部分为空（空串或以小数点开头）或小数超过两位
    if (yuanText.length === 0 || centText.length > 2) {
      return MoneyUtil.INVALID_FEN;
    }
    // 元和分各自按整数解析再相加，不做浮点乘法；小数部分先补足两位（'5' -> '50'）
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

  // 按账单类型加符号：收入 '+12.50'，支出 '-12.50'；符号只看类型，金额取绝对值，为 0 时不加符号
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

  // 分 -> 元（数值，供图表使用）
  static fenToYuan(fen: number): number {
    return fen / 100;
  }
}
