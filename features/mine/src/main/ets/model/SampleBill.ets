// 导入时根据月份偏移和日号换算实际日期。
export class SampleBill {
  // 相对本月的月份偏移：0 本月，-1 上月
  monthOffset: number = 0;
  // 几号；导入时换算成不晚于今天的实际日期
  day: number = 1;
  // 类型：0 支出，1 收入
  type: number = 0;
  // 金额，单位为分
  amount: number = 0;
  // 分类 id，见 CategoryModel
  categoryId: number = 1;
  note: string = '';
}
