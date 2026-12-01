import { BillDetailParams } from '@ohos/base';
import { BillDetailView } from '@ohos/bill';

@Entry
@Component
struct BillDetailPage {
  private billId: number = -1;

  aboutToAppear(): void {
    // 从其他页面返回时路由参数可能改变，进入详情页时先保存账单 id。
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
