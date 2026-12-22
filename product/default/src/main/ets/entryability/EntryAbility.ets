import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { window } from '@kit.ArkUI';
import { BusinessError } from '@kit.BasicServicesKit';
import { BillTable, CommonConstants, Logger, PreferencesUtil, RouterUrls } from '@ohos/base';

export default class EntryAbility extends UIAbility {
  onCreate(want: Want, launchParam: AbilityConstant.LaunchParam): void {
    try {
      this.context.getApplicationContext().setColorMode(ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT);
    } catch (err) {
      EntryAbility.logFailure('设置浅色模式', err as BusinessError);
    }
    Logger.info('EntryAbility onCreate');
  }

  onDestroy(): void {
    Logger.info('EntryAbility onDestroy');
  }

  onWindowStageCreate(windowStage: window.WindowStage): void {
    Logger.info('EntryAbility onWindowStageCreate');
    this.startUp(windowStage);
  }

  onWindowStageDestroy(): void {
    Logger.info('EntryAbility onWindowStageDestroy');
  }

  onForeground(): void {
    Logger.info('EntryAbility onForeground');
  }

  onBackground(): void {
    Logger.info('EntryAbility onBackground');
  }

  // 先初始化数据层并写入全局状态。某一步失败时记录错误，继续尝试加载首页。
  private async startUp(windowStage: window.WindowStage): Promise<void> {
    try {
      await BillTable.init(this.context);
    } catch (err) {
      EntryAbility.logFailure('初始化数据库', err as BusinessError);
    }
    // 读取上次保存的隐藏金额设置。
    let hideAmount: boolean = false;
    try {
      await PreferencesUtil.init(this.context);
      hideAmount = await PreferencesUtil.getBoolean(CommonConstants.KEY_HIDE_AMOUNT, false);
    } catch (err) {
      EntryAbility.logFailure('初始化首选项', err as BusinessError);
    }
    // 模拟网络异常仅在本次运行有效。
    AppStorage.setOrCreate('hideAmount', hideAmount);
    AppStorage.setOrCreate('simulateNetError', false);
    AppStorage.setOrCreate('statusBarHeight', 0);
    AppStorage.setOrCreate('navBarHeight', 0);
    Logger.info(`全局状态已写入：hideAmount=${hideAmount}`);
    try {
      windowStage.loadContent(RouterUrls.INDEX_PAGE, (err: BusinessError): void => {
        if (err.code) {
          EntryAbility.logFailure('加载首页', err);
          return;
        }
        Logger.info('首页加载完成');
      });
    } catch (err) {
      EntryAbility.logFailure('加载首页', err as BusinessError);
    }
  }

  private static logFailure(action: string, err: BusinessError): void {
    Logger.error(`${action}失败：code=${err.code}，message=${err.message}`);
  }
}
