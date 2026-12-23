import { EmptyView, Logger, StyleConstants, TitleBar } from '@ohos/base';

@Component
export struct ExchangeView {
  aboutToAppear(): void {
    Logger.info('ExchangeView aboutToAppear');
  }

  build() {
    Column() {
      TitleBar({ title: '汇率', showBack: false })
      Column() {
        EmptyView()
      }
      .layoutWeight(1)
      .justifyContent(FlexAlign.Center)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
