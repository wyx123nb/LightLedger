import { http } from '@kit.NetworkKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { CommonConstants } from '../constants/CommonConstants';
import { HttpResult } from '../model/HttpResult';
import { Logger } from './Logger';

export class HttpUtil {
  private static readonly CODE_RESOLVE_HOST_FAILED: number = 2300006;
  private static readonly CODE_CONNECT_FAILED: number = 2300007;
  private static readonly CODE_TIMEOUT: number = 2300028;

  // 仅当状态码为 200 且响应为文本时才算成功，失败原因见结果中的 message。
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
      // 非系统异常可能缺少错误码，统一用 -1 表示。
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

  // 销毁失败只记录日志，保留原请求的结果。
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
