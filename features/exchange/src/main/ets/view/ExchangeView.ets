import { BusinessError, Callback, emitter } from '@kit.BasicServicesKit';
import {
  BillConstants,
  CommonConstants,
  DateUtil,
  EventConstants,
  EventUtil,
  LoadingView,
  Logger,
  MoneyUtil,
  StyleConstants,
  TitleBar
} from '@ohos/base';
import { ExchangeConstants } from '../constants/ExchangeConstants';
import { RateCache, RateFetchResult, RateItem } from '../model/RateData';
import { RateCalculator } from '../viewmodel/RateCalculator';
import { RateViewModel } from '../viewmodel/RateViewModel';

// 每行显示 1 元人民币可兑换的外币及输入金额的换算结果。请求失败时优先展示缓存。
@Component
export struct ExchangeView {
  @State cnyText: string = '100';
  @State rateItems: RateItem[] = [];
  @State loadState: number = ExchangeConstants.STATE_LOADING;
  @State isRefreshing: boolean = false;
  @State bannerText: string = '';
  @State errorText: string = '';
  // 汇率的更新时间 'YYYY-MM-DD HH:mm'，由接口给出，不是取回的时间
  @State updateTimeText: string = '';
  // 是否模拟网络异常：“我的”页签里的演示开关，只在本次运行中有效
  @StorageLink('simulateNetError') simulateNetError: boolean = false;
  private viewModel: RateViewModel = new RateViewModel();
  private fetching: boolean = false;
  // 清除缓存后重载。取消订阅时必须传入同一回调。
  private cacheClearedCallback: Callback<emitter.EventData> = (): void => {
    this.clearRates();
    this.loadState = ExchangeConstants.STATE_LOADING;
    this.loadRates(false);
  };

  aboutToAppear(): void {
    Logger.info('ExchangeView aboutToAppear');
    EventUtil.on(EventConstants.RATE_CACHE_CLEARED, this.cacheClearedCallback);
    // 首次切到汇率页时创建视图并加载一次，切换页签会保留视图。结果只显示在页面上。
    this.loadRates(false);
  }

  aboutToDisappear(): void {
    EventUtil.off(EventConstants.RATE_CACHE_CLEARED, this.cacheClearedCallback);
  }

  private showRates(cache: RateCache): void {
    this.rateItems = cache.rates;
    this.updateTimeText = DateUtil.formatFullDateTime(cache.updateTimeUnix * 1000);
  }

  private clearRates(): void {
    this.rateItems = [];
    this.updateTimeText = '';
    this.bannerText = '';
  }

  // 先显示已有缓存。下拉刷新和重试时，即使缓存仍有效也重新请求。
  private async loadRates(manual: boolean): Promise<void> {
    if (this.fetching) {
      // 等待中的请求会在结束时一并停止刷新动画。
      Logger.info('汇率正在加载，忽略重复的加载请求');
      return;
    }
    this.fetching = true;
    try {
      // 下拉时保留原有内容，使用刷新控件自己的进度提示。
      if (this.rateItems.length === 0 && !this.isRefreshing) {
        this.loadState = ExchangeConstants.STATE_LOADING;
      }
      const cache: RateCache | null = await this.viewModel.loadCache();
      if (cache !== null) {
        this.showRates(cache);
        if (!manual &&
          RateCalculator.isCacheFresh(cache.fetchTime, Date.now(), CommonConstants.RATE_CACHE_VALID_MS)) {
          this.loadState = ExchangeConstants.STATE_SUCCESS;
          this.bannerText = '';
          this.errorText = '';
          Logger.info(`汇率缓存仍在有效期内（取回于 ${DateUtil.formatDateTime(cache.fetchTime)}），不发起请求`);
          return;
        }
      }
      const result: RateFetchResult = await this.viewModel.fetchRemote(this.simulateNetError);
      if (result.success && result.cache !== null) {
        this.showRates(result.cache);
        this.loadState = ExchangeConstants.STATE_SUCCESS;
        this.bannerText = '';
        this.errorText = '';
        return;
      }
      // 请求期间用户可能已清除缓存，失败后按当前缓存决定显示内容。
      const latest: RateCache | null = await this.viewModel.loadCache();
      if (latest !== null) {
        this.showRates(latest);
        this.loadState = ExchangeConstants.STATE_CACHED;
        this.bannerText = `网络不可用，显示 ${DateUtil.formatDateTime(latest.fetchTime)} 的缓存汇率`;
        this.errorText = '';
        Logger.info(`汇率请求失败（${result.message}），继续显示缓存`);
      } else {
        this.clearRates();
        this.loadState = ExchangeConstants.STATE_ERROR;
        this.errorText = result.message;
        Logger.info(`汇率请求失败（${result.message}），没有缓存可以显示`);
      }
    } catch (err) {
      // 加载意外中断时，没有汇率可用则显示失败状态。
      const e: BusinessError = err as BusinessError;
      Logger.error(`加载汇率失败：code=${e.code}，message=${e.message}`);
      if (this.rateItems.length === 0) {
        this.loadState = ExchangeConstants.STATE_ERROR;
        this.errorText = '汇率加载失败';
      }
    } finally {
      this.fetching = false;
      this.isRefreshing = false;
    }
  }

  // 输入无效时以 -- 代替换算结果。
  private convertedText(rate: number): string {
    const fen: number = MoneyUtil.parseToFen(this.cnyText);
    if (fen < 0) {
      return '--';
    }
    return RateCalculator.formatForeign(RateCalculator.cnyToForeign(MoneyUtil.fenToYuan(fen), rate));
  }

