import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import {
  BillConstants,
  BillData,
  CategoryModel,
  CommonConfirmDialog,
  DateUtil,
  FileUtil,
  LoadingView,
  Logger,
  MoneyUtil,
  PermissionUtil,
  RouterUrls,
  SegmentTabs,
  StyleConstants,
  TapGuard,
  TitleBar
} from '@ohos/base';
import { ReceiptConstants } from '../constants/ReceiptConstants';
import { EditGuard } from '../model/EditGuard';
import { EditSnapshot } from '../model/EditSnapshot';
import { ReceiptPickResult } from '../model/ReceiptPickResult';
import { BillViewModel } from '../viewmodel/BillViewModel';
import { ReceiptViewModel } from '../viewmodel/ReceiptViewModel';
import { CategoryGrid } from './CategoryGrid';
import { DateSelectDialog } from './DateSelectDialog';
import { ReceiptSourceDialog } from './ReceiptSourceDialog';

@Component
export struct BillEditView {
  // billId 小于 0 时新建账单。
  billId: number = -1;
  @Link amountText: string;
  guard: EditGuard = new EditGuard();
  // 启用 customBack 后，页面须提供返回回调，以便离开前检查未保存的改动。
  onBackRequest: () => void = () => {};
  // 账单类型与分段下标一致，0 为支出，1 为收入。
  @Provide billType: number = BillConstants.TYPE_EXPENSE;
  @Provide categoryId: number = CategoryModel.firstId(BillConstants.TYPE_EXPENSE);
  // 日期格式为 YYYY-MM-DD。
  @State billDate: string = DateUtil.today();
  @State note: string = '';
  // 账单只保存文件名，空字符串表示没有票据。
  @State imageName: string = '';
  @State imageSrc: string = '';
  @State isSaving: boolean = false;
  @State isLoading: boolean = false;
  @StorageLink('navBarHeight') navBarHeight: number = 0;
  // 保存成功后仍要防止返回动画期间重复提交。
  private saved: boolean = false;
  // 用户已离开时，异步操作完成后不能再次返回。
  private disappeared: boolean = false;
  // 编辑时沿用原账单，保留 id 和创建时间。
  private loadedBill: BillData | null = null;
  private originalImageName: string = '';
  // 改回初始值后，离开页面无需确认。
  private initial: EditSnapshot = new EditSnapshot();
  // 取图期间禁止重复选图和保存，包括等待授权和复制文件的时间。
  private pickingReceipt: boolean = false;
  private hostContext: common.UIAbilityContext | undefined = undefined;
  private viewModel: BillViewModel = new BillViewModel();
  private receiptViewModel: ReceiptViewModel = new ReceiptViewModel();
  private scroller: Scroller = new Scroller();
  private dateDialogController: CustomDialogController = new CustomDialogController({
    builder: DateSelectDialog({ selectedDate: this.billDate })
  });
  private receiptDialogController: CustomDialogController = new CustomDialogController({
    builder: ReceiptSourceDialog({
      onSelect: (source: number): void => {
        this.pickReceipt(source);
      }
    })
  });
  private permissionDialogController: CustomDialogController = new CustomDialogController({
    builder: CommonConfirmDialog({
      title: '未获得相机权限',
      message: '拍照需要相机权限。可前往“设置”为轻账本开启相机权限后重试。',
      confirmText: '去设置',
      onConfirm: (): void => {
        this.openAppSettings();
      }
    })
  });

  aboutToAppear(): void {
    Logger.info(`BillEditView aboutToAppear：billId=${this.billId}`);
    const context: common.Context | undefined = this.getUIContext().getHostContext();
    if (context === undefined) {
      Logger.error('没有取到应用上下文，票据图片无法显示和修改');
    } else {
      this.hostContext = context as common.UIAbilityContext;
    }
    this.guard.isDirty = (): boolean => this.computeDirty();
    this.guard.isBusy = (): boolean => this.isSaving;
    if (this.billId >= 0) {
      // 读取完成前隐藏表单，避免短暂显示默认值。
      this.isLoading = true;
      this.loadBill();
    } else {
      this.initial = this.takeSnapshot();
    }
  }

  aboutToDisappear(): void {
    this.disappeared = true;
    // 保存尚未结束时，由 save() 根据写入结果决定是否清理新票据。
    if (!this.saved && !this.isSaving) {
      this.discardUnsaved(this.imageName);
    }
  }

