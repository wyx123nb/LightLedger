import { BillData, BillTable } from '@ohos/base';

export class StatViewModel {
  // 查询某个月（'YYYY-MM'）的全部账单，支出和收入都在里面；查询失败时返回空列表
  async loadMonth(yearMonth: string): Promise<BillData[]> {
    return BillTable.queryByMonth(yearMonth);
  }
}
