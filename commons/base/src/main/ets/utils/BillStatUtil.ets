import { BillConstants } from '../constants/BillConstants';
import { BillData } from '../model/BillData';
import { CategoryData } from '../model/CategoryData';
import { CategoryModel } from '../model/CategoryModel';
import { CategoryShare, DaySection, DayTotal, MonthSummary } from '../model/StatData';
import { DateUtil } from './DateUtil';

// 金额均以分计算，调用方负责读取账单。
export class BillStatUtil {
  static summarize(bills: BillData[]): MonthSummary {
    const summary: MonthSummary = new MonthSummary();
    summary.income = BillStatUtil.sumOfType(bills, BillConstants.TYPE_INCOME);
    summary.expense = BillStatUtil.sumOfType(bills, BillConstants.TYPE_EXPENSE);
    summary.balance = summary.income - summary.expense;
    summary.count = bills.length;
    return summary;
  }

  // 按日期分组：日期从新到旧，同一天内保持传入顺序
  static groupByDay(bills: BillData[]): DaySection[] {
    const sections: DaySection[] = [];
    const sectionOfDate: Map<string, DaySection> = new Map();
    for (let i = 0; i < bills.length; i++) {
      const bill: BillData = bills[i];
      let section: DaySection | undefined = sectionOfDate.get(bill.billDate);
      if (section === undefined) {
        section = new DaySection();
        section.date = bill.billDate;
        sectionOfDate.set(bill.billDate, section);
        sections.push(section);
      }
      section.bills.push(bill);
    }
    for (let i = 0; i < sections.length; i++) {
      sections[i].income = BillStatUtil.sumOfType(sections[i].bills, BillConstants.TYPE_INCOME);
      sections[i].expense = BillStatUtil.sumOfType(sections[i].bills, BillConstants.TYPE_EXPENSE);
    }
    // 日期是定长的 YYYY-MM-DD，直接按字符串比较大小
    sections.sort((a: DaySection, b: DaySection): number => a.date < b.date ? 1 : (a.date > b.date ? -1 : 0));
    return sections;
  }

  // 某类型账单的分类占比：按金额从大到小排列，百分比保留一位小数；
  // 分类数超过 maxCount 时，排在后面的合并为“其余分类”放在最后
  static categoryShares(bills: BillData[], type: number, maxCount: number): CategoryShare[] {
    const shares: CategoryShare[] = [];
    const shareOfCategory: Map<number, CategoryShare> = new Map();
    let total: number = 0;
    for (let i = 0; i < bills.length; i++) {
      const bill: BillData = bills[i];
      if (bill.type !== type) {
        continue;
      }
      // 分类表里没有的 id 会得到“其他”，并与“其他”合并统计
      const category: CategoryData = CategoryModel.findById(bill.categoryId);
      let share: CategoryShare | undefined = shareOfCategory.get(category.id);
      if (share === undefined) {
        share = new CategoryShare();
        share.categoryId = category.id;
        share.name = category.name;
        share.icon = category.icon;
        shareOfCategory.set(category.id, share);
        shares.push(share);
      }
      share.amount += bill.amount;
      share.count++;
      total += bill.amount;
    }
    // 金额相同时按分类 id 从小到大，保证每次结果的顺序一致
    shares.sort((a: CategoryShare, b: CategoryShare): number =>
      a.amount !== b.amount ? b.amount - a.amount : a.categoryId - b.categoryId);
    let result: CategoryShare[] = shares;
    if (shares.length > maxCount) {
      const rest: CategoryShare = new CategoryShare();
      rest.categoryId = BillConstants.REST_SHARE_ID;
      rest.name = BillConstants.REST_SHARE_NAME;
      rest.icon = BillConstants.REST_SHARE_ICON;
      for (let i = maxCount; i < shares.length; i++) {
        rest.amount += shares[i].amount;
        rest.count += shares[i].count;
      }
      result = shares.slice(0, maxCount);
      result.push(rest);
    }
    for (let i = 0; i < result.length; i++) {
      result[i].percent = total > 0 ? Math.round(result[i].amount * 1000 / total) / 10 : 0;
    }
    return result;
  }

  // 某月每天的合计：每天一项（没有账单的日子为 0），只统计该类型且属于该月的账单
  static dailyTotals(bills: BillData[], type: number, yearMonth: string): DayTotal[] {
    const days: number = DateUtil.daysInMonth(yearMonth);
    const totals: DayTotal[] = [];
    for (let day = 1; day <= days; day++) {
      const total: DayTotal = new DayTotal();
      total.day = day;
      totals.push(total);
    }
    const monthPrefix: string = yearMonth + '-';
    for (let i = 0; i < bills.length; i++) {
      const bill: BillData = bills[i];
      if (bill.type !== type || !bill.billDate.startsWith(monthPrefix)) {
        continue;
      }
      // 日号超出当月天数的脏数据不计入
      const billDay: number = DateUtil.dayOfMonth(bill.billDate);
      if (billDay >= 1 && billDay <= days) {
        totals[billDay - 1].amount += bill.amount;
      }
    }
    return totals;
  }

  // 预算使用百分比：0..100 的整数；没有预算（budgetFen <= 0）时为 0。
  // 用完或超出预算时为 100；没用完时向下取整，如 99.5% 记为 99，不会在用完之前就显示 100
  static budgetPercent(expenseFen: number, budgetFen: number): number {
    if (budgetFen <= 0) {
      return 0;
    }
    if (expenseFen >= budgetFen) {
      return 100;
    }
    return Math.floor(expenseFen * 100 / budgetFen);
  }

  // 是否超支：设置了预算且支出大于预算
  static isOverBudget(expenseFen: number, budgetFen: number): boolean {
    return budgetFen > 0 && expenseFen > budgetFen;
  }

  private static sumOfType(bills: BillData[], type: number): number {
    let sum: number = 0;
    for (let i = 0; i < bills.length; i++) {
      if (bills[i].type === type) {
        sum += bills[i].amount;
      }
    }
    return sum;
  }
}
