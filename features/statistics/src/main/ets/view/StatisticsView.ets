import { StyleConstants } from '@ohos/base';

@Component
export struct StatisticsView {
  build() {
    Column() {
      Text('统计')
        .fontSize(StyleConstants.FONT_TITLE)
        .fontColor(StyleConstants.COLOR_BRAND)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
