import { BusinessError, Callback, emitter } from '@kit.BasicServicesKit';
import {
  BillData,
  BillDetailParams,
  BillEditParams,
  BillStatUtil,
  DateUtil,
  DaySection,
  EmptyView,
  EventConstants,
  EventUtil,
  LoadingView,
  Logger,
  MoneyUtil,
  MonthSummary,
  MonthSwitcher,
  RouterUrls,
  StyleConstants
} from '@ohos/base';
import { BillViewModel } from '../viewmodel/BillViewModel';
import { BillListItem } from './BillListItem';

@Component
struct DayHeaderView {
  section: DaySection = new DaySection();
  @StorageLink('hideAmount') hideAmount: boolean = false;

  private totalText(): string {
    const parts: string[] = [];
    if (this.section.income > 0) {
      parts.push(`收入 ${MoneyUtil.mask(MoneyUtil.format(this.section.income), this.hideAmount)}`);
    }
    if (this.section.expense > 0) {
      parts.push(`支出 ${MoneyUtil.mask(MoneyUtil.format(this.section.expense), this.hideAmount)}`);
    }
    return parts.join('  ');
  }

  build() {
    Row() {
      Text(DateUtil.dayLabel(this.section.date))
        .fontSize(StyleConstants.FONT_SMALL)
        .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
      Text(this.totalText())
        .maxFontSize(StyleConstants.FONT_SMALL)
        .minFontSize(StyleConstants.AMOUNT_MIN_FONT)
        .maxLines(1)
        .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
        .textAlign(TextAlign.End)
        .layoutWeight(1)
        .margin({ left: 12 })
    }
    .width('100%')
    .height(40)
    .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
    // 吸顶时用不透明背景遮住滚动到标题下方的账单。
    .backgroundColor(StyleConstants.COLOR_CARD)
  }
}

@Component
export struct BillHomeView {
  // 月份格式为 YYYY-MM。
  @State yearMonth: string = DateUtil.currentYearMonth();
  @State summary: MonthSummary = new MonthSummary();
  @State sections: DaySection[] = [];
  // 预算以分为单位，0 表示未设置。
  @State budgetFen: number = 0;
  @State isLoading: boolean = true;
  @StorageLink('hideAmount') hideAmount: boolean = false;
  // 背景延伸到状态栏下方，内容用上内边距避开状态栏。
  @StorageLink('statusBarHeight') statusBarHeight: number = 0;
  private viewModel: BillViewModel = new BillViewModel();
  // 账单和预算独立加载，各自只采用最后一次请求的结果。
  private loadSeq: number = 0;
  private budgetSeq: number = 0;
  // 切换页签时视图会保留，账单变化后通过事件刷新。
  private billChangedCallback: Callback<emitter.EventData> = (): void => {
    this.loadData();
  };
  private budgetChangedCallback: Callback<emitter.EventData> = (): void => {
    this.loadBudget();
  };

  aboutToAppear(): void {
    Logger.info('BillHomeView aboutToAppear');
    EventUtil.on(EventConstants.BILL_CHANGED, this.billChangedCallback);
    EventUtil.on(EventConstants.BUDGET_CHANGED, this.budgetChangedCallback);
    this.loadData();
    this.loadBudget();
  }

  aboutToDisappear(): void {
    EventUtil.off(EventConstants.BILL_CHANGED, this.billChangedCallback);
    EventUtil.off(EventConstants.BUDGET_CHANGED, this.budgetChangedCallback);
    // 让未完成的请求失效，避免回写已销毁的视图。
    this.loadSeq++;
    this.budgetSeq++;
  }

