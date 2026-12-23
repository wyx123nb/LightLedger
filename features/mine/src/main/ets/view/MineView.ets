import { common } from '@kit.AbilityKit';
import { BusinessError, Callback, emitter } from '@kit.BasicServicesKit';
import {
  CommonConfirmDialog,
  EventConstants,
  EventUtil,
  Logger,
  MoneyUtil,
  StyleConstants,
  TitleBar
} from '@ohos/base';
import { MineViewModel } from '../viewmodel/MineViewModel';
import { BudgetDialog } from './BudgetDialog';

@Component
export struct MineView {
  // 每月预算（分），0 表示没有设置预算
  @State budgetFen: number = 0;
  @State billCount: number = 0;
  // 预算保存、导入和清空互斥，操作结束前不再响应。
  @State isWorking: boolean = false;
  // 预算弹窗输入框里的文本，与弹窗双向同步；每次打开弹窗之前写入当前预算
  @State budgetText: string = '';
  // 是否隐藏金额：全局开关，改动后各个页面上的金额立即跟着变化
  @StorageLink('hideAmount') hideAmount: boolean = false;
  private viewModel: MineViewModel = new MineViewModel();
  // 只使用最近一次查询的笔数。
  private countSeq: number = 0;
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
      this.showToast('请输入正确的预算金额（最多两位小数）');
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

  // 先更新显示，再持久化开关并通知需要重绘的视图。
  private async changeHideAmount(value: boolean): Promise<void> {
    if (value === this.hideAmount) {
      return;
    }
    this.hideAmount = value;
    let saved: boolean = false;
    try {
      saved = await this.viewModel.saveHideAmount(value);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`保存隐藏金额开关失败：code=${e.code}，message=${e.message}`);
    }
    EventUtil.emit(EventConstants.SETTING_CHANGED);
    if (!saved) {
      // 开关在本次运行中照常生效，只是没有保存下来，下次启动会恢复原样
      this.showToast('保存失败，请重试');
    }
  }

  // 点击“导入示例数据”：已经导入过时只提示，否则先弹窗确认
  private async askImportSamples(): Promise<void> {
    if (this.isWorking) {
      return;
    }
    let imported: boolean = false;
    try {
      imported = await this.viewModel.isSampleImported();
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`读取示例数据导入标记失败：code=${e.code}，message=${e.message}`);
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
            Row() {
              Text('每月预算')
                .fontSize(StyleConstants.FONT_BODY)
                .fontColor(StyleConstants.COLOR_TEXT)
              Blank()
              Text(this.budgetFen > 0 ?
                MoneyUtil.mask(MoneyUtil.format(this.budgetFen), this.hideAmount) : '未设置')
                .id('mine_budget_value_text')
                .fontSize(StyleConstants.FONT_BODY)
                .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
              this.RowArrow()
            }
            .id('mine_budget_row')
            .width('100%')
            .height(56)
            .enabled(!this.isWorking)
            .onClick(() => {
              this.openBudgetDialog();
            })

            Divider()
              .color(StyleConstants.COLOR_DIVIDER)
            Row() {
              Text('隐藏金额')
                .fontSize(StyleConstants.FONT_BODY)
                .fontColor(StyleConstants.COLOR_TEXT)
              Blank()
              Toggle({ type: ToggleType.Switch, isOn: this.hideAmount })
                .id('mine_hide_toggle')
                .selectedColor(StyleConstants.COLOR_BRAND)
                .onChange((isOn: boolean) => {
                  this.changeHideAmount(isOn);
                })
            }
            .width('100%')
            .height(56)
          }
          .width('100%')
          .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
          .borderRadius(StyleConstants.CARD_RADIUS)
          .backgroundColor(StyleConstants.COLOR_CARD)

          this.GroupTitle('数据')
          Column() {
            Row() {
              Text('清空全部数据')
                .fontSize(StyleConstants.FONT_BODY)
                .fontColor(StyleConstants.COLOR_EXPENSE)
              Blank()
              this.RowArrow()
            }
            .id('mine_clear_btn')
            .width('100%')
            .height(56)
            .enabled(!this.isWorking)
            .onClick(() => {
              if (!this.isWorking) {
                this.clearDialogController.open();
              }
            })
          }
          .width('100%')
          .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
          .borderRadius(StyleConstants.CARD_RADIUS)
          .backgroundColor(StyleConstants.COLOR_CARD)

          this.GroupTitle('演示工具')
          Column() {
            Row() {
              Text('导入示例数据')
                .fontSize(StyleConstants.FONT_BODY)
                .fontColor(StyleConstants.COLOR_TEXT)
              Blank()
              this.RowArrow()
            }
            .id('mine_import_btn')
            .width('100%')
            .height(56)
            .enabled(!this.isWorking)
            .onClick(() => {
              this.askImportSamples();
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
