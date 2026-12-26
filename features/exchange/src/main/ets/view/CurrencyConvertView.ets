import { BusinessError } from '@kit.BasicServicesKit';
import {
  BillConstants,
  CommonConstants,
  ConvertResult,
  DateUtil,
  LoadingView,
  Logger,
  MoneyUtil,
  RouterUrls,
  StyleConstants,
  TapGuard,
  TitleBar
} from '@ohos/base';
import { ExchangeConstants } from '../constants/ExchangeConstants';
import { CurrencyData } from '../model/CurrencyData';
import { RateCache, RateFetchResult, RateItem } from '../model/RateData';
import { RateCalculator } from '../viewmodel/RateCalculator';
import { RateViewModel } from '../viewmodel/RateViewModel';

// 外币换算优先使用已有缓存，并显示取回时间。没有缓存才联网，失败时可重试。
@Component
export struct CurrencyConvertView {
  @State foreignText: string = '';
  @State currencyIndex: number = 0;
  @State rateItems: RateItem[] = [];
  @State loadState: number = ExchangeConstants.STATE_LOADING;
  // 正在使用的这份汇率是什么时候取回的，'MM-DD HH:mm'
  @State rateTimeText: string = '';
  @State errorText: string = '';
  // 底部导航条高度（vp），页面内容的末尾留白让出导航条
  @StorageLink('navBarHeight') navBarHeight: number = 0;
  // 是否模拟网络异常：“我的”页签里的演示开关，在发起请求的那一刻读取
  @StorageLink('simulateNetError') simulateNetError: boolean = false;
  private viewModel: RateViewModel = new RateViewModel();
  private fetching: boolean = false;
  private filling: boolean = false;
  private disappeared: boolean = false;
  private currencyOptions: SelectOption[] = [];

  aboutToAppear(): void {
    Logger.info('CurrencyConvertView aboutToAppear');
    // 选项与货币表顺序一致，两个下标可以通用。
    this.currencyOptions = ExchangeConstants.CURRENCIES.map((currency: CurrencyData): SelectOption => {
      const option: SelectOption = { value: this.currencyLabel(currency) };
      return option;
    });
    this.prepare();
  }

  aboutToDisappear(): void {
    this.disappeared = true;
  }

  // 先恢复上次选中的货币，再加载汇率，避免表单显示后切换选项。
  private async prepare(): Promise<void> {
    const index: number = ExchangeConstants.indexOfCode(await this.viewModel.getLastCurrency());
    if (index >= 0) {
      this.currencyIndex = index;
    }
    await this.loadRates();
  }

  // 换算页允许使用过期缓存。
  private async loadRates(): Promise<void> {
    if (this.fetching) {
      Logger.info('外币换算页正在加载汇率，忽略重复的加载请求');
      return;
    }
    this.fetching = true;
    try {
      this.loadState = ExchangeConstants.STATE_LOADING;
      let cache: RateCache | null = await this.viewModel.loadCache();
      let message: string = '';
      if (cache === null) {
        const result: RateFetchResult = await this.viewModel.fetchRemote(this.simulateNetError);
        cache = result.success ? result.cache : null;
        message = result.message;
      }
      if (cache !== null) {
        this.rateItems = cache.rates;
        this.rateTimeText = DateUtil.formatDateTime(cache.fetchTime);
        this.errorText = '';
        this.loadState = ExchangeConstants.STATE_SUCCESS;
      } else {
        this.errorText = message.length > 0 ? message : '汇率加载失败';
        this.loadState = ExchangeConstants.STATE_ERROR;
        Logger.info(`外币换算页没有汇率可用：没有缓存，请求失败（${message}）`);
      }
    } catch (err) {
      // 异常退出加载时显示失败状态，避免一直显示加载中。
      const e: BusinessError = err as BusinessError;
      Logger.error(`外币换算页加载汇率失败：code=${e.code}，message=${e.message}`);
      this.errorText = '汇率加载失败';
      this.loadState = ExchangeConstants.STATE_ERROR;
    } finally {
      this.fetching = false;
    }
  }

  private currentCurrency(): CurrencyData {
    return ExchangeConstants.CURRENCIES[this.currencyIndex];
  }

  private currencyLabel(currency: CurrencyData): string {
    return `${currency.code} ${currency.name}`;
  }

  // 没有选中货币的汇率时返回 0。
  private currentRate(): number {
    return RateCalculator.findRate(this.rateItems, this.currentCurrency().code);
  }

  // 外币金额也保留两位小数，按金额的 100 倍传入。换算结果以分计，无法换算时返回 -1。
  private resultFen(): number {
    return RateCalculator.foreignFenToCnyFen(MoneyUtil.parseToFen(this.foreignText), this.currentRate());
  }

  private rateLineText(): string {
    const rate: number = this.currentRate();
    return `1 CNY = ${rate > 0 ? RateCalculator.formatRate(rate) : '--'} ${this.currentCurrency().code}`;
  }

  private resultText(): string {
    const fen: number = this.resultFen();
    return fen < 0 ? '--' : `≈ ¥${MoneyUtil.format(fen)}`;
  }

