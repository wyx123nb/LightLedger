import { BillData } from './BillData';

// 统计金额的单位为分。

// 月度汇总
export class MonthSummary {
  income: number = 0;
  expense: number = 0;
  // 结余 = 收入 - 支出
  balance: number = 0;
  count: number = 0;
}

// 按天分组的账单
export class DaySection {
  // 日期，YYYY-MM-DD
  date: string = '';
  income: number = 0;
  expense: number = 0;
  bills: BillData[] = [];
}

// 分类占比
export class CategoryShare {
  categoryId: number = 0;
  name: string = '';
  icon: string = '';
  amount: number = 0;
  // 百分比，保留一位小数
  percent: number = 0;
  count: number = 0;
}

// 每日合计
export class DayTotal {
  // 几号，从 1 开始
  day: number = 0;
  amount: number = 0;
}
