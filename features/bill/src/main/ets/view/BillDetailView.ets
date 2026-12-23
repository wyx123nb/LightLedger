import { common } from '@kit.AbilityKit';
import { BusinessError, Callback, emitter } from '@kit.BasicServicesKit';
import {
  BillConstants,
  BillData,
  BillEditParams,
  CategoryModel,
  CommonConfirmDialog,
  DateUtil,
  EmptyView,
  EventConstants,
  EventUtil,
  LoadingView,
  Logger,
  MoneyUtil,
  RouterUrls,
  StyleConstants,
  TitleBar
} from '@ohos/base';
import { BillViewModel } from '../viewmodel/BillViewModel';

@Component
export struct BillDetailView {
  billId: number = -1;
  // 账单内容，每次读取后整体替换；还没读出来或账单不存在时为 null
  @State bill: BillData | null = null;
  @State isLoading: boolean = true;
  // 底部导航条高度（vp），底部操作栏用下内边距让出导航条
  @StorageLink('navBarHeight') navBarHeight: number = 0;
  @StorageLink('hideAmount') hideAmount: boolean = false;
  // 确认删除后暂停编辑、删除和刷新，失败时恢复。
  private deleting: boolean = false;
  // 页面已经关闭时，删除完成后不再返回。
  private disappeared: boolean = false;
  private viewModel: BillViewModel = new BillViewModel();
  // 仅确认后执行删除。
  private deleteDialogController: CustomDialogController = new CustomDialogController({
    builder: CommonConfirmDialog({
      title: '删除账单',
      message: '确定要删除这笔账单吗？删除后无法恢复。',
      confirmText: '删除',
      onConfirm: (): void => {
        this.deleteBill();
      }
    })
  });
  // 账单有变化（如在编辑页保存了修改）时重新读取。回调保存为成员，取消订阅时要传入同一个引用
  private billChangedCallback: Callback<emitter.EventData> = (): void => {
    this.loadData();
  };

  aboutToAppear(): void {
    Logger.info(`BillDetailView aboutToAppear：billId=${this.billId}`);
    EventUtil.on(EventConstants.BILL_CHANGED, this.billChangedCallback);
    this.loadData();
  }

  aboutToDisappear(): void {
    EventUtil.off(EventConstants.BILL_CHANGED, this.billChangedCallback);
    this.disappeared = true;
  }

