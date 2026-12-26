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

    it('axisLabel_belowTenThousandIsThePlainInteger', 0, () => {
      expect(ChartMath.axisLabel(0)).assertEqual('0');
      expect(ChartMath.axisLabel(25)).assertEqual('25');
      expect(ChartMath.axisLabel(100)).assertEqual('100');
      expect(ChartMath.axisLabel(2500)).assertEqual('2500');
      expect(ChartMath.axisLabel(7500)).assertEqual('7500');
      expect(ChartMath.axisLabel(9999)).assertEqual('9999');
    });

    it('axisLabel_fromTenThousandCountsInWan', 0, () => {
      expect(ChartMath.axisLabel(10000)).assertEqual('1万');
      expect(ChartMath.axisLabel(15000)).assertEqual('1.5万');
      expect(ChartMath.axisLabel(25000)).assertEqual('2.5万');
      expect(ChartMath.axisLabel(50000)).assertEqual('5万');
      expect(ChartMath.axisLabel(125000)).assertEqual('12.5万');
      expect(ChartMath.axisLabel(500000)).assertEqual('50万');
      expect(ChartMath.axisLabel(1000000)).assertEqual('100万');
      expect(ChartMath.axisLabel(1250000)).assertEqual('125万');
      expect(ChartMath.axisLabel(25000000)).assertEqual('2500万');
      expect(ChartMath.axisLabel(99990000)).assertEqual('9999万');
    });

    it('axisLabel_fromHundredMillionCountsInYi', 0, () => {
      expect(ChartMath.axisLabel(100000000)).assertEqual('1亿');
      expect(ChartMath.axisLabel(150000000)).assertEqual('1.5亿');
      expect(ChartMath.axisLabel(200000000)).assertEqual('2亿');
      expect(ChartMath.axisLabel(2500000000)).assertEqual('25亿');
      expect(ChartMath.axisLabel(5000000000)).assertEqual('50亿');
    });

    it('axisLabel_dropsTrailingZeroDecimal', 0, () => {
      // 两位均为 0 时省略小数部分。
      expect(ChartMath.axisLabel(20000)).assertEqual('2万');
      expect(ChartMath.axisLabel(100000)).assertEqual('10万');
      expect(ChartMath.axisLabel(300000000)).assertEqual('3亿');
      expect(ChartMath.axisLabel(1000000000)).assertEqual('10亿');
      // 百分位为 0 时只写一位小数。
      expect(ChartMath.axisLabel(15000)).assertEqual('1.5万');
      expect(ChartMath.axisLabel(12000)).assertEqual('1.2万');
      expect(ChartMath.axisLabel(150000000)).assertEqual('1.5亿');
      // 舍入后再去掉末尾的零。
      expect(ChartMath.axisLabel(19999)).assertEqual('2万');
      expect(ChartMath.axisLabel(14960)).assertEqual('1.5万');
    });

    it('axisLabel_keepsTwoDecimalsRoundedHalfUp', 0, () => {
      // 最多保留两位小数，第三位四舍五入
      expect(ChartMath.axisLabel(12345)).assertEqual('1.23万');
      expect(ChartMath.axisLabel(12349)).assertEqual('1.23万');
      expect(ChartMath.axisLabel(12350)).assertEqual('1.24万');
      expect(ChartMath.axisLabel(12355)).assertEqual('1.24万');
      expect(ChartMath.axisLabel(12400)).assertEqual('1.24万');
      expect(ChartMath.axisLabel(11500)).assertEqual('1.15万');
      expect(ChartMath.axisLabel(123499999)).assertEqual('1.23亿');
      expect(ChartMath.axisLabel(123500000)).assertEqual('1.24亿');
    });

    it('axisLabel_keepsZeroInTenthsPlace', 0, () => {
      // 小数部分不到 0.1 时，第一位小数的 0 要写出来：1.05 不能写成 1.5
      expect(ChartMath.axisLabel(10500)).assertEqual('1.05万');
      expect(ChartMath.axisLabel(10100)).assertEqual('1.01万');
      expect(ChartMath.axisLabel(100900)).assertEqual('10.09万');
      expect(ChartMath.axisLabel(105000000)).assertEqual('1.05亿');
    });

    it('axisLabel_quarterTicksOfFiveWanAxisAreExact', 0, () => {
      // 上限 5 万四等分后，三个中间刻度要与网格线对应。
      expect(ChartMath.axisLabel(12500)).assertEqual('1.25万');
      expect(ChartMath.axisLabel(25000)).assertEqual('2.5万');
      expect(ChartMath.axisLabel(37500)).assertEqual('3.75万');
      expect(ChartMath.axisLabel(50000)).assertEqual('5万');
    });

    it('axisLabel_quarterTicksOfFiveYiAxisAreExact', 0, () => {
      // 上限 5 亿的纵轴同理：1.25 亿、2.5 亿、3.75 亿
      expect(ChartMath.axisLabel(125000000)).assertEqual('1.25亿');
      expect(ChartMath.axisLabel(250000000)).assertEqual('2.5亿');
      expect(ChartMath.axisLabel(375000000)).assertEqual('3.75亿');
      expect(ChartMath.axisLabel(500000000)).assertEqual('5亿');
    });

    it('axisLabel_switchesToYiWhenRoundingReachesTenThousandWan', 0, () => {
      // 按万舍入后达到一亿时才切换单位。
      expect(ChartMath.axisLabel(99994999)).assertEqual('9999.5万');
      expect(ChartMath.axisLabel(99995000)).assertEqual('9999.5万');
      expect(ChartMath.axisLabel(99999499)).assertEqual('9999.95万');
      expect(ChartMath.axisLabel(99999500)).assertEqual('9999.95万');
      expect(ChartMath.axisLabel(99999949)).assertEqual('9999.99万');
      expect(ChartMath.axisLabel(99999950)).assertEqual('1亿');
      expect(ChartMath.axisLabel(99999960)).assertEqual('1亿');
      expect(ChartMath.axisLabel(99999999)).assertEqual('1亿');
    });

    it('axisLabel_roundsToWholeNumberBelowTenThousand', 0, () => {
      // 一万以下只写整数；四舍五入后到了一万就改用万
      expect(ChartMath.axisLabel(12.5)).assertEqual('13');
      expect(ChartMath.axisLabel(0.4)).assertEqual('0');
      expect(ChartMath.axisLabel(9999.4)).assertEqual('9999');
      expect(ChartMath.axisLabel(9999.5)).assertEqual('1万');
    });

    it('axisLabel_labelsOfNiceAxes', 0, () => {
      // 纵轴上限取“整齐”数时五条横线上的文字：最大值分别为 80、8500、12000、30000 元，以及 1 亿元、3 亿元
      const samples: number[] = [80, 8500, 12000, 30000, 100000012.33, 300000000];
      const labels: string[] = [];
      for (let i = 0; i < samples.length; i++) {
        const axisMax: number = ChartMath.niceMax(samples[i]);
        const row: string[] = [];
        for (let line = 0; line <= StatConstants.GRID_LINES; line++) {
          row.push(ChartMath.axisLabel(axisMax * line / StatConstants.GRID_LINES));
        }
        labels.push(row.join(','));
      }
      expect(labels[0]).assertEqual('0,25,50,75,100');
      expect(labels[1]).assertEqual('0,2500,5000,7500,1万');
      expect(labels[2]).assertEqual('0,5000,1万,1.5万,2万');
      expect(labels[3]).assertEqual('0,1.25万,2.5万,3.75万,5万');
      expect(labels[4]).assertEqual('0,5000万,1亿,1.5亿,2亿');
      expect(labels[5]).assertEqual('0,1.25亿,2.5亿,3.75亿,5亿');
    });

    it('barValue_shareOfOnePercentOrMoreKeepsItsPercent', 0, () => {
      expect(ChartMath.barValue(70.1, 180000)).assertEqual(70.1);
      expect(ChartMath.barValue(1.9, 5000)).assertEqual(1.9);
      expect(ChartMath.barValue(1, 100)).assertEqual(1);
      expect(ChartMath.barValue(100, 999)).assertEqual(100);
    });

    it('barValue_nonZeroShareBelowOnePercentGetsOne', 0, () => {
      // 进度条忽略小数，非零金额需保留一格。
      expect(ChartMath.barValue(0.9, 3050)).assertEqual(1);
      expect(ChartMath.barValue(0.1, 3050)).assertEqual(1);
    });

    it('barValue_shareRoundedToZeroPercentStillGetsOne', 0, () => {
      // 占比可能舍入为 0.0%，仍应显示一格。
      expect(ChartMath.barValue(0, 3050)).assertEqual(1);
      expect(ChartMath.barValue(0, 1)).assertEqual(1);
    });

    it('barValue_zeroAmountGivesEmptyBar', 0, () => {
      expect(ChartMath.barValue(0, 0)).assertEqual(0);
    });
  });
}
