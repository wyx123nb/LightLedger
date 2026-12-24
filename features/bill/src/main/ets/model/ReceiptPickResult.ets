// fileName 非空表示已取得图片。空文件名且 failed 为 false 表示用户取消，failed 为 true 表示取图失败。
// cameraUnavailable 标明系统相机未能打开。
export class ReceiptPickResult {
  fileName: string = '';
  failed: boolean = false;
  cameraUnavailable: boolean = false;
}
