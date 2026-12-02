import { BillData, BillTable } from '@ohos/base';

export class StatViewModel {
  // 按 YYYY-MM 查询当月全部收支，查询失败时返回空列表。
  async loadMonth(yearMonth: string): Promise<BillData[]> {
    return BillTable.queryByMonth(yearMonth);
  }
}
