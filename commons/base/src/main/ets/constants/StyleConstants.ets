// 全局样式常量：颜色、尺寸、字号
export class StyleConstants {
  // 品牌色与浅品牌色
  static readonly COLOR_BRAND: string = '#3B6FE0';
  static readonly COLOR_BRAND_LIGHT: string = '#E8EFFD';
  // 页面背景与卡片背景
  static readonly COLOR_BG: string = '#F4F6FA';
  static readonly COLOR_CARD: string = '#FFFFFF';
  // 主文字、次要文字与分割线
  static readonly COLOR_TEXT: string = '#1F2329';
  static readonly COLOR_TEXT_SECONDARY: string = '#8A9099';
  static readonly COLOR_DIVIDER: string = '#EDEFF2';
  // 支出、收入与警示色
  static readonly COLOR_EXPENSE: string = '#E5484D';
  static readonly COLOR_INCOME: string = '#12A150';
  static readonly COLOR_WARNING: string = '#F59E0B';
  // 图表配色
  static readonly CHART_COLORS: string[] =
    ['#3B6FE0', '#12A150', '#F59E0B', '#E5484D', '#8B5CF6', '#06B6D4', '#EC4899', '#84CC16', '#9CA3AF'];
  // 尺寸
  static readonly PAGE_PADDING: number = 16;
  static readonly CARD_RADIUS: number = 16;
  static readonly TITLE_BAR_HEIGHT: number = 56;
  static readonly TAB_BAR_HEIGHT: number = 56;
  // 字号
  static readonly FONT_TITLE: number = 18;
  static readonly FONT_BODY: number = 16;
  static readonly FONT_SMALL: number = 13;
  static readonly FONT_AMOUNT: number = 32;
  // 金额过长时允许缩小到的最小字号。
  static readonly AMOUNT_MIN_FONT: number = 9;
}
