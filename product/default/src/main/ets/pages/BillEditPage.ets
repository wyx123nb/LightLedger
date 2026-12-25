import { BusinessError } from '@kit.BasicServicesKit';
import { BillEditParams, CommonConfirmDialog, ConvertResult, Logger } from '@ohos/base';
import { BillEditView, EditGuard } from '@ohos/bill';

// 记账页接收换算结果，统一处理表单的退出确认。
@Entry
@Component
struct BillEditPage {
  // 金额输入框的文本，由页面持有，与视图双向同步
  @State amountText: string = '';
  // 账单 id，-1 表示新建
  private billId: number = -1;
  // 最近一次填入的结果时间，0 表示尚未填入。
  private lastResultTime: number = 0;
  private guard: EditGuard = new EditGuard();
  // 取消或点击弹窗外时保留表单。
  private leaveDialogController: CustomDialogController = new CustomDialogController({
    builder: CommonConfirmDialog({
      title: '提示',
      message: '当前内容尚未保存，确定要离开吗？',
      confirmText: '离开',
      onConfirm: (): void => {
        this.confirmLeave();
      }
    })
  });
  // 关闭动画期间仍可能收到第二次点击，一次确认只能退出一页。
  private leaveConfirmed: boolean = false;

  aboutToAppear(): void {
    // 返回时路由参数可能改变，账单 id 只在首次进入时读取。
    const params: BillEditParams | undefined =
      this.getUIContext().getRouter().getParams() as BillEditParams | undefined;
    if (params !== undefined && params !== null && typeof params.billId === 'number') {
      this.billId = params.billId;
    }
  }

  // 回到页面时只更新换算金额，保留其余表单字段。
  onPageShow(): void {
    let result: ConvertResult | undefined = undefined;
    try {
      result = this.getUIContext().getRouter().getParams() as ConvertResult | undefined;
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`读取外币换算结果失败：code=${e.code}，message=${e.message}`);
    }
    // 忽略首次进入和普通返回时的参数。
    if (result === undefined || result === null ||
      typeof result.cnyAmount !== 'string' || typeof result.resultTime !== 'number') {
      return;
    }
    // 切回前台会再次读取路由参数。按生成时间去重，避免覆盖用户手动改过的金额。
    if (result.resultTime === this.lastResultTime) {
      return;
    }
    this.lastResultTime = result.resultTime;
    this.amountText = result.cnyAmount;
  }

  // 返回 true 表示页面自行处理返回事件。键盘或弹窗会先处理系统返回。
  onBackPress(): boolean {
    const stay: boolean = this.interceptBack();
    Logger.info(`BillEditPage onBackPress：${stay ? '留在本页' : '离开本页'}`);
    return stay;
  }

  // 系统返回和标题栏返回共用此判断。保存中留在本页，未保存的改动需要确认。
  private interceptBack(): boolean {
    if (this.guard.isBusy()) {
      return true;
    }
    if (this.guard.isDirty()) {
      this.leaveConfirmed = false;
      this.leaveDialogController.open();
      return true;
    }
    return false;
  }

  private confirmLeave(): void {
    if (this.leaveConfirmed) {
      return;
    }
    this.leaveConfirmed = true;
    this.leave();
  }

  private onTitleBack(): void {
    if (!this.interceptBack()) {
      this.leave();
    }
  }

  // 退出时由视图清理没有保存的临时票据。
  private leave(): void {
    try {
      this.getUIContext().getRouter().back();
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`返回上一页失败：code=${e.code}，message=${e.message}`);
    }
  }

  build() {
    Column() {
      BillEditView({
        billId: this.billId,
        amountText: this.amountText,
        guard: this.guard,
        onBackRequest: (): void => {
          this.onTitleBack();
        }
      })
    }
    .width('100%')
    .height('100%')
  }
}
