import { StyleConstants } from '../constants/StyleConstants';

// title、rightText 等普通成员只在创建时读取一次
@Component
export struct TitleBar {
  title: string = '';
  showBack: boolean = true;
  // 右侧文字按钮：文字为空时不显示
  rightText: string = '';
  rightId: string = 'title_right_btn';
  onRightClick: () => void = () => {};
  // 启用自定义返回时，由 onBackClick 决定是否离开。
  customBack: boolean = false;
  onBackClick: () => void = () => {};
  // 状态栏高度（vp），由 EntryAbility 写入全局状态；未启用沉浸式窗口时为 0
  @StorageLink('statusBarHeight') statusBarHeight: number = 0;

  build() {
    // 外层铺品牌色并用上内边距让出状态栏，内层才是固定高度的标题行
    Column() {
      Row() {
        if (this.showBack) {
          Button({ type: ButtonType.Circle }) {
            SymbolGlyph($r('sys.symbol.arrow_left'))
              .fontSize(24)
              .fontColor([Color.White])
          }
          .id('title_back_btn')
          .width(40)
          .height(40)
          .margin({ left: 8 })
          .backgroundColor(Color.Transparent)
          .onClick(() => {
            if (this.customBack) {
              this.onBackClick();
            } else {
              this.getUIContext().getRouter().back();
            }
          })
        }
        Text(this.title)
          .fontSize(StyleConstants.FONT_TITLE)
          .fontWeight(FontWeight.Medium)
          .fontColor(Color.White)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
          .margin({ left: this.showBack ? 4 : StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
        if (this.rightText.length > 0) {
          Button(this.rightText, { type: ButtonType.Capsule })
            .id(this.rightId)
            .height(40)
            .padding({ left: 8, right: 8 })
            .margin({ right: 8 })
            .fontSize(StyleConstants.FONT_BODY)
            .fontColor(Color.White)
            .backgroundColor(Color.Transparent)
            .onClick(() => {
              this.onRightClick();
            })
        }
      }
      .width('100%')
      .height(StyleConstants.TITLE_BAR_HEIGHT)
    }
    .width('100%')
    .padding({ top: this.statusBarHeight })
    .backgroundColor(StyleConstants.COLOR_BRAND)
  }
}
