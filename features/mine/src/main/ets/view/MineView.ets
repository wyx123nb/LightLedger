import { StyleConstants } from '@ohos/base';

@Component
export struct MineView {
  build() {
    Column() {
      Text('我的')
        .fontSize(StyleConstants.FONT_TITLE)
        .fontColor(StyleConstants.COLOR_BRAND)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
