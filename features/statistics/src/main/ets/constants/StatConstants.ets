export class StatConstants {
  // 趋势图绘图区四周的留白（vp）：左边写纵轴金额，下边写日期
  static readonly CHART_PADDING_LEFT: number = 44;
  static readonly CHART_PADDING_RIGHT: number = 12;
  static readonly CHART_PADDING_TOP: number = 12;
  static readonly CHART_PADDING_BOTTOM: number = 24;
  // 横轴以上的水平网格线条数，纵轴金额按它等分
  static readonly GRID_LINES: number = 4;
  // 横轴上每隔几天写一个日期：1、5、10、15……
  static readonly X_LABEL_STEP: number = 5;
  // 当月没有该类型账单时的提示文字
  static readonly EMPTY_TEXT: string = '本月暂无数据';
  // 分类占比最多单独展示的分类数，排在后面的合并为“其余分类”（环形图最多容纳 9 项）
  static readonly MAX_SHARES: number = 8;
}
