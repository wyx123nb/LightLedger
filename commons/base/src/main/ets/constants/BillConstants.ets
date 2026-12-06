export class BillConstants {
  static readonly TYPE_EXPENSE: number = 0;
  static readonly TYPE_INCOME: number = 1;
  // 仅用于筛选，表示不限类型
  static readonly TYPE_ALL: number = -1;
  // 单笔上限为 99,999,999.99 元，按分存储
  static readonly MAX_AMOUNT_FEN: number = 9999999999;
  // 输入长度按 99999999.99 计算，包含小数点。
  static readonly AMOUNT_INPUT_MAX_LENGTH: number = 11;
  static readonly NOTE_MAX_LENGTH: number = 30;
  // 环形图最多显示 9 段，配色也有 9 种。前 8 类各占一段，余下的合并为“其余分类”。
  static readonly SHARE_MAX_COUNT: number = 8;
  static readonly REST_SHARE_ID: number = -1;
  static readonly REST_SHARE_NAME: string = '其余分类';
  static readonly REST_SHARE_ICON: string = '📊';
  static readonly SEARCH_LIMIT: number = 200;
}
