import { describe, expect, it } from '@ohos/hypium';
import { StatConstants } from '../main/ets/constants/StatConstants';
import { ChartMath, ChartPoint } from '../main/ets/viewmodel/ChartMath';

// 画布尺寸与绘图区四周的留白，取值与统计页的趋势图一致：绘图区为 x 44..308、y 12..176
const WIDTH: number = 320;
const HEIGHT: number = 200;
const LEFT: number = 44;
const TOP: number = 12;
const RIGHT: number = 12;
const BOTTOM: number = 24;
// 从小到大排列的“整齐数”（1、2、5 乘以 10 的幂，最小 100），用来核对 niceMax
const NICE_NUMBERS: number[] = [100, 200, 500, 1000, 2000, 5000, 10000, 20000, 50000];

function pointsOf(values: number[], maxValue: number): ChartPoint[] {
  return ChartMath.points(values, maxValue, WIDTH, HEIGHT, LEFT, TOP, RIGHT, BOTTOM);
}

// count 个 0，相当于一个月里每天都没有账单
function zeros(count: number): number[] {
  const values: number[] = [];
  for (let i = 0; i < count; i++) {
    values.push(0);
  }
  return values;
}

function xs(points: ChartPoint[]): string {
  return points.map((point: ChartPoint) => point.x.toString()).join(',');
}

function ys(points: ChartPoint[]): string {
  return points.map((point: ChartPoint) => point.y.toString()).join(',');
}

function isStrictlyIncreasing(points: ChartPoint[]): boolean {
  for (let i = 1; i < points.length; i++) {
    if (points[i].x <= points[i - 1].x) {
      return false;
    }
  }
  return true;
}

// 各点是否都落在绘图区内（含边界）。NaN 与任何数比较都不成立，也会被判为不在区内
function allInsidePlot(points: ChartPoint[]): boolean {
  for (let i = 0; i < points.length; i++) {
    const insideX: boolean = points[i].x >= LEFT && points[i].x <= WIDTH - RIGHT;
    const insideY: boolean = points[i].y >= TOP && points[i].y <= HEIGHT - BOTTOM;
    if (!insideX || !insideY) {
      return false;
    }
  }
  return true;
}

// 不小于 value 的最小“整齐数”，逐个查表得到，不依赖被测代码
function smallestNiceNumber(value: number): number {
  for (let i = 0; i < NICE_NUMBERS.length; i++) {
    if (NICE_NUMBERS[i] >= value) {
      return NICE_NUMBERS[i];
    }
  }
  return -1;
}

