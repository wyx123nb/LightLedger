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
  // 查询某个月（'YYYY-MM'）的账单：日期新的在前，同一天内后记的在前；查询失败时返回空列表
  async loadMonth(yearMonth: string): Promise<BillData[]> {
    return BillTable.queryByMonth(yearMonth);
  }

  // 读取每月预算（分）；没有设置预算或读取失败时返回 0
  async loadBudget(): Promise<number> {
    return PreferencesUtil.getNumber(CommonConstants.KEY_MONTHLY_BUDGET, 0);
  }

  // 按 id 查询一笔账单；账单不存在或查询失败时返回 null
  async loadBill(billId: number): Promise<BillData | null> {
    return BillTable.queryById(billId);
  }

  // 搜索账单：备注或分类名称包含关键字的账单，type 为 TYPE_ALL 时不限类型；排序与 loadMonth 相同，
  // 最多返回 SEARCH_LIMIT 条。关键字里的 % 和 _ 会被忽略；查询失败时返回空列表
  async search(keyword: string, type: number): Promise<BillData[]> {
    return BillTable.search(keyword, type);
  }

  // 保存账单：id 小于 0 时新增，否则按 id 修改。
  // 成功时发出“账单有变化”事件并返回账单 id；失败返回 -1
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

  // 删除账单：先删除数据库里的记录，再删除它的票据图片（有的话）。
  // 成功时发出“账单有变化”事件并返回 true；记录没有删掉时返回 false，不删图片也不发事件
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
