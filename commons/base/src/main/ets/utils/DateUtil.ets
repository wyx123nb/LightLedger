// 按本地时间计算。年月用 YYYY-MM，日期用 YYYY-MM-DD。
export class DateUtil {
  private static readonly WEEKDAY_NAMES: string[] = ['周日', '周一', '周二', '周三', '周四', '周五', '周六'];

  static pad2(n: number): string {
    return n < 10 ? '0' + n.toString() : n.toString();
  }

  // Date -> 'YYYY-MM-DD'
  static formatDate(date: Date): string {
    return date.getFullYear().toString() + '-' + DateUtil.pad2(date.getMonth() + 1) + '-' +
      DateUtil.pad2(date.getDate());
  }

  // 今天，'YYYY-MM-DD'
  static today(): string {
    return DateUtil.formatDate(new Date());
  }

  // 本月，'YYYY-MM'
  static currentYearMonth(): string {
    return DateUtil.today().substring(0, 7);
  }

  // 月份加减，delta 可为负数，跨年时自动进位或借位
  static addMonth(yearMonth: string, delta: number): string {
    const parts: string[] = yearMonth.split('-');
    // 先换算成总月数（1 月记为 0），加减后再拆回年和月
    const total: number = parseInt(parts[0], 10) * 12 + parseInt(parts[1], 10) - 1 + delta;
    const year: number = Math.floor(total / 12);
    const month: number = total - year * 12 + 1;
    return year.toString() + '-' + DateUtil.pad2(month);
  }

  // YYYY-MM 固定宽度，可直接比较。早于本月时才允许切到下一月。
  static hasNextMonth(yearMonth: string, currentYearMonth: string): boolean {
    return yearMonth < currentYearMonth;
  }

  static daysInMonth(yearMonth: string): number {
    const parts: string[] = yearMonth.split('-');
    // 下个月的第 0 天就是本月的最后一天
    return new Date(parseInt(parts[0], 10), parseInt(parts[1], 10), 0).getDate();
  }

  // 'YYYY-MM-DD' -> 当天本地 0 点的 Date
  static toDate(dateStr: string): Date {
    const parts: string[] = dateStr.split('-');
    return new Date(parseInt(parts[0], 10), parseInt(parts[1], 10) - 1, parseInt(parts[2], 10));
  }

  static dayOfMonth(dateStr: string): number {
    return parseInt(dateStr.split('-')[2], 10);
  }

  // 星期几：周日、周一 … 周六
  static weekdayName(dateStr: string): string {
    return DateUtil.WEEKDAY_NAMES[DateUtil.toDate(dateStr).getDay()];
  }

  // '2026-12' -> '2026年12月'
  static monthLabel(yearMonth: string): string {
    const parts: string[] = yearMonth.split('-');
    return parts[0] + '年' + parts[1] + '月';
  }

  // '2026-12-03' -> '12月03日 周四'
  static dayLabel(dateStr: string): string {
    const parts: string[] = dateStr.split('-');
    return parts[1] + '月' + parts[2] + '日 ' + DateUtil.weekdayName(dateStr);
  }

  // 毫秒时间戳 -> 'MM-DD HH:mm'
  static formatDateTime(ms: number): string {
    const date: Date = new Date(ms);
    return DateUtil.pad2(date.getMonth() + 1) + '-' + DateUtil.pad2(date.getDate()) + ' ' +
      DateUtil.pad2(date.getHours()) + ':' + DateUtil.pad2(date.getMinutes());
  }

  // 毫秒时间戳 -> 'YYYY-MM-DD HH:mm'
  static formatFullDateTime(ms: number): string {
    const date: Date = new Date(ms);
    return DateUtil.formatDate(date) + ' ' + DateUtil.pad2(date.getHours()) + ':' + DateUtil.pad2(date.getMinutes());
  }
}
