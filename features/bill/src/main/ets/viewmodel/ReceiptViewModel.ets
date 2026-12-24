import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { camera, cameraPicker } from '@kit.CameraKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { FileUtil, Logger } from '@ohos/base';
import { ReceiptConstants } from '../constants/ReceiptConstants';
import { ReceiptPickResult } from '../model/ReceiptPickResult';
import { ReceiptNameUtil } from './ReceiptNameUtil';

// 视图与数据库只保存票据文件名，完整路径由文件工具解析。
export class ReceiptViewModel {
  // 用页面上下文读取示例票据，复制失败时返回空串。
  async useSample(context: common.Context): Promise<string> {
    const fileName: string =
      ReceiptNameUtil.buildName(Date.now(), ReceiptNameUtil.extOf(ReceiptConstants.SAMPLE_RAWFILE));
    const copied: boolean = await FileUtil.copyRawFileToReceipts(context, ReceiptConstants.SAMPLE_RAWFILE, fileName);
    return copied ? fileName : '';
  }

  // 相册单选。用户未选择时按取消处理，打开或复制失败时返回错误。
  async pickFromGallery(context: common.Context): Promise<ReceiptPickResult> {
    let uri: string = '';
    try {
      const options: photoAccessHelper.PhotoSelectOptions = new photoAccessHelper.PhotoSelectOptions();
      options.MIMEType = photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE;
      options.maxSelectNumber = 1;
      const selected: photoAccessHelper.PhotoSelectResult =
        await new photoAccessHelper.PhotoViewPicker().select(options);
      if (selected.photoUris.length > 0) {
        uri = selected.photoUris[0];
      } else {
        Logger.info('从相册选择：没有选中图片');
      }
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      return this.failure(`打开图片选择器失败：code=${e.code}，message=${e.message}`);
    }
    return this.importImage(context, uri);
  }

  // 获得权限后用页面上下文调用系统相机。区分取消拍照、相机不可用和文件复制失败。
  async takePhoto(context: common.UIAbilityContext): Promise<ReceiptPickResult> {
    let uri: string = '';
    try {
      const profile: cameraPicker.PickerProfile = { cameraPosition: camera.CameraPosition.CAMERA_POSITION_BACK };
      // 系统相机没有打开时（例如设备上没有相机应用），pick 并不报错，只是拿不到结果对象
      const picked: cameraPicker.PickerResult | undefined =
        await cameraPicker.pick(context, [cameraPicker.PickerMediaType.PHOTO], profile);
      if (picked === undefined) {
        return this.cameraFailure('打开系统相机失败：没有返回结果');
      }
      if (picked.resultCode === 0 && picked.resultUri.length > 0) {
        uri = picked.resultUri;
      } else {
        Logger.info(`拍照：没有拍下照片，resultCode=${picked.resultCode}`);
      }
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      return this.cameraFailure(`打开系统相机失败：code=${e.code}，message=${e.message}`);
    }
    return this.importImage(context, uri);
  }

  // 保存时沿用原扩展名。为避免临时授权过期，直接交给文件工具创建图库文件。
  async saveToGallery(context: common.Context, fileName: string): Promise<boolean> {
    return FileUtil.saveToGallery(context, fileName, ReceiptNameUtil.extOf(fileName));
  }

  // 只在确实删除文件后返回 true。
  async discard(context: common.Context, fileName: string): Promise<boolean> {
    return FileUtil.deleteReceipt(context, fileName);
  }

  // 把系统返回的图片地址 uri 指向的图片复制到票据目录，文件名里的扩展名沿用原图的。
  // uri 为空表示用户取消了：结果里文件名为空，也不算出错
  private async importImage(context: common.Context, uri: string): Promise<ReceiptPickResult> {
    const result: ReceiptPickResult = new ReceiptPickResult();
    if (uri.length === 0) {
      return result;
    }
    const fileName: string = ReceiptNameUtil.buildName(Date.now(), ReceiptNameUtil.extOf(uri));
    if (await FileUtil.copyUriToReceipts(context, uri, fileName)) {
      result.fileName = fileName;
    } else {
      result.failed = true;
    }
    return result;
  }

  private failure(message: string): ReceiptPickResult {
    Logger.error(message);
    const result: ReceiptPickResult = new ReceiptPickResult();
    result.failed = true;
    return result;
  }

  // 系统相机没有打开：同样记录日志、给出“出错”的结果，并标明“相机不可用”
  private cameraFailure(message: string): ReceiptPickResult {
    const result: ReceiptPickResult = this.failure(message);
    result.cameraUnavailable = true;
    return result;
  }
}
