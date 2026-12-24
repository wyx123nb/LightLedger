import { fileIo } from '@kit.CoreFileKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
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

  // Image 使用完整的 file:// 地址，没有文件名时返回空串。
  static toImageSrc(context: common.Context, fileName: string): string {
    if (fileName.length === 0) {
      return '';
    }
    return 'file://' + FileUtil.receiptPath(context, fileName);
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

  // 用页面的资源管理器读取 rawfile，写入应用票据目录。失败返回 false 并尝试删除未写完的文件。
  static async copyRawFileToReceipts(context: common.Context, rawName: string, fileName: string): Promise<boolean> {
    await FileUtil.ensureReceiptDir(context);
    let copied: boolean = false;
    let file: fileIo.File | null = null;
    try {
      const content: Uint8Array = await context.resourceManager.getRawFileContent(rawName);
      file = await fileIo.open(FileUtil.receiptPath(context, fileName),
        fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
      // content 可能只是底层缓冲区中的一段，按它自己的偏移和长度截取出来再写入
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

  // 把相册或相机返回的图片复制到票据目录。失败时尝试清理目标文件。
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

  // SaveButton 的授权时间很短，先用页面上下文创建同扩展名的图库文件，再复制票据。创建前不能等待其他操作。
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

  // 只有真正删掉票据时才返回 true。空文件名、文件不存在或操作失败均返回 false。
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

  // 只关闭已打开的文件，关闭失败时记录出错步骤。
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