  private showToast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`显示提示失败：code=${e.code}，message=${e.message}`);
    }
  }

  private async loadBill(): Promise<void> {
    let bill: BillData | null = null;
    try {
      bill = await this.viewModel.loadBill(this.billId);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`读取账单失败：code=${e.code}，message=${e.message}`);
    }
    if (this.disappeared) {
      return;
    }
    if (bill === null) {
      // 返回前保持加载状态，防止误存空表单。
      this.showToast('账单不存在或已被删除');
      this.getUIContext().getRouter().back();
      return;
    }
    this.loadedBill = bill;
    this.originalImageName = bill.imagePath;
    this.showReceipt(bill.imagePath);
    // 直接赋值不会触发 onSelect，可保留账单原有分类。
    this.billType = bill.type;
    this.categoryId = bill.categoryId;
    this.amountText = MoneyUtil.fenToText(bill.amount);
    this.billDate = bill.billDate;
    this.note = bill.note;
    this.initial = this.takeSnapshot();
    this.isLoading = false;
  }

  private takeSnapshot(): EditSnapshot {
    const snapshot: EditSnapshot = new EditSnapshot();
    snapshot.amountText = this.amountText;
    snapshot.type = this.billType;
    snapshot.categoryId = this.categoryId;
    snapshot.billDate = this.billDate;
    snapshot.note = this.note;
    snapshot.imageName = this.imageName;
    return snapshot;
  }

  private computeDirty(): boolean {
    if (this.isLoading || this.saved) {
      return false;
    }
    return !this.initial.sameAs(this.takeSnapshot());
  }

  // 票据文件名和预览地址须同步更新。
  private showReceipt(fileName: string): void {
    const context: common.Context | undefined = this.hostContext;
    this.imageName = fileName;
    this.imageSrc = context === undefined ? '' : FileUtil.toImageSrc(context, fileName);
  }

  private isUnsavedReceipt(fileName: string): boolean {
    return fileName.length > 0 && fileName !== this.originalImageName;
  }

  // 换下的临时图片可以立即删除。原票据须等账单保存成功后再删，以便放弃编辑时继续使用。
  private async changeReceipt(fileName: string): Promise<void> {
    const previous: string = this.imageName;
    this.showReceipt(fileName);
    const context: common.Context | undefined = this.hostContext;
    if (context !== undefined && this.isUnsavedReceipt(previous)) {
      await this.receiptViewModel.discard(context, previous);
    }
  }

  private openSourceDialog(): void {
    if (this.pickingReceipt || this.isSaving || this.saved) {
      return;
    }
    this.receiptDialogController.open();
  }

  // 取图失败或取消时保留当前票据。
  private async pickReceipt(source: number): Promise<void> {
    // 保存过程中不能替换票据。
    if (this.pickingReceipt || this.isSaving || this.saved) {
      return;
    }
    this.pickingReceipt = true;
    let result: ReceiptPickResult = new ReceiptPickResult();
    try {
      result = await this.acquireReceipt(source);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`添加票据失败：code=${e.code}，message=${e.message}`);
      result.failed = true;
    } finally {
      this.pickingReceipt = false;
    }
    if (this.disappeared) {
      // 取图期间用户已离开，清理刚取得的临时文件。
      this.discardUnsaved(result.fileName);
      return;
    }
    if (result.fileName.length === 0) {
      if (result.failed) {
        this.showToast(this.pickFailText(source, result.cameraUnavailable));
      }
      return;
    }
    await this.changeReceipt(result.fileName);
    if (!this.disappeared) {
      this.scroller.scrollEdge(Edge.Bottom);
    }
  }

  // 未获得相机权限时按取消处理，避免再提示取图失败。
  private async acquireReceipt(source: number): Promise<ReceiptPickResult> {
    const result: ReceiptPickResult = new ReceiptPickResult();
    const context: common.UIAbilityContext | undefined = this.hostContext;
    if (context === undefined) {
      result.failed = true;
      return result;
    }
    if (source === ReceiptConstants.SOURCE_GALLERY) {
      return this.receiptViewModel.pickFromGallery(context);
    }
    if (source === ReceiptConstants.SOURCE_CAMERA) {
      if (await PermissionUtil.request(context, PermissionUtil.CAMERA)) {
        return this.receiptViewModel.takePhoto(context);
      }
      if (!this.disappeared) {
        this.permissionDialogController.open();
      }
      return result;
    }
    result.fileName = await this.receiptViewModel.useSample(context);
    result.failed = result.fileName.length === 0;
    return result;
  }

  private pickFailText(source: number, cameraUnavailable: boolean): string {
    if (cameraUnavailable) {
      return '无法打开系统相机，请改用相册或示例票据';
    }
    if (source === ReceiptConstants.SOURCE_CAMERA) {
      return '未获取到照片';
    }
    if (source === ReceiptConstants.SOURCE_GALLERY) {
      return '未获取到图片';
    }
    return '添加票据失败，请重试';
  }

  private async openAppSettings(): Promise<void> {
    const context: common.UIAbilityContext | undefined = this.hostContext;
    if (context === undefined || !await PermissionUtil.openAppSettings(context)) {
      this.showToast('请在 设置 > 应用和元服务 > 轻账本 中开启相机权限');
    }
  }

  private async removeReceipt(): Promise<void> {
    if (this.pickingReceipt || this.isSaving || this.saved) {
      return;
    }
    await this.changeReceipt('');
  }

  private async discardUnsaved(fileName: string): Promise<void> {
    const context: common.Context | undefined = this.hostContext;
    if (context === undefined || !this.isUnsavedReceipt(fileName)) {
      return;
    }
    if (await this.receiptViewModel.discard(context, fileName)) {
      Logger.info(`已丢弃未保存的票据：${fileName}`);
    }
  }

  // 保存成功后会自动返回，此时打开换算页会打乱返回顺序。
  private async openConvertPage(): Promise<void> {
    if (this.isSaving || this.saved) {
      return;
    }
    try {
      await this.getUIContext().getRouter().pushUrl({ url: RouterUrls.CURRENCY_CONVERT_PAGE });
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`打开外币换算页失败：code=${e.code}，message=${e.message}`);
    }
  }

  private async save(): Promise<void> {
    if (this.isSaving || this.saved || this.isLoading || this.pickingReceipt) {
      return;
    }
    const fen: number = MoneyUtil.parseToFen(this.amountText);
    if (fen <= 0) {
      this.showToast(MoneyUtil.isAboveMax(this.amountText) ? '金额过大' : '请输入正确的金额（大于0，最多两位小数）');
      return;
    }
    this.isSaving = true;
    try {
      let bill: BillData = new BillData();
      if (this.loadedBill !== null) {
        bill = this.loadedBill;
      } else {
        bill.createTime = Date.now();
      }
      bill.type = this.billType;
      bill.amount = fen;
      bill.categoryId = this.categoryId;
      bill.note = this.note.trim();
      bill.billDate = this.billDate;
      bill.imagePath = this.imageName;
      const billId: number = await this.viewModel.saveBill(bill);
      if (billId > 0) {
        const context: common.Context | undefined = this.hostContext;
        if (context !== undefined && this.originalImageName.length > 0 &&
          this.originalImageName !== bill.imagePath) {
          await this.receiptViewModel.discard(context, this.originalImageName);
        }
        this.saved = true;
        if (!this.disappeared) {
          // 防止连点“保存”误触详情页同一位置的操作按钮。
          TapGuard.mark();
          this.getUIContext().getRouter().back();
        }
      } else {
        this.showToast('保存失败，请重试');
      }
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`保存账单失败：code=${e.code}，message=${e.message}`);
      this.showToast('保存失败，请重试');
    } finally {
      this.isSaving = false;
    }
    if (this.disappeared && !this.saved) {
      // 保存期间已离开页面，写入失败后补做临时文件清理。
      this.discardUnsaved(this.imageName);
    }
  }

  build() {
    Column() {
      TitleBar({
        title: this.billId >= 0 ? '编辑账单' : '记一笔',
        customBack: true,
        onBackClick: (): void => {
          this.onBackRequest();
        }
      })

      if (this.isLoading) {
        Column() {
          LoadingView()
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        // 缩小纵向间距，尽量让票据入口在首屏可见。
        Scroll(this.scroller) {
          Column({ space: 8 }) {
            Column() {
              SegmentTabs({
                labels: ['支出', '收入'],
                selectedIndex: this.billType,
                onSelect: (index: number): void => {
                  // 收入和支出的分类不同，切换后需重新选择默认分类。
                  this.categoryId = CategoryModel.firstId(index);
                }
              })
              Row() {
                Text('¥')
                  .fontSize(StyleConstants.FONT_AMOUNT)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(StyleConstants.COLOR_TEXT)
                // 金额格式和上限在保存时校验。
                TextInput({ text: this.amountText, placeholder: '0.00' })
                  .id('edit_amount_input')
                  .type(InputType.NUMBER_DECIMAL)
                  .maxLength(BillConstants.AMOUNT_INPUT_MAX_LENGTH)
                  .fontSize(StyleConstants.FONT_AMOUNT)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(this.billType === BillConstants.TYPE_INCOME ?
                    StyleConstants.COLOR_INCOME : StyleConstants.COLOR_EXPENSE)
                  .placeholderFont({ size: StyleConstants.FONT_AMOUNT })
                  .placeholderColor(StyleConstants.COLOR_TEXT_SECONDARY)
                  .backgroundColor(Color.Transparent)
                  .padding({ left: 8, right: 0 })
                  .height(56)
                  .layoutWeight(1)
                  .onChange((value: string) => {
                    this.amountText = value;
                  })
                Button('外币换算', { type: ButtonType.Capsule })
                  .id('edit_convert_btn')
                  .height(36)
                  .margin({ left: 8 })
                  .fontSize(StyleConstants.FONT_SMALL)
                  .fontColor(StyleConstants.COLOR_BRAND)
                  .backgroundColor(StyleConstants.COLOR_BRAND_LIGHT)
                  .onClick(() => {
                    this.openConvertPage();
                  })
              }
              .width('100%')
              .margin({ top: 8 })
            }
            .width('100%')
            .padding(StyleConstants.PAGE_PADDING)
            .borderRadius(StyleConstants.CARD_RADIUS)
            .backgroundColor(StyleConstants.COLOR_CARD)

            Column() {
              Text('分类')
                .fontSize(StyleConstants.FONT_SMALL)
                .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
                .margin({ bottom: 8 })
              CategoryGrid()
            }
            .width('100%')
            .alignItems(HorizontalAlign.Start)
            .padding(StyleConstants.PAGE_PADDING)
            .borderRadius(StyleConstants.CARD_RADIUS)
            .backgroundColor(StyleConstants.COLOR_CARD)

            Column() {
              Row() {
                Text('日期')
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT)
                Blank()
                Text(`${this.billDate} ${DateUtil.weekdayName(this.billDate)}`)
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT)
                SymbolGlyph($r('sys.symbol.chevron_right'))
                  .fontSize(16)
                  .fontColor([StyleConstants.COLOR_TEXT_SECONDARY])
                  .margin({ left: 4 })
              }
              .id('edit_date_row')
              .width('100%')
              .height(56)
              .onClick(() => {
                this.dateDialogController.open();
              })

              Divider()
                .color(StyleConstants.COLOR_DIVIDER)
              Row() {
                Text('备注')
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT)
                TextInput({ text: this.note, placeholder: `选填，最多 ${BillConstants.NOTE_MAX_LENGTH} 字` })
                  .id('edit_note_input')
                  .maxLength(BillConstants.NOTE_MAX_LENGTH)
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT)
                  .placeholderColor(StyleConstants.COLOR_TEXT_SECONDARY)
                  .textAlign(TextAlign.End)
                  .backgroundColor(Color.Transparent)
                  .padding({ left: 12, right: 0 })
                  .layoutWeight(1)
                  .onChange((value: string) => {
                    this.note = value;
                  })
              }
              .width('100%')
              .height(56)

              Divider()
                .color(StyleConstants.COLOR_DIVIDER)
              Row({ space: 8 }) {
                Text('票据')
                  .fontSize(StyleConstants.FONT_BODY)
                  .fontColor(StyleConstants.COLOR_TEXT)
                Blank()
                Button(this.imageName.length > 0 ? '更换' : '添加票据', { type: ButtonType.Capsule })
                  .id('edit_receipt_btn')
                  .height(36)
                  .fontSize(StyleConstants.FONT_SMALL)
                  .fontColor(StyleConstants.COLOR_BRAND)
                  .backgroundColor(StyleConstants.COLOR_BRAND_LIGHT)
                  .onClick(() => {
                    this.openSourceDialog();
                  })
                if (this.imageName.length > 0) {
                  Button('移除', { type: ButtonType.Capsule })
                    .id('edit_receipt_remove_btn')
                    .height(36)
                    .fontSize(StyleConstants.FONT_SMALL)
                    .fontColor(StyleConstants.COLOR_EXPENSE)
                    .backgroundColor(StyleConstants.COLOR_BG)
                    .onClick(() => {
                      this.removeReceipt();
                    })
                }
              }
              .width('100%')
              .height(56)

              if (this.imageName.length > 0) {
                Image(this.imageSrc)
                  .id('edit_receipt_image')
                  .width('100%')
                  .height(ReceiptConstants.PREVIEW_HEIGHT)
                  .objectFit(ImageFit.Contain)
                  .borderRadius(ReceiptConstants.IMAGE_RADIUS)
                  .backgroundColor(StyleConstants.COLOR_BG)
                  .margin({ bottom: StyleConstants.PAGE_PADDING })
              }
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

        Column() {
          Button('保存', { type: ButtonType.Capsule })
            .id('edit_save_btn')
            .width('100%')
            .height(48)
            .fontSize(StyleConstants.FONT_BODY)
            .fontColor(Color.White)
            .backgroundColor(StyleConstants.COLOR_BRAND)
            .enabled(!this.isSaving)
            .onClick(() => {
              this.save();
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
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
