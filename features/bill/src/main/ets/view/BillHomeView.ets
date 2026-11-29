import { StyleConstants } from '@ohos/base';

@Component
export struct BillHomeView {
  build() {
    Column() {
      Text('账单')
        .fontSize(StyleConstants.FONT_TITLE)
        .fontColor(StyleConstants.COLOR_BRAND)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
