import { BusinessError } from '@kit.BasicServicesKit';
import { BillEditParams, ConvertResult, Logger } from '@ohos/base';
import { BillEditView } from '@ohos/bill';

@Entry
@Component
struct BillEditPage {
  @State amountText: string = '';
  // -1 表示新建账单。
  private billId: number = -1;
  private lastResultTime: number = 0;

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

  build() {
    Column() {
      BillEditView({ billId: this.billId, amountText: this.amountText })
    }
    .width('100%')
    .height('100%')
  }
}
