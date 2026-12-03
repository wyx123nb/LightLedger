import { BillSearchView } from '@ohos/bill';

@Entry
@Component
struct SearchPage {
  build() {
    Column() {
      BillSearchView()
    }
    .width('100%')
    .height('100%')
  }
}
