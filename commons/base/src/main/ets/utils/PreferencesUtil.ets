import { preferences } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { CommonConstants } from '../constants/CommonConstants';
import { Logger } from './Logger';

// 读取失败或类型不符时返回默认值。写入和删除会立即保存，未初始化或操作失败时返回 false。
export class PreferencesUtil {
  private static store: preferences.Preferences | null = null;

  // 打开首选项文件，应用启动时调用一次；重复调用没有副作用
  static async init(context: common.Context): Promise<void> {
    if (PreferencesUtil.store !== null) {
      return;
    }
    try {
      // 各模块用应用级上下文访问同一份首选项。
      const options: preferences.Options = { name: CommonConstants.PREFERENCES_NAME };
      PreferencesUtil.store = await preferences.getPreferences(context.getApplicationContext(), options);
    } catch (err) {
      PreferencesUtil.logFailure('init', err as BusinessError);
    }
  }

  static async putString(key: string, value: string): Promise<boolean> {
    return PreferencesUtil.putValue(key, value);
  }

  static async putNumber(key: string, value: number): Promise<boolean> {
    return PreferencesUtil.putValue(key, value);
  }

  static async putBoolean(key: string, value: boolean): Promise<boolean> {
    return PreferencesUtil.putValue(key, value);
  }

  static async getString(key: string, defValue: string): Promise<string> {
    const value: preferences.ValueType = await PreferencesUtil.getValue(key, defValue);
    return typeof value === 'string' ? value : defValue;
  }

  static async getNumber(key: string, defValue: number): Promise<number> {
    const value: preferences.ValueType = await PreferencesUtil.getValue(key, defValue);
    return typeof value === 'number' ? value : defValue;
  }

  static async getBoolean(key: string, defValue: boolean): Promise<boolean> {
    const value: preferences.ValueType = await PreferencesUtil.getValue(key, defValue);
    return typeof value === 'boolean' ? value : defValue;
  }

  // 键不存在也视为删除成功。
  static async delete(key: string): Promise<boolean> {
    const store: preferences.Preferences | null = PreferencesUtil.readyStore('delete');
    if (store === null) {
      return false;
    }
    try {
      await store.delete(key);
      await store.flush();
      return true;
    } catch (err) {
      PreferencesUtil.logFailure('delete ' + key, err as BusinessError);
      return false;
    }
  }

  // 仅在写入并刷新文件后返回 true。
  private static async putValue(key: string, value: preferences.ValueType): Promise<boolean> {
    const store: preferences.Preferences | null = PreferencesUtil.readyStore('put');
    if (store === null) {
      return false;
    }
    try {
      await store.put(key, value);
      await store.flush();
      return true;
    } catch (err) {
      PreferencesUtil.logFailure('put ' + key, err as BusinessError);
      return false;
    }
  }

  private static async getValue(key: string, defValue: preferences.ValueType): Promise<preferences.ValueType> {
    const store: preferences.Preferences | null = PreferencesUtil.readyStore('get');
    if (store === null) {
      return defValue;
    }
    try {
      return await store.get(key, defValue);
    } catch (err) {
      PreferencesUtil.logFailure('get ' + key, err as BusinessError);
      return defValue;
    }
  }

  // 取出已打开的首选项；尚未初始化时记录日志并返回 null
  private static readyStore(action: string): preferences.Preferences | null {
    if (PreferencesUtil.store === null) {
      Logger.warn(`首选项未初始化，${action} 未执行`);
    }
    return PreferencesUtil.store;
  }

  private static logFailure(action: string, err: BusinessError): void {
    Logger.error(`首选项 ${action} 失败：code=${err.code}，message=${err.message}`);
  }
}
