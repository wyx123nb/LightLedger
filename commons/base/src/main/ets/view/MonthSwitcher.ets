import { StyleConstants } from '../constants/StyleConstants';
import { DateUtil } from '../utils/DateUtil';

@Component
export struct MonthSwitcher {
  // 月份格式为 YYYY-MM，最晚可选本月。
  @Link yearMonth: string;
  // 在深色背景上使用白色文字和箭头。
  lightStyle: boolean = false;
  onMonthChange: (yearMonth: string) => void = () => {};

  // YYYY-MM 固定补零，可直接按字符串比较月份。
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

      // 预留宽度，避免切换月份时箭头移位。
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
