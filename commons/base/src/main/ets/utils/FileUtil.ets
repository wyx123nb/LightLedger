import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { CommonConstants } from '../constants/CommonConstants';
import { Logger } from './Logger';

// 各模块共用应用级 filesDir 下的 receipts 目录，数据库只存文件名。
// 复制到票据目录失败时返回 false，并尝试删除目标文件。清理失败可能留下残余文件。
export class FileUtil {
  static receiptDir(context: common.Context): string {
    return context.getApplicationContext().filesDir + '/' + CommonConstants.RECEIPT_DIR;
  }

  static receiptPath(context: common.Context, fileName: string): string {
    return FileUtil.receiptDir(context) + '/' + fileName;
  }

  // 返回供 Image 使用的 file:// 地址，无票据时返回空串。
  static toImageSrc(context: common.Context, fileName: string): string {
    if (fileName.length === 0) {
      return '';
    }
    return 'file://' + FileUtil.receiptPath(context, fileName);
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

  // 用页面的 UIAbility 上下文读取 rawfile，再写入应用共享的票据目录。
  static async copyRawFileToReceipts(context: common.Context, rawName: string, fileName: string): Promise<boolean> {
    await FileUtil.ensureReceiptDir(context);
    let copied: boolean = false;
    let file: fileIo.File | null = null;
    try {
      const content: Uint8Array = await context.resourceManager.getRawFileContent(rawName);
      file = await fileIo.open(FileUtil.receiptPath(context, fileName),
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      // 只写入当前视图覆盖的字节，底层缓冲区可能还包含其他数据。
      const written: number = await fileIo.write(file.fd,
        content.buffer.slice(content.byteOffset, content.byteOffset + content.byteLength));
      copied = written === content.byteLength;
      if (!copied) {
        Logger.error(`复制 ${rawName} 失败：共 ${content.byteLength} 字节，只写入了 ${written} 字节`);
      }
    } catch (err) {
      FileUtil.logFailure('复制 ' + rawName, err as BusinessError);
    } finally {
      await FileUtil.closeFile(file, '关闭票据 ' + fileName);
    }
    if (!copied) {
      await FileUtil.deleteReceipt(context, fileName);
    }
    return copied;
  }

  // srcUri 来自相册或相机，复制后用 fileName 访问本地副本。
  static async copyUriToReceipts(context: common.Context, srcUri: string, fileName: string): Promise<boolean> {
    await FileUtil.ensureReceiptDir(context);
    let copied: boolean = false;
    let file: fileIo.File | null = null;
    try {
      file = await fileIo.open(srcUri, fileIo.OpenMode.READ_ONLY);
      await fileIo.copyFile(file.fd, FileUtil.receiptPath(context, fileName));
      copied = true;
    } catch (err) {
      FileUtil.logFailure('复制图片为票据 ' + fileName, err as BusinessError);
    } finally {
      await FileUtil.closeFile(file, '关闭票据 ' + fileName + ' 的来源图片');
    }
    if (!copied) {
      await FileUtil.deleteReceipt(context, fileName);
    }
    return copied;
  }

  // 使用页面的 UIAbility 上下文，ext 为不含点的扩展名。
  // SaveButton 的临时授权有效期很短，授权后须先调用 createAsset，再执行其他异步操作。
  // 返回值只反映复制结果，关闭文件失败时记录日志。
  static async saveToGallery(context: common.Context, fileName: string, ext: string): Promise<boolean> {
    let saved: boolean = false;
    let src: fileIo.File | null = null;
    let dest: fileIo.File | null = null;
    try {
      const uri: string =
        await photoAccessHelper.getPhotoAccessHelper(context).createAsset(photoAccessHelper.PhotoType.IMAGE, ext);
      src = await fileIo.open(FileUtil.receiptPath(context, fileName), fileIo.OpenMode.READ_ONLY);
      dest = await fileIo.open(uri, fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE);
      await fileIo.copyFile(src.fd, dest.fd);
      saved = true;
    } catch (err) {
      FileUtil.logFailure('保存票据 ' + fileName + ' 到相册', err as BusinessError);
    } finally {
      await FileUtil.closeFile(src, '关闭票据 ' + fileName);
      await FileUtil.closeFile(dest, '关闭相册里新建的图片');
    }
    return saved;
  }

  // 只有实际删除文件才返回 true。文件名为空、文件不存在或删除失败均返回 false。
  static async deleteReceipt(context: common.Context, fileName: string): Promise<boolean> {
    if (fileName.length === 0) {
      return false;
    }
    try {
      const path: string = FileUtil.receiptPath(context, fileName);
      const exists: boolean = await fileIo.access(path);
      if (exists) {
        await fileIo.unlink(path);
        return true;
      }
    } catch (err) {
      FileUtil.logFailure('删除票据 ' + fileName, err as BusinessError);
    }
    return false;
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

  // 关闭失败只记日志，避免覆盖原操作的结果。
  private static async closeFile(file: fileIo.File | null, action: string): Promise<void> {
    if (file === null) {
      return;
    }
    try {
      await fileIo.close(file);
    } catch (err) {
      FileUtil.logFailure(action, err as BusinessError);
    }
  }

  private static logFailure(action: string, err: BusinessError): void {
    Logger.error(`${action}失败：code=${err.code}，message=${err.message}`);
  }
}
