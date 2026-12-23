import { DateUtil, StyleConstants } from '@ohos/base';

// 打开时沿用表单日期，最晚可选今天。确认后才写回。
@CustomDialog
export struct DateSelectDialog {
  controller?: CustomDialogController;
  // 选中的日期 'YYYY-MM-DD'，与使用者的状态双向同步
  @Link selectedDate: string;
  // 滚轮当前停留的日期；点“取消”或弹窗以外的区域时直接丢弃
  private current: Date = new Date();

  aboutToAppear(): void {
    this.current = DateUtil.toDate(this.selectedDate);
  }

  build() {
    Column() {
      Text('选择日期')
        .fontSize(StyleConstants.FONT_TITLE)
        .fontWeight(FontWeight.Medium)
        .fontColor(StyleConstants.COLOR_TEXT)
      DatePicker({ start: new Date(2020, 0, 1), end: new Date(), selected: this.current })
        .margin({ top: 12 })
        .onDateChange((value: Date) => {
          this.current = value;
        })
      Row({ space: 12 }) {
        Button('取消', { type: ButtonType.Capsule })
          .id('date_cancel_btn')
          .layoutWeight(1)
          .height(40)
          .fontSize(StyleConstants.FONT_BODY)
          .fontColor(StyleConstants.COLOR_BRAND)
          .backgroundColor(StyleConstants.COLOR_BRAND_LIGHT)
          .onClick(() => {
            this.controller?.close();
          })
        Button('确定', { type: ButtonType.Capsule })
          .id('date_confirm_btn')
          .layoutWeight(1)
          .height(40)
          .fontSize(StyleConstants.FONT_BODY)
          .fontColor(Color.White)
          .backgroundColor(StyleConstants.COLOR_BRAND)
          .onClick(() => {
            this.selectedDate = DateUtil.formatDate(this.current);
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
