import { StyleConstants } from '@ohos/base';
import { BillHomeView } from '@ohos/bill';
import { StatisticsView } from '@ohos/statistics';
import { ExchangeView } from '@ohos/exchange';
import { MineView } from '@ohos/mine';

@Entry
@Component
struct Index {
  @State currentIndex: number = 0;
  // 底部留出导航条高度（vp），非沉浸模式下为 0。
  @StorageLink('navBarHeight') navBarHeight: number = 0;
  // 顺序须与下方的 TabContent 一致。
  private tabIds: string[] = ['tab_bill', 'tab_statistics', 'tab_exchange', 'tab_mine'];

  private tabColor(index: number): string {
    return this.currentIndex === index ? StyleConstants.COLOR_BRAND : StyleConstants.COLOR_TEXT_SECONDARY;
  }

  @Builder
  TabBuilder(title: string, index: number, icon: Resource) {
    Column() {
      SymbolGlyph(icon)
        .fontSize(24)
        .fontColor([this.tabColor(index)])
      Text(title)
        .fontSize(StyleConstants.FONT_SMALL)
        .fontColor(this.tabColor(index))
        .margin({ top: 2 })
    }
    .id(this.tabIds[index])
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Column() {
      Tabs({ barPosition: BarPosition.End, index: this.currentIndex }) {
        TabContent() {
          BillHomeView()
        }
        .tabBar(this.TabBuilder('账单', 0, $r('sys.symbol.list_square_bill')))

        TabContent() {
          StatisticsView()
        }
        .tabBar(this.TabBuilder('统计', 1, $r('sys.symbol.data_proportion')))

        TabContent() {
          ExchangeView()
        }
        .tabBar(this.TabBuilder('汇率', 2, $r('sys.symbol.yuansign_arrow_2_circlepath')))

        TabContent() {
          MineView()
        }
        .tabBar(this.TabBuilder('我的', 3, $r('sys.symbol.person')))
      }
      .barMode(BarMode.Fixed)
      .barHeight(StyleConstants.TAB_BAR_HEIGHT)
      // onChange 在切换动画结束后触发，关闭动画可避免页签高亮滞后。
      .animationDuration(0)
      .onChange((index: number) => {
        this.currentIndex = index;
      })
    }
    .width('100%')
    .height('100%')
    .padding({ bottom: this.navBarHeight })
    .backgroundColor(StyleConstants.COLOR_CARD)
  }
}
