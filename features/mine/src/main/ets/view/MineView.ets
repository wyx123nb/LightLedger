import { EmptyView, Logger, StyleConstants, TitleBar } from '@ohos/base';

@Component
export struct MineView {
  aboutToAppear(): void {
    Logger.info('MineView aboutToAppear');
  }

  build() {
    Column() {
      TitleBar({ title: '我的', showBack: false })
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
