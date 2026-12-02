import { BillConstants, BillData, DateUtil } from '@ohos/base';
import { SampleBill } from '../model/SampleBill';

const EXPENSE: number = BillConstants.TYPE_EXPENSE;
const INCOME: number = BillConstants.TYPE_INCOME;

export class SampleDataBuilder {
  // 上月和本月各 20 笔，分类编号见 CategoryModel
  static build(): SampleBill[] {
    const samples: SampleBill[] = [
      // 上月：支出 2,788.00，收入 8,700.00
      { monthOffset: -1, day: 1, type: EXPENSE, amount: 180000, categoryId: 6, note: '房租' },
      { monthOffset: -1, day: 2, type: EXPENSE, amount: 1600, categoryId: 1, note: '早餐' },
      { monthOffset: -1, day: 3, type: EXPENSE, amount: 400, categoryId: 2, note: '地铁' },
      { monthOffset: -1, day: 4, type: EXPENSE, amount: 3000, categoryId: 1, note: '午餐' },
      { monthOffset: -1, day: 5, type: INCOME, amount: 850000, categoryId: 101, note: '工资' },
      { monthOffset: -1, day: 7, type: EXPENSE, amount: 5200, categoryId: 1, note: '晚餐' },
      { monthOffset: -1, day: 8, type: EXPENSE, amount: 19900, categoryId: 3, note: '网购外套' },
      { monthOffset: -1, day: 9, type: EXPENSE, amount: 5000, categoryId: 7, note: '话费充值' },
      { monthOffset: -1, day: 10, type: EXPENSE, amount: 2200, categoryId: 1, note: '外卖' },
      { monthOffset: -1, day: 12, type: EXPENSE, amount: 3100, categoryId: 2, note: '打车' },
      { monthOffset: -1, day: 13, type: EXPENSE, amount: 6500, categoryId: 1, note: '朋友聚餐' },
      { monthOffset: -1, day: 15, type: EXPENSE, amount: 4200, categoryId: 4, note: '日用品' },
      { monthOffset: -1, day: 17, type: EXPENSE, amount: 2600, categoryId: 1, note: '午餐' },
      { monthOffset: -1, day: 18, type: EXPENSE, amount: 12800, categoryId: 9, note: '网课' },
      { monthOffset: -1, day: 20, type: EXPENSE, amount: 12650, categoryId: 3, note: '超市采购' },
      { monthOffset: -1, day: 21, type: EXPENSE, amount: 3800, categoryId: 1, note: '晚餐' },
      { monthOffset: -1, day: 22, type: EXPENSE, amount: 5550, categoryId: 2, note: '高铁票' },
      { monthOffset: -1, day: 23, type: EXPENSE, amount: 8800, categoryId: 5, note: '电影和爆米花' },
      { monthOffset: -1, day: 26, type: EXPENSE, amount: 1500, categoryId: 1, note: '早餐' },
      { monthOffset: -1, day: 31, type: INCOME, amount: 20000, categoryId: 105, note: '生日红包' },
      // 本月：支出 2,568.10，收入 9,100.00
      { monthOffset: 0, day: 1, type: EXPENSE, amount: 180000, categoryId: 6, note: '房租' },
      { monthOffset: 0, day: 1, type: EXPENSE, amount: 1500, categoryId: 1, note: '早餐' },
      { monthOffset: 0, day: 2, type: EXPENSE, amount: 400, categoryId: 2, note: '地铁' },
      { monthOffset: 0, day: 3, type: EXPENSE, amount: 2800, categoryId: 1, note: '午餐' },
      { monthOffset: 0, day: 5, type: INCOME, amount: 850000, categoryId: 101, note: '工资' },
      { monthOffset: 0, day: 6, type: EXPENSE, amount: 4500, categoryId: 1, note: '晚餐' },
      { monthOffset: 0, day: 7, type: EXPENSE, amount: 15680, categoryId: 3, note: '超市采购' },
      { monthOffset: 0, day: 9, type: EXPENSE, amount: 1800, categoryId: 1, note: '早餐' },
      { monthOffset: 0, day: 10, type: EXPENSE, amount: 5000, categoryId: 7, note: '话费充值' },
      { monthOffset: 0, day: 11, type: EXPENSE, amount: 2350, categoryId: 2, note: '打车' },
      { monthOffset: 0, day: 12, type: EXPENSE, amount: 3200, categoryId: 1, note: '午餐' },
      { monthOffset: 0, day: 14, type: EXPENSE, amount: 3590, categoryId: 4, note: '洗衣液和纸巾' },
      { monthOffset: 0, day: 16, type: EXPENSE, amount: 6800, categoryId: 1, note: '同学聚餐' },
      { monthOffset: 0, day: 17, type: EXPENSE, amount: 7000, categoryId: 5, note: '电影票' },
      { monthOffset: 0, day: 19, type: EXPENSE, amount: 300, categoryId: 2, note: '公交' },
      { monthOffset: 0, day: 20, type: EXPENSE, amount: 2500, categoryId: 1, note: '外卖' },
      { monthOffset: 0, day: 22, type: EXPENSE, amount: 8990, categoryId: 3, note: '网购' },
      { monthOffset: 0, day: 23, type: EXPENSE, amount: 6800, categoryId: 9, note: '专业书' },
      { monthOffset: 0, day: 25, type: EXPENSE, amount: 3600, categoryId: 1, note: '晚餐' },
      { monthOffset: 0, day: 27, type: INCOME, amount: 60000, categoryId: 103, note: '周末兼职' }
    ];
    return samples;
  }

  // 本月的日期在 1 日到导入当天之间循环，避免生成未来账单。
  // 上月没有对应日期时取月末。
  static billDateOf(sample: SampleBill, today: string): string {
    const thisMonth: string = today.substring(0, 7);
    if (sample.monthOffset === 0) {
      const day: number = (sample.day - 1) % DateUtil.dayOfMonth(today) + 1;
      return thisMonth + '-' + DateUtil.pad2(day);
    }
    const yearMonth: string = DateUtil.addMonth(thisMonth, sample.monthOffset);
    const day: number = Math.min(sample.day, DateUtil.daysInMonth(yearMonth));
    return yearMonth + '-' + DateUtil.pad2(day);
  }

  // 每笔创建时间相差 1 毫秒，保留示例账单的先后顺序。
  static toBills(samples: SampleBill[], today: string, now: number): BillData[] {
    const bills: BillData[] = [];
    for (let i = 0; i < samples.length; i++) {
      const bill: BillData = new BillData();
      bill.type = samples[i].type;
      bill.amount = samples[i].amount;
      bill.categoryId = samples[i].categoryId;
      bill.note = samples[i].note;
      bill.billDate = SampleDataBuilder.billDateOf(samples[i], today);
      bill.createTime = now + i;
      bills.push(bill);
    }
    return bills;
  }
}
