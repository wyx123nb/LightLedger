import { StyleConstants } from '../constants/StyleConstants';

// 由使用者的 CustomDialogController 成员打开；title、message 等只在创建时读取一次
@CustomDialog
export struct CommonConfirmDialog {
  controller?: CustomDialogController;
  title: string = '提示';
  // 说明文字：为空时不显示
  message: string = '';
  confirmText: string = '确定';
  // 点击确认按钮时回调；点“取消”或弹窗以外的区域只关闭弹窗，不回调
  onConfirm: () => void = () => {};

  build() {
    Column() {
      Text(this.title)
        .fontSize(StyleConstants.FONT_TITLE)
        .fontWeight(FontWeight.Medium)
        .fontColor(StyleConstants.COLOR_TEXT)
      if (this.message.length > 0) {
        Text(this.message)
          .fontSize(StyleConstants.FONT_BODY)
          .fontColor(StyleConstants.COLOR_TEXT)
          .margin({ top: 12 })
      }
      Row({ space: 12 }) {
        Button('取消', { type: ButtonType.Capsule })
          .id('dialog_cancel_btn')
          .layoutWeight(1)
          .height(40)
          .fontSize(StyleConstants.FONT_BODY)
          .fontColor(StyleConstants.COLOR_BRAND)
          .backgroundColor(StyleConstants.COLOR_BRAND_LIGHT)
          .onClick(() => {
            this.controller?.close();
          })
        Button(this.confirmText, { type: ButtonType.Capsule })
          .id('dialog_confirm_btn')
          .layoutWeight(1)
          .height(40)
          .fontSize(StyleConstants.FONT_BODY)
          .fontColor(Color.White)
          .backgroundColor(StyleConstants.COLOR_BRAND)
          .onClick(() => {
            this.onConfirm();
            this.controller?.close();
          })
      }
      .width('100%')
      .margin({ top: 24 })
    }
    .width('100%')
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }
}
