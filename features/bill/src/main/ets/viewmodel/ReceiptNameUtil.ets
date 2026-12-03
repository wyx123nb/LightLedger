import { ReceiptConstants } from '../constants/ReceiptConstants';

export class ReceiptNameUtil {
  private static readonly IMAGE_EXTS: string[] = ['png', 'jpg', 'jpeg', 'webp', 'heic'];

  // 返回小写扩展名，不含点。缺失或无法识别时使用默认扩展名。
  static extOf(uriOrName: string): string {
    const dotIndex: number = uriOrName.lastIndexOf('.');
    if (dotIndex < 0) {
      return ReceiptConstants.DEFAULT_EXT;
    }
    const ext: string = uriOrName.substring(dotIndex + 1).toLowerCase();
    return ReceiptNameUtil.IMAGE_EXTS.includes(ext) ? ext : ReceiptConstants.DEFAULT_EXT;
  }

  static buildName(timestamp: number, ext: string): string {
    return 'receipt_' + timestamp.toString() + '.' + ext;
  }
}
