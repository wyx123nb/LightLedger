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
  // 读取每月预算（分）；没有设置预算或读取失败时返回 0
  async loadBudget(): Promise<number> {
    return PreferencesUtil.getNumber(CommonConstants.KEY_MONTHLY_BUDGET, 0);
  }

  // 保存每月预算（分），0 表示不设预算。成功时发出“预算有变化”事件并返回 true；写入失败返回 false
  async saveBudget(fen: number): Promise<boolean> {
    const saved: boolean = await PreferencesUtil.putNumber(CommonConstants.KEY_MONTHLY_BUDGET, fen);
    if (saved) {
      EventUtil.emit(EventConstants.BUDGET_CHANGED);
    }
    return saved;
  }

  // 保存“隐藏金额”开关；写入失败返回 false
  async saveHideAmount(value: boolean): Promise<boolean> {
    return PreferencesUtil.putBoolean(CommonConstants.KEY_HIDE_AMOUNT, value);
  }

  async isSampleImported(): Promise<boolean> {
    return PreferencesUtil.getBoolean(CommonConstants.KEY_SAMPLE_IMPORTED, false);
  }

  // 导入示例账单（上月与本月各 20 条，日期按今天换算）；示例数据只能导入一次。
  // 返回新增的条数；已经导入过时什么都不做，返回 0；失败返回 -1。成功时发出“账单有变化”事件
  async importSamples(): Promise<number> {
    if (await this.isSampleImported()) {
      return 0;
    }
    // 先写导入标记再写账单，避免进程中断后重复入账。若只写了标记，需清空数据后再导入。
    const marked: boolean = await PreferencesUtil.putBoolean(CommonConstants.KEY_SAMPLE_IMPORTED, true);
    if (!marked) {
      return -1;
    }
    const bills: BillData[] = SampleDataBuilder.toBills(SampleDataBuilder.build(), DateUtil.today(), Date.now());
    const count: number = await BillTable.batchInsert(bills);
    if (count <= 0) {
      // 账单没有写入：撤销“已导入”标记，之后可以重新导入
      const unmarked: boolean = await PreferencesUtil.delete(CommonConstants.KEY_SAMPLE_IMPORTED);
      if (!unmarked) {
        Logger.warn('示例账单没有导入，“已导入”标记也没能撤销：清空全部数据后才能再次导入');
      }
      return -1;
    }
    EventUtil.emit(EventConstants.BILL_CHANGED);
    return count;
  }

  // 先删账单，失败时保留其他数据。成功后清票据、预算和导入标记，保留隐藏设置。两项首选项都删除成功才返回 true。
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

  // 账单总数；查询失败时返回 0
  async countBills(): Promise<number> {
    return BillTable.count();
  }

  // 清除成功时通知汇率页。原本没有缓存也算成功。
  async clearRateCache(): Promise<boolean> {
    const cleared: boolean = await PreferencesUtil.delete(CommonConstants.KEY_RATE_CACHE);
    if (cleared) {
      EventUtil.emit(EventConstants.RATE_CACHE_CLEARED);
    }
    return cleared;
  }
}
