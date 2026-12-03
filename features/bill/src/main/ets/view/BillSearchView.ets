import { BusinessError, Callback, emitter } from '@kit.BasicServicesKit';
import {
  BillConstants,
  BillData,
  BillDetailParams,
  EmptyView,
  EventConstants,
  EventUtil,
  Logger,
  RouterUrls,
  SegmentTabs,
  StyleConstants,
  TitleBar
} from '@ohos/base';
import { BillViewModel } from '../viewmodel/BillViewModel';
import { BillListItem } from './BillListItem';

// 跨月份搜索备注和分类名。
@Component
export struct BillSearchView {
  // 保留输入原文，查询时再去掉首尾空格。
  @State keyword: string = '';
  @State typeIndex: number = 0;
  @State results: BillData[] = [];
  // 区分尚未搜索和搜索结果为空两种状态。
  @State searched: boolean = false;
  @StorageLink('navBarHeight') navBarHeight: number = 0;
  private viewModel: BillViewModel = new BillViewModel();
  // 筛选标签和账单类型按下标对应。
  private typeLabels: string[] = ['全部', '支出', '收入'];
  private typeValues: number[] =
    [BillConstants.TYPE_ALL, BillConstants.TYPE_EXPENSE, BillConstants.TYPE_INCOME];
  private loadSeq: number = 0;
  private billChangedCallback: Callback<emitter.EventData> = (): void => {
    this.runSearch();
  };

  aboutToAppear(): void {
    Logger.info('BillSearchView aboutToAppear');
    EventUtil.on(EventConstants.BILL_CHANGED, this.billChangedCallback);
  }

  aboutToDisappear(): void {
    EventUtil.off(EventConstants.BILL_CHANGED, this.billChangedCallback);
    // 让未完成的搜索失效，避免回写已销毁的视图。
    this.loadSeq++;
  }

  private async runSearch(): Promise<void> {
    // 清空输入也要递增序号，防止旧结果重新出现。
    const seq: number = ++this.loadSeq;
    const keyword: string = this.keyword.trim();
    if (keyword.length === 0) {
      this.results = [];
      this.searched = false;
      return;
    }
    const type: number = this.typeValues[this.typeIndex];
    let bills: BillData[] = [];
    try {
      bills = await this.viewModel.search(keyword, type);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`搜索账单失败：code=${e.code}，message=${e.message}`);
    }
    if (seq !== this.loadSeq) {
      // 只采用最后一次搜索的结果。
      return;
    }
    this.results = bills;
    this.searched = true;
  }

  // 查询达到上限时无法判断是否还有更多匹配项。
  private countText(): string {
    if (this.results.length >= BillConstants.SEARCH_LIMIT) {
      return `仅显示最近 ${BillConstants.SEARCH_LIMIT} 条`;
    }
    return `共 ${this.results.length} 条结果`;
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

  build() {
    Column() {
      TitleBar({ title: '账单搜索' })
      Column() {
        Search({ value: this.keyword, placeholder: '搜索备注或分类' })
          .id('search_input')
          .width('100%')
          .height(40)
          .backgroundColor(StyleConstants.COLOR_BG)
          .textFont({ size: StyleConstants.FONT_BODY })
          .fontColor(StyleConstants.COLOR_TEXT)
          .placeholderFont({ size: StyleConstants.FONT_BODY })
          .placeholderColor(StyleConstants.COLOR_TEXT_SECONDARY)
          // 避免从详情页返回时自动弹出的键盘遮住搜索结果。
          .enableKeyboardOnFocus(false)
          .onChange((value: string) => {
            this.keyword = value;
            this.runSearch();
          })
          .onSubmit((value: string) => {
            this.keyword = value;
            this.runSearch();
          })
        SegmentTabs({
          labels: this.typeLabels,
          selectedIndex: this.typeIndex,
          onSelect: (): void => {
            this.runSearch();
          }
        })
          .margin({ top: 12 })
      }
      .width('100%')
      .padding({
        left: StyleConstants.PAGE_PADDING,
        right: StyleConstants.PAGE_PADDING,
        top: 12,
        bottom: 12
      })
      .backgroundColor(StyleConstants.COLOR_CARD)

      // 提示靠上显示，避免随键盘弹出和收起而移动。
      if (!this.searched) {
        Text('输入备注或分类名称进行搜索')
          .fontSize(StyleConstants.FONT_SMALL)
          .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
          .textAlign(TextAlign.Center)
          .width('100%')
          .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING, top: 48 })
      } else if (this.results.length === 0) {
        EmptyView({ message: '未找到相关账单' })
      } else {
        Text(this.countText())
          .fontSize(StyleConstants.FONT_SMALL)
          .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
          .width('100%')
          .padding({
            left: StyleConstants.PAGE_PADDING,
            right: StyleConstants.PAGE_PADDING,
            top: 12,
            bottom: 8
          })
        List() {
          ListItemGroup() {
            ForEach(this.results, (bill: BillData) => {
              ListItem() {
                BillListItem({
                  bill: bill,
                  showDate: true,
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

          // 末尾留出导航条高度，避免遮住最后一条账单。
          ListItem() {
          }
          .height(StyleConstants.PAGE_PADDING + this.navBarHeight)
        }
        .id('search_result_list')
        .scrollBar(BarState.Off)
        .width('100%')
        .layoutWeight(1)
        .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