  private async fillAmount(): Promise<void> {
    const fen: number = this.resultFen();
    // 返回途中忽略重复点击，并按点击时的金额检查能否填入。
    if (this.filling || !RateCalculator.isFillable(fen, BillConstants.MAX_AMOUNT_FEN)) {
      return;
    }
    this.filling = true;
    const code: string = this.currentCurrency().code;
    if (!await this.viewModel.saveLastCurrency(code)) {
      // 保存币种失败不影响本次换算。
      Logger.warn(`上次选择的货币没有保存成功：${code}`);
    }
    if (this.disappeared) {
      // 等待保存时页面可能已关闭。
      return;
    }
    // 记账页用生成时间识别已经填过的结果。
    const result: ConvertResult = { cnyAmount: MoneyUtil.fenToText(fen), resultTime: Date.now() };
    try {
      // 返回前标记，避免连点时误改记账分类。
      TapGuard.mark();
      // 按返回键或标题栏箭头时不带回金额。
      this.getUIContext().getRouter().back({ url: RouterUrls.BILL_EDIT_PAGE, params: result });
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`带着换算结果返回记账页失败：code=${e.code}，message=${e.message}`);
      // 返回失败后允许重试。
      this.filling = false;
    }
  }

  build() {
    Column() {
      TitleBar({ title: '外币换算' })

      if (this.loadState === ExchangeConstants.STATE_LOADING) {
        Column() {
          LoadingView()
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.loadState === ExchangeConstants.STATE_ERROR) {
        Column() {
          Text(this.errorText)
            .id('convert_state_text')
            .fontSize(StyleConstants.FONT_BODY)
            .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
            .textAlign(TextAlign.Center)
          Button('重试', { type: ButtonType.Capsule })
            .id('convert_retry_btn')
            .height(40)
            .padding({ left: 32, right: 32 })
            .margin({ top: 16 })
            .fontSize(StyleConstants.FONT_BODY)
            .fontColor(Color.White)
            .backgroundColor(StyleConstants.COLOR_BRAND)
            .onClick(() => {
              this.loadRates();
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
      } else {
        Scroll() {
          Column({ space: 12 }) {
            Column() {
              Row() {
                Text('货币')
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT)
                Blank()
                Select(this.currencyOptions)
                  .id('convert_currency_select')
                  .selected(this.currencyIndex)
                  .value(this.currencyLabel(this.currentCurrency()))
                  .font({ size: StyleConstants.FONT_BODY })
                  .fontColor(StyleConstants.COLOR_TEXT)
                  .optionFont({ size: StyleConstants.FONT_BODY })
                  .selectedOptionFont({ size: StyleConstants.FONT_BODY })
                  .selectedOptionFontColor(StyleConstants.COLOR_BRAND)
                  .onSelect((index: number) => {
                    this.currencyIndex = index;
                  })
              }
              .width('100%')
              .height(56)

              Divider()
                .color(StyleConstants.COLOR_DIVIDER)
              Row() {
                Text('金额')
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT)
                // 无效输入保留在输入框内，换算结果显示为 --。
                TextInput({ text: this.foreignText, placeholder: '请输入外币金额' })
                  .id('convert_amount_input')
                  .type(InputType.NUMBER_DECIMAL)
                  .maxLength(BillConstants.AMOUNT_INPUT_MAX_LENGTH)
                  .fontSize(StyleConstants.FONT_TITLE)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(StyleConstants.COLOR_TEXT)
                  .placeholderFont({ size: StyleConstants.FONT_BODY })
                  .placeholderColor(StyleConstants.COLOR_TEXT_SECONDARY)
                  .textAlign(TextAlign.End)
                  .backgroundColor(Color.Transparent)
                  .padding({ left: 12, right: 0 })
                  .layoutWeight(1)
                  .onChange((value: string) => {
                    this.foreignText = value;
                  })
              }
              .width('100%')
              .height(56)
            }
            .width('100%')
            .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
            .borderRadius(StyleConstants.CARD_RADIUS)
            .backgroundColor(StyleConstants.COLOR_CARD)

            Column() {
              Text(this.rateLineText())
                .fontSize(StyleConstants.FONT_SMALL)
                .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
              // 结果很长、一行放不下时自动缩小字号，不截断数字
              Text(this.resultText())
                .id('convert_result_text')
                .maxFontSize(StyleConstants.FONT_AMOUNT)
                .minFontSize(StyleConstants.FONT_BODY)
                .maxLines(1)
                .fontWeight(FontWeight.Medium)
                .fontColor(StyleConstants.COLOR_TEXT)
                .margin({ top: 8 })
              Text(`汇率时间：${this.rateTimeText}`)
                .fontSize(StyleConstants.FONT_SMALL)
                .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
                .margin({ top: 8 })
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(StyleConstants.PAGE_PADDING)
            .borderRadius(StyleConstants.CARD_RADIUS)
            .backgroundColor(StyleConstants.COLOR_CARD)

            // 结果大于 0 并且不超过单笔账单金额的上限时才可以填入
            Button('填入金额', { type: ButtonType.Capsule })
              .id('convert_fill_btn')
              .width('100%')
              .height(48)
              .fontSize(StyleConstants.FONT_BODY)
              .fontColor(Color.White)
              .backgroundColor(StyleConstants.COLOR_BRAND)
              .enabled(RateCalculator.isFillable(this.resultFen(), BillConstants.MAX_AMOUNT_FEN))
              .onClick(() => {
                this.fillAmount();
              })

            Text(CommonConstants.RATE_ATTRIBUTION)
              .fontSize(StyleConstants.FONT_SMALL)
              .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
          }
          .width('100%')
          .padding({
            left: StyleConstants.PAGE_PADDING,
            right: StyleConstants.PAGE_PADDING,
            top: StyleConstants.PAGE_PADDING,
            bottom: StyleConstants.PAGE_PADDING + this.navBarHeight
          })
        }
        .layoutWeight(1)
        .align(Alignment.Top)
        .scrollBar(BarState.Off)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
