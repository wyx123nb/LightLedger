export class ChartPoint {
  x: number = 0;
  y: number = 0;
}

export class ChartMath {
  private static readonly MIN_NICE_MAX: number = 100;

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
}
