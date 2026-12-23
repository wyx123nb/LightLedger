import { BillDetailParams } from '@ohos/base';
import { BillDetailView } from '@ohos/bill';

@Entry
@Component
struct BillDetailPage {
  private billId: number = -1;

  aboutToAppear(): void {
    // 只在首次进入时读取账单 id，返回时路由参数可能已变化。
    const params: BillDetailParams | undefined =
      this.getUIContext().getRouter().getParams() as BillDetailParams | undefined;
    if (params !== undefined && params !== null && typeof params.billId === 'number') {
      this.billId = params.billId;
    }
  }

  build() {
    Column() {
      BillDetailView({ billId: this.billId })
    }
    .width('100%')
    .height('100%')
  }
}
