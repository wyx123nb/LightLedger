import { StyleConstants } from '../constants/StyleConstants';

// 父容器决定加载提示的位置。
@Component
export struct LoadingView {
  message: string = '加载中...';

  build() {
    Column() {
      LoadingProgress()
        .width(40)
        .height(40)
        .color(StyleConstants.COLOR_BRAND)
      Text(this.message)
        .fontSize(StyleConstants.FONT_SMALL)
        .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
        .margin({ top: 12 })
    }
    .width('100%')
    .padding({
      left: StyleConstants.PAGE_PADDING,
      right: StyleConstants.PAGE_PADDING,
      top: 48,
      bottom: 48
    })
  }
}
