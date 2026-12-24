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

// 在全部月份按备注或分类名称搜索，可筛选收支类型。
@Component
export struct BillSearchView {
  // 搜索框里的文字，原样保存；搜索时再去掉首尾空格
  @State keyword: string = '';
  // 类型筛选选中的分段下标：0 全部，1 支出，2 收入
  @State typeIndex: number = 0;
  @State results: BillData[] = [];
  // 区分未输入关键字和查询无匹配。
  @State searched: boolean = false;
  // 底部导航条高度（vp），结果列表的末尾留白让出导航条
  @StorageLink('navBarHeight') navBarHeight: number = 0;
  private viewModel: BillViewModel = new BillViewModel();
  private typeLabels: string[] = ['全部', '支出', '收入'];
  private typeValues: number[] =
    [BillConstants.TYPE_ALL, BillConstants.TYPE_EXPENSE, BillConstants.TYPE_INCOME];
  // 搜索序号：每发起一次搜索加一，只采用最新一次搜索的结果
  private loadSeq: number = 0;
  // 账单变更后按原条件重查。保留回调引用供取消订阅。
  private billChangedCallback: Callback<emitter.EventData> = (): void => {
    this.runSearch();
  };

  aboutToAppear(): void {
    Logger.info('BillSearchView aboutToAppear');
    EventUtil.on(EventConstants.BILL_CHANGED, this.billChangedCallback);
  }

  aboutToDisappear(): void {
    EventUtil.off(EventConstants.BILL_CHANGED, this.billChangedCallback);
    // 让还没返回的搜索作废，结果不再写入已经销毁的视图
    this.loadSeq++;
  }

  private async runSearch(): Promise<void> {
    // 清空也要递增序号，防止旧结果重新出现。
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
      // 筛选或输入已改变，丢弃过期结果。
      return;
    }
    this.results = bills;
    this.searched = true;
  }

  // 达到条数上限时提示只显示最近的记录。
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
        // 文字每次变化都立即搜索；按键盘上的搜索键时再搜一次，随后系统收起键盘
        Search({ value: this.keyword, placeholder: '搜索备注或分类' })
          .id('search_input')
          .width('100%')
          .height(40)
          .backgroundColor(StyleConstants.COLOR_BG)
          .textFont({ size: StyleConstants.FONT_BODY })
          .fontColor(StyleConstants.COLOR_TEXT)
          .placeholderFont({ size: StyleConstants.FONT_BODY })
          .placeholderColor(StyleConstants.COLOR_TEXT_SECONDARY)
          // 从详情返回时不主动弹出键盘，避免遮挡结果。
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

      // 提示靠上放置，避免键盘弹出时位置变化。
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
          .divider({
            strokeWidth: 1,
            color: StyleConstants.COLOR_DIVIDER,
            startMargin: 68,
            endMargin: StyleConstants.PAGE_PADDING
          })
          .borderRadius(StyleConstants.CARD_RADIUS)
          .backgroundColor(StyleConstants.COLOR_CARD)
          .clip(true)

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
