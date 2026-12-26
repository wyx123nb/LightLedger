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

// 新增和编辑共用表单。billId 小于 0 表示新增。
@Component
export struct BillEditView {
  // 账单 id，-1 表示新建
  billId: number = -1;
  // 金额输入框的文本，由页面持有并与这里双向同步
  @Link amountText: string;
  guard: EditGuard = new EditGuard();
  // 启用 customBack 后标题栏不再自行返回，页面必须传入回调。
  onBackRequest: () => void = () => {};
  // 分类网格共用类型和分类。支出、收入分别对应下标 0 和 1。
  @Provide billType: number = BillConstants.TYPE_EXPENSE;
  @Provide categoryId: number = CategoryModel.firstId(BillConstants.TYPE_EXPENSE);
  // 账单日期 'YYYY-MM-DD'，默认今天
  @State billDate: string = DateUtil.today();
  @State note: string = '';
  // 票据图片的文件名，空字符串表示没有票据；保存时写入账单
  @State imageName: string = '';
  // 票据预览图的地址，由文件名换算得到，两者总是一起赋值
  @State imageSrc: string = '';
  // 写入期间禁用保存按钮。
  @State isSaving: boolean = false;
  // 编辑时先读取旧值，加载完成前不显示表单。
  @State isLoading: boolean = false;
  // 底部导航条高度（vp），保存按钮用下内边距让出导航条
  @StorageLink('navBarHeight') navBarHeight: number = 0;
  // 返回动画结束前不再提交已保存的账单。
  private saved: boolean = false;
  // 用户先离开页面时，保存完成后不能再执行返回。
  private disappeared: boolean = false;
  // 编辑时沿用原记录，保留 id 和创建时间。
  private loadedBill: BillData | null = null;
  // 记录原票据名称。保存成功前必须保留原文件，取消编辑时仍要使用。
  private originalImageName: string = '';
  // 改动后恢复初始值的表单可以直接退出。
  private initial: EditSnapshot = new EditSnapshot();
  // 申请权限、选择图片或复制文件期间禁止重复取图和保存。
  private pickingReceipt: boolean = false;
  // 读取示例资源、申请权限、打开系统选择器和设置都使用页面的 UIAbility 上下文。
  private hostContext: common.UIAbilityContext | undefined = undefined;
  private viewModel: BillViewModel = new BillViewModel();
  private receiptViewModel: ReceiptViewModel = new ReceiptViewModel();
  // 表单的滚动控制器：换上票据后把表单滚到末尾，让预览图露出来
  private scroller: Scroller = new Scroller();
  // 日期选择弹窗：与 billDate 双向同步，打开时以它为初始值，点“确定”后写回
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
    // 退出时再判断是否有改动及是否正在保存。
    this.guard.isDirty = (): boolean => this.computeDirty();
    this.guard.isBusy = (): boolean => this.isSaving;
    if (this.billId >= 0) {
      this.isLoading = true;
      this.loadBill();
    } else {
      this.initial = this.takeSnapshot();
    }
  }

  aboutToDisappear(): void {
    this.disappeared = true;
    // 未保存就离开时清理新票据。若正在保存，等结果返回再处理。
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
      // 已经离开页面，忽略查询结果。
      return;
    }
    if (bill === null) {
      // 保持加载状态，避免把空白表单写回已删除的记录。
      this.showToast('账单不存在或已被删除');
      this.getUIContext().getRouter().back();
      return;
    }
    this.loadedBill = bill;
    this.originalImageName = bill.imagePath;
    this.showReceipt(bill.imagePath);
    // 直接给类型和分类赋值不会触发分段条的 onSelect，分类不会被改回该类型的第一个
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

  // 读取期间和保存成功后不提示未保存。
  private computeDirty(): boolean {
    if (this.isLoading || this.saved) {
      return false;
    }
    return !this.initial.sameAs(this.takeSnapshot());
  }

  private showReceipt(fileName: string): void {
    const context: common.Context | undefined = this.hostContext;
    this.imageName = fileName;
    this.imageSrc = context === undefined ? '' : FileUtil.toImageSrc(context, fileName);
  }

  // 只有本次新选且尚未入账的文件可以丢弃。
  private isUnsavedReceipt(fileName: string): boolean {
    return fileName.length > 0 && fileName !== this.originalImageName;
  }

  // 替换时立即清理临时图片，原账单的票据留到保存成功后再删。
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

  // 取图成功后显示预览。取消时保留原图，选择或复制出错时提示。
  private async pickReceipt(source: number): Promise<void> {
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
      // 页面已关闭，丢弃刚取得的临时图片。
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
    // 更换图片时也可能离开页面，滚动前再次检查。
    if (!this.disappeared) {
      this.scroller.scrollEdge(Edge.Bottom);
    }
  }

  // 拒绝相机权限后显示说明，本次按取消处理。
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
      // 申请权限期间用户已经离开本页时，不再弹出说明弹窗
      if (!this.disappeared) {
        this.permissionDialogController.open();
      }
      return result;
    }
    result.fileName = await this.receiptViewModel.useSample(context);
    result.failed = result.fileName.length === 0;
    return result;
  }

  // 区分相机无法启动和照片未取得。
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

  // 打不开设置时提示用户手动前往。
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

  // 只清理本次新取得的文件，确认删除成功后才记录日志。
  private async discardUnsaved(fileName: string): Promise<void> {
    const context: common.Context | undefined = this.hostContext;
    if (context === undefined || !this.isUnsavedReceipt(fileName)) {
      return;
    }
    if (await this.receiptViewModel.discard(context, fileName)) {
      Logger.info(`已丢弃未保存的票据：${fileName}`);
    }
  }

  // 保存成功后要退回上一页，此时不能再打开换算页。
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

  // 金额无效或写入失败时留在本页。
  private async save(): Promise<void> {
    // 账单或票据尚未就绪时不能保存。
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
        // 账单原有的票据被更换或移除了：保存成功后账单不再使用它，删除文件
        const context: common.Context | undefined = this.hostContext;
        if (context !== undefined && this.originalImageName.length > 0 &&
          this.originalImageName !== bill.imagePath) {
          await this.receiptViewModel.discard(context, this.originalImageName);
        }
        this.saved = true;
        if (!this.disappeared) {
          // 返回前标记，避免第二次点击触发详情页删除或保存至图库。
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
      // 保存期间已离开且写入失败，清理无账单引用的新票据。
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
        // 缩减表单纵向间距，让票据栏在首屏完整显示。
        Scroll(this.scroller) {
          Column({ space: 8 }) {
            Column() {
              SegmentTabs({
                labels: ['支出', '收入'],
                selectedIndex: this.billType,
                onSelect: (index: number): void => {
                  // 换了类型，原来选中的分类不再适用，改选新类型的第一个分类
                  this.categoryId = CategoryModel.firstId(index);
                }
              })
              Row() {
                Text('¥')
                  .fontSize(StyleConstants.FONT_AMOUNT)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(StyleConstants.COLOR_TEXT)
                // 输入时不做过滤，只限制为数字键盘和最大长度，保存时再校验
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