  private async loadData(): Promise<void> {
    const seq: number = ++this.loadSeq;
    let bills: BillData[] = [];
    try {
      bills = await this.viewModel.loadMonth(this.yearMonth);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`加载账单失败：code=${e.code}，message=${e.message}`);
    }
    if (seq !== this.loadSeq) {
      return;
    }
    this.summary = BillStatUtil.summarize(bills);
    this.sections = BillStatUtil.groupByDay(bills);
    this.isLoading = false;
  }

  private async loadBudget(): Promise<void> {
    const seq: number = ++this.budgetSeq;
    let budget: number = 0;
    try {
      budget = await this.viewModel.loadBudget();
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`读取预算失败：code=${e.code}，message=${e.message}`);
    }
    if (seq !== this.budgetSeq) {
      return;
    }
    this.budgetFen = budget;
  }

  private isOverBudget(): boolean {
    return BillStatUtil.isOverBudget(this.summary.expense, this.budgetFen);
  }

  private budgetStatusText(): string {
    if (this.isOverBudget()) {
      return `已超支 ${MoneyUtil.mask(MoneyUtil.format(this.summary.expense - this.budgetFen), this.hideAmount)}`;
    }
    return `已用 ${BillStatUtil.budgetPercent(this.summary.expense, this.budgetFen)}%`;
  }

  private async openEditPage(): Promise<void> {
    const params: BillEditParams = { billId: -1 };
    try {
      await this.getUIContext().getRouter().pushUrl({ url: RouterUrls.BILL_EDIT_PAGE, params: params });
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`打开记账页失败：code=${e.code}，message=${e.message}`);
    }
  }

  private async openDetailPage(bill: BillData): Promise<void> {
    const params: BillDetailParams = { billId: bill.id };
    try {
      await this.getUIContext().getRouter().pushUrl({ url: RouterUrls.BILL_DETAIL_PAGE, params: params });
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`打开账单详情页失败：code=${e.code}，message=${e.message}`);
    }
  }

  private async openSearchPage(): Promise<void> {
    try {
      await this.getUIContext().getRouter().pushUrl({ url: RouterUrls.SEARCH_PAGE });
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`打开搜索页失败：code=${e.code}，message=${e.message}`);
    }
  }

  @Builder
  SummaryCard() {
    Column() {
      Text('结余')
        .fontSize(StyleConstants.FONT_SMALL)
        .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
      Text(MoneyUtil.mask(MoneyUtil.format(this.summary.balance), this.hideAmount))
        .id('home_balance_text')
        .fontSize(StyleConstants.FONT_AMOUNT)
        .fontWeight(FontWeight.Bold)
        .fontColor(StyleConstants.COLOR_TEXT)
        .margin({ top: 4 })
      Row() {
        Column() {
          Text('支出')
            .fontSize(StyleConstants.FONT_SMALL)
            .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
          Text(MoneyUtil.mask(MoneyUtil.format(this.summary.expense), this.hideAmount))
            .id('home_expense_text')
            .fontSize(StyleConstants.FONT_TITLE)
            .fontWeight(FontWeight.Medium)
            .fontColor(StyleConstants.COLOR_EXPENSE)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        Column() {
          Text('收入')
            .fontSize(StyleConstants.FONT_SMALL)
            .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
          Text(MoneyUtil.mask(MoneyUtil.format(this.summary.income), this.hideAmount))
            .id('home_income_text')
            .fontSize(StyleConstants.FONT_TITLE)
            .fontWeight(FontWeight.Medium)
            .fontColor(StyleConstants.COLOR_INCOME)
            .margin({ top: 4 })
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)
      }
      .width('100%')
      .margin({ top: 12 })

      Divider()
        .color(StyleConstants.COLOR_DIVIDER)
        .margin({ top: 12 })
      if (this.budgetFen > 0) {
        // 预算使用情况按当前查看月份的支出计算。
        Row() {
          Text(`预算 ${MoneyUtil.mask(MoneyUtil.format(this.budgetFen), this.hideAmount)}`)
            .id('home_budget_text')
            .fontSize(StyleConstants.FONT_SMALL)
            .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
          Text(this.budgetStatusText())
            .id('home_budget_status_text')
            .maxFontSize(StyleConstants.FONT_SMALL)
            .minFontSize(StyleConstants.AMOUNT_MIN_FONT)
            .maxLines(1)
            .fontColor(this.isOverBudget() ? StyleConstants.COLOR_EXPENSE : StyleConstants.COLOR_TEXT_SECONDARY)
            .textAlign(TextAlign.End)
            .layoutWeight(1)
            .margin({ left: 12 })
        }
        .width('100%')
        .margin({ top: 12 })

        Progress({
          value: BillStatUtil.budgetPercent(this.summary.expense, this.budgetFen),
          total: 100,
          type: ProgressType.Linear
        })
          .id('home_budget_progress')
          .color(this.isOverBudget() ? StyleConstants.COLOR_EXPENSE : StyleConstants.COLOR_BRAND)
          .width('100%')
          .margin({ top: 8 })
      } else {
        Text('未设置预算')
          .fontSize(StyleConstants.FONT_SMALL)
          .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
          .margin({ top: 12 })
      }
    }
    .alignItems(HorizontalAlign.Start)
    .padding(StyleConstants.PAGE_PADDING)
    .margin({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
    .borderRadius(StyleConstants.CARD_RADIUS)
    .backgroundColor(StyleConstants.COLOR_CARD)
  }

  @Builder
  DayHeader(section: DaySection) {
    DayHeaderView({ section: section })
  }

  build() {
    Stack({ alignContent: Alignment.BottomEnd }) {
      Column() {
        Column() {
          Row() {
            MonthSwitcher({
              yearMonth: this.yearMonth,
              lightStyle: true,
              onMonthChange: (): void => {
                this.loadData();
              }
            })
            Blank()
            Button({ type: ButtonType.Circle }) {
              SymbolGlyph($r('sys.symbol.magnifyingglass'))
                .fontSize(24)
                .fontColor([Color.White])
            }
            .id('home_search_btn')
            .width(40)
            .height(40)
            .backgroundColor(Color.Transparent)
            .onClick(() => {
              this.openSearchPage();
            })
          }
          .width('100%')
          .height(StyleConstants.TITLE_BAR_HEIGHT)
          .padding({ left: 8, right: 8 })

          this.SummaryCard()
        }
        .width('100%')
        .padding({ top: this.statusBarHeight, bottom: StyleConstants.PAGE_PADDING })
        .backgroundColor(StyleConstants.COLOR_BRAND)

        if (this.isLoading) {
          Column() {
            LoadingView()
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else if (this.sections.length === 0) {
          Column() {
            EmptyView({ message: '暂无账单，点击右下角的 + 记一笔' })
          }
          .layoutWeight(1)
          .justifyContent(FlexAlign.Center)
        } else {
          // 分组和账单行都按内容生成键，编辑账单后重建相应组件。
          List({ space: 12 }) {
            ForEach(this.sections, (section: DaySection) => {
              ListItemGroup({ header: this.DayHeader(section) }) {
                ForEach(section.bills, (bill: BillData) => {
                  ListItem() {
                    BillListItem({
                      bill: bill,
                      onItemClick: (item: BillData): void => {
                        this.openDetailPage(item);
                      }
                    })
                  }
                }, (bill: BillData) => JSON.stringify(bill))
              }
              // 分割线与正文对齐（左内边距 16 + 图标 40 + 间距 12）。
              .divider({
                strokeWidth: 1,
                color: StyleConstants.COLOR_DIVIDER,
                startMargin: 68,
                endMargin: StyleConstants.PAGE_PADDING
              })
              .borderRadius(StyleConstants.CARD_RADIUS)
              .backgroundColor(StyleConstants.COLOR_CARD)
              .clip(true)
            }, (section: DaySection) => JSON.stringify(section))
            // 末尾留白，让最后一条账单能滚到“记一笔”按钮上方。
            ListItem() {
            }
            .height(72)
          }
          .sticky(StickyStyle.Header)
          .scrollBar(BarState.Off)
          .width('100%')
          .layoutWeight(1)
          .margin({ top: 12 })
          .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor(StyleConstants.COLOR_BG)

      Button({ type: ButtonType.Circle }) {
        SymbolGlyph($r('sys.symbol.plus'))
          .fontSize(28)
          .fontColor([Color.White])
      }
      .id('home_add_btn')
      .width(56)
      .height(56)
      .margin({ right: StyleConstants.PAGE_PADDING, bottom: StyleConstants.PAGE_PADDING })
      .backgroundColor(StyleConstants.COLOR_BRAND)
      .shadow(ShadowStyle.OUTER_DEFAULT_MD)
      .onClick(() => {
        this.openEditPage();
      })
    }
    .width('100%')
    .height('100%')
  }
}
