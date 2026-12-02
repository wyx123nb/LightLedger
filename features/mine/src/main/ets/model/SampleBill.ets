export class SampleBill {
  // 0 表示本月，-1 表示上月
  monthOffset: number = 0;
  // 导入时按实际月份和当天日期折算
  day: number = 1;
  // 0 支出，1 收入
  type: number = 0;
  // 金额以分为单位
  amount: number = 0;
  categoryId: number = 1;
  note: string = '';
}
