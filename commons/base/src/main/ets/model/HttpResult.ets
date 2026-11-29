export class HttpResult {
  success: boolean = false;
  // 收到响应时为 HTTP 状态码，请求异常时为错误码，取不到错误码时为 -1
  code: number = 0;
  // 请求成功时的响应正文
  data: string = '';
  // 失败时可直接显示给用户的提示
  message: string = '';
}
