import { BillEditParams } from '@ohos/base';
import { BillEditView } from '@ohos/bill';

@Entry
@Component
struct BillEditPage {
  // 金额输入框的文本，由页面持有，与视图双向同步
  @State amountText: string = '';
  // 账单 id，-1 表示新建
  private billId: number = -1;

  aboutToAppear(): void {
    // 只在首次进入时读取路由参数，页面返回时参数可能被替换或清空。
    const params: BillEditParams | undefined =
      this.getUIContext().getRouter().getParams() as BillEditParams | undefined;
    if (params !== undefined && params !== null && typeof params.billId === 'number') {
      this.billId = params.billId;
    }
  }

  build() {
    Column() {
      BillEditView({ billId: this.billId, amountText: this.amountText })
    }
    .width('100%')
    .height('100%')
  }
}
