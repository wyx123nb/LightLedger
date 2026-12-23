import { describe, expect, it } from '@ohos/hypium';
import { BillConstants } from '../main/ets/constants/BillConstants';
import { BillData } from '../main/ets/model/BillData';
import { CategoryShare, DaySection, DayTotal, MonthSummary } from '../main/ets/model/StatData';
import { BillStatUtil } from '../main/ets/utils/BillStatUtil';

const EXPENSE: number = BillConstants.TYPE_EXPENSE;
const INCOME: number = BillConstants.TYPE_INCOME;

// 构造一条账单，只填统计会用到的字段
function makeBill(id: number, type: number, amount: number, categoryId: number, billDate: string): BillData {
  const bill: BillData = new BillData();
  bill.id = id;
  bill.type = type;
  bill.amount = amount;
  bill.categoryId = categoryId;
  bill.billDate = billDate;
  return bill;
}

// 支出分类 1..count 各一笔，分类 n 的金额为 (count + 1 - n) * 1000 分；
// 先放奇数分类再放偶数分类，输入顺序并非按金额有序
function billsOfCategories(count: number): BillData[] {
  const bills: BillData[] = [];
  for (let categoryId = 1; categoryId <= count; categoryId += 2) {
    bills.push(makeBill(categoryId, EXPENSE, (count + 1 - categoryId) * 1000, categoryId, '2026-12-03'));
  }
  for (let categoryId = 2; categoryId <= count; categoryId += 2) {
    bills.push(makeBill(categoryId, EXPENSE, (count + 1 - categoryId) * 1000, categoryId, '2026-12-03'));
  }
  return bills;
}

// 将统计结果转为文本，便于核对分组和顺序。
function billIds(bills: BillData[]): string {
  return bills.map((bill: BillData) => bill.id.toString()).join(',');
}

function sectionDates(sections: DaySection[]): string {
  return sections.map((section: DaySection) => section.date).join(',');
}

function shareIds(shares: CategoryShare[]): string {
  return shares.map((share: CategoryShare) => share.categoryId.toString()).join(',');
}

function shareAmounts(shares: CategoryShare[]): string {
  return shares.map((share: CategoryShare) => share.amount.toString()).join(',');
}

function shareCounts(shares: CategoryShare[]): string {
  return shares.map((share: CategoryShare) => share.count.toString()).join(',');
}

function sharePercents(shares: CategoryShare[]): string {
  return shares.map((share: CategoryShare) => share.percent.toString()).join(',');
}

function percentSum(shares: CategoryShare[]): number {
  let sum: number = 0;
  for (let i = 0; i < shares.length; i++) {
    sum += shares[i].percent;
  }
  return sum;
}

function dayNumbers(totals: DayTotal[]): string {
  return totals.map((total: DayTotal) => total.day.toString()).join(',');
}

// 只列出金额非零的日子，格式为 "日:金额"
function nonZeroDays(totals: DayTotal[]): string {
  const parts: string[] = [];
  for (let i = 0; i < totals.length; i++) {
    if (totals[i].amount !== 0) {
      parts.push(totals[i].day.toString() + ':' + totals[i].amount.toString());
    }
  }
  return parts.join(',');
}

