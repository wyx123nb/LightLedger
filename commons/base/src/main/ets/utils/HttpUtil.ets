import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { CommonConstants } from '../constants/CommonConstants';
import { HttpResult } from '../model/HttpResult';
import { Logger } from './Logger';

// GET 请求失败时返回错误信息，供页面提示。
export class HttpUtil {
  // 常见的请求错误码：域名解析失败、连接不上服务器、超时
  private static readonly CODE_RESOLVE_HOST_FAILED: number = 2300006;
  private static readonly CODE_CONNECT_FAILED: number = 2300007;
  private static readonly CODE_TIMEOUT: number = 2300028;

  // 只接收状态码为 200 的文本响应。code 记录响应码或请求错误码。
  static async get(url: string): Promise<HttpResult> {
    const result: HttpResult = new HttpResult();
    let request: http.HttpRequest | null = null;
    try {
      request = http.createHttp();
      const options: http.HttpRequestOptions = {
        method: http.RequestMethod.GET,
        expectDataType: http.HttpDataType.STRING,
        connectTimeout: CommonConstants.HTTP_TIMEOUT,
        readTimeout: CommonConstants.HTTP_TIMEOUT
      };
      const resp: http.HttpResponse = await request.request(url, options);
      result.code = resp.responseCode;
      if (resp.responseCode === http.ResponseCode.OK && typeof resp.result === 'string') {
        result.success = true;
        result.data = resp.result;
      } else {
        result.message = `服务器返回异常(${resp.responseCode})`;
        Logger.error(`GET ${url} 失败：${result.message}`);
      }
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      // 系统未提供数字错误码时记为 -1。
      const code: number = typeof e.code === 'number' ? e.code : -1;
      result.code = code;
      result.message = HttpUtil.errorMessage(code);
      Logger.error(`GET ${url} 失败：code=${code}，message=${e.message}`);
    } finally {
      HttpUtil.destroy(request);
    }
    return result;
  }

  private static errorMessage(code: number): string {
    if (code === HttpUtil.CODE_RESOLVE_HOST_FAILED) {
      return '无法解析服务器地址';
    }
    if (code === HttpUtil.CODE_CONNECT_FAILED) {
      return '无法连接服务器';
    }
    if (code === HttpUtil.CODE_TIMEOUT) {
      return '请求超时';
    }
    return `网络请求失败(${code})`;
  }

  // 只销毁已创建的请求，释放失败时记录日志。
  private static destroy(request: http.HttpRequest | null): void {
    if (request === null) {
      return;
    }
    try {
      request.destroy();
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`销毁网络请求失败：code=${e.code}，message=${e.message}`);
    }
  }
}
