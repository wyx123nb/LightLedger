import { relationalStore } from '@kit.ArkData';
import { TableConfig } from '../model/TableConfig';

// 不依赖系统 API 的账单常量见 BillConstants。
export class CommonConstants {
  static readonly STORE_CONFIG: relationalStore.StoreConfig = {
    name: 'LightLedger.db',
    securityLevel: relationalStore.SecurityLevel.S1
  };
  // note 和 imagePath 缺省时存空串，读取时无需处理 NULL。
  static readonly BILL_TABLE: TableConfig = {
    tableName: 'bill',
    sqlCreate: "CREATE TABLE IF NOT EXISTS bill(id INTEGER PRIMARY KEY AUTOINCREMENT, type INTEGER NOT NULL, " +
      "amount INTEGER NOT NULL, categoryId INTEGER NOT NULL, note TEXT NOT NULL DEFAULT '', " +
      "billDate TEXT NOT NULL, imagePath TEXT NOT NULL DEFAULT '', createTime INTEGER NOT NULL)",
    columns: ['id', 'type', 'amount', 'categoryId', 'note', 'billDate', 'imagePath', 'createTime']
  };
  static readonly PREFERENCES_NAME: string = 'LightLedgerStore';
  // 月预算以分为单位，0 表示未设置。
  static readonly KEY_MONTHLY_BUDGET: string = 'monthlyBudget';
  static readonly KEY_HIDE_AMOUNT: string = 'hideAmount';
  // 汇率缓存序列化为 JSON 字符串。
  static readonly KEY_RATE_CACHE: string = 'rateCache';
  static readonly KEY_LAST_CURRENCY: string = 'lastCurrency';
  static readonly KEY_SAMPLE_IMPORTED: string = 'sampleImported';
  // 接口以人民币为基准货币。
  static readonly RATE_API_URL: string = 'https://open.er-api.com/v6/latest/CNY';
  // 用本机地址模拟请求失败。
  static readonly RATE_API_URL_UNREACHABLE: string = 'https://127.0.0.1:9/v6/latest/CNY';
  // 网络请求的连接与读取超时（毫秒）
  static readonly HTTP_TIMEOUT: number = 10000;
  // 汇率页自动加载时，取回未满 60 分钟的缓存仍有效。
  static readonly RATE_CACHE_VALID_MS: number = 3600000;
  static readonly RATE_ATTRIBUTION: string = 'Rates By Exchange Rate API';
  static readonly RATE_ATTRIBUTION_URL: string = 'https://www.exchangerate-api.com';
  static readonly RECEIPT_DIR: string = 'receipts';
  static readonly LOG_DOMAIN: number = 0x0001;
  static readonly LOG_TAG: string = 'LightLedger';
  static readonly IMMERSIVE_ENABLED: boolean = true;
}
