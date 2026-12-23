import { StyleConstants } from '../constants/StyleConstants';
import { DateUtil } from '../utils/DateUtil';

// 最晚可切换到本月。
@Component
export struct MonthSwitcher {
  // 当前月份 'YYYY-MM'，与父组件的状态双向同步
  @Link yearMonth: string;
  // 放在品牌色背景上时设为 true，文字与箭头改用白色
  lightStyle: boolean = false;
  onMonthChange: (yearMonth: string) => void = () => {};

  // 是否还有下一月：早于本月才有（'YYYY-MM' 位数固定，可直接按字符串比较）
  private hasNext(): boolean {
    return this.yearMonth < DateUtil.currentYearMonth();
  }

  private contentColor(): ResourceColor {
    return this.lightStyle ? Color.White : StyleConstants.COLOR_TEXT;
  }

  private changeMonth(delta: number): void {
    if (delta > 0 && !this.hasNext()) {
      return;
    }
    this.yearMonth = DateUtil.addMonth(this.yearMonth, delta);
    this.onMonthChange(this.yearMonth);
  }

  build() {
    Row() {
      Button({ type: ButtonType.Circle }) {
        SymbolGlyph($r('sys.symbol.chevron_left'))
          .fontSize(20)
          .fontColor([this.contentColor()])
      }
      .id('month_prev_btn')
      .width(40)
      .height(40)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        this.changeMonth(-1);
      })

      // 最小宽度固定，切换月份时两侧箭头不会左右跳动
      Text(DateUtil.monthLabel(this.yearMonth))
        .id('month_label')
        .fontSize(StyleConstants.FONT_BODY)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.contentColor())
        .textAlign(TextAlign.Center)
        .constraintSize({ minWidth: 104 })

      Button({ type: ButtonType.Circle }) {
        SymbolGlyph($r('sys.symbol.chevron_right'))
          .fontSize(20)
          .fontColor([this.contentColor()])
      }
      .id('month_next_btn')
      .width(40)
      .height(40)
      .backgroundColor(Color.Transparent)
      .enabled(this.hasNext())
      .onClick(() => {
        this.changeMonth(1);
      })
    }
  }
}
