export class ChartPoint {
  x: number = 0;
  y: number = 0;
}

// 计算趋势图坐标、纵轴标签和分类进度。
export class ChartMath {
  // 无数据或金额较小时，纵轴上限仍至少为 100。
  private static readonly MIN_NICE_MAX: number = 100;
  private static readonly WAN: number = 10000;
  private static readonly YI: number = 100000000;
  private static readonly MIN_BAR_VALUE: number = 1;

  // 数组里的最大值；空数组返回 0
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

  // 纵轴上限向上取 1、2 或 5 乘以 10 的幂，最小为 100。
  // 如 873 -> 1000，1200 -> 2000，5000 -> 5000
  static niceMax(maxValue: number): number {
    // 不大于下限的值（包括 0 和负数）以及 NaN 都取下限
    if (!(maxValue > ChartMath.MIN_NICE_MAX)) {
      return ChartMath.MIN_NICE_MAX;
    }
    // base 是 10 的幂（从 100 起），逐级放大到它的 5 倍不小于最大值为止
    let base: number = ChartMath.MIN_NICE_MAX;
    while (maxValue > base * 5) {
      base *= 10;
    }
    if (maxValue <= base) {
      return base;
    }
    return maxValue <= base * 2 ? base * 2 : base * 5;
  }

  // 万元以下显示整数元，万和亿最多保留两位小数。上限 5 万四等分时需要准确显示 1.25 万和 3.75 万。
  static axisLabel(value: number): string {
    const rounded: number = Math.round(value);
    if (rounded < ChartMath.WAN) {
      return rounded.toString();
    }
    // 先按百分之一万取整，结果达到一亿时改用亿。
    const wanHundredths: number = Math.round(rounded * 100 / ChartMath.WAN);
    if (wanHundredths < ChartMath.YI * 100 / ChartMath.WAN) {
      return ChartMath.hundredthsText(wanHundredths) + '万';
    }
    return ChartMath.hundredthsText(Math.round(rounded * 100 / ChartMath.YI)) + '亿';
  }

  // 进度条只显示整数。分类有金额时至少画出一格，避免小于 1% 的占比消失。
  static barValue(percent: number, amount: number): number {
    if (amount > 0 && percent < ChartMath.MIN_BAR_VALUE) {
      return ChartMath.MIN_BAR_VALUE;
    }
    return percent;
  }

  // 把一组数值换算成画布上的点，每个值一个点。
  // width、height 是画布的宽高，left、top、right、bottom 是绘图区四周的留白；
  // x 从绘图区左端到右端均匀分布（只有一个值时在左端），y 按数值占 maxValue 的比例落在绘图区内：
  // 0 在底边，等于 maxValue 时在顶边，超出这个范围的值画在边上
  static points(values: number[], maxValue: number, width: number, height: number, left: number, top: number,
    right: number, bottom: number): ChartPoint[] {
    const plotWidth: number = width - left - right;
    const plotHeight: number = height - top - bottom;
    // 相邻两点之间有 length - 1 段；只有一个值时没有段，不能拿 0 去除
    const segments: number = values.length - 1;
    const points: ChartPoint[] = [];
    for (let i = 0; i < values.length; i++) {
      // 数值占上限的比例，限制在 0..1；上限不大于 0 时一律按 0 算，不能拿它去除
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

  // 省略末尾的零，保留十分位上的占位零，如 1.05。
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
