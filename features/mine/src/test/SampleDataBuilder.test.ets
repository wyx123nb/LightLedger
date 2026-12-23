import { describe, expect, it } from '@ohos/hypium';
import { BillConstants, BillData, CategoryData, CategoryModel, DateUtil } from '@ohos/base';
import { SampleBill } from '../main/ets/model/SampleBill';
import { SampleDataBuilder } from '../main/ets/viewmodel/SampleDataBuilder';

const EXPENSE: number = BillConstants.TYPE_EXPENSE;
const INCOME: number = BillConstants.TYPE_INCOME;
const THIS_MONTH: number = 0;
const LAST_MONTH: number = -1;
const MONTHS: number[] = [THIS_MONTH, LAST_MONTH];
// 用来换算日期的几个“今天”：月初、月末、上月比本月短、闰年 2 月、跨年
const TODAYS: string[] = [
  '2026-12-04', '2026-03-31', '2024-03-15', '2026-01-10',
  '2026-12-01', '2026-12-31', '2026-03-01', '2024-02-29', '2026-01-01'
];

// 构造一条示例账单，只填日期换算会用到的两项
function makeSample(monthOffset: number, day: number): SampleBill {
  const sample: SampleBill = new SampleBill();
  sample.monthOffset = monthOffset;
  sample.day = day;
  return sample;
}

// 把示例账单列成 "月份偏移/日/备注" 的文本，断言失败时能看出是哪几条
function describeSamples(samples: SampleBill[]): string {
  return samples.map((sample: SampleBill) => `${sample.monthOffset}/${sample.day}/${sample.note}`).join(',');
}

function samplesOf(monthOffset: number, categoryId: number): SampleBill[] {
  return SampleDataBuilder.build().filter((sample: SampleBill) =>
    sample.monthOffset === monthOffset && sample.categoryId === categoryId);
}

function monthTotal(monthOffset: number, type: number): number {
  const samples: SampleBill[] = SampleDataBuilder.build();
  let total: number = 0;
  for (let i = 0; i < samples.length; i++) {
    if (samples[i].monthOffset === monthOffset && samples[i].type === type) {
      total += samples[i].amount;
    }
  }
  return total;
}

// 对每个“今天”和每条示例账单换算日期，列出不满足条件的结果（"今天:月份偏移/日->日期"），全部满足时为空串
function wrongDates(isWrong: (date: string, today: string, sample: SampleBill) => boolean): string {
  const samples: SampleBill[] = SampleDataBuilder.build();
  const wrong: string[] = [];
  for (let i = 0; i < TODAYS.length; i++) {
    for (let j = 0; j < samples.length; j++) {
      const date: string = SampleDataBuilder.billDateOf(samples[j], TODAYS[i]);
      if (isWrong(date, TODAYS[i], samples[j])) {
        wrong.push(`${TODAYS[i]}:${samples[j].monthOffset}/${samples[j].day}->${date}`);
      }
    }
  }
  return wrong.join(',');
}

