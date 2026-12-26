// 账单常量不依赖系统接口，供业务代码和本地测试共用。
export class BillConstants {
  // 账单类型：支出、收入
  static readonly TYPE_EXPENSE: number = 0;
  static readonly TYPE_INCOME: number = 1;
  // 仅用于筛选，表示不限类型
  static readonly TYPE_ALL: number = -1;
  // 单笔金额上限（分），即 99,999,999.99 元
  static readonly MAX_AMOUNT_FEN: number = 9999999999;
  // 按上限 99999999.99 的字符数限制输入长度。
  static readonly AMOUNT_INPUT_MAX_LENGTH: number = 11;
  // 备注最大字数
  static readonly NOTE_MAX_LENGTH: number = 30;
  // DataPanel 最多显示 9 段，配色也有 9 种。单列前 8 类，给其余分类留一段。
  static readonly SHARE_MAX_COUNT: number = 8;
  // 合并项“其余分类”的 id、名称与图标
  static readonly REST_SHARE_ID: number = -1;
  static readonly REST_SHARE_NAME: string = '其余分类';
  static readonly REST_SHARE_ICON: string = '📊';
  // 搜索结果条数上限
  static readonly SEARCH_LIMIT: number = 200;
}
