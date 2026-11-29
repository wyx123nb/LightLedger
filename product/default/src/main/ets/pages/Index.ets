import { BillHomeView } from '@ohos/bill';
import { StatisticsView } from '@ohos/statistics';
import { ExchangeView } from '@ohos/exchange';
import { MineView } from '@ohos/mine';

@Entry
@Component
struct Index {
  build() {
    Tabs({ barPosition: BarPosition.End }) {
      TabContent() {
        BillHomeView()
      }
      .tabBar('账单')

      TabContent() {
        StatisticsView()
      }
      .tabBar('统计')

      TabContent() {
        ExchangeView()
      }
      .tabBar('汇率')

      TabContent() {
        MineView()
      }
      .tabBar('我的')
    }
  }
}
