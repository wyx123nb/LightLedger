import { BusinessError } from '@kit.BasicServicesKit';
import { BillEditParams, ConvertResult, Logger } from '@ohos/base';
import { BillEditView } from '@ohos/bill';

// 路由页负责接收换算结果，其他表单内容由 BillEditView 管理。
@Entry
@Component
struct BillEditPage {
  // 金额输入框的文本，由页面持有，与视图双向同步
  @State amountText: string = '';
  // 账单 id，-1 表示新建
  private billId: number = -1;
  // 最近一次填入的结果时间，0 表示尚未填入。
  private lastResultTime: number = 0;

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

  build() {
    Column() {
      BillEditView({ billId: this.billId, amountText: this.amountText })
    }
    .width('100%')
    .height('100%')
  }
}
