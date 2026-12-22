import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { CommonConstants } from '../constants/CommonConstants';
import { Logger } from './Logger';

// 票据存放在应用的 filesDir/receipts 中，数据库只保存文件名。文件操作失败时记录日志。
export class FileUtil {
  // 应用和设备测试共用这个目录。
  static receiptDir(context: common.Context): string {
    return context.getApplicationContext().filesDir + '/' + CommonConstants.RECEIPT_DIR;
  }

  // 票据文件的完整路径，fileName 为数据库中保存的文件名
  static receiptPath(context: common.Context, fileName: string): string {
    return FileUtil.receiptDir(context) + '/' + fileName;
  }

  // 确保票据目录存在，不存在时创建
  static async ensureReceiptDir(context: common.Context): Promise<void> {
    try {
      const dir: string = FileUtil.receiptDir(context);
      const exists: boolean = await fileIo.access(dir);
      if (!exists) {
        await fileIo.mkdir(dir);
      }
    } catch (err) {
      FileUtil.logFailure('创建票据目录', err as BusinessError);
    }
  }

  // 删除一张票据图片；文件名为空（账单没有图片）或文件不存在时什么都不做
  static async deleteReceipt(context: common.Context, fileName: string): Promise<void> {
    if (fileName.length === 0) {
      return;
    }
    try {
      const path: string = FileUtil.receiptPath(context, fileName);
      const exists: boolean = await fileIo.access(path);
      if (exists) {
        await fileIo.unlink(path);
      }
    } catch (err) {
      FileUtil.logFailure('删除票据 ' + fileName, err as BusinessError);
    }
  }

  // 删除票据目录里的全部文件，目录本身保留
  static async clearReceipts(context: common.Context): Promise<void> {
    let names: string[] = [];
    try {
      const dir: string = FileUtil.receiptDir(context);
      const exists: boolean = await fileIo.access(dir);
      if (!exists) {
        return;
      }
      names = await fileIo.listFile(dir);
    } catch (err) {
      FileUtil.logFailure('读取票据目录', err as BusinessError);
      return;
    }
    for (let i = 0; i < names.length; i++) {
      await FileUtil.deleteReceipt(context, names[i]);
    }
  }

  private static logFailure(action: string, err: BusinessError): void {
    Logger.error(`${action}失败：code=${err.code}，message=${err.message}`);
  }
}
