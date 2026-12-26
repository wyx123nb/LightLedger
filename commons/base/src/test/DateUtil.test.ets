import { describe, expect, it } from '@ohos/hypium';
import { DateUtil } from '../main/ets/utils/DateUtil';

// 按本地时间手工拼出 YYYY-MM-DD，作为 today/currentYearMonth 的独立期望值
function localDateText(date: Date): string {
  const month: number = date.getMonth() + 1;
  const day: number = date.getDate();
  return date.getFullYear().toString() + '-' + (month < 10 ? '0' : '') + month.toString() + '-' +
    (day < 10 ? '0' : '') + day.toString();
}

export default function dateUtilTest() {
  describe('DateUtilTest', () => {
    it('pad2_padsSingleDigit', 0, () => {
      expect(DateUtil.pad2(0)).assertEqual('00');
      expect(DateUtil.pad2(3)).assertEqual('03');
      expect(DateUtil.pad2(9)).assertEqual('09');
    });

    it('pad2_keepsTwoDigits', 0, () => {
      expect(DateUtil.pad2(10)).assertEqual('10');
      expect(DateUtil.pad2(31)).assertEqual('31');
    });

    it('formatDate_padsMonthAndDay', 0, () => {
      expect(DateUtil.formatDate(new Date(2026, 0, 5))).assertEqual('2026-01-05');
      expect(DateUtil.formatDate(new Date(2026, 8, 9))).assertEqual('2026-09-09');
      expect(DateUtil.formatDate(new Date(2026, 9, 10))).assertEqual('2026-10-10');
      expect(DateUtil.formatDate(new Date(2026, 11, 3))).assertEqual('2026-12-03');
    });

    it('formatDate_usesLocalDateAtDayEdges', 0, () => {
      // 本地 0 点和 23:59 都算当天，不能按 UTC 日期输出
      expect(DateUtil.formatDate(new Date(2027, 0, 1, 0, 0, 0))).assertEqual('2027-01-01');
      expect(DateUtil.formatDate(new Date(2026, 11, 31, 23, 59, 59))).assertEqual('2026-12-31');
      expect(DateUtil.formatDate(new Date(2024, 1, 29, 12, 0, 0))).assertEqual('2024-02-29');
    });

    it('today_matchesSystemClock', 0, () => {
      // 调用前后各取一次系统日期，避免恰好跨零点时误判
      const before: string = localDateText(new Date());
      const actual: string = DateUtil.today();
      const after: string = localDateText(new Date());
      expect(actual).assertEqual(actual === after ? after : before);
    });

    it('currentYearMonth_matchesSystemClock', 0, () => {
      const before: string = localDateText(new Date()).substring(0, 7);
      const actual: string = DateUtil.currentYearMonth();
      const after: string = localDateText(new Date()).substring(0, 7);
      expect(actual).assertEqual(actual === after ? after : before);
    });

    it('addMonth_movesWithinYear', 0, () => {
      expect(DateUtil.addMonth('2026-05', 1)).assertEqual('2026-06');
      expect(DateUtil.addMonth('2026-05', -1)).assertEqual('2026-04');
      expect(DateUtil.addMonth('2026-09', 1)).assertEqual('2026-10');
      expect(DateUtil.addMonth('2026-10', -1)).assertEqual('2026-09');
    });

    it('addMonth_zeroDeltaKeepsMonth', 0, () => {
      expect(DateUtil.addMonth('2026-12', 0)).assertEqual('2026-12');
      expect(DateUtil.addMonth('2026-01', 0)).assertEqual('2026-01');
    });

    it('addMonth_decemberForwardEntersNextYear', 0, () => {
      expect(DateUtil.addMonth('2026-12', 1)).assertEqual('2027-01');
      expect(DateUtil.addMonth('2026-11', 2)).assertEqual('2027-01');
    });

    it('addMonth_januaryBackwardEntersPreviousYear', 0, () => {
      expect(DateUtil.addMonth('2026-01', -1)).assertEqual('2025-12');
      expect(DateUtil.addMonth('2026-02', -2)).assertEqual('2025-12');
    });

    it('addMonth_staysInYearWhenLandingOnJanuaryOrDecember', 0, () => {
      expect(DateUtil.addMonth('2026-11', 1)).assertEqual('2026-12');
      expect(DateUtil.addMonth('2026-02', -1)).assertEqual('2026-01');
      expect(DateUtil.addMonth('2026-06', 6)).assertEqual('2026-12');
      expect(DateUtil.addMonth('2026-06', -5)).assertEqual('2026-01');
    });

    it('addMonth_spansSeveralYears', 0, () => {
      expect(DateUtil.addMonth('2026-12', 12)).assertEqual('2027-12');
      expect(DateUtil.addMonth('2026-01', -12)).assertEqual('2025-01');
      expect(DateUtil.addMonth('2026-12', 13)).assertEqual('2028-01');
      expect(DateUtil.addMonth('2026-01', -13)).assertEqual('2024-12');
      expect(DateUtil.addMonth('2026-03', -14)).assertEqual('2025-01');
      expect(DateUtil.addMonth('2026-11', 14)).assertEqual('2028-01');
    });

    it('hasNextMonth_monthBeforeCurrentMonthHasNext', 0, () => {
      expect(DateUtil.hasNextMonth('2026-11', '2026-12')).assertTrue();
      expect(DateUtil.hasNextMonth('2026-01', '2026-12')).assertTrue();
      expect(DateUtil.hasNextMonth('2020-05', '2026-12')).assertTrue();
    });

    it('hasNextMonth_currentMonthHasNoNext', 0, () => {
      expect(DateUtil.hasNextMonth('2026-12', '2026-12')).assertFalse();
      expect(DateUtil.hasNextMonth('2026-01', '2026-01')).assertFalse();
    });

    it('hasNextMonth_monthAfterCurrentMonthHasNoNext', 0, () => {
      expect(DateUtil.hasNextMonth('2026-12', '2026-11')).assertFalse();
      expect(DateUtil.hasNextMonth('2027-01', '2026-12')).assertFalse();
      expect(DateUtil.hasNextMonth('2030-06', '2026-12')).assertFalse();
    });

    it('hasNextMonth_comparesYearBeforeMonth', 0, () => {
      // 跨年：去年 12 月早于今年 1 月，尽管只看月份的话 12 比 1 大
      expect(DateUtil.hasNextMonth('2025-12', '2026-01')).assertTrue();
      expect(DateUtil.hasNextMonth('2026-01', '2025-12')).assertFalse();
      expect(DateUtil.hasNextMonth('2025-11', '2026-02')).assertTrue();
      expect(DateUtil.hasNextMonth('2026-02', '2025-11')).assertFalse();
    });

    it('hasNextMonth_comparesMonthsByValue', 0, () => {
      expect(DateUtil.hasNextMonth('2026-09', '2026-10')).assertTrue();
      expect(DateUtil.hasNextMonth('2026-10', '2026-09')).assertFalse();
    });

    it('hasNextMonth_nextMonthIsNeverAfterCurrentMonth', 0, () => {
      // 逐月检查本月前后各两年，记录切换规则与下月日期不符的月份。
      const current: string = '2026-06';
      const wrong: string[] = [];
      for (let delta = -24; delta <= 24; delta++) {
        const yearMonth: string = DateUtil.addMonth(current, delta);
        const nextIsNotLater: boolean = DateUtil.addMonth(yearMonth, 1) <= current;
        if (DateUtil.hasNextMonth(yearMonth, current) !== nextIsNotLater) {
          wrong.push(yearMonth);
        }
      }
      expect(wrong.join(',')).assertEqual('');
    });

    it('daysInMonth_leapYearFebruaryHas29', 0, () => {
      expect(DateUtil.daysInMonth('2024-02')).assertEqual(29);
      expect(DateUtil.daysInMonth('2028-02')).assertEqual(29);
      // 2000 能被 400 整除，是闰年
      expect(DateUtil.daysInMonth('2000-02')).assertEqual(29);
    });

    it('daysInMonth_commonYearFebruaryHas28', 0, () => {
      expect(DateUtil.daysInMonth('2026-02')).assertEqual(28);
      expect(DateUtil.daysInMonth('2025-02')).assertEqual(28);
      // 2100 能被 100 整除但不能被 400 整除，不是闰年
      expect(DateUtil.daysInMonth('2100-02')).assertEqual(28);
    });

    it('daysInMonth_longAndShortMonths', 0, () => {
      expect(DateUtil.daysInMonth('2026-01')).assertEqual(31);
      expect(DateUtil.daysInMonth('2026-04')).assertEqual(30);
      expect(DateUtil.daysInMonth('2026-07')).assertEqual(31);
      expect(DateUtil.daysInMonth('2026-08')).assertEqual(31);
      expect(DateUtil.daysInMonth('2026-09')).assertEqual(30);
      expect(DateUtil.daysInMonth('2026-11')).assertEqual(30);
      expect(DateUtil.daysInMonth('2026-12')).assertEqual(31);
    });

    it('daysInMonth_previousMonthCanBeShorterThanDayNumber', 0, () => {
      // 3 月 31 日、5 月 31 日在上月没有同一天，调用方要按上月天数截断
      expect(DateUtil.daysInMonth(DateUtil.addMonth('2026-03', -1))).assertEqual(28);
      expect(DateUtil.daysInMonth(DateUtil.addMonth('2024-03', -1))).assertEqual(29);
      expect(DateUtil.daysInMonth(DateUtil.addMonth('2026-05', -1))).assertEqual(30);
      // 1 月的上月是上一年 12 月
      expect(DateUtil.daysInMonth(DateUtil.addMonth('2026-01', -1))).assertEqual(31);
    });

    it('toDate_parsesToLocalMidnight', 0, () => {
      const date: Date = DateUtil.toDate('2026-12-03');
      expect(date.getFullYear()).assertEqual(2026);
      expect(date.getMonth()).assertEqual(11);
      expect(date.getDate()).assertEqual(3);
      expect(date.getHours()).assertEqual(0);
      expect(date.getMinutes()).assertEqual(0);
    });

    it('toDate_parsesZeroPaddedMonthAndDay', 0, () => {
      const date: Date = DateUtil.toDate('2026-08-09');
      expect(date.getFullYear()).assertEqual(2026);
      expect(date.getMonth()).assertEqual(7);
      expect(date.getDate()).assertEqual(9);
    });

    it('toDate_keepsYearEdgesAndLeapDay', 0, () => {
      const newYear: Date = DateUtil.toDate('2026-01-01');
      expect(newYear.getFullYear()).assertEqual(2026);
      expect(newYear.getMonth()).assertEqual(0);
      expect(newYear.getDate()).assertEqual(1);
      const lastDay: Date = DateUtil.toDate('2026-12-31');
      expect(lastDay.getFullYear()).assertEqual(2026);
      expect(lastDay.getMonth()).assertEqual(11);
      expect(lastDay.getDate()).assertEqual(31);
      const leapDay: Date = DateUtil.toDate('2024-02-29');
      expect(leapDay.getFullYear()).assertEqual(2024);
      expect(leapDay.getMonth()).assertEqual(1);
      expect(leapDay.getDate()).assertEqual(29);
    });

    it('dayOfMonth_returnsDayNumber', 0, () => {
      expect(DateUtil.dayOfMonth('2026-12-03')).assertEqual(3);
      expect(DateUtil.dayOfMonth('2026-12-10')).assertEqual(10);
      expect(DateUtil.dayOfMonth('2026-01-01')).assertEqual(1);
      expect(DateUtil.dayOfMonth('2026-12-31')).assertEqual(31);
      expect(DateUtil.dayOfMonth('2024-02-29')).assertEqual(29);
    });

    it('weekdayName_coversWholeWeek', 0, () => {
      expect(DateUtil.weekdayName('2026-11-29')).assertEqual('周日');
      expect(DateUtil.weekdayName('2026-11-30')).assertEqual('周一');
      expect(DateUtil.weekdayName('2026-12-01')).assertEqual('周二');
      expect(DateUtil.weekdayName('2026-12-02')).assertEqual('周三');
      expect(DateUtil.weekdayName('2026-12-03')).assertEqual('周四');
      expect(DateUtil.weekdayName('2026-12-04')).assertEqual('周五');
      expect(DateUtil.weekdayName('2026-12-05')).assertEqual('周六');
    });

    it('weekdayName_atYearEdgesAndLeapDay', 0, () => {
      expect(DateUtil.weekdayName('2025-12-31')).assertEqual('周三');
      expect(DateUtil.weekdayName('2026-01-01')).assertEqual('周四');
      expect(DateUtil.weekdayName('2026-12-31')).assertEqual('周四');
      expect(DateUtil.weekdayName('2027-01-01')).assertEqual('周五');
      expect(DateUtil.weekdayName('2024-02-29')).assertEqual('周四');
    });

    it('monthLabel_formatsYearAndMonth', 0, () => {
      expect(DateUtil.monthLabel('2026-12')).assertEqual('2026年12月');
      // 月份保持两位，与 dayLabel 的“12月03日”一致
      expect(DateUtil.monthLabel('2026-01')).assertEqual('2026年01月');
    });

    it('dayLabel_formatsMonthDayAndWeekday', 0, () => {
      expect(DateUtil.dayLabel('2026-12-03')).assertEqual('12月03日 周四');
      expect(DateUtil.dayLabel('2026-11-30')).assertEqual('11月30日 周一');
      expect(DateUtil.dayLabel('2026-01-01')).assertEqual('01月01日 周四');
      expect(DateUtil.dayLabel('2024-02-29')).assertEqual('02月29日 周四');
    });

    it('formatDateTime_formatsLocalMonthDayHourMinute', 0, () => {
      expect(DateUtil.formatDateTime(new Date(2026, 11, 3, 9, 5, 0).getTime())).assertEqual('12-03 09:05');
      expect(DateUtil.formatDateTime(new Date(2026, 9, 10, 14, 30, 59).getTime())).assertEqual('10-10 14:30');
    });

    it('formatDateTime_atDayEdges', 0, () => {
      expect(DateUtil.formatDateTime(new Date(2026, 0, 1, 0, 0, 0).getTime())).assertEqual('01-01 00:00');
      expect(DateUtil.formatDateTime(new Date(2026, 11, 31, 23, 59, 59).getTime())).assertEqual('12-31 23:59');
    });

    it('formatFullDateTime_formatsLocalYearMonthDayHourMinute', 0, () => {
      expect(DateUtil.formatFullDateTime(new Date(2026, 11, 4, 6, 5).getTime())).assertEqual('2026-12-04 06:05');
      // 秒不显示，也不四舍五入到下一分钟
      expect(DateUtil.formatFullDateTime(new Date(2026, 9, 10, 14, 30, 59).getTime())).assertEqual('2026-10-10 14:30');
    });

    it('formatFullDateTime_padsAtYearAndDayEdges', 0, () => {
      // 1 月 1 日 0 点：月、日、时、分都要补成两位，年份不能按 UTC 算到上一年
      expect(DateUtil.formatFullDateTime(new Date(2027, 0, 1, 0, 0, 0).getTime())).assertEqual('2027-01-01 00:00');
      expect(DateUtil.formatFullDateTime(new Date(2026, 11, 31, 23, 59, 59).getTime())).assertEqual('2026-12-31 23:59');
      expect(DateUtil.formatFullDateTime(new Date(2024, 1, 29, 9, 9, 9).getTime())).assertEqual('2024-02-29 09:09');
    });
  });
}
