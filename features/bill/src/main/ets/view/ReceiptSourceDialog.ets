import { StyleConstants } from '@ohos/base';
import { ReceiptConstants } from '../constants/ReceiptConstants';

@CustomDialog
export struct ReceiptSourceDialog {
  controller?: CustomDialogController;
  // 关闭弹窗后回调选中的 ReceiptConstants.SOURCE_*，取消时不回调。
  onSelect: (source: number) => void = () => {};

  @Builder
  SourceButton(label: string, buttonId: string, source: number) {
    Button(label, { type: ButtonType.Normal })
      .id(buttonId)
      .width('100%')
      .height(48)
      .borderRadius(ReceiptConstants.SOURCE_BUTTON_RADIUS)
      .fontSize(StyleConstants.FONT_BODY)
      .fontColor(StyleConstants.COLOR_TEXT)
      .backgroundColor(StyleConstants.COLOR_BG)
      .margin({ top: 12 })
      .onClick(() => {
        this.controller?.close();
        this.onSelect(source);
      })
  }

  build() {
    Column() {
      Text('添加票据')
        .fontSize(StyleConstants.FONT_TITLE)
        .fontWeight(FontWeight.Medium)
        .fontColor(StyleConstants.COLOR_TEXT)
      this.SourceButton('拍照', 'receipt_camera_btn', ReceiptConstants.SOURCE_CAMERA)
      this.SourceButton('从相册选择', 'receipt_gallery_btn', ReceiptConstants.SOURCE_GALLERY)
      this.SourceButton('使用示例票据', 'receipt_sample_btn', ReceiptConstants.SOURCE_SAMPLE)
      Button('取消', { type: ButtonType.Capsule })
        .id('receipt_cancel_btn')
        .width('100%')
        .height(40)
        .fontSize(StyleConstants.FONT_BODY)
        .fontColor(StyleConstants.COLOR_BRAND)
        .backgroundColor(StyleConstants.COLOR_BRAND_LIGHT)
        .margin({ top: 24 })
        .onClick(() => {
          this.controller?.close();
        })
    }
    .width('100%')
    .padding(24)
    .alignItems(HorizontalAlign.Start)
  }
}
