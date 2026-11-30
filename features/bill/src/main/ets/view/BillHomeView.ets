import { EmptyView, Logger, StyleConstants, TitleBar } from '@ohos/base';

@Component
export struct BillHomeView {
  aboutToAppear(): void {
    Logger.info('BillHomeView aboutToAppear');
  }

  build() {
    Column() {
      TitleBar({ title: '账单', showBack: false })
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
