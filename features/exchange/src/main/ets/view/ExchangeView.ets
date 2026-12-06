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

@Component
export struct ExchangeView {
  @State cnyText: string = '100';
  @State rateItems: RateItem[] = [];
  @State loadState: number = ExchangeConstants.STATE_LOADING;
  @State isRefreshing: boolean = false;
  @State bannerText: string = '';
  @State errorText: string = '';
  @State updateTimeText: string = '';
  @StorageLink('simulateNetError') simulateNetError: boolean = false;
  private viewModel: RateViewModel = new RateViewModel();
  private fetching: boolean = false;
  // 用户在“我的”里清除缓存后，汇率页签通过事件清空旧数据并尝试重新加载
  private cacheClearedCallback: Callback<emitter.EventData> = (): void => {
    this.clearRates();
    this.loadState = ExchangeConstants.STATE_LOADING;
    this.loadRates(false);
  };

  aboutToAppear(): void {
    Logger.info('ExchangeView aboutToAppear');
    EventUtil.on(EventConstants.RATE_CACHE_CLEARED, this.cacheClearedCallback);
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

  // 先显示本地缓存。缓存仍有效时，只有下拉刷新或点“重试”才重新请求
  private async loadRates(manual: boolean): Promise<void> {
    if (this.fetching) {
      // 再次下拉时，等本次加载结束再关闭刷新指示器
      Logger.info('汇率正在加载，忽略重复的加载请求');
      return;
    }
    this.fetching = true;
    try {
      // 下拉刷新已有进度提示，保留当前内容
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
      // 请求期间用户可能已清除缓存，失败后重新读取，避免显示已清除的汇率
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
      // 发生异常时保留已有汇率，列表为空才显示错误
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

  private convertedText(rate: number): string {
    const fen: number = MoneyUtil.parseToFen(this.cnyText);
    if (fen < 0) {
      return '--';
    }
    return RateCalculator.formatForeign(RateCalculator.cnyToForeign(MoneyUtil.fenToYuan(fen), rate));
  }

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

      // refreshing 是单向绑定，加载结束后需手动复位，才能停止刷新动画。
      Refresh({ refreshing: this.isRefreshing }) {
        List() {
          if (this.rateItems.length > 0) {
            // 行键包含汇率，刷新后数值变化的行会重建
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