  // 根据当前输入实时换算，不把结果写进汇率数据。
  @Builder
  RateRow(item: RateItem) {
    Row() {
      Text(item.code)
        .fontSize(StyleConstants.FONT_SMALL)
        .fontWeight(FontWeight.Medium)
        .fontColor(StyleConstants.COLOR_BRAND)
        .textAlign(TextAlign.Center)
        .width(48)
        .height(28)
        .borderRadius(14)
        .backgroundColor(StyleConstants.COLOR_BRAND_LIGHT)
      Column() {
        Text(ExchangeConstants.nameOfCode(item.code))
          .fontSize(StyleConstants.FONT_BODY)
          .fontColor(StyleConstants.COLOR_TEXT)
        Text(`1 CNY = ${RateCalculator.formatRate(item.rate)} ${item.code}`)
          .fontSize(StyleConstants.FONT_SMALL)
          .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
          .margin({ top: 2 })
      }
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12 })

      // 换算结果占满剩余宽度并靠右；数字很长、一行放不下时自动缩小字号，不截断数字
      Text(this.convertedText(item.rate))
        .maxFontSize(StyleConstants.FONT_BODY)
        .minFontSize(StyleConstants.AMOUNT_MIN_FONT)
        .maxLines(1)
        .fontWeight(FontWeight.Medium)
        .fontColor(StyleConstants.COLOR_TEXT)
        .textAlign(TextAlign.End)
        .layoutWeight(1)
        .margin({ left: 12 })
    }
    .width('100%')
    .height(64)
    .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
  }

  build() {
    Column() {
      TitleBar({ title: '汇率', showBack: false })
      Column() {
        Row() {
          Text('人民币金额')
            .fontSize(StyleConstants.FONT_BODY)
            .fontColor(StyleConstants.COLOR_TEXT)
          // 无效输入只影响结果显示。
          TextInput({ text: this.cnyText, placeholder: '0.00' })
            .id('rate_cny_input')
            .type(InputType.NUMBER_DECIMAL)
            .maxLength(BillConstants.AMOUNT_INPUT_MAX_LENGTH)
            .fontSize(StyleConstants.FONT_TITLE)
            .fontWeight(FontWeight.Medium)
            .fontColor(StyleConstants.COLOR_TEXT)
            .placeholderColor(StyleConstants.COLOR_TEXT_SECONDARY)
            .textAlign(TextAlign.End)
            .backgroundColor(StyleConstants.COLOR_BG)
            .height(40)
            .layoutWeight(1)
            .margin({ left: 12 })
            .onChange((value: string) => {
              this.cnyText = value;
            })
        }
        .width('100%')

        if (this.bannerText.length > 0) {
          Text(this.bannerText)
            .id('rate_banner_text')
            .fontSize(StyleConstants.FONT_SMALL)
            .fontColor(StyleConstants.COLOR_WARNING)
            .width('100%')
            .margin({ top: 8 })
        }
      }
      .width('100%')
      .padding({
        left: StyleConstants.PAGE_PADDING,
        right: StyleConstants.PAGE_PADDING,
        top: 12,
        bottom: 12
      })
      .backgroundColor(StyleConstants.COLOR_CARD)

      // refreshing 单向绑定，请求结束时需要手动停止刷新。
      Refresh({ refreshing: this.isRefreshing }) {
        List() {
          if (this.rateItems.length > 0) {
            // 按汇率内容生成键，刷新时重建数值变化的行。
            ListItemGroup() {
              ForEach(this.rateItems, (item: RateItem) => {
                ListItem() {
                  this.RateRow(item)
                }
              }, (item: RateItem) => JSON.stringify(item))
            }
            // 分割线左端与货币名称对齐（左内边距 16 + 代码 48 + 间距 12）
            .divider({
              strokeWidth: 1,
              color: StyleConstants.COLOR_DIVIDER,
              startMargin: 76,
              endMargin: StyleConstants.PAGE_PADDING
            })
            .borderRadius(StyleConstants.CARD_RADIUS)
            .backgroundColor(StyleConstants.COLOR_CARD)
            .clip(true)

            ListItem() {
              Column() {
                Text(`更新时间：${this.updateTimeText}`)
                  .fontSize(StyleConstants.FONT_SMALL)
                  .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
                Text(CommonConstants.RATE_ATTRIBUTION)
                  .id('rate_attribution_text')
                  .fontSize(StyleConstants.FONT_SMALL)
                  .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
                  .margin({ top: 8 })
                Text(CommonConstants.RATE_ATTRIBUTION_URL)
                  .fontSize(StyleConstants.FONT_SMALL)
                  .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
                  .margin({ top: 2 })
              }
              .width('100%')
              .padding({ top: 16, bottom: 24 })
            }
          } else if (this.loadState === ExchangeConstants.STATE_ERROR) {
            ListItem() {
              Column() {
                Text(this.errorText)
                  .id('rate_state_text')
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
                  .textAlign(TextAlign.Center)
                Button('重试', { type: ButtonType.Capsule })
                  .id('rate_retry_btn')
                  .height(40)
                  .padding({ left: 32, right: 32 })
                  .margin({ top: 16 })
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(Color.White)
                  .backgroundColor(StyleConstants.COLOR_BRAND)
                  .onClick(() => {
                    this.loadRates(true);
                  })
              }
              .width('100%')
              .padding({
                left: StyleConstants.PAGE_PADDING,
                right: StyleConstants.PAGE_PADDING,
                top: 48,
                bottom: 48
              })
            }
          } else {
            ListItem() {
              LoadingView()
            }
          }
        }
        .scrollBar(BarState.Off)
        .width('100%')
        .height('100%')
        .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
      }
      .layoutWeight(1)
      .margin({ top: 12 })
      .onRefreshing(() => {
        this.isRefreshing = true;
        this.loadRates(true);
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
