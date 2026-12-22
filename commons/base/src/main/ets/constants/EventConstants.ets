// 事件不携带账单数据，订阅方收到通知后重新读取。
export class EventConstants {
  // 账单有新增、修改或删除
  static readonly BILL_CHANGED: number = 1001;
  // 月预算有变化
  static readonly BUDGET_CHANGED: number = 1002;
  // 设置项有变化（如隐藏金额）
  static readonly SETTING_CHANGED: number = 1003;
  // 汇率缓存已清除
  static readonly RATE_CACHE_CLEARED: number = 1004;
}
