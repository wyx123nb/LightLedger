import { hilog } from '@kit.PerformanceAnalysisKit';
import { CommonConstants } from '../constants/CommonConstants';

// 可用 LightLedger 标签过滤 hilog 日志。
export class Logger {
  static info(message: string): void {
    hilog.info(CommonConstants.LOG_DOMAIN, CommonConstants.LOG_TAG, '%{public}s', message);
  }

  static warn(message: string): void {
    hilog.warn(CommonConstants.LOG_DOMAIN, CommonConstants.LOG_TAG, '%{public}s', message);
  }

  static error(message: string): void {
    hilog.error(CommonConstants.LOG_DOMAIN, CommonConstants.LOG_TAG, '%{public}s', message);
  }
}
