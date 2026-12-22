export class HttpResult {
  success: boolean = false;
  // 响应码或错误码
  code: number = 0;
  data: string = '';
  // 失败时的提示文字
  message: string = '';
}
