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

  // 以元为单位。换成万或亿后最多保留两位小数，确保四等分的刻度与网格线一致。
  // 例如上限为 5 万时，第一条刻度是 1.25 万。
  static axisLabel(value: number): string {
    const rounded: number = Math.round(value);
    if (rounded < ChartMath.WAN) {
      return rounded.toString();
    }
    // 按万保留两位小数后若进位到 10000 万，改用亿。
    const wanHundredths: number = Math.round(rounded * 100 / ChartMath.WAN);
    if (wanHundredths < ChartMath.YI * 100 / ChartMath.WAN) {
      return ChartMath.hundredthsText(wanHundredths) + '万';
    }
    return ChartMath.hundredthsText(Math.round(rounded * 100 / ChartMath.YI)) + '亿';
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

  // 去掉小数末尾的零，例如 105 显示为 1.05，150 显示为 1.5。
  private static hundredthsText(hundredths: number): string {
    const whole: number = Math.floor(hundredths / 100);
    const fraction: number = hundredths - whole * 100;
    if (fraction === 0) {
      return whole.toString();
    }
    const first: number = Math.floor(fraction / 10);
    const second: number = fraction - first * 10;
    return whole.toString() + '.' + first.toString() + (second === 0 ? '' : second.toString());
  }
}
