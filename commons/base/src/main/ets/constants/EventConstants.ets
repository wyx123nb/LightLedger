// 事件只通知变更，订阅方收到后重新读取数据。
export class EventConstants {
  // 账单有新增、修改或删除
  static readonly BILL_CHANGED: number = 1001;
  static readonly BUDGET_CHANGED: number = 1002;
  // 设置项有变化（如隐藏金额）
  static readonly SETTING_CHANGED: number = 1003;
  static readonly RATE_CACHE_CLEARED: number = 1004;
}
