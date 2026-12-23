import { BusinessError } from '@kit.BasicServicesKit';
import {
  BillConstants,
  BillData,
  CategoryModel,
  DateUtil,
  LoadingView,
  Logger,
  MoneyUtil,
  SegmentTabs,
  StyleConstants,
  TitleBar
} from '@ohos/base';
import { BillViewModel } from '../viewmodel/BillViewModel';
import { CategoryGrid } from './CategoryGrid';
import { DateSelectDialog } from './DateSelectDialog';

// billId 小于 0 时新增，否则读取原账单再编辑。
@Component
export struct BillEditView {
  // 账单 id，-1 表示新建
  billId: number = -1;
  // 金额输入框的文本，由页面持有并与这里双向同步
  @Link amountText: string;
  // 分类网格共用类型和分类。支出、收入分别对应下标 0 和 1。
  @Provide billType: number = BillConstants.TYPE_EXPENSE;
  @Provide categoryId: number = CategoryModel.firstId(BillConstants.TYPE_EXPENSE);
  // 账单日期 'YYYY-MM-DD'，默认今天
  @State billDate: string = DateUtil.today();
  @State note: string = '';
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
  // 编辑沿用原记录，保留 id、创建时间和票据。
  private loadedBill: BillData | null = null;
  private viewModel: BillViewModel = new BillViewModel();
  // 日期选择弹窗：与 billDate 双向同步，打开时以它为初始值，点“确定”后写回
  private dateDialogController: CustomDialogController = new CustomDialogController({
    builder: DateSelectDialog({ selectedDate: this.billDate })
  });

  aboutToAppear(): void {
    Logger.info(`BillEditView aboutToAppear：billId=${this.billId}`);
    if (this.billId >= 0) {
      this.isLoading = true;
      this.loadBill();
    }
  }

  aboutToDisappear(): void {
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
    // 直接给类型和分类赋值不会触发分段条的 onSelect，分类不会被改回该类型的第一个
    this.billType = bill.type;
    this.categoryId = bill.categoryId;
    this.amountText = MoneyUtil.fenToText(bill.amount);
    this.billDate = bill.billDate;
    this.note = bill.note;
    this.isLoading = false;
  }

  // 金额无效或写入失败时留在本页。
  private async save(): Promise<void> {
    // 账单还没读出来时表单里不是它的内容，不能保存
    if (this.isSaving || this.saved || this.isLoading) {
      return;
    }
    const fen: number = MoneyUtil.parseToFen(this.amountText);
    if (fen <= 0) {
      this.showToast('请输入正确的金额（大于0，最多两位小数）');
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
      const billId: number = await this.viewModel.saveBill(bill);
      if (billId > 0) {
        this.saved = true;
        if (!this.disappeared) {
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
  }

  build() {
    Column() {
      TitleBar({ title: this.billId >= 0 ? '编辑账单' : '记一笔' })

      if (this.isLoading) {
        Column() {
          LoadingView()
        }
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else {
        Scroll() {
          Column({ space: 12 }) {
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
                  .maxLength(11)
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
              }
              .width('100%')
              .margin({ top: 12 })
            }
            .width('100%')
            .padding(StyleConstants.PAGE_PADDING)
            .borderRadius(StyleConstants.CARD_RADIUS)
            .backgroundColor(StyleConstants.COLOR_CARD)

            Column() {
              Text('分类')
                .fontSize(StyleConstants.FONT_SMALL)
                .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
                .margin({ bottom: 12 })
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
