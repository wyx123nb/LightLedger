import { StyleConstants } from '../constants/StyleConstants';

@Component
export struct SegmentTabs {
  // 各分段的文字，创建后不再变化
  labels: string[] = [];
  // 选中项的下标，与父组件的状态双向同步
  @Link selectedIndex: number;
  // 只在选项变化时回调。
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
