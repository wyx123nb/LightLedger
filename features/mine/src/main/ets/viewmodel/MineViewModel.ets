import { common } from '@kit.AbilityKit';
import {
  BillData,
  BillTable,
  CommonConstants,
  DateUtil,
  EventConstants,
  EventUtil,
  FileUtil,
  Logger,
  PreferencesUtil
} from '@ohos/base';
import { SampleDataBuilder } from './SampleDataBuilder';

export class MineViewModel {
  // 预算以分为单位，未设置或读取失败时返回 0
  async loadBudget(): Promise<number> {
    return PreferencesUtil.getNumber(CommonConstants.KEY_MONTHLY_BUDGET, 0);
  }

  // 传入 0 取消预算
  async saveBudget(fen: number): Promise<boolean> {
    const saved: boolean = await PreferencesUtil.putNumber(CommonConstants.KEY_MONTHLY_BUDGET, fen);
    if (saved) {
      EventUtil.emit(EventConstants.BUDGET_CHANGED);
    }
    return saved;
  }

  async saveHideAmount(value: boolean): Promise<boolean> {
    return PreferencesUtil.putBoolean(CommonConstants.KEY_HIDE_AMOUNT, value);
  }

  async isSampleImported(): Promise<boolean> {
    return PreferencesUtil.getBoolean(CommonConstants.KEY_SAMPLE_IMPORTED, false);
  }

  // 返回新增笔数，已导入时返回 0，写入失败时返回 -1。
  async importSamples(): Promise<number> {
    if (await this.isSampleImported()) {
      return 0;
    }
    // 先写标记，避免应用在写完账单后意外退出，重启后又导入同一批账单。
    // 若写完标记但还没写入账单就退出，需清空数据后才能再次导入。
    const marked: boolean = await PreferencesUtil.putBoolean(CommonConstants.KEY_SAMPLE_IMPORTED, true);
    if (!marked) {
      return -1;
    }
    const bills: BillData[] = SampleDataBuilder.toBills(SampleDataBuilder.build(), DateUtil.today(), Date.now());
    const count: number = await BillTable.batchInsert(bills);
    if (count <= 0) {
      // 尝试撤销导入标记，成功后才可重试。
      const unmarked: boolean = await PreferencesUtil.delete(CommonConstants.KEY_SAMPLE_IMPORTED);
      if (!unmarked) {
        Logger.warn('示例账单没有导入，“已导入”标记也没能撤销：清空全部数据后才能再次导入');
      }
      return -1;
    }
    EventUtil.emit(EventConstants.BILL_CHANGED);
    return count;
  }

  // 删除账单失败时停止清理。账单删除后，返回值只反映预算和导入标记是否都已清除。
  // 票据清理结果不计入返回值，保留“隐藏金额”设置。
  async clearAll(context: common.Context): Promise<boolean> {
    const deleted: number = await BillTable.deleteAll();
    if (deleted < 0) {
      return false;
    }
    await FileUtil.clearReceipts(context);
    const budgetCleared: boolean = await PreferencesUtil.delete(CommonConstants.KEY_MONTHLY_BUDGET);
    const flagCleared: boolean = await PreferencesUtil.delete(CommonConstants.KEY_SAMPLE_IMPORTED);
    EventUtil.emit(EventConstants.BILL_CHANGED);
    EventUtil.emit(EventConstants.BUDGET_CHANGED);
    return budgetCleared && flagCleared;
  }

  // 查询失败时也返回 0
  async countBills(): Promise<number> {
    return BillTable.count();
  }

  // 没有缓存时也视为清除成功
  async clearRateCache(): Promise<boolean> {
    const cleared: boolean = await PreferencesUtil.delete(CommonConstants.KEY_RATE_CACHE);
    if (cleared) {
      EventUtil.emit(EventConstants.RATE_CACHE_CLEARED);
    }
    return cleared;
  }
}
