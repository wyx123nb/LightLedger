import { BillConstants, StyleConstants } from '@ohos/base';

// 弹窗提交输入文本，调用方负责校验和保存。校验失败时保持弹窗打开。
@CustomDialog
export struct BudgetDialog {
  controller?: CustomDialogController;
  // 每次打开时由调用方填入当前预算。
  @Link budgetText: string;
  onConfirm: (text: string) => void = () => {};

  build() {
    Column() {
      Text('设置每月预算')
        .fontSize(StyleConstants.FONT_TITLE)
        .fontWeight(FontWeight.Medium)
        .fontColor(StyleConstants.COLOR_TEXT)
      TextInput({ text: this.budgetText, placeholder: '请输入预算金额' })
        .id('budget_input')
        .type(InputType.NUMBER_DECIMAL)
        .maxLength(BillConstants.AMOUNT_INPUT_MAX_LENGTH)
        .fontSize(StyleConstants.FONT_BODY)
        .fontColor(StyleConstants.COLOR_TEXT)
        .placeholderColor(StyleConstants.COLOR_TEXT_SECONDARY)
        .backgroundColor(StyleConstants.COLOR_BG)
        .height(48)
        .margin({ top: 16 })
        .onChange((value: string) => {
          this.budgetText = value;
        })
      Text('输入 0 或留空表示不设预算')
        .fontSize(StyleConstants.FONT_SMALL)
        .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
        .margin({ top: 8 })
      Row({ space: 12 }) {
        Button('取消', { type: ButtonType.Capsule })
          .id('budget_cancel_btn')
          .layoutWeight(1)
          .height(40)
          .fontSize(StyleConstants.FONT_BODY)
          .fontColor(StyleConstants.COLOR_BRAND)
          .backgroundColor(StyleConstants.COLOR_BRAND_LIGHT)
          .onClick(() => {
            this.controller?.close();
          })
        Button('确定', { type: ButtonType.Capsule })
          .id('budget_confirm_btn')
          .layoutWeight(1)
          .height(40)
          .fontSize(StyleConstants.FONT_BODY)
          .fontColor(Color.White)
          .backgroundColor(StyleConstants.COLOR_BRAND)
          .onClick(() => {
            this.onConfirm(this.budgetText);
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
