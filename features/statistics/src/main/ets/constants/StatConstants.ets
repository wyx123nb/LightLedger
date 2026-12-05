// 图表尺寸以 vp 为单位
export class StatConstants {
  // 左侧留给金额，底部留给日期。
  static readonly CHART_PADDING_LEFT: number = 44;
  static readonly CHART_PADDING_RIGHT: number = 12;
  static readonly CHART_PADDING_TOP: number = 12;
  static readonly CHART_PADDING_BOTTOM: number = 24;
  // 横轴不计入网格线数。
  static readonly GRID_LINES: number = 4;
  // 每月 1 日单独标注，其余标注日期为步长的整数倍。
  static readonly X_LABEL_STEP: number = 5;
  static readonly EMPTY_TEXT: string = '本月暂无数据';
  static readonly CHART_HEIGHT: number = 200;
  static readonly AXIS_FONT: string = '10vp sans-serif';
  static readonly EMPTY_FONT: string = '13vp sans-serif';
  static readonly GRID_LINE_WIDTH: number = 1;
  static readonly TREND_LINE_WIDTH: number = 2;
  static readonly DOT_RADIUS: number = 3;
  // 纵轴金额右对齐，基线下移使数字与网格线垂直居中。
  static readonly Y_LABEL_GAP: number = 6;
  static readonly Y_LABEL_EDGE_GAP: number = 8;
  static readonly Y_LABEL_BASELINE_OFFSET: number = 3.5;
  static readonly X_LABEL_BASELINE_OFFSET: number = 16;
  static readonly EMPTY_TEXT_BASELINE_OFFSET: number = 5;
  // 限制合计金额的宽度，避免文字盖住圆环。
  static readonly PANEL_SIZE: number = 200;
  static readonly PANEL_TEXT_WIDTH: number = 88;
  static readonly PANEL_TEXT_MAX_FONT: number = 20;
  static readonly SHARE_ROW_HEIGHT: number = 64;
  static readonly SHARE_ICON_SIZE: number = 40;
  static readonly SHARE_ICON_FONT: number = 22;
  static readonly AMOUNT_MIN_FONT: number = 9;
}
