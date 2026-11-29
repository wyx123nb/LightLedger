export class BillConstants {
  static readonly TYPE_EXPENSE: number = 0;
  static readonly TYPE_INCOME: number = 1;
  // 仅用于筛选，表示不限类型
  static readonly TYPE_ALL: number = -1;
  // 单笔上限为 99,999,999.99 元，按分存储
  static readonly MAX_AMOUNT_FEN: number = 9999999999;
  static readonly NOTE_MAX_LENGTH: number = 30;
  // 前 8 类单列，其余合并为一项。
  static readonly SHARE_MAX_COUNT: number = 8;
  static readonly REST_SHARE_ID: number = -1;
  static readonly REST_SHARE_NAME: string = '其余分类';
  static readonly REST_SHARE_ICON: string = '📊';
  static readonly SEARCH_LIMIT: number = 200;
}
