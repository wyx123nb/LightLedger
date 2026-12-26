import { common } from '@kit.AbilityKit';
import { BusinessError, Callback, emitter } from '@kit.BasicServicesKit';
import {
  CommonConfirmDialog,
  CommonConstants,
  EventConstants,
  EventUtil,
  Logger,
  MoneyUtil,
  StyleConstants,
  TitleBar
} from '@ohos/base';
import { MineViewModel } from '../viewmodel/MineViewModel';
import { BudgetDialog } from './BudgetDialog';

class ActionRowData {
  label: string = '';
  rowId: string = '';
  // 没有说明时隐藏右侧文字。
  value: string = '';
  valueId: string = '';
  danger: boolean = false;
  action: () => void = () => {};
}

class ToggleRowData {
  label: string = '';
  hint: string = '';
  toggleId: string = '';
  isOn: boolean = false;
  onChange: (isOn: boolean) => void = () => {};
}

@Component
export struct MineView {
  // 每月预算（分），0 表示没有设置预算
  @State budgetFen: number = 0;
  @State billCount: number = 0;
  // 预算、导入、清空和清缓存操作互斥。
  @State isWorking: boolean = false;
  // 预算弹窗输入框里的文本，与弹窗双向同步；每次打开弹窗之前写入当前预算
  @State budgetText: string = '';
  // 是否隐藏金额：全局开关，改动后各个页面上的金额立即跟着变化
  @StorageLink('hideAmount') hideAmount: boolean = false;
  // 模拟网络异常只在本次运行中生效，重启后恢复正常地址。
  @StorageLink('simulateNetError') simulateNetError: boolean = false;
  private viewModel: MineViewModel = new MineViewModel();
  // 只使用最近一次查询的笔数。
  private countSeq: number = 0;
  // 查询导入标记期间忽略重复点击，避免出现两个确认框。
  private askingImport: boolean = false;
  // 预算设置弹窗：点“确定”后由 saveBudget 校验并保存，保存成功才关闭
  private budgetDialogController: CustomDialogController = new CustomDialogController({
    builder: BudgetDialog({
      budgetText: this.budgetText,
      onConfirm: (text: string): void => {
        this.saveBudget(text);
      }
    })
  });
  private clearDialogController: CustomDialogController = new CustomDialogController({
    builder: CommonConfirmDialog({
      title: '清空全部数据',
      message: '将删除全部账单、票据图片和预算设置，且无法恢复。',
      confirmText: '清空',
      onConfirm: (): void => {
        this.clearAll();
      }
    })
  });
  private importDialogController: CustomDialogController = new CustomDialogController({
    builder: CommonConfirmDialog({
      title: '导入示例数据',
      message: '将导入 40 条示例账单（本月与上月），用于演示统计功能。',
      confirmText: '导入',
      onConfirm: (): void => {
        this.importSamples();
      }
    })
  });
  // 账单变更后刷新总数，保留回调引用供取消订阅。
  private billChangedCallback: Callback<emitter.EventData> = (): void => {
    this.loadBillCount();
  };

  aboutToAppear(): void {
    Logger.info('MineView aboutToAppear');
    EventUtil.on(EventConstants.BILL_CHANGED, this.billChangedCallback);
    this.loadBillCount();
    this.loadBudget();
  }

  aboutToDisappear(): void {
    EventUtil.off(EventConstants.BILL_CHANGED, this.billChangedCallback);
    // 让还没返回的读取作废，结果不再写入已经销毁的视图
    this.countSeq++;
  }