export default function billStatUtilTest() {
  describe('BillStatUtilTest', () => {
    it('summarize_emptyListGivesZeros', 0, () => {
      const empty: BillData[] = [];
      const summary: MonthSummary = BillStatUtil.summarize(empty);
      expect(summary.income).assertEqual(0);
      expect(summary.expense).assertEqual(0);
      expect(summary.balance).assertEqual(0);
      expect(summary.count).assertEqual(0);
    });

    it('summarize_singleExpense', 0, () => {
      const bills: BillData[] = [makeBill(1, EXPENSE, 1250, 1, '2026-12-03')];
      const summary: MonthSummary = BillStatUtil.summarize(bills);
      expect(summary.income).assertEqual(0);
      expect(summary.expense).assertEqual(1250);
      expect(summary.balance).assertEqual(-1250);
      expect(summary.count).assertEqual(1);
    });

    it('summarize_singleIncome', 0, () => {
      const bills: BillData[] = [makeBill(1, INCOME, 300000, 101, '2026-12-03')];
      const summary: MonthSummary = BillStatUtil.summarize(bills);
      expect(summary.income).assertEqual(300000);
      expect(summary.expense).assertEqual(0);
      expect(summary.balance).assertEqual(300000);
      expect(summary.count).assertEqual(1);
    });

    it('summarize_addsIncomeAndExpenseSeparately', 0, () => {
      const bills: BillData[] = [
        makeBill(1, EXPENSE, 1250, 1, '2026-12-03'),
        makeBill(2, INCOME, 300000, 101, '2026-12-03'),
        makeBill(3, EXPENSE, 800, 2, '2026-12-02'),
        makeBill(4, INCOME, 5000, 105, '2026-12-01'),
        makeBill(5, EXPENSE, 2000, 3, '2026-11-30')
      ];
      const summary: MonthSummary = BillStatUtil.summarize(bills);
      expect(summary.income).assertEqual(305000);
      expect(summary.expense).assertEqual(4050);
      expect(summary.balance).assertEqual(300950);
      expect(summary.count).assertEqual(5);
    });

    it('summarize_balanceIsNegativeWhenExpenseIsLarger', 0, () => {
      const bills: BillData[] = [
        makeBill(1, INCOME, 1000, 105, '2026-12-03'),
        makeBill(2, EXPENSE, 3500, 1, '2026-12-03')
      ];
      const summary: MonthSummary = BillStatUtil.summarize(bills);
      expect(summary.balance).assertEqual(-2500);
    });

    it('groupByDay_emptyListGivesNoSection', 0, () => {
      const empty: BillData[] = [];
      expect(BillStatUtil.groupByDay(empty).length).assertEqual(0);
    });

    it('groupByDay_singleBillGivesOneSection', 0, () => {
      const bills: BillData[] = [makeBill(7, INCOME, 5000, 105, '2026-12-03')];
      const sections: DaySection[] = BillStatUtil.groupByDay(bills);
      expect(sections.length).assertEqual(1);
      expect(sections[0].date).assertEqual('2026-12-03');
      expect(sections[0].income).assertEqual(5000);
      expect(sections[0].expense).assertEqual(0);
      expect(billIds(sections[0].bills)).assertEqual('7');
    });

    it('groupByDay_sortsSectionsByDateDescending', 0, () => {
      // 输入日期乱序，且跨月、跨年
      const bills: BillData[] = [
        makeBill(1, EXPENSE, 100, 1, '2026-12-01'),
        makeBill(2, EXPENSE, 100, 1, '2027-01-01'),
        makeBill(3, EXPENSE, 100, 1, '2026-11-30'),
        makeBill(4, EXPENSE, 100, 1, '2026-12-31'),
        makeBill(5, EXPENSE, 100, 1, '2026-12-02')
      ];
      const sections: DaySection[] = BillStatUtil.groupByDay(bills);
      expect(sectionDates(sections)).assertEqual('2027-01-01,2026-12-31,2026-12-02,2026-12-01,2026-11-30');
    });

    it('groupByDay_keepsInputOrderInsideDay', 0, () => {
      const bills: BillData[] = [
        makeBill(5, EXPENSE, 100, 1, '2026-12-03'),
        makeBill(8, EXPENSE, 100, 1, '2026-12-02'),
        makeBill(3, EXPENSE, 100, 1, '2026-12-03'),
        makeBill(9, EXPENSE, 100, 1, '2026-12-03'),
        makeBill(1, EXPENSE, 100, 1, '2026-12-02')
      ];
      const sections: DaySection[] = BillStatUtil.groupByDay(bills);
      expect(sections.length).assertEqual(2);
      expect(billIds(sections[0].bills)).assertEqual('5,3,9');
      expect(billIds(sections[1].bills)).assertEqual('8,1');
    });

    it('groupByDay_sumsIncomeAndExpensePerDay', 0, () => {
      const bills: BillData[] = [
        makeBill(1, EXPENSE, 1250, 1, '2026-12-03'),
        makeBill(2, INCOME, 300000, 101, '2026-12-03'),
        makeBill(3, EXPENSE, 800, 2, '2026-12-03'),
        makeBill(4, INCOME, 5000, 105, '2026-12-02')
      ];
      const sections: DaySection[] = BillStatUtil.groupByDay(bills);
      expect(sections.length).assertEqual(2);
      expect(sections[0].date).assertEqual('2026-12-03');
      expect(sections[0].expense).assertEqual(2050);
      expect(sections[0].income).assertEqual(300000);
      expect(sections[1].date).assertEqual('2026-12-02');
      expect(sections[1].expense).assertEqual(0);
      expect(sections[1].income).assertEqual(5000);
    });

    it('categoryShares_emptyListGivesNoShare', 0, () => {
      const empty: BillData[] = [];
      expect(BillStatUtil.categoryShares(empty, EXPENSE, 8).length).assertEqual(0);
    });

    it('categoryShares_noBillOfTypeGivesNoShare', 0, () => {
      const bills: BillData[] = [makeBill(1, INCOME, 300000, 101, '2026-12-03')];
      expect(BillStatUtil.categoryShares(bills, EXPENSE, 8).length).assertEqual(0);
    });

    it('categoryShares_singleBillTakesWholeShare', 0, () => {
      const bills: BillData[] = [makeBill(1, EXPENSE, 1250, 1, '2026-12-03')];
      const shares: CategoryShare[] = BillStatUtil.categoryShares(bills, EXPENSE, 8);
      expect(shares.length).assertEqual(1);
      expect(shares[0].categoryId).assertEqual(1);
      expect(shares[0].name).assertEqual('餐饮');
      expect(shares[0].icon.codePointAt(0)).assertEqual(0x1F35C);
      expect(shares[0].amount).assertEqual(1250);
      expect(shares[0].percent).assertEqual(100);
      expect(shares[0].count).assertEqual(1);
    });

    it('categoryShares_groupsByCategoryAndSortsByAmountDesc', 0, () => {
      const bills: BillData[] = [
        makeBill(1, EXPENSE, 1000, 1, '2026-12-03'),
        makeBill(2, EXPENSE, 500, 3, '2026-12-03'),
        makeBill(3, EXPENSE, 3000, 2, '2026-12-02'),
        makeBill(4, EXPENSE, 500, 1, '2026-12-01'),
        makeBill(5, INCOME, 300000, 101, '2026-12-01')
      ];
      const shares: CategoryShare[] = BillStatUtil.categoryShares(bills, EXPENSE, 8);
      expect(shareIds(shares)).assertEqual('2,1,3');
      expect(shareAmounts(shares)).assertEqual('3000,1500,500');
      expect(shareCounts(shares)).assertEqual('1,2,1');
      expect(sharePercents(shares)).assertEqual('60,30,10');
      expect(shares[0].name).assertEqual('交通');
      expect(shares[1].name).assertEqual('餐饮');
      expect(shares[2].name).assertEqual('购物');
    });

    it('categoryShares_countsOnlyBillsOfRequestedType', 0, () => {
      const bills: BillData[] = [
        makeBill(1, EXPENSE, 1000, 1, '2026-12-03'),
        makeBill(2, INCOME, 100000, 105, '2026-12-03'),
        makeBill(3, INCOME, 300000, 101, '2026-12-02')
      ];
      const shares: CategoryShare[] = BillStatUtil.categoryShares(bills, INCOME, 8);
      expect(shareIds(shares)).assertEqual('101,105');
      expect(shareAmounts(shares)).assertEqual('300000,100000');
      expect(sharePercents(shares)).assertEqual('75,25');
      expect(shares[0].name).assertEqual('工资');
      expect(shares[1].name).assertEqual('红包');
    });

    it('categoryShares_percentHasOneDecimal', 0, () => {
      const twoToOne: BillData[] = [
        makeBill(1, EXPENSE, 2000, 1, '2026-12-03'),
        makeBill(2, EXPENSE, 1000, 2, '2026-12-03')
      ];
      expect(sharePercents(BillStatUtil.categoryShares(twoToOne, EXPENSE, 8))).assertEqual('66.7,33.3');
      const thirds: BillData[] = [
        makeBill(1, EXPENSE, 1000, 1, '2026-12-03'),
        makeBill(2, EXPENSE, 1000, 2, '2026-12-03'),
        makeBill(3, EXPENSE, 1000, 3, '2026-12-03')
      ];
      expect(sharePercents(BillStatUtil.categoryShares(thirds, EXPENSE, 8))).assertEqual('33.3,33.3,33.3');
    });

    it('categoryShares_equalAmountsOrderByCategoryId', 0, () => {
      const bills: BillData[] = [
        makeBill(1, EXPENSE, 1000, 5, '2026-12-03'),
        makeBill(2, EXPENSE, 1000, 2, '2026-12-03'),
        makeBill(3, EXPENSE, 1000, 9, '2026-12-03')
      ];
      expect(shareIds(BillStatUtil.categoryShares(bills, EXPENSE, 8))).assertEqual('2,5,9');
    });

    it('categoryShares_zeroTotalGivesZeroPercent', 0, () => {
      const bills: BillData[] = [makeBill(1, EXPENSE, 0, 1, '2026-12-03')];
      const shares: CategoryShare[] = BillStatUtil.categoryShares(bills, EXPENSE, 8);
      expect(shares.length).assertEqual(1);
      expect(shares[0].amount).assertEqual(0);
      expect(shares[0].percent).assertEqual(0);
    });

    it('categoryShares_unknownCategoryCountsAsOther', 0, () => {
      // 分类表里没有 50，按支出“其他”（id 12）归并
      const bills: BillData[] = [
        makeBill(1, EXPENSE, 700, 50, '2026-12-03'),
        makeBill(2, EXPENSE, 300, 12, '2026-12-03')
      ];
      const shares: CategoryShare[] = BillStatUtil.categoryShares(bills, EXPENSE, 8);
      expect(shares.length).assertEqual(1);
      expect(shares[0].categoryId).assertEqual(12);
      expect(shares[0].name).assertEqual('其他');
      expect(shares[0].amount).assertEqual(1000);
      expect(shares[0].count).assertEqual(2);
    });

    it('categoryShares_keepsAllWhenNotBeyondMaxCount', 0, () => {
      const shares: CategoryShare[] = BillStatUtil.categoryShares(billsOfCategories(8), EXPENSE, 8);
      expect(shareIds(shares)).assertEqual('1,2,3,4,5,6,7,8');
      expect(shareAmounts(shares)).assertEqual('8000,7000,6000,5000,4000,3000,2000,1000');
    });

    it('categoryShares_mergesRestBeyondMaxCount', 0, () => {
      // 10 个分类，金额 10000..1000，合计 55000；第 9、10 名并入“其余分类”
      const shares: CategoryShare[] = BillStatUtil.categoryShares(billsOfCategories(10), EXPENSE, 8);
      expect(shares.length).assertEqual(9);
      expect(shareIds(shares)).assertEqual('1,2,3,4,5,6,7,8,-1');
      expect(shareAmounts(shares)).assertEqual('10000,9000,8000,7000,6000,5000,4000,3000,3000');
      expect(shares[8].categoryId).assertEqual(BillConstants.REST_SHARE_ID);
      expect(shares[8].name).assertEqual('其余分类');
      expect(shares[8].icon.codePointAt(0)).assertEqual(0x1F4CA);
      expect(shares[8].count).assertEqual(2);
    });

    it('categoryShares_percentSumIsAboutHundredAfterMerging', 0, () => {
      const shares: CategoryShare[] = BillStatUtil.categoryShares(billsOfCategories(10), EXPENSE, 8);
      expect(sharePercents(shares)).assertEqual('18.2,16.4,14.5,12.7,10.9,9.1,7.3,5.5,5.5');
      // 各项四舍五入到一位小数，合计允许有不到 0.5 的偏差
      expect(Math.abs(percentSum(shares) - 100)).assertLess(0.5);
    });

    it('categoryShares_mergesSingleLeftoverCategory', 0, () => {
      // 9 个分类，金额 9000..1000：只有第 9 名也照样并入“其余分类”
      const shares: CategoryShare[] = BillStatUtil.categoryShares(billsOfCategories(9), EXPENSE, 8);
      expect(shareIds(shares)).assertEqual('1,2,3,4,5,6,7,8,-1');
      expect(shareAmounts(shares)).assertEqual('9000,8000,7000,6000,5000,4000,3000,2000,1000');
      expect(shares[8].count).assertEqual(1);
    });

    it('categoryShares_restStaysLastEvenWhenLarger', 0, () => {
      // 12 个分类，金额 12000..1000：其余 4 类合计 10000，大于第 8 名的 5000，仍排在最后
      const shares: CategoryShare[] = BillStatUtil.categoryShares(billsOfCategories(12), EXPENSE, 8);
      expect(shareIds(shares)).assertEqual('1,2,3,4,5,6,7,8,-1');
      expect(shareAmounts(shares)).assertEqual('12000,11000,10000,9000,8000,7000,6000,5000,10000');
      expect(shares[8].count).assertEqual(4);
      expect(Math.abs(percentSum(shares) - 100)).assertLess(0.5);
    });

    it('categoryShares_restSumsAmountAndCount', 0, () => {
      const bills: BillData[] = [
        makeBill(1, EXPENSE, 1000, 3, '2026-12-03'),
        makeBill(2, EXPENSE, 5000, 1, '2026-12-03'),
        makeBill(3, EXPENSE, 400, 4, '2026-12-02'),
        makeBill(4, EXPENSE, 3000, 2, '2026-12-02'),
        makeBill(5, EXPENSE, 500, 3, '2026-12-01')
      ];
      const shares: CategoryShare[] = BillStatUtil.categoryShares(bills, EXPENSE, 2);
      expect(shareIds(shares)).assertEqual('1,2,-1');
      expect(shareAmounts(shares)).assertEqual('5000,3000,1900');
      expect(shareCounts(shares)).assertEqual('1,1,3');
      expect(sharePercents(shares)).assertEqual('50.5,30.3,19.2');
    });

    it('categoryShares_defaultMaxCountFitsDataPanel', 0, () => {
      // DataPanel 最多显示 9 段：默认上限 + “其余分类”不能超过 9 项
      const shares: CategoryShare[] =
        BillStatUtil.categoryShares(billsOfCategories(12), EXPENSE, BillConstants.SHARE_MAX_COUNT);
      expect(shares.length).assertLessOrEqual(9);
      expect(shares[shares.length - 1].categoryId).assertEqual(BillConstants.REST_SHARE_ID);
    });

    it('dailyTotals_hasOneEntryPerDayOfMonth', 0, () => {
      const empty: BillData[] = [];
      expect(BillStatUtil.dailyTotals(empty, EXPENSE, '2026-12').length).assertEqual(31);
      expect(BillStatUtil.dailyTotals(empty, EXPENSE, '2026-11').length).assertEqual(30);
      expect(BillStatUtil.dailyTotals(empty, EXPENSE, '2026-02').length).assertEqual(28);
      expect(BillStatUtil.dailyTotals(empty, EXPENSE, '2024-02').length).assertEqual(29);
    });

    it('dailyTotals_numbersDaysFromOneAndFillsZero', 0, () => {
      const empty: BillData[] = [];
      const totals: DayTotal[] = BillStatUtil.dailyTotals(empty, EXPENSE, '2026-02');
      expect(dayNumbers(totals))
        .assertEqual('1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28');
      expect(nonZeroDays(totals)).assertEqual('');
    });

    it('dailyTotals_sumsAmountsOfTypePerDay', 0, () => {
      const bills: BillData[] = [
        makeBill(1, EXPENSE, 1250, 1, '2026-12-03'),
        makeBill(2, EXPENSE, 500, 2, '2026-12-03'),
        makeBill(3, INCOME, 300000, 101, '2026-12-03'),
        makeBill(4, EXPENSE, 2000, 3, '2026-12-01'),
        makeBill(5, EXPENSE, 800, 1, '2026-12-31'),
        makeBill(6, INCOME, 5000, 105, '2026-12-15')
      ];
      expect(nonZeroDays(BillStatUtil.dailyTotals(bills, EXPENSE, '2026-12'))).assertEqual('1:2000,3:1750,31:800');
      expect(nonZeroDays(BillStatUtil.dailyTotals(bills, INCOME, '2026-12'))).assertEqual('3:300000,15:5000');
    });

    it('dailyTotals_ignoresBillsOfOtherMonths', 0, () => {
      // 上月、去年同月、明年 1 月的同一天都不属于 2026-12
      const bills: BillData[] = [
        makeBill(1, EXPENSE, 100, 1, '2026-11-03'),
        makeBill(2, EXPENSE, 200, 1, '2025-12-03'),
        makeBill(3, EXPENSE, 400, 1, '2027-01-03'),
        makeBill(4, EXPENSE, 800, 1, '2026-12-03')
      ];
      expect(nonZeroDays(BillStatUtil.dailyTotals(bills, EXPENSE, '2026-12'))).assertEqual('3:800');
    });

    it('dailyTotals_countsLeapDay', 0, () => {
      const bills: BillData[] = [makeBill(1, EXPENSE, 990, 1, '2024-02-29')];
      const totals: DayTotal[] = BillStatUtil.dailyTotals(bills, EXPENSE, '2024-02');
      expect(totals.length).assertEqual(29);
      expect(nonZeroDays(totals)).assertEqual('29:990');
    });

    it('dailyTotals_ignoresDayOutsideMonth', 0, () => {
      // 2 月没有 30 日，也没有 0 日：这样的脏数据不计入，也不能越界
      const bills: BillData[] = [
        makeBill(1, EXPENSE, 100, 1, '2026-02-30'),
        makeBill(2, EXPENSE, 400, 1, '2026-02-00'),
        makeBill(3, EXPENSE, 250, 1, '2026-02-28')
      ];
      const totals: DayTotal[] = BillStatUtil.dailyTotals(bills, EXPENSE, '2026-02');
      expect(totals.length).assertEqual(28);
      expect(nonZeroDays(totals)).assertEqual('28:250');
    });

    it('budgetPercent_isZeroWithoutBudget', 0, () => {
      expect(BillStatUtil.budgetPercent(5000, 0)).assertEqual(0);
      expect(BillStatUtil.budgetPercent(0, 0)).assertEqual(0);
    });

    it('budgetPercent_isProportionOfBudget', 0, () => {
      expect(BillStatUtil.budgetPercent(0, 10000)).assertEqual(0);
      expect(BillStatUtil.budgetPercent(2500, 10000)).assertEqual(25);
      expect(BillStatUtil.budgetPercent(5000, 10000)).assertEqual(50);
    });

    it('budgetPercent_roundsDownToInteger', 0, () => {
      // 向下取整：不足 1% 的部分不计
      expect(BillStatUtil.budgetPercent(3333, 10000)).assertEqual(33);
      expect(BillStatUtil.budgetPercent(6666, 10000)).assertEqual(66);
      expect(BillStatUtil.budgetPercent(1, 300)).assertEqual(0);
    });

    it('budgetPercent_staysBelowHundredUntilBudgetIsReached', 0, () => {
      // 预算还没用完时最多是 99，不会提前显示 100
      expect(BillStatUtil.budgetPercent(9950, 10000)).assertEqual(99);
      expect(BillStatUtil.budgetPercent(9999, 10000)).assertEqual(99);
      expect(BillStatUtil.budgetPercent(9999999998, 9999999999)).assertEqual(99);
    });

    it('budgetPercent_isHundredOnceBudgetIsReached', 0, () => {
      // 刚好用完预算是 100，超支时封顶为 100
      expect(BillStatUtil.budgetPercent(10000, 10000)).assertEqual(100);
      expect(BillStatUtil.budgetPercent(10001, 10000)).assertEqual(100);
      expect(BillStatUtil.budgetPercent(15000, 10000)).assertEqual(100);
      expect(BillStatUtil.budgetPercent(9999999999, 1)).assertEqual(100);
    });

    it('isOverBudget_falseWithoutBudget', 0, () => {
      expect(BillStatUtil.isOverBudget(5000, 0)).assertFalse();
    });

    it('isOverBudget_falseUpToBudget', 0, () => {
      expect(BillStatUtil.isOverBudget(0, 10000)).assertFalse();
      expect(BillStatUtil.isOverBudget(9999, 10000)).assertFalse();
      // 刚好用完预算不算超支
      expect(BillStatUtil.isOverBudget(10000, 10000)).assertFalse();
    });

    it('isOverBudget_trueAboveBudget', 0, () => {
      expect(BillStatUtil.isOverBudget(10001, 10000)).assertTrue();
      expect(BillStatUtil.isOverBudget(25000, 10000)).assertTrue();
    });
  });
}
