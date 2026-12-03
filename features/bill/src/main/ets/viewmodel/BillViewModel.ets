import { common } from '@kit.AbilityKit';
import {
  BillData,
  BillTable,
  CommonConstants,
  EventConstants,
  EventUtil,
  FileUtil,
  PreferencesUtil
} from '@ohos/base';

export class BillViewModel {
  // 按 YYYY-MM 查询，日期和同日账单的 id 均按降序排列。查询失败返回空列表。
  async loadMonth(yearMonth: string): Promise<BillData[]> {
    return BillTable.queryByMonth(yearMonth);
  }

  // 预算以分为单位，未设置或读取失败时返回 0。
  async loadBudget(): Promise<number> {
    return PreferencesUtil.getNumber(CommonConstants.KEY_MONTHLY_BUDGET, 0);
  }

  // 账单不存在或查询失败时返回 null。
  async loadBill(billId: number): Promise<BillData | null> {
    return BillTable.queryById(billId);
  }

  // 跨月搜索，最多返回最近 SEARCH_LIMIT 条。关键字和类型的筛选规则见 BillTable.search。
  async search(keyword: string, type: number): Promise<BillData[]> {
    return BillTable.search(keyword, type);
  }

  // 负 id 表示新增。保存成功后通知订阅者并返回账单 id，失败返回 -1。
  async saveBill(bill: BillData): Promise<number> {
    let billId: number = -1;
    if (bill.id < 0) {
      billId = await BillTable.insertData(bill);
    } else if (await BillTable.updateData(bill) === 1) {
      billId = bill.id;
    }
    if (billId <= 0) {
      return -1;
    }
    EventUtil.emit(EventConstants.BILL_CHANGED);
    return billId;
  }

  // 删除结果以数据库为准。只有记录删除成功后才清理票据并通知订阅者。
  async deleteBill(context: common.Context, bill: BillData): Promise<boolean> {
    if (await BillTable.deleteData(bill.id) !== 1) {
      return false;
    }
    if (bill.imagePath.length > 0) {
      await FileUtil.deleteReceipt(context, bill.imagePath);
    }
    EventUtil.emit(EventConstants.BILL_CHANGED);
    return true;
  }
}
