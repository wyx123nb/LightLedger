// 统计页尺寸以 vp 为单位。
export class StatConstants {
  // 趋势图绘图区四周的留白：左边写纵轴金额，下边写日期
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
  static readonly CHART_HEIGHT: number = 200;
  // 画布上的字体：坐标轴上的金额与日期、没有数据时的提示
  static readonly AXIS_FONT: string = '10vp sans-serif';
  static readonly EMPTY_FONT: string = '13vp sans-serif';
  static readonly GRID_LINE_WIDTH: number = 1;
  static readonly TREND_LINE_WIDTH: number = 2;
  static readonly DOT_RADIUS: number = 3;
  // 纵轴标签预留左右间距，基线略低于网格线以便文字居中。
  static readonly Y_LABEL_GAP: number = 6;
  static readonly Y_LABEL_EDGE_GAP: number = 8;
  static readonly Y_LABEL_BASELINE_OFFSET: number = 3.5;
  // 将横轴日期放在底部留白区。
  static readonly X_LABEL_BASELINE_OFFSET: number = 16;
  // 空数据提示的基线偏移。
  static readonly EMPTY_TEXT_BASELINE_OFFSET: number = 5;
  // 圆环内径约 104，合计金额不能超出内圈。
  static readonly PANEL_SIZE: number = 200;
  static readonly PANEL_TEXT_WIDTH: number = 88;
  static readonly PANEL_TEXT_MAX_FONT: number = 20;
  static readonly SHARE_ROW_HEIGHT: number = 64;
  static readonly SHARE_ICON_SIZE: number = 40;
  static readonly SHARE_ICON_FONT: number = 22;
  // 金额过长时可缩小到的最小字号。
  static readonly AMOUNT_MIN_FONT: number = 9;
}
