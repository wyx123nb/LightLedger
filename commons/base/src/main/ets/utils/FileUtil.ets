import { fileIo } from '@kit.CoreFileKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { CommonConstants } from '../constants/CommonConstants';
import { Logger } from './Logger';

// 各模块共用应用级 filesDir 下的 receipts 目录，数据库只存文件名。
export class FileUtil {
  static receiptDir(context: common.Context): string {
    return context.getApplicationContext().filesDir + '/' + CommonConstants.RECEIPT_DIR;
  }

  static receiptPath(context: common.Context, fileName: string): string {
    return FileUtil.receiptDir(context) + '/' + fileName;
  }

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

  // 文件名为空或文件不存在时跳过删除。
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

  // 清空票据文件，保留目录。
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
