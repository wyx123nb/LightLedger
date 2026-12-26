import { AbilityConstant, ConfigurationConstant, UIAbility, Want } from '@kit.AbilityKit';
import { display, window } from '@kit.ArkUI';
import { BusinessError, Callback } from '@kit.BasicServicesKit';
import { BillTable, CommonConstants, Logger, PreferencesUtil, RouterUrls } from '@ohos/base';

export default class EntryAbility extends UIAbility {
  // 已切换为全屏布局的主窗口；为 null 表示仍是系统默认窗口（开关关闭或设置失败）
  private mainWindow: window.Window | null = null;
  // 保存监听回调的引用，取消时要传入同一函数。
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
    // 主窗口可能已经销毁，监听也随之失效。此时取消监听的异常只记日志。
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

  // 先初始化数据层和全局状态，再设置窗口并加载首页。初始化失败时记录错误，继续尝试启动。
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
    // 未启用沉浸式窗口时，两个避让高度保持为 0。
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
        // 窗口显示之前读到的避让高度可能是 0，首页加载完成后再读一次
        if (this.mainWindow !== null) {
          this.updateAvoidArea(this.mainWindow);
        }
      });
    } catch (err) {
      EntryAbility.logFailure('加载首页', err as BusinessError);
    }
  }

  // 沉浸式窗口：页面铺满整个屏幕（延伸到状态栏和底部导航条之下），状态栏图标改为白色，
  // 两处需要避让的高度写入全局状态，由标题栏和页签栏各自留出内边距
  private async setupWindow(windowStage: window.WindowStage): Promise<void> {
    let win: window.Window;
    try {
      win = windowStage.getMainWindowSync();
      await win.setWindowLayoutFullScreen(true);
    } catch (err) {
      // 全屏布局没有生效：保持默认窗口，状态栏图标也不改色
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

  // 读取状态栏与底部导航条占用的高度，由 px 换算为 vp 后写入全局状态
  private updateAvoidArea(win: window.Window): void {
    try {
      const density: number = display.getDefaultDisplaySync().densityPixels;
      const statusBarHeight: number =
        win.getWindowAvoidArea(window.AvoidAreaType.TYPE_SYSTEM).topRect.height / density;
      const navBarHeight: number =
        win.getWindowAvoidArea(window.AvoidAreaType.TYPE_NAVIGATION_INDICATOR).bottomRect.height / density;
      // 数值没有变化时不重复写入，也不重复打印日志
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
