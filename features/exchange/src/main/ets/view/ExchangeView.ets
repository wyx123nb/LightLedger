import { StyleConstants } from '@ohos/base';

@Component
export struct ExchangeView {
  build() {
    Column() {
      Text('汇率')
        .fontSize(StyleConstants.FONT_TITLE)
        .fontColor(StyleConstants.COLOR_BRAND)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
