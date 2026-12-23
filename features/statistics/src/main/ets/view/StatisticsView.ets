import { DateUtil, EmptyView, Logger, MonthSwitcher, SegmentTabs, StyleConstants, TitleBar } from '@ohos/base';

@Component
export struct StatisticsView {
  // 当前查看的月份 'YYYY-MM'
  @State yearMonth: string = DateUtil.currentYearMonth();
  // 收支分段的下标：0 支出，1 收入
  @State typeIndex: number = 0;

  aboutToAppear(): void {
    Logger.info('StatisticsView aboutToAppear');
  }

  build() {
    Column() {
      TitleBar({ title: '统计', showBack: false })
      Column() {
        MonthSwitcher({
          yearMonth: this.yearMonth,
          onMonthChange: (yearMonth: string): void => {
            Logger.info(`StatisticsView 切换月份：${yearMonth}`);
          }
        })
        SegmentTabs({
          labels: ['支出', '收入'],
          selectedIndex: this.typeIndex,
          onSelect: (index: number): void => {
            Logger.info(`StatisticsView 切换分段：${index}`);
          }
        })
          .margin({ top: 8 })
      }
      .width('100%')
      .padding({
        left: StyleConstants.PAGE_PADDING,
        right: StyleConstants.PAGE_PADDING,
        top: 8,
        bottom: 12
      })
      .backgroundColor(StyleConstants.COLOR_CARD)

      Column() {
        EmptyView()
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
