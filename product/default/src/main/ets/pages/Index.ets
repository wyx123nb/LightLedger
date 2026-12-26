import { StyleConstants } from '@ohos/base';
import { BillHomeView } from '@ohos/bill';
import { StatisticsView } from '@ohos/statistics';
import { ExchangeView } from '@ohos/exchange';
import { MineView } from '@ohos/mine';

// 应用主页：底部四个页签，分别承载四个功能模块的视图
@Entry
@Component
struct Index {
  @State currentIndex: number = 0;
  // 底部导航条高度（vp），由 EntryAbility 写入全局状态；未启用沉浸式窗口时为 0
  @StorageLink('navBarHeight') navBarHeight: number = 0;
  // 各页签的组件 id，下标与页签顺序一致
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
    // 底部留出系统导航条的高度。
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
      // 点击时关闭切换动画，让 onChange 及时更新页签高亮。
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