export default function chartMathTest() {
  describe('ChartMathTest', () => {
    it('maxOf_emptyArrayGivesZero', 0, () => {
      const empty: number[] = [];
      expect(ChartMath.maxOf(empty)).assertEqual(0);
    });

    it('maxOf_findsLargestValueAtAnyPosition', 0, () => {
      expect(ChartMath.maxOf([9, 3, 4])).assertEqual(9);
      expect(ChartMath.maxOf([3, 9, 4])).assertEqual(9);
      expect(ChartMath.maxOf([3, 4, 9])).assertEqual(9);
      expect(ChartMath.maxOf([7])).assertEqual(7);
      expect(ChartMath.maxOf([12.49, 12.5, 0])).assertEqual(12.5);
    });

    it('maxOf_allZerosGivesZero', 0, () => {
      expect(ChartMath.maxOf(zeros(31))).assertEqual(0);
    });

    it('maxOf_negativeValuesGiveLargestOfThem', 0, () => {
      // 空数组才返回 0；数组不为空时返回的一定是其中的某个值
      expect(ChartMath.maxOf([-3, -1, -2])).assertEqual(-1);
    });

    it('niceMax_isAtLeastOneHundred', 0, () => {
      expect(ChartMath.niceMax(0)).assertEqual(100);
      expect(ChartMath.niceMax(0.01)).assertEqual(100);
      expect(ChartMath.niceMax(50)).assertEqual(100);
      expect(ChartMath.niceMax(99.99)).assertEqual(100);
      expect(ChartMath.niceMax(100)).assertEqual(100);
      expect(ChartMath.niceMax(-5)).assertEqual(100);
    });

    it('niceMax_roundsUpToOneTwoFiveTimesPowerOfTen', 0, () => {
      expect(ChartMath.niceMax(101)).assertEqual(200);
      expect(ChartMath.niceMax(200)).assertEqual(200);
      expect(ChartMath.niceMax(200.01)).assertEqual(500);
      expect(ChartMath.niceMax(500)).assertEqual(500);
      expect(ChartMath.niceMax(500.01)).assertEqual(1000);
      expect(ChartMath.niceMax(873)).assertEqual(1000);
      expect(ChartMath.niceMax(1000)).assertEqual(1000);
      expect(ChartMath.niceMax(1200)).assertEqual(2000);
      expect(ChartMath.niceMax(2000)).assertEqual(2000);
      expect(ChartMath.niceMax(2000.01)).assertEqual(5000);
      expect(ChartMath.niceMax(5000)).assertEqual(5000);
      expect(ChartMath.niceMax(5000.01)).assertEqual(10000);
    });

    it('niceMax_isSmallestNiceNumberNotBelowInput', 0, () => {
      // 1..50000 的每个整数都与查表结果一致，收集不一致的输入便于定位
      const wrong: number[] = [];
      for (let value = 1; value <= 50000; value++) {
        if (ChartMath.niceMax(value) !== smallestNiceNumber(value)) {
          wrong.push(value);
        }
      }
      expect(wrong.slice(0, 10).join(',')).assertEqual('');
    });

    it('niceMax_handlesLargeAmounts', 0, () => {
      // 单笔金额上限 99,999,999.99 元，以及一天内多笔大额相加
      expect(ChartMath.niceMax(99999999.99)).assertEqual(100000000);
      expect(ChartMath.niceMax(100000000)).assertEqual(100000000);
      expect(ChartMath.niceMax(100000000.01)).assertEqual(200000000);
      expect(ChartMath.niceMax(2999999999.7)).assertEqual(5000000000);
    });

    it('niceMax_gridStepsAreWholeNumbers', 0, () => {
      // 纵轴刻度是上限的 1/4、2/4……相邻刻度的间距都是整数（最小 25），刻度上不会出现小数
      const samples: number[] = [0, 101, 201, 873, 1200, 5000, 20001, 99999999.99];
      const steps: string[] = [];
      for (let i = 0; i < samples.length; i++) {
        steps.push((ChartMath.niceMax(samples[i]) / StatConstants.GRID_LINES).toString());
      }
      expect(steps.join(',')).assertEqual('25,50,125,250,500,1250,12500,25000000');
    });

    it('points_onePointPerValue', 0, () => {
      expect(pointsOf(zeros(31), 100).length).assertEqual(31);
      expect(pointsOf(zeros(28), 100).length).assertEqual(28);
      expect(pointsOf([5, 10], 10).length).assertEqual(2);
    });

    it('points_emptyValuesGiveNoPoint', 0, () => {
      const empty: number[] = [];
      expect(pointsOf(empty, 100).length).assertEqual(0);
    });

    it('points_xSpreadsEvenlyFromLeftEdgeToRightEdge', 0, () => {
      // 绘图区宽 264，5 个点之间有 4 段，每段 66
      expect(xs(pointsOf([1, 2, 3, 4, 5], 5))).assertEqual('44,110,176,242,308');
    });

    it('points_xIsStrictlyIncreasingInsidePlot', 0, () => {
      // 一个月可能有 28 到 31 天
      for (let days = 28; days <= 31; days++) {
        const points: ChartPoint[] = pointsOf(zeros(days), 100);
        expect(points.length).assertEqual(days);
        expect(points[0].x).assertEqual(LEFT);
        expect(points[days - 1].x).assertEqual(WIDTH - RIGHT);
        expect(isStrictlyIncreasing(points)).assertTrue();
        expect(allInsidePlot(points)).assertTrue();
      }
    });

    it('points_yIsProportionalToValue', 0, () => {
      // 绘图区高 164：上限的 0、1/4、1/2、3/4、1 依次落在 176、135、94、53、12
      expect(ys(pointsOf([0, 500, 1000, 1500, 2000], 2000))).assertEqual('176,135,94,53,12');
    });

    it('points_largestValueSitsOnTopEdgeWhenItEqualsMax', 0, () => {
      const values: number[] = [125, 1939, 224.8, 279.3];
      const points: ChartPoint[] = pointsOf(values, ChartMath.maxOf(values));
      expect(points.length).assertEqual(4);
      expect(points[1].y).assertEqual(TOP);
    });

    it('points_zeroSitsOnBottomEdge', 0, () => {
      const points: ChartPoint[] = pointsOf([0, 300, 0], 300);
      expect(points.length).assertEqual(3);
      expect(points[0].y).assertEqual(HEIGHT - BOTTOM);
      expect(points[2].y).assertEqual(HEIGHT - BOTTOM);
    });

    it('points_everyYIsInsidePlotArea', 0, () => {
      const values: number[] = [0, 0.01, 12.5, 99.99, 100, 125, 224.8, 279.3, 1939, 2000];
      const points: ChartPoint[] = pointsOf(values, 2000);
      expect(points.length).assertEqual(10);
      expect(allInsidePlot(points)).assertTrue();
    });

    it('points_largerValueIsDrawnHigher', 0, () => {
      // 画布的 y 轴向下，数值越大 y 越小
      const points: ChartPoint[] = pointsOf([10, 20, 15], 20);
      expect(points.length).assertEqual(3);
      expect(points[1].y < points[2].y).assertTrue();
      expect(points[2].y < points[0].y).assertTrue();
    });

    it('points_usesGivenSizeAndPaddings', 0, () => {
      // 换一组各不相同的尺寸与留白：绘图区为 x 10..80、y 5..45
      const points: ChartPoint[] = ChartMath.points([0, 4, 2], 4, 100, 60, 10, 5, 20, 15);
      expect(xs(points)).assertEqual('10,45,80');
      expect(ys(points)).assertEqual('45,5,25');
    });

    it('points_singleValueDoesNotDivideByZero', 0, () => {
      // 只有一个值时没有“相邻两点的间距”，这个点落在绘图区左端
      const points: ChartPoint[] = pointsOf([50], 100);
      expect(points.length).assertEqual(1);
      expect(points[0].x).assertEqual(LEFT);
      expect(points[0].y).assertEqual(94);
    });

    it('points_allZerosLieOnBottomEdge', 0, () => {
      const points: ChartPoint[] = pointsOf(zeros(30), 100);
      expect(points.length).assertEqual(30);
      for (let i = 0; i < points.length; i++) {
        expect(points[i].y).assertEqual(HEIGHT - BOTTOM);
      }
      expect(isStrictlyIncreasing(points)).assertTrue();
    });

    it('points_maxValueZeroDoesNotDivideByZero', 0, () => {
      // 上限为 0 或负数时所有点都落在底边，坐标里不出现 NaN 或无穷大
      expect(ys(pointsOf([0, 5, 0], 0))).assertEqual('176,176,176');
      expect(xs(pointsOf([0, 5, 0], 0))).assertEqual('44,176,308');
      expect(ys(pointsOf([0, 0, 0], 0))).assertEqual('176,176,176');
      expect(ys(pointsOf([0, 5, 0], -1))).assertEqual('176,176,176');
    });

    it('points_valueOutsideRangeIsClampedToPlotArea', 0, () => {
      // 超过上限的值画在顶边，负数画在底边，不会画到绘图区外面
      const points: ChartPoint[] = pointsOf([300, -50, 200], 200);
      expect(ys(points)).assertEqual('12,176,12');
    });
  });
}
