import { common } from '@kit.AbilityKit';
import { BusinessError, Callback, emitter } from '@kit.BasicServicesKit';
import {
  BillConstants,
  BillData,
  BillEditParams,
  CategoryData,
  CategoryModel,
  CommonConfirmDialog,
  DateUtil,
  EmptyView,
  EventConstants,
  EventUtil,
  FileUtil,
  LoadingView,
  Logger,
  MoneyUtil,
  RouterUrls,
  StyleConstants,
  TapGuard,
  TitleBar
} from '@ohos/base';
import { ReceiptConstants } from '../constants/ReceiptConstants';
import { BillViewModel } from '../viewmodel/BillViewModel';
import { ReceiptViewModel } from '../viewmodel/ReceiptViewModel';

class InfoRowData {
  label: string = '';
  value: string = '';
}

@Component
export struct BillDetailView {
  billId: number = -1;
  // 账单内容，每次读取后整体替换；还没读出来或账单不存在时为 null
  @State bill: BillData | null = null;
  @State category: CategoryData = new CategoryData();
  // 票据图片的地址，由账单里保存的文件名换算得到；账单没有票据时为空字符串
  @State imageSrc: string = '';
  @State isLoading: boolean = true;
  // 底部导航条高度（vp），底部操作栏用下内边距让出导航条
  @StorageLink('navBarHeight') navBarHeight: number = 0;
  @StorageLink('hideAmount') hideAmount: boolean = false;
  // 确认删除后停止编辑、删除、保存到图库和刷新，删除失败后允许重试。
  private deleting: boolean = false;
  // 页面已经关闭时，删除完成后不再返回。
  private disappeared: boolean = false;
  // 保存到图库期间忽略重复点击。
  private savingToGallery: boolean = false;
  private viewModel: BillViewModel = new BillViewModel();
  private receiptViewModel: ReceiptViewModel = new ReceiptViewModel();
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
    if (bill !== null) {
      this.category = CategoryModel.findById(bill.categoryId);
      const context: common.Context | undefined = this.getUIContext().getHostContext();
      if (context === undefined) {
        Logger.error('没有取到应用上下文，票据图片无法显示');
        this.imageSrc = '';
      } else {
        this.imageSrc = FileUtil.toImageSrc(context, bill.imagePath);
      }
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

  // SaveButton 授权有效期很短。创建图库文件前，除授权结果和页面状态检查外不做异步操作。
  private async saveToGallery(result: SaveButtonOnClickResult, error?: BusinessError<void>): Promise<void> {
    if (result !== SaveButtonOnClickResult.SUCCESS) {
      // 用户在系统的授权弹窗里没有同意，或控件没有通过系统的安全检查（例如被遮挡）
      const reason: string = error === undefined ? '' : `，code=${error.code}，message=${error.message}`;
      Logger.warn(`保存到相册没有得到授权：result=${result}${reason}`);
      this.showToast('未获得保存授权');
      return;
    }
    const bill: BillData | null = this.bill;
    if (this.savingToGallery || this.deleting || bill === null || bill.imagePath.length === 0) {
      return;
    }
    this.savingToGallery = true;
    let saved: boolean = false;
    try {
      const context: common.Context | undefined = this.getUIContext().getHostContext();
      if (context === undefined) {
        Logger.error('保存到相册失败：没有取到应用上下文');
      } else {
        saved = await this.receiptViewModel.saveToGallery(context, bill.imagePath);
      }
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`保存到相册失败：code=${e.code}，message=${e.message}`);
    } finally {
      this.savingToGallery = false;
    }
    this.showToast(saved ? '已保存到相册' : '保存失败');
  }

  // 详情行用对象字面量传参。若分别传入两个字符串，编辑后该行仍会显示旧值。
  @Builder
  InfoRow(row: InfoRowData) {
    Row() {
      Text(row.label)
        .fontSize(StyleConstants.FONT_BODY)
        .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
      Text(row.value)
        .fontSize(StyleConstants.FONT_BODY)
        .fontColor(StyleConstants.COLOR_TEXT)
        .textAlign(TextAlign.End)
        .layoutWeight(1)
        .margin({ left: 12 })
    }
    .width('100%')
    .constraintSize({ minHeight: 56 })
    .padding({ top: 8, bottom: 8 })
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
              Text(this.category.icon)
                .fontSize(28)
                .textAlign(TextAlign.Center)
                .width(56)
                .height(56)
                .borderRadius(28)
                .backgroundColor(StyleConstants.COLOR_BRAND_LIGHT)
              Text(this.category.name)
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
              this.InfoRow({
                label: '日期',
                value: `${this.bill.billDate} ${DateUtil.weekdayName(this.bill.billDate)}`
              })
              Divider()
                .color(StyleConstants.COLOR_DIVIDER)
              this.InfoRow({ label: '备注', value: this.bill.note.length > 0 ? this.bill.note : '无' })
              Divider()
                .color(StyleConstants.COLOR_DIVIDER)
              this.InfoRow({ label: '记录时间', value: DateUtil.formatFullDateTime(this.bill.createTime) })
            }
            .width('100%')
            .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
            .borderRadius(StyleConstants.CARD_RADIUS)
            .backgroundColor(StyleConstants.COLOR_CARD)

            // 票据地址可用时按原图比例显示。
            if (this.imageSrc.length > 0) {
              Column() {
                Text('票据')
                  .fontSize(StyleConstants.FONT_SMALL)
                  .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
                  .margin({ bottom: 12 })
                Image(this.imageSrc)
                  .id('detail_receipt_image')
                  .width('100%')
                  .objectFit(ImageFit.Contain)
                  .borderRadius(ReceiptConstants.IMAGE_RADIUS)
              }
              .width('100%')
              .alignItems(HorizontalAlign.Start)
              .padding(StyleConstants.PAGE_PADDING)
              .borderRadius(StyleConstants.CARD_RADIUS)
              .backgroundColor(StyleConstants.COLOR_CARD)
            }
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
              // 忽略从编辑页保存按钮落到删除按钮的第二次点击。
              if (TapGuard.isBlocked()) {
                return;
              }
              if (!this.deleting) {
                this.deleteDialogController.open();
              }
            })
          // 系统 SaveButton 显示“保存至图库”，高度与删除按钮一致。控件不支持外边距，由外层 Row 留出间距。
          if (this.imageSrc.length > 0) {
            Row() {
              SaveButton({
                icon: SaveIconStyle.FULL_FILLED,
                text: SaveDescription.SAVE_TO_GALLERY,
                buttonType: ButtonType.Capsule
              })
                .id('detail_save_gallery_btn')
                .height(48)
                .onClick((event: ClickEvent, result: SaveButtonOnClickResult, error?: BusinessError<void>) => {
                  // 防止连点编辑页的保存按钮时误存到图库。
                  if (TapGuard.isBlocked()) {
                    return;
                  }
                  this.saveToGallery(result, error);
                })
            }
            .margin({ left: 12 })
          }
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
