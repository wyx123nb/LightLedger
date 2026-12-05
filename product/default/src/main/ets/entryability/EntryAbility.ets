import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { display, window } from '@kit.ArkUI';
import { BusinessError, Callback } from '@kit.BasicServicesKit';
import { BillTable, CommonConstants, Logger, PreferencesUtil, RouterUrls } from '@ohos/base';

export default class EntryAbility extends UIAbility {
  // 仅在成功启用全屏布局后保留主窗口引用。
  private mainWindow: window.Window | null = null;
  // 注销避让区域监听时需要传入同一个回调。
  private avoidAreaCallback: Callback<window.AvoidAreaOptions> = (options: window.AvoidAreaOptions): void => {
    if (this.mainWindow !== null) {
      this.updateAvoidArea(this.mainWindow);
    }
  };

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
    // 若主窗口已经销毁，注销监听可能失败，此时只记录日志。
    if (this.mainWindow !== null) {
      try {
        this.mainWindow.off('avoidAreaChange', this.avoidAreaCallback);
      } catch (err) {
        EntryAbility.logFailure('取消监听避让区域变化', err as BusinessError);
      }
    }
    this.mainWindow = null;
    Logger.info('EntryAbility onWindowStageDestroy');
  }

  onForeground(): void {
    Logger.info('EntryAbility onForeground');
  }

  onBackground(): void {
    Logger.info('EntryAbility onBackground');
  }

  // 数据库或首选项初始化失败时仍尝试加载首页。
  private async startUp(windowStage: window.WindowStage): Promise<void> {
    try {
      await BillTable.init(this.context);
    } catch (err) {
      EntryAbility.logFailure('初始化数据库', err as BusinessError);
    }
    let hideAmount: boolean = false;
    try {
      await PreferencesUtil.init(this.context);
      hideAmount = await PreferencesUtil.getBoolean(CommonConstants.KEY_HIDE_AMOUNT, false);
    } catch (err) {
      EntryAbility.logFailure('初始化首选项', err as BusinessError);
    }
    // 模拟网络异常只在本次运行中生效。
    AppStorage.setOrCreate('hideAmount', hideAmount);
    AppStorage.setOrCreate('simulateNetError', false);
    AppStorage.setOrCreate('statusBarHeight', 0);
    AppStorage.setOrCreate('navBarHeight', 0);
    Logger.info(`全局状态已写入：hideAmount=${hideAmount}`);
    // 未开启沉浸模式时，保留系统布局和零避让高度。
    if (CommonConstants.IMMERSIVE_ENABLED) {
      await this.setupWindow(windowStage);
    }
    try {
      windowStage.loadContent(RouterUrls.INDEX_PAGE, (err: BusinessError): void => {
        if (err.code) {
          EntryAbility.logFailure('加载首页', err);
          return;
        }
        Logger.info('首页加载完成');
        // 窗口显示前读到的避让高度可能为 0，首页加载后重新读取。
        if (this.mainWindow !== null) {
          this.updateAvoidArea(this.mainWindow);
        }
      });
    } catch (err) {
      EntryAbility.logFailure('加载首页', err as BusinessError);
    }
  }

  // 全屏布局下，标题栏和页签栏根据避让高度自行留出空间。
  private async setupWindow(windowStage: window.WindowStage): Promise<void> {
    let win: window.Window;
    try {
      win = windowStage.getMainWindowSync();
      await win.setWindowLayoutFullScreen(true);
    } catch (err) {
      EntryAbility.logFailure('设置全屏布局', err as BusinessError);
      return;
    }
    this.mainWindow = win;
    this.updateAvoidArea(win);
    try {
      win.on('avoidAreaChange', this.avoidAreaCallback);
    } catch (err) {
      EntryAbility.logFailure('监听避让区域变化', err as BusinessError);
    }
    try {
      const props: window.SystemBarProperties = { statusBarContentColor: '#FFFFFF' };
      await win.setWindowSystemBarProperties(props);
    } catch (err) {
      EntryAbility.logFailure('设置状态栏图标颜色', err as BusinessError);
    }
  }

  // 系统返回的避让高度以 px 为单位，布局需要 vp。
  private updateAvoidArea(win: window.Window): void {
    try {
      const density: number = display.getDefaultDisplaySync().densityPixels;
      const statusBarHeight: number =
        win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM).topRect.height / density;
      const navBarHeight: number =
        win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR).bottomRect.height / density;
      if (statusBarHeight === AppStorage.get<number>('statusBarHeight') &&
        navBarHeight === AppStorage.get<number>('navBarHeight')) {
        return;
      }
      AppStorage.setOrCreate('statusBarHeight', statusBarHeight);
      AppStorage.setOrCreate('navBarHeight', navBarHeight);
      Logger.info(`避让区域已更新：statusBarHeight=${statusBarHeight}vp，navBarHeight=${navBarHeight}vp`);
    } catch (err) {
      EntryAbility.logFailure('读取避让区域', err as BusinessError);
    }
  }

  private static logFailure(action: string, err: BusinessError): void {
    Logger.error(`${action}失败：code=${err.code}，message=${err.message}`);
  }
}
