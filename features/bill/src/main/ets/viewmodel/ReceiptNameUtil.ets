import { ReceiptConstants } from '../constants/ReceiptConstants';

export class ReceiptNameUtil {
  private static readonly IMAGE_EXTS: string[] = ['png', 'jpg', 'jpeg', 'webp', 'heic'];

  // 取文件名或地址末尾的扩展名并转为小写。缺失或不支持时使用默认扩展名。
  static extOf(uriOrName: string): string {
    const dotIndex: number = uriOrName.lastIndexOf('.');
    if (dotIndex < 0) {
      return ReceiptConstants.DEFAULT_EXT;
    }
    const ext: string = uriOrName.substring(dotIndex + 1).toLowerCase();
    return ReceiptNameUtil.IMAGE_EXTS.includes(ext) ? ext : ReceiptConstants.DEFAULT_EXT;
  }

  // 票据图片保存在票据目录里的文件名：receipt_<时间戳>.<扩展名>，如 'receipt_1700000000000.png'
  static buildName(timestamp: number, ext: string): string {
    return 'receipt_' + timestamp.toString() + '.' + ext;
  }
}
