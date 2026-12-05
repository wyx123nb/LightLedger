import { BusinessError } from '@kit.BasicServicesKit';
import { BillEditParams, CommonConfirmDialog, ConvertResult, Logger } from '@ohos/base';
import { BillEditView, EditGuard } from '@ohos/bill';

@Entry
@Component
struct BillEditPage {
  @State amountText: string = '';
  // -1 表示新建账单。
  private billId: number = -1;
  private lastResultTime: number = 0;
  private guard: EditGuard = new EditGuard();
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
  // 弹窗关闭动画期间仍可能收到点击，同一次确认只能返回一页。
  private leaveConfirmed: boolean = false;

  aboutToAppear(): void {
    // 换算页返回时可能覆盖路由参数，首次进入时先保存账单 id。
    const params: BillEditParams | undefined =
      this.getUIContext().getRouter().getParams() as BillEditParams | undefined;
    if (params !== undefined && params !== null && typeof params.billId === 'number') {
      this.billId = params.billId;
    }
  }

  onPageShow(): void {
    let result: ConvertResult | undefined = undefined;
    try {
      result = this.getUIContext().getRouter().getParams() as ConvertResult | undefined;
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`读取外币换算结果失败：code=${e.code}，message=${e.message}`);
    }
    // 首次显示或普通返回时，路由参数可能是账单参数或空值。
    if (result === undefined || result === null ||
      typeof result.cnyAmount !== 'string' || typeof result.resultTime !== 'number') {
      return;
    }
    // 回到前台时可能再次读到同一结果，按时间戳去重，避免覆盖用户手动修改的金额。
    if (result.resultTime === this.lastResultTime) {
      return;
    }
    this.lastResultTime = result.resultTime;
    this.amountText = result.cnyAmount;
  }

  onBackPress(): boolean {
    const stay: boolean = this.interceptBack();
    Logger.info(`BillEditPage onBackPress：${stay ? '留在本页' : '离开本页'}`);
    return stay;
  }

  // 系统返回键和标题栏共用此判断。保存中直接拦截，有未保存的改动时先弹窗确认。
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

  // 未保存的临时票据由表单负责清理。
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
