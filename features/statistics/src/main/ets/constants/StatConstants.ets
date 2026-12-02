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
  // 环形图最多显示 9 段，为“其余分类”留出一段。
  static readonly MAX_SHARES: number = 8;
}
