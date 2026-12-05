export class ChartPoint {
  x: number = 0;
  y: number = 0;
}

export class ChartMath {
  private static readonly MIN_NICE_MAX: number = 100;
  private static readonly WAN: number = 10000;
  private static readonly YI: number = 100000000;
  private static readonly MIN_BAR_VALUE: number = 1;

  // 空数组返回 0
  static maxOf(values: number[]): number {
    if (values.length === 0) {
      return 0;
    }
    let max: number = values[0];
    for (let i = 1; i < values.length; i++) {
      if (values[i] > max) {
        max = values[i];
      }
    }
    return max;
  }

  // 纵轴上限向上取到 1、2、5 乘以 10 的整数次幂，最小为 100。
  static niceMax(maxValue: number): number {
    // 用取反判断，让 NaN 也回退到下限。
    if (!(maxValue > ChartMath.MIN_NICE_MAX)) {
      return ChartMath.MIN_NICE_MAX;
    }
    let base: number = ChartMath.MIN_NICE_MAX;
    while (maxValue > base * 5) {
      base *= 10;
    }
    if (maxValue <= base) {
      return base;
    }
    return maxValue <= base * 2 ? base * 2 : base * 5;
  }

  // 金额以元为单位，换成万或亿后最多保留一位小数。
  static axisLabel(value: number): string {
    const rounded: number = Math.round(value);
    if (rounded < ChartMath.WAN) {
      return rounded.toString();
    }
    // 按万舍入后若进位到 10000 万，改用亿。
    const wanTenths: number = Math.round(rounded * 10 / ChartMath.WAN);
    if (wanTenths < ChartMath.YI * 10 / ChartMath.WAN) {
      return ChartMath.tenthsText(wanTenths) + '万';
    }
    return ChartMath.tenthsText(Math.round(rounded * 10 / ChartMath.YI)) + '亿';
  }

  // 金额大于 0 的分类至少显示 1% 的进度，避免小额支出或收入显示为空条。
  static barValue(percent: number, amount: number): number {
    if (amount > 0 && percent < ChartMath.MIN_BAR_VALUE) {
      return ChartMath.MIN_BAR_VALUE;
    }
    return percent;
  }

  // 横坐标在绘图区内等距分布，单个点放在最左边。
  // 超出范围的值落在上下边界，纵轴上限非正时所有点都落在底边。
  static points(values: number[], maxValue: number, width: number, height: number, left: number, top: number,
    right: number, bottom: number): ChartPoint[] {
    const plotWidth: number = width - left - right;
    const plotHeight: number = height - top - bottom;
    const segments: number = values.length - 1;
    const points: ChartPoint[] = [];
    for (let i = 0; i < values.length; i++) {
      let ratio: number = maxValue > 0 ? values[i] / maxValue : 0;
      ratio = Math.min(Math.max(ratio, 0), 1);
      const point: ChartPoint = new ChartPoint();
      point.x = left + (segments > 0 ? plotWidth * (i / segments) : 0);
      // 画布的 y 轴向下，数值越大越靠上
      point.y = top + plotHeight * (1 - ratio);
      points.push(point);
    }
    return points;
  }

  // 去掉小数末尾的零，例如 15 显示为 1.5，20 显示为 2。
  private static tenthsText(tenths: number): string {
    const whole: number = Math.floor(tenths / 10);
    const fraction: number = tenths - whole * 10;
    return fraction === 0 ? whole.toString() : whole.toString() + '.' + fraction.toString();
  }
}
