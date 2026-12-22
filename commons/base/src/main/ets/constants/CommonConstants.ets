import { relationalStore } from '@kit.ArkData';
import { TableConfig } from '../model/TableConfig';

// 这里引用了系统 API。供本地单元测试使用的纯常量放在 BillConstants。
export class CommonConstants {
  static readonly STORE_CONFIG: relationalStore.StoreConfig = {
    name: 'LightLedger.db',
    securityLevel: relationalStore.SecurityLevel.S1
  };
  // 账单表：表名、建表语句与列名。note、imagePath 为 NOT NULL DEFAULT ''，读取时不会遇到 NULL
  static readonly BILL_TABLE: TableConfig = {
    tableName: 'bill',
    sqlCreate: "CREATE TABLE IF NOT EXISTS bill(id INTEGER PRIMARY KEY AUTOINCREMENT, type INTEGER NOT NULL, " +
      "amount INTEGER NOT NULL, categoryId INTEGER NOT NULL, note TEXT NOT NULL DEFAULT '', " +
      "billDate TEXT NOT NULL, imagePath TEXT NOT NULL DEFAULT '', createTime INTEGER NOT NULL)",
    columns: ['id', 'type', 'amount', 'categoryId', 'note', 'billDate', 'imagePath', 'createTime']
  };
  static readonly PREFERENCES_NAME: string = 'LightLedgerStore';
  // 首选项键：月预算（分，0 表示未设置）
  static readonly KEY_MONTHLY_BUDGET: string = 'monthlyBudget';
  static readonly KEY_HIDE_AMOUNT: string = 'hideAmount';
  // 首选项键：汇率缓存（JSON 文本）
  static readonly KEY_RATE_CACHE: string = 'rateCache';
  static readonly KEY_LAST_CURRENCY: string = 'lastCurrency';
  static readonly KEY_SAMPLE_IMPORTED: string = 'sampleImported';
  // 汇率接口地址（以人民币为基准）
  static readonly RATE_API_URL: string = 'https://open.er-api.com/v6/latest/CNY';
  // 无法连通的地址，用于演示网络异常
  static readonly RATE_API_URL_UNREACHABLE: string = 'https://127.0.0.1:9/v6/latest/CNY';
  // 网络请求的连接与读取超时（毫秒）
  static readonly HTTP_TIMEOUT: number = 10000;
  // 汇率缓存有效期（毫秒），即 60 分钟
  static readonly RATE_CACHE_VALID_MS: number = 3600000;
  // 汇率数据来源署名及其链接
  static readonly RATE_ATTRIBUTION: string = 'Rates By Exchange Rate API';
  static readonly RATE_ATTRIBUTION_URL: string = 'https://www.exchangerate-api.com';
  // 票据图片目录名，位于应用级 filesDir 之下
  static readonly RECEIPT_DIR: string = 'receipts';
  static readonly LOG_DOMAIN: number = 0x0001;
  static readonly LOG_TAG: string = 'LightLedger';
  static readonly IMMERSIVE_ENABLED: boolean = true;
}
