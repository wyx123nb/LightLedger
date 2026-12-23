import { BillData, BillTable, EventConstants, EventUtil } from '@ohos/base';

export class BillViewModel {
  // 查询某个月（'YYYY-MM'）的账单：日期新的在前，同一天内后记的在前；查询失败时返回空列表
  async loadMonth(yearMonth: string): Promise<BillData[]> {
    return BillTable.queryByMonth(yearMonth);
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
}
