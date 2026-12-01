import { DateUtil, StyleConstants } from '@ohos/base';

@CustomDialog
export struct DateSelectDialog {
  controller?: CustomDialogController;
  // 日期格式为 YYYY-MM-DD。
  @Link selectedDate: string;
  // 滚动时只更新临时值，按“确定”后才写回表单。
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