  private showToast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`显示提示失败：code=${e.code}，message=${e.message}`);
    }
  }

  private async loadData(): Promise<void> {
    let bill: BillData | null = null;
    try {
      bill = await this.viewModel.loadBill(this.billId);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`读取账单失败：code=${e.code}，message=${e.message}`);
    }
    if (this.deleting || this.disappeared) {
      // 本页删除也会触发刷新。返回前保持原画面，离开后丢弃查询结果。
      return;
    }
    this.bill = bill;
    this.isLoading = false;
  }

  private async openEditPage(): Promise<void> {
    if (this.deleting) {
      return;
    }
    const params: BillEditParams = { billId: this.billId };
    try {
      await this.getUIContext().getRouter().pushUrl({ url: RouterUrls.BILL_EDIT_PAGE, params: params });
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`打开编辑页失败：code=${e.code}，message=${e.message}`);
    }
  }

  // 删除失败时保留页面，允许重试。
  private async deleteBill(): Promise<void> {
    const bill: BillData | null = this.bill;
    if (this.deleting || bill === null) {
      return;
    }
    this.deleting = true;
    let deleted: boolean = false;
    try {
      const context: common.Context | undefined = this.getUIContext().getHostContext();
      if (context === undefined) {
        Logger.error('删除账单失败：没有取到应用上下文');
      } else {
        deleted = await this.viewModel.deleteBill(context, bill);
      }
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`删除账单失败：code=${e.code}，message=${e.message}`);
    }
    if (!deleted) {
      this.deleting = false;
      this.showToast('删除失败，请重试');
      return;
    }
    // 删除成功后保持 deleting，避免返回前显示账单不存在。
    this.showToast('已删除');
    if (!this.disappeared) {
      this.getUIContext().getRouter().back();
    }
  }

  build() {
    Column() {
      if (this.bill !== null) {
        // 标题栏右侧的按钮只在创建时读取一次，所以“有账单”和“没有账单”各用一个标题栏
        TitleBar({
          title: '账单详情',
          rightText: '编辑',
          rightId: 'detail_edit_btn',
          onRightClick: (): void => {
            this.openEditPage();
          }
        })

        Scroll() {
          Column({ space: 12 }) {
            Column() {
              Text(CategoryModel.findById(this.bill.categoryId).icon)
                .fontSize(28)
                .textAlign(TextAlign.Center)
                .width(56)
                .height(56)
                .borderRadius(28)
                .backgroundColor(StyleConstants.COLOR_BRAND_LIGHT)
              Text(CategoryModel.findById(this.bill.categoryId).name)
                .fontSize(StyleConstants.FONT_BODY)
                .fontColor(StyleConstants.COLOR_TEXT)
                .margin({ top: 12 })
              Text(MoneyUtil.mask(MoneyUtil.formatWithSign(this.bill.amount, this.bill.type), this.hideAmount))
                .id('detail_amount_text')
                .fontSize(StyleConstants.FONT_AMOUNT)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.bill.type === BillConstants.TYPE_INCOME ?
                  StyleConstants.COLOR_INCOME : StyleConstants.COLOR_EXPENSE)
                .margin({ top: 8 })
            }
            .width('100%')
            .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING, top: 24, bottom: 24 })
            .borderRadius(StyleConstants.CARD_RADIUS)
            .backgroundColor(StyleConstants.COLOR_CARD)

            Column() {
              Row() {
                Text('日期')
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
                Text(`${this.bill.billDate} ${DateUtil.weekdayName(this.bill.billDate)}`)
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT)
                  .textAlign(TextAlign.End)
                  .layoutWeight(1)
                  .margin({ left: 12 })
              }
              .width('100%')
              .constraintSize({ minHeight: 56 })

              Divider()
                .color(StyleConstants.COLOR_DIVIDER)
              // 备注较长时自动换行，这一行随之变高
              Row() {
                Text('备注')
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
                Text(this.bill.note.length > 0 ? this.bill.note : '无')
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT)
                  .textAlign(TextAlign.End)
                  .layoutWeight(1)
                  .margin({ left: 12 })
              }
              .width('100%')
              .constraintSize({ minHeight: 56 })
              .padding({ top: 8, bottom: 8 })

              Divider()
                .color(StyleConstants.COLOR_DIVIDER)
              Row() {
                Text('记录时间')
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
                Text(DateUtil.formatDateTime(this.bill.createTime))
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT)
                  .textAlign(TextAlign.End)
                  .layoutWeight(1)
                  .margin({ left: 12 })
              }
              .width('100%')
              .constraintSize({ minHeight: 56 })
            }
            .width('100%')
            .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
            .borderRadius(StyleConstants.CARD_RADIUS)
            .backgroundColor(StyleConstants.COLOR_CARD)
          }
          .width('100%')
          .padding(StyleConstants.PAGE_PADDING)
        }
        .layoutWeight(1)
        .align(Alignment.Top)
        .scrollBar(BarState.Off)

        Row() {
          Button('删除', { type: ButtonType.Capsule })
            .id('detail_delete_btn')
            .layoutWeight(1)
            .height(48)
            .fontSize(StyleConstants.FONT_BODY)
            .fontColor(StyleConstants.COLOR_EXPENSE)
            .backgroundColor(StyleConstants.COLOR_BG)
            .onClick(() => {
              if (!this.deleting) {
                this.deleteDialogController.open();
              }
            })
        }
        .width('100%')
        .padding({
          left: StyleConstants.PAGE_PADDING,
          right: StyleConstants.PAGE_PADDING,
          top: 12,
          bottom: 12 + this.navBarHeight
        })
        .backgroundColor(StyleConstants.COLOR_CARD)
      } else {
        // 还没读出来，或账单不存在：没有“编辑”和“删除”
        TitleBar({ title: '账单详情' })

        Column() {
          if (this.isLoading) {
            LoadingView()
          } else {
            EmptyView({ message: '账单不存在或已被删除' })
          }
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
