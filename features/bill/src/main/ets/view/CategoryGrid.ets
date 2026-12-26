import { CategoryData, CategoryModel, StyleConstants, TapGuard } from '@ohos/base';

@Component
export struct CategoryGrid {
  // 记账页提供收支类型，选中的分类 id 写回记账页。
  @Consume billType: number;
  @Consume categoryId: number;

  build() {
    Grid() {
      // 分类表是固定的，用分类 id 作键即可
      ForEach(CategoryModel.listByType(this.billType), (item: CategoryData) => {
        GridItem() {
          Column() {
            Text(item.icon)
              .fontSize(24)
              .textAlign(TextAlign.Center)
              .width(48)
              .height(48)
              .borderRadius(24)
              .borderWidth(2)
              .borderColor(this.categoryId === item.id ? StyleConstants.COLOR_BRAND : Color.Transparent)
              .backgroundColor(this.categoryId === item.id ?
                StyleConstants.COLOR_BRAND_LIGHT : StyleConstants.COLOR_BG)
            Text(item.name)
              .fontSize(StyleConstants.FONT_SMALL)
              .fontColor(this.categoryId === item.id ? StyleConstants.COLOR_BRAND : StyleConstants.COLOR_TEXT)
              .margin({ top: 4 })
          }
          .width('100%')
        }
        .id(`edit_category_${item.id}`)
        .onClick(() => {
          // 忽略从换算页填入按钮落到分类网格的第二次点击。
          if (TapGuard.isBlocked()) {
            return;
          }
          this.categoryId = item.id;
        })
      }, (item: CategoryData) => item.id.toString())
    }
    .columnsTemplate('1fr 1fr 1fr 1fr')
    .rowsGap(8)
    .width('100%')
  }
}
