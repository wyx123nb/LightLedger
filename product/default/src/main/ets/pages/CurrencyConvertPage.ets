import { CurrencyConvertView } from '@ohos/exchange';

@Entry
@Component
struct CurrencyConvertPage {
  build() {
    Column() {
      CurrencyConvertView()
    }
    .width('100%')
    .height('100%')
  }
}
