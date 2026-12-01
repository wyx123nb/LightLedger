import { BillEditParams } from '@ohos/base';
import { BillEditView } from '@ohos/bill';

@Entry
@Component
struct BillEditPage {
  @State amountText: string = '';
  // -1 表示新建账单。
  private billId: number = -1;

  aboutToAppear(): void {
    // 从其他页面返回时路由参数可能改变，进入时先保存账单 id。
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
