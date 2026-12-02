import { BillConstants } from '../constants/BillConstants';
import { BillData } from '../model/BillData';
import { CategoryData } from '../model/CategoryData';
import { CategoryModel } from '../model/CategoryModel';
import { CategoryShare, DaySection, DayTotal, MonthSummary } from '../model/StatData';
import { DateUtil } from './DateUtil';

// 所有金额均以分为单位。
export class BillStatUtil {
  static summarize(bills: BillData[]): MonthSummary {
    const summary: MonthSummary = new MonthSummary();
    summary.income = BillStatUtil.sumOfType(bills, BillConstants.TYPE_INCOME);
    summary.expense = BillStatUtil.sumOfType(bills, BillConstants.TYPE_EXPENSE);
    summary.balance = summary.income - summary.expense;
    summary.count = bills.length;
    return summary;
  }

  // 按日期倒序分组，同一天内保持原顺序。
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

  // 按金额降序排列，前 maxCount 类单列，剩余分类合并到末项。占比保留一位小数。
  static categoryShares(bills: BillData[], type: number, maxCount: number): CategoryShare[] {
    const shares: CategoryShare[] = [];
    const shareOfCategory: Map<number, CategoryShare> = new Map();
    let total: number = 0;
    for (let i = 0; i < bills.length; i++) {
      const bill: BillData = bills[i];
      if (bill.type !== type) {
        continue;
      }
      // 按查到的分类 id 汇总，让未知分类与同号段的“其他”合并。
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
    // 金额相同时按分类 id 升序，保持排名稳定。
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

  // 按收支类型统计当月每天的金额，无账单的日期补 0。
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
      const billDay: number = DateUtil.dayOfMonth(bill.billDate);
      if (billDay >= 1 && billDay <= days) {
        totals[billDay - 1].amount += bill.amount;
      }
    }
    return totals;
  }

  // 未设置预算时返回 0，用完或超支时返回 100。
  // 向下取整，避免把 99.5% 显示成已用完。
  static budgetPercent(expenseFen: number, budgetFen: number): number {
    if (budgetFen <= 0) {
      return 0;
    }
    if (expenseFen >= budgetFen) {
      return 100;
    }
    return Math.floor(expenseFen * 100 / budgetFen);
  }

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
