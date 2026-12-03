// fileName 为空且 failed 为 false 时按取消处理，包括未获得相机权限的情况。
// 相机调用抛错或未返回结果对象时，同时设置 failed 和 cameraUnavailable。
export class ReceiptPickResult {
  fileName: string = '';
  failed: boolean = false;
  cameraUnavailable: boolean = false;
}