  private showToast(message: string): void {
    try {
      this.getUIContext().getPromptAction().showToast({ message: message });
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`显示提示失败：code=${e.code}，message=${e.message}`);
    }
  }

  private async loadBillCount(): Promise<void> {
    const seq: number = ++this.countSeq;
    let count: number = 0;
    try {
      count = await this.viewModel.countBills();
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`读取账单总数失败：code=${e.code}，message=${e.message}`);
    }
    if (seq !== this.countSeq) {
      // 等待期间又发起了新的读取，丢弃这次的结果
      return;
    }
    this.billCount = count;
  }

  private async loadBudget(): Promise<void> {
    try {
      this.budgetFen = await this.viewModel.loadBudget();
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`读取预算失败：code=${e.code}，message=${e.message}`);
    }
  }

  // 打开预算弹窗：输入框里先填上当前的预算，没有预算时为空
  private openBudgetDialog(): void {
    this.budgetText = this.budgetFen > 0 ? MoneyUtil.fenToText(this.budgetFen) : '';
    this.budgetDialogController.open();
  }

  // 留空或输入 0 可清除预算。校验或保存失败时保持弹窗打开。
  private async saveBudget(text: string): Promise<void> {
    if (this.isWorking) {
      return;
    }
    const fen: number = text.trim().length === 0 ? 0 : MoneyUtil.parseToFen(text);
    if (fen < 0) {
      this.showToast(MoneyUtil.isAboveMax(text) ? '预算金额过大' : '请输入正确的预算金额（最多两位小数）');
      return;
    }
    this.isWorking = true;
    let saved: boolean = false;
    try {
      saved = await this.viewModel.saveBudget(fen);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`保存预算失败：code=${e.code}，message=${e.message}`);
    } finally {
      this.isWorking = false;
    }
    if (!saved) {
      this.showToast('保存失败，请重试');
      return;
    }
    this.budgetFen = fen;
    this.budgetDialogController.close();
    this.showToast(fen > 0 ? '预算已保存' : '已清除预算');
  }

  // 切换后立即更新各页金额。写入失败时还原开关和全局状态。
  private async changeHideAmount(value: boolean): Promise<void> {
    if (value === this.hideAmount) {
      return;
    }
    const previous: boolean = this.hideAmount;
    this.hideAmount = value;
    let saved: boolean = false;
    try {
      saved = await this.viewModel.saveHideAmount(value);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`保存隐藏金额开关失败：code=${e.code}，message=${e.message}`);
    }
    if (!saved) {
      // 回拨触发的回调会因新旧值相同而直接返回。
      this.hideAmount = previous;
    }
    EventUtil.emit(EventConstants.SETTING_CHANGED);
    if (!saved) {
      this.showToast('保存失败，请重试');
    }
  }

  private changeSimulateNetError(value: boolean): void {
    if (value === this.simulateNetError) {
      return;
    }
    this.simulateNetError = value;
    Logger.info(`模拟网络异常：${value ? '开启' : '关闭'}`);
  }

  // 点击“导入示例数据”：已经导入过时只提示，否则先弹窗确认
  private async askImportSamples(): Promise<void> {
    if (this.isWorking || this.askingImport) {
      return;
    }
    this.askingImport = true;
    let imported: boolean = false;
    try {
      imported = await this.viewModel.isSampleImported();
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`读取示例数据导入标记失败：code=${e.code}，message=${e.message}`);
    } finally {
      this.askingImport = false;
    }
    if (imported) {
      this.showToast('已导入过示例数据');
      return;
    }
    this.importDialogController.open();
  }

  private async importSamples(): Promise<void> {
    if (this.isWorking) {
      return;
    }
    this.isWorking = true;
    let count: number = -1;
    try {
      count = await this.viewModel.importSamples();
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`导入示例数据失败：code=${e.code}，message=${e.message}`);
    } finally {
      this.isWorking = false;
    }
    if (count > 0) {
      this.showToast(`已导入 ${count} 条示例账单`);
    } else if (count === 0) {
      // 弹窗显示期间已完成导入，不再重复写入。
      this.showToast('已导入过示例数据');
    } else {
      this.showToast('导入失败，请重试');
    }
  }

  // 清空全部数据（已在弹窗里确认）。账单总数由“账单有变化”事件刷新，预算在这里重新读取
  private async clearAll(): Promise<void> {
    if (this.isWorking) {
      return;
    }
    this.isWorking = true;
    let cleared: boolean = false;
    try {
      const context: common.Context | undefined = this.getUIContext().getHostContext();
      if (context === undefined) {
        Logger.error('清空全部数据失败：没有取到应用上下文');
      } else {
        cleared = await this.viewModel.clearAll(context);
      }
      // 无论有没有全部清掉，都按首选项里实际保存的值显示预算
      await this.loadBudget();
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`清空全部数据失败：code=${e.code}，message=${e.message}`);
    } finally {
      this.isWorking = false;
    }
    this.showToast(cleared ? '已清空全部数据' : '清空失败，请重试');
  }

  // 清除成功后通知汇率页重载。
  private async clearRateCache(): Promise<void> {
    if (this.isWorking) {
      return;
    }
    this.isWorking = true;
    let cleared: boolean = false;
    try {
      cleared = await this.viewModel.clearRateCache();
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`清除汇率缓存失败：code=${e.code}，message=${e.message}`);
    } finally {
      this.isWorking = false;
    }
    this.showToast(cleared ? '已清除汇率缓存' : '清除失败，请重试');
  }

  @Builder
  GroupTitle(title: string) {
    Text(title)
      .fontSize(StyleConstants.FONT_SMALL)
      .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
      .width('100%')
      .padding({ left: StyleConstants.PAGE_PADDING })
      .margin({ top: 16, bottom: 8 })
  }

  @Builder
  RowArrow() {
    SymbolGlyph($r('sys.symbol.chevron_right'))
      .fontSize(16)
      .fontColor([StyleConstants.COLOR_TEXT_SECONDARY])
      .margin({ left: 4 })
  }

  // 用对象字面量按引用传递行数据，预算变更后说明文字才能随之刷新。
  @Builder
  ActionRow(row: ActionRowData) {
    Row() {
      Text(row.label)
        .fontSize(StyleConstants.FONT_BODY)
        .fontColor(row.danger ? StyleConstants.COLOR_EXPENSE : StyleConstants.COLOR_TEXT)
      Blank()
      if (row.value.length > 0) {
        Text(row.value)
          .id(row.valueId)
          .fontSize(StyleConstants.FONT_BODY)
          .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
      }
      this.RowArrow()
    }
    .id(row.rowId)
    .width('100%')
    .height(56)
    .enabled(!this.isWorking)
    .onClick(() => {
      row.action();
    })
  }

  // 按引用传递开关状态，使写入失败时的回拨能反映在页面上。
  @Builder
  ToggleRow(row: ToggleRowData) {
    Row() {
      Column() {
        Text(row.label)
          .fontSize(StyleConstants.FONT_BODY)
          .fontColor(StyleConstants.COLOR_TEXT)
        if (row.hint.length > 0) {
          Text(row.hint)
            .fontSize(StyleConstants.FONT_SMALL)
            .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
            .margin({ top: 2 })
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Toggle({ type: ToggleType.Switch, isOn: row.isOn })
        .id(row.toggleId)
        .selectedColor(StyleConstants.COLOR_BRAND)
        .margin({ left: 12 })
        .onChange((isOn: boolean) => {
          row.onChange(isOn);
        })
    }
    .width('100%')
    .constraintSize({ minHeight: 56 })
    .padding({ top: 8, bottom: 8 })
  }

  @Builder
  AboutLine(text: string) {
    Text(text)
      .fontSize(StyleConstants.FONT_SMALL)
      .fontColor(StyleConstants.COLOR_TEXT)
      .margin({ top: 8 })
  }

  build() {
    Column() {
      TitleBar({ title: '我的', showBack: false })

      Scroll() {
        Column() {
          Column() {
            Text('账单总数')
              .fontSize(StyleConstants.FONT_SMALL)
              .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
            Text(`${this.billCount} 笔`)
              .id('mine_bill_count_text')
              .fontSize(StyleConstants.FONT_AMOUNT)
              .fontWeight(FontWeight.Bold)
              .fontColor(StyleConstants.COLOR_TEXT)
              .margin({ top: 4 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding(StyleConstants.PAGE_PADDING)
          .borderRadius(StyleConstants.CARD_RADIUS)
          .backgroundColor(StyleConstants.COLOR_CARD)

          this.GroupTitle('设置')
          Column() {
            this.ActionRow({
              label: '每月预算',
              rowId: 'mine_budget_row',
              value: this.budgetFen > 0 ? MoneyUtil.mask(MoneyUtil.format(this.budgetFen), this.hideAmount) : '未设置',
              valueId: 'mine_budget_value_text',
              danger: false,
              action: (): void => {
                this.openBudgetDialog();
              }
            })
            Divider()
              .color(StyleConstants.COLOR_DIVIDER)
            this.ToggleRow({
              label: '隐藏金额',
              hint: '',
              toggleId: 'mine_hide_toggle',
              isOn: this.hideAmount,
              onChange: (isOn: boolean): void => {
                this.changeHideAmount(isOn);
              }
            })
          }
          .width('100%')
          .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
          .borderRadius(StyleConstants.CARD_RADIUS)
          .backgroundColor(StyleConstants.COLOR_CARD)

          this.GroupTitle('数据')
          Column() {
            this.ActionRow({
              label: '清空全部数据',
              rowId: 'mine_clear_btn',
              value: '',
              valueId: '',
              danger: true,
              action: (): void => {
                if (!this.isWorking) {
                  this.clearDialogController.open();
                }
              }
            })
          }
          .width('100%')
          .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
          .borderRadius(StyleConstants.CARD_RADIUS)
          .backgroundColor(StyleConstants.COLOR_CARD)

          this.GroupTitle('演示工具')
          Column() {
            this.ActionRow({
              label: '导入示例数据',
              rowId: 'mine_import_btn',
              value: '',
              valueId: '',
              danger: false,
              action: (): void => {
                this.askImportSamples();
              }
            })
            Divider()
              .color(StyleConstants.COLOR_DIVIDER)
            this.ToggleRow({
              label: '模拟网络异常',
              hint: '开启后汇率请求会访问一个无法连接的地址，重启应用后自动关闭',
              toggleId: 'mine_net_error_toggle',
              isOn: this.simulateNetError,
              onChange: (isOn: boolean): void => {
                this.changeSimulateNetError(isOn);
              }
            })
            Divider()
              .color(StyleConstants.COLOR_DIVIDER)
            this.ActionRow({
              label: '清除汇率缓存',
              rowId: 'mine_clear_cache_btn',
              value: '',
              valueId: '',
              danger: false,
              action: (): void => {
                this.clearRateCache();
              }
            })
          }
          .width('100%')
          .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
          .borderRadius(StyleConstants.CARD_RADIUS)
          .backgroundColor(StyleConstants.COLOR_CARD)

          this.GroupTitle('关于')
          Column() {
            Text('轻账本 1.0.0')
              .fontSize(StyleConstants.FONT_BODY)
              .fontWeight(FontWeight.Medium)
              .fontColor(StyleConstants.COLOR_TEXT)
            this.AboutLine('班级：25软工创新班')
            this.AboutLine('姓名：吴远轩')
            this.AboutLine('学号：20254002020')
            Text('HarmonyOS 6.0 · Stage 模型 · ArkTS · ArkUI')
              .fontSize(StyleConstants.FONT_SMALL)
              .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
              .margin({ top: 12 })
            // 汇率数据的来源，接口的使用条款要求注明
            Text(`汇率数据：${CommonConstants.RATE_ATTRIBUTION}`)
              .fontSize(StyleConstants.FONT_SMALL)
              .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
              .margin({ top: 4 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)
          .padding(StyleConstants.PAGE_PADDING)
          .borderRadius(StyleConstants.CARD_RADIUS)
          .backgroundColor(StyleConstants.COLOR_CARD)
        }
        .width('100%')
        .padding(StyleConstants.PAGE_PADDING)
      }
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
