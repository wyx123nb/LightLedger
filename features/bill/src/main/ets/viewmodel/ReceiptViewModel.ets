import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { camera, cameraPicker } from '@kit.CameraKit';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { FileUtil, Logger } from '@ohos/base';
import { ReceiptConstants } from '../constants/ReceiptConstants';
import { ReceiptPickResult } from '../model/ReceiptPickResult';
import { ReceiptNameUtil } from './ReceiptNameUtil';

// 账单只保存票据目录下的文件名。
export class ReceiptViewModel {
  // 复制失败时返回空字符串。
  async useSample(context: common.Context): Promise<string> {
    const fileName: string =
      ReceiptNameUtil.buildName(Date.now(), ReceiptNameUtil.extOf(ReceiptConstants.SAMPLE_RAWFILE));
    const copied: boolean = await FileUtil.copyRawFileToReceipts(context, ReceiptConstants.SAMPLE_RAWFILE, fileName);
    return copied ? fileName : '';
  }

  // 未选图片按取消处理，打开选择器或复制图片失败才报错。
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

  // 调用前需取得相机权限。
  async takePhoto(context: common.UIAbilityContext): Promise<ReceiptPickResult> {
    let uri: string = '';
    try {
      const profile: cameraPicker.PickerProfile = { cameraPosition: camera.CameraPosition.CAMERA_POSITION_BACK };
      // 相机不可用时，pick 可能直接返回 undefined。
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

  // SaveButton 的临时授权有效期短，获得授权后应立即创建相册文件。
  async saveToGallery(context: common.Context, fileName: string): Promise<boolean> {
    return FileUtil.saveToGallery(context, fileName, ReceiptNameUtil.extOf(fileName));
  }

  // 文件名为空或文件不存在时返回 false。
  async discard(context: common.Context, fileName: string): Promise<boolean> {
    return FileUtil.deleteReceipt(context, fileName);
  }

  // 空 URI 按取消处理。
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

  private cameraFailure(message: string): ReceiptPickResult {
    const result: ReceiptPickResult = this.failure(message);
    result.cameraUnavailable = true;
    return result;
  }
}
