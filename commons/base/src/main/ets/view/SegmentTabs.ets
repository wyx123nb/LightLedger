import { StyleConstants } from '../constants/StyleConstants';

@Component
export struct SegmentTabs {
  // 选项文字在组件创建后保持不变。
  labels: string[] = [];
  @Link selectedIndex: number;
  // 重复点击已选项时不触发回调。
  onSelect: (index: number) => void = () => {};

  build() {
    Row() {
      ForEach(this.labels, (label: string, index: number) => {
        Text(label)
          .id(`segment_${index}`)
          .fontSize(StyleConstants.FONT_BODY)
          .fontColor(this.selectedIndex === index ? Color.White : StyleConstants.COLOR_BRAND)
          .textAlign(TextAlign.Center)
          .layoutWeight(1)
          .height('100%')
          .borderRadius(16)
          .backgroundColor(this.selectedIndex === index ? StyleConstants.COLOR_BRAND : Color.Transparent)
          .onClick(() => {
            if (this.selectedIndex !== index) {
              this.selectedIndex = index;
              this.onSelect(index);
            }
          })
      }, (label: string, index: number) => `${index}_${label}`)
    }
    .width('100%')
    .height(36)
    .padding(2)
    .borderRadius(18)
    .backgroundColor(StyleConstants.COLOR_BRAND_LIGHT)
  }
}
