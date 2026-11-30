import { StyleConstants } from '../constants/StyleConstants';

// title 和 rightText 是普通成员，只在创建组件时接收初始值。
@Component
export struct TitleBar {
  title: string = '';
  showBack: boolean = true;
  rightText: string = '';
  rightId: string = 'title_right_btn';
  onRightClick: () => void = () => {};
  // 启用后由 onBackClick 决定是否返回，供表单离开前确认。
  customBack: boolean = false;
  onBackClick: () => void = () => {};
  // EntryAbility 提供状态栏高度（vp），非沉浸模式下为 0。
  @StorageLink('statusBarHeight') statusBarHeight: number = 0;

  build() {
    // 背景延伸到状态栏下方，标题行另留出状态栏高度。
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
