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

@Component
export struct BillEditView {
  // billId 小于 0 时新建账单。
  billId: number = -1;
  @Link amountText: string;
  // 账单类型与分段下标一致，0 为支出，1 为收入。
  @Provide billType: number = BillConstants.TYPE_EXPENSE;
  @Provide categoryId: number = CategoryModel.firstId(BillConstants.TYPE_EXPENSE);
  // 日期格式为 YYYY-MM-DD。
  @State billDate: string = DateUtil.today();
  @State note: string = '';
  @State isSaving: boolean = false;
  @State isLoading: boolean = false;
  @StorageLink('navBarHeight') navBarHeight: number = 0;
  // 保存成功后仍要防止返回动画期间重复提交。
  private saved: boolean = false;
  // 用户已离开时，异步操作完成后不能再次返回。
  private disappeared: boolean = false;
  // 编辑时沿用原账单，保留 id、创建时间和票据文件名。
  private loadedBill: BillData | null = null;
  private viewModel: BillViewModel = new BillViewModel();
  private dateDialogController: CustomDialogController = new CustomDialogController({
    builder: DateSelectDialog({ selectedDate: this.billDate })
  });

  aboutToAppear(): void {
    Logger.info(`BillEditView aboutToAppear：billId=${this.billId}`);
    if (this.billId >= 0) {
      // 读取完成前隐藏表单，避免短暂显示默认值。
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
      return;
    }
    if (bill === null) {
      // 返回前保持加载状态，防止误存空表单。
      this.showToast('账单不存在或已被删除');
      this.getUIContext().getRouter().back();
      return;
    }
    this.loadedBill = bill;
    // 直接赋值不会触发 onSelect，可保留账单原有分类。
    this.billType = bill.type;
    this.categoryId = bill.categoryId;
    this.amountText = MoneyUtil.fenToText(bill.amount);
    this.billDate = bill.billDate;
    this.note = bill.note;
    this.isLoading = false;
  }

  private async save(): Promise<void> {
    // 读取完成前不能保存，避免用默认值覆盖原账单。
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