export default function sampleDataBuilderTest() {
  describe('SampleDataBuilderTest', () => {
    it('build_returnsFortyEntries', 0, () => {
      expect(SampleDataBuilder.build().length).assertEqual(40);
    });

    it('build_hasTwentyEntriesPerMonth', 0, () => {
      const samples: SampleBill[] = SampleDataBuilder.build();
      expect(samples.filter((sample: SampleBill) => sample.monthOffset === THIS_MONTH).length).assertEqual(20);
      expect(samples.filter((sample: SampleBill) => sample.monthOffset === LAST_MONTH).length).assertEqual(20);
    });

    it('build_amountsArePositiveIntegersWithinLimit', 0, () => {
      const samples: SampleBill[] = SampleDataBuilder.build();
      expect(samples.length).assertEqual(40);
      const bad: SampleBill[] = samples.filter((sample: SampleBill) => sample.amount <= 0 ||
        sample.amount > BillConstants.MAX_AMOUNT_FEN || Math.floor(sample.amount) !== sample.amount);
      expect(describeSamples(bad)).assertEqual('');
    });

    it('build_typeIsExpenseOrIncome', 0, () => {
      const samples: SampleBill[] = SampleDataBuilder.build();
      expect(samples.length).assertEqual(40);
      const bad: SampleBill[] =
        samples.filter((sample: SampleBill) => sample.type !== EXPENSE && sample.type !== INCOME);
      expect(describeSamples(bad)).assertEqual('');
    });

    it('build_categoryExistsAndMatchesType', 0, () => {
      const samples: SampleBill[] = SampleDataBuilder.build();
      expect(samples.length).assertEqual(40);
      // findById 遇到不存在的 id 会返回“其他”，所以 id 和类型都要核对
      const bad: SampleBill[] = samples.filter((sample: SampleBill) => {
        const category: CategoryData = CategoryModel.findById(sample.categoryId);
        return category.id !== sample.categoryId || category.type !== sample.type;
      });
      expect(describeSamples(bad)).assertEqual('');
    });

    it('build_daysAreDayNumbersOfMonth', 0, () => {
      const samples: SampleBill[] = SampleDataBuilder.build();
      expect(samples.length).assertEqual(40);
      const bad: SampleBill[] = samples.filter((sample: SampleBill) =>
        sample.day < 1 || sample.day > 31 || Math.floor(sample.day) !== sample.day);
      expect(describeSamples(bad)).assertEqual('');
    });

    it('build_notesAreNotEmptyAndWithinMaxLength', 0, () => {
      const samples: SampleBill[] = SampleDataBuilder.build();
      expect(samples.length).assertEqual(40);
      // 备注不超过记账页允许的字数，导入后的账单才能照常编辑
      const bad: SampleBill[] = samples.filter((sample: SampleBill) =>
        sample.note.trim().length === 0 || sample.note.length > BillConstants.NOTE_MAX_LENGTH);
      expect(describeSamples(bad)).assertEqual('');
    });

    it('build_hasSalaryOnDayFiveInBothMonths', 0, () => {
      for (let i = 0; i < MONTHS.length; i++) {
        // 101 工资
        const salaries: SampleBill[] = samplesOf(MONTHS[i], 101);
        expect(salaries.length).assertEqual(1);
        expect(salaries[0].type).assertEqual(INCOME);
        expect(salaries[0].amount).assertEqual(850000);
        expect(salaries[0].day).assertEqual(5);
      }
    });

    it('build_hasRentOnDayOneInBothMonths', 0, () => {
      for (let i = 0; i < MONTHS.length; i++) {
        // 6 住房
        const rents: SampleBill[] = samplesOf(MONTHS[i], 6);
        expect(rents.length).assertEqual(1);
        expect(rents[0].type).assertEqual(EXPENSE);
        expect(rents[0].amount).assertEqual(180000);
        expect(rents[0].day).assertEqual(1);
      }
    });

    it('build_hasEightMealsPerMonthBetween15And68Yuan', 0, () => {
      for (let i = 0; i < MONTHS.length; i++) {
        // 1 餐饮
        const meals: SampleBill[] = samplesOf(MONTHS[i], 1);
        expect(meals.length).assertEqual(8);
        const bad: SampleBill[] = meals.filter((sample: SampleBill) => sample.amount < 1500 || sample.amount > 6800);
        expect(describeSamples(bad)).assertEqual('');
      }
    });

    it('build_hasFixedCategoryMixPerMonth', 0, () => {
      for (let i = 0; i < MONTHS.length; i++) {
        // 交通 3 条、购物 2 条，日用、娱乐、通讯、学习各 1 条
        expect(samplesOf(MONTHS[i], 2).length).assertEqual(3);
        expect(samplesOf(MONTHS[i], 3).length).assertEqual(2);
        expect(samplesOf(MONTHS[i], 4).length).assertEqual(1);
        expect(samplesOf(MONTHS[i], 5).length).assertEqual(1);
        expect(samplesOf(MONTHS[i], 7).length).assertEqual(1);
        expect(samplesOf(MONTHS[i], 9).length).assertEqual(1);
      }
    });

    it('build_hasOneExtraIncomePerMonth', 0, () => {
      for (let i = 0; i < MONTHS.length; i++) {
        // 工资之外每月还有 1 条收入：兼职（103）或红包（105）
        expect(samplesOf(MONTHS[i], 103).length + samplesOf(MONTHS[i], 105).length).assertEqual(1);
        const incomes: SampleBill[] = SampleDataBuilder.build().filter((sample: SampleBill) =>
          sample.monthOffset === MONTHS[i] && sample.type === INCOME);
        expect(incomes.length).assertEqual(2);
      }
    });

    it('build_monthTotalsAreFixed', 0, () => {
      // 两个月的收支合计是固定的，演示时首页和统计页按这组数字核对
      expect(monthTotal(THIS_MONTH, EXPENSE)).assertEqual(256810);
      expect(monthTotal(THIS_MONTH, INCOME)).assertEqual(910000);
      expect(monthTotal(LAST_MONTH, EXPENSE)).assertEqual(278800);
      expect(monthTotal(LAST_MONTH, INCOME)).assertEqual(870000);
    });

    it('build_isDeterministic', 0, () => {
      const first: string = JSON.stringify(SampleDataBuilder.build());
      expect(SampleDataBuilder.build().length).assertEqual(40);
      expect(JSON.stringify(SampleDataBuilder.build())).assertEqual(first);
    });

    it('build_returnsNewObjectsOnEveryCall', 0, () => {
      const first: SampleBill[] = SampleDataBuilder.build();
      expect(first.length).assertEqual(40);
      const snapshot: string = JSON.stringify(first);
      // 改动上一次的结果，不会影响下一次得到的数据
      first[0].amount = 1;
      first.pop();
      expect(JSON.stringify(SampleDataBuilder.build())).assertEqual(snapshot);
    });

    it('billDateOf_thisMonthFoldsDayIntoDaysUpToToday', 0, () => {
      // 今天 4 号：日号在 1..4 之间循环，5 号折算成 1 号，28 号折算成 4 号
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 5), '2026-12-04')).assertEqual('2026-12-01');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 4), '2026-12-04')).assertEqual('2026-12-04');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 28), '2026-12-04')).assertEqual('2026-12-04');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 6), '2026-12-04')).assertEqual('2026-12-02');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 31), '2026-12-04')).assertEqual('2026-12-03');
    });

    it('billDateOf_thisMonthKeepsDayNotAfterToday', 0, () => {
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 1), '2026-12-04')).assertEqual('2026-12-01');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 3), '2026-12-04')).assertEqual('2026-12-03');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 5), '2026-12-31')).assertEqual('2026-12-05');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 28), '2026-12-31')).assertEqual('2026-12-28');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 31), '2026-12-31')).assertEqual('2026-12-31');
    });

    it('billDateOf_thisMonthOnFirstDayIsAlwaysToday', 0, () => {
      // 1 号导入：本月的示例账单只能都记在今天
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 1), '2026-12-01')).assertEqual('2026-12-01');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 5), '2026-12-01')).assertEqual('2026-12-01');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 28), '2026-12-01')).assertEqual('2026-12-01');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 31), '2026-12-01')).assertEqual('2026-12-01');
    });

    it('billDateOf_thisMonthOnSecondAndThirdDay', 0, () => {
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 4), '2026-12-02')).assertEqual('2026-12-02');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 5), '2026-12-02')).assertEqual('2026-12-01');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 3), '2026-12-03')).assertEqual('2026-12-03');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 4), '2026-12-03')).assertEqual('2026-12-01');
      expect(SampleDataBuilder.billDateOf(makeSample(THIS_MONTH, 5), '2026-12-03')).assertEqual('2026-12-02');
    });

    it('billDateOf_lastMonthKeepsDay', 0, () => {
      expect(SampleDataBuilder.billDateOf(makeSample(LAST_MONTH, 1), '2026-12-04')).assertEqual('2026-11-01');
      expect(SampleDataBuilder.billDateOf(makeSample(LAST_MONTH, 5), '2026-12-04')).assertEqual('2026-11-05');
      expect(SampleDataBuilder.billDateOf(makeSample(LAST_MONTH, 30), '2026-12-04')).assertEqual('2026-11-30');
      // 上月的日期与今天是几号无关
      expect(SampleDataBuilder.billDateOf(makeSample(LAST_MONTH, 28), '2026-12-01')).assertEqual('2026-11-28');
    });

    it('billDateOf_lastMonthClampsToItsLastDay', 0, () => {
      // 上月没有这一天时，记在上月的最后一天
      expect(SampleDataBuilder.billDateOf(makeSample(LAST_MONTH, 31), '2026-12-04')).assertEqual('2026-11-30');
      expect(SampleDataBuilder.billDateOf(makeSample(LAST_MONTH, 31), '2026-03-31')).assertEqual('2026-02-28');
      expect(SampleDataBuilder.billDateOf(makeSample(LAST_MONTH, 29), '2026-03-31')).assertEqual('2026-02-28');
      expect(SampleDataBuilder.billDateOf(makeSample(LAST_MONTH, 30), '2024-03-15')).assertEqual('2024-02-29');
      expect(SampleDataBuilder.billDateOf(makeSample(LAST_MONTH, 29), '2024-03-15')).assertEqual('2024-02-29');
    });

    it('billDateOf_lastMonthOfJanuaryIsDecemberOfPreviousYear', 0, () => {
      expect(SampleDataBuilder.billDateOf(makeSample(LAST_MONTH, 5), '2026-01-10')).assertEqual('2025-12-05');
      expect(SampleDataBuilder.billDateOf(makeSample(LAST_MONTH, 31), '2026-01-01')).assertEqual('2025-12-31');
    });

    it('billDateOf_isAlwaysARealDate', 0, () => {
      expect(SampleDataBuilder.build().length).assertEqual(40);
      // 真实存在的日期转成 Date 再转回文本不会变；2 月 30 日这样的日期会变成 3 月的某一天
      expect(wrongDates((date: string) => DateUtil.formatDate(DateUtil.toDate(date)) !== date)).assertEqual('');
    });

    it('billDateOf_isNeverAfterToday', 0, () => {
      expect(SampleDataBuilder.build().length).assertEqual(40);
      // 日期是定长的 YYYY-MM-DD，直接按字符串比较先后
      expect(wrongDates((date: string, today: string) => date.length !== 10 || date > today)).assertEqual('');
    });

    it('billDateOf_staysInItsOwnMonth', 0, () => {
      expect(SampleDataBuilder.build().length).assertEqual(40);
      // 本月的示例账单落在今天所在的月份，上月的落在前一个月
      expect(wrongDates((date: string, today: string, sample: SampleBill) =>
        date.substring(0, 7) !== DateUtil.addMonth(today.substring(0, 7), sample.monthOffset))).assertEqual('');
    });

    it('toBills_createsOneBillPerSample', 0, () => {
      const bills: BillData[] = SampleDataBuilder.toBills(SampleDataBuilder.build(), '2026-12-04', 1000);
      expect(bills.length).assertEqual(40);
    });

    it('toBills_emptyListGivesNoBill', 0, () => {
      const empty: SampleBill[] = [];
      expect(SampleDataBuilder.toBills(empty, '2026-12-04', 1000).length).assertEqual(0);
    });

    it('toBills_leavesIdUnsavedAndImageEmpty', 0, () => {
      const bills: BillData[] = SampleDataBuilder.toBills(SampleDataBuilder.build(), '2026-12-04', 1000);
      expect(bills.length).assertEqual(40);
      expect(bills.filter((bill: BillData) => bill.id !== -1).length).assertEqual(0);
      expect(bills.filter((bill: BillData) => bill.imagePath !== '').length).assertEqual(0);
    });

    it('toBills_createTimeIncreasesByOneFromNow', 0, () => {
      const now: number = 1796335541780;
      const bills: BillData[] = SampleDataBuilder.toBills(SampleDataBuilder.build(), '2026-12-04', now);
      expect(bills.length).assertEqual(40);
      // 第 i 条的创建时间是 now + i：从 now 开始，严格递增
      const wrong: string[] = [];
      for (let i = 0; i < bills.length; i++) {
        if (bills[i].createTime !== now + i) {
          wrong.push(`${i}:${bills[i].createTime}`);
        }
      }
      expect(wrong.join(',')).assertEqual('');
    });

    it('toBills_copiesTypeAmountCategoryAndNote', 0, () => {
      const samples: SampleBill[] = SampleDataBuilder.build();
      const bills: BillData[] = SampleDataBuilder.toBills(samples, '2026-12-04', 1000);
      expect(bills.length).assertEqual(40);
      const actual: string = bills.map((bill: BillData) =>
        `${bill.type}|${bill.amount}|${bill.categoryId}|${bill.note}`).join(';');
      const expected: string = samples.map((sample: SampleBill) =>
        `${sample.type}|${sample.amount}|${sample.categoryId}|${sample.note}`).join(';');
      expect(actual).assertEqual(expected);
    });

    it('toBills_datesFollowBillDateOf', 0, () => {
      const samples: SampleBill[] = SampleDataBuilder.build();
      const bills: BillData[] = SampleDataBuilder.toBills(samples, '2024-03-15', 1000);
      expect(bills.length).assertEqual(40);
      const actual: string = bills.map((bill: BillData) => bill.billDate).join(',');
      const expected: string =
        samples.map((sample: SampleBill) => SampleDataBuilder.billDateOf(sample, '2024-03-15')).join(',');
      expect(actual).assertEqual(expected);
    });

    it('toBills_onDecemberFourthPutsTwentyBillsInEachMonth', 0, () => {
      const bills: BillData[] = SampleDataBuilder.toBills(SampleDataBuilder.build(), '2026-12-04', 1000);
      // 本月 20 条都在 12 月 1 日至 4 日，上月 20 条都在 11 月
      expect(bills.filter((bill: BillData) =>
        bill.billDate >= '2026-12-01' && bill.billDate <= '2026-12-04').length).assertEqual(20);
      expect(bills.filter((bill: BillData) =>
        bill.billDate >= '2026-11-01' && bill.billDate <= '2026-11-30').length).assertEqual(20);
      // 工资：本月的 5 号折算成 12 月 1 日，上月的仍是 11 月 5 日
      const salaryDates: string = bills.filter((bill: BillData) => bill.categoryId === 101)
        .map((bill: BillData) => bill.billDate).sort().join(',');
      expect(salaryDates).assertEqual('2026-11-05,2026-12-01');
    });
  });
}
