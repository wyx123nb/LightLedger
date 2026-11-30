import { StyleConstants } from '../constants/StyleConstants';

@Component
export struct EmptyView {
  message: string = '暂无数据';

  build() {
    Column() {
      SymbolGlyph($r('sys.symbol.doc_plaintext'))
        .fontSize(48)
        .fontColor([StyleConstants.COLOR_TEXT_SECONDARY])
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
