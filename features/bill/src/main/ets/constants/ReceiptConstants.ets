export class ReceiptConstants {
  static readonly SOURCE_CAMERA: number = 0;
  static readonly SOURCE_GALLERY: number = 1;
  static readonly SOURCE_SAMPLE: number = 2;
  static readonly SAMPLE_RAWFILE: string = 'sample_receipt.png';
  // 认不出图片的扩展名时使用的默认扩展名
  static readonly DEFAULT_EXT: string = 'jpg';
  // 记账页里票据预览图的高度（vp）
  static readonly PREVIEW_HEIGHT: number = 160;
  // 预览图和详情大图共用的圆角（vp）。
  static readonly IMAGE_RADIUS: number = 8;
  // 来源选择弹窗里各个来源按钮的圆角（vp）
  static readonly SOURCE_BUTTON_RADIUS: number = 12;
}
