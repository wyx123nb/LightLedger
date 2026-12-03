import { BillConstants, BillData, CategoryData, CategoryModel, MoneyUtil, StyleConstants } from '@ohos/base';

// bill 是普通成员，列表须按内容生成键，账单变化时重建这一行。
@Component
export struct BillListItem {
  bill: BillData = new BillData();
  // 搜索结果不按天分组，需在每行显示日期。
  showDate: boolean = false;
  onItemClick: (bill: BillData) => void = () => {};
  @StorageLink('hideAmount') hideAmount: boolean = false;
  private category: CategoryData = new CategoryData();

  aboutToAppear(): void {
    this.category = CategoryModel.findById(this.bill.categoryId);
  }

  private subText(): string {
    if (!this.showDate) {
      return this.bill.note;
    }
    return this.bill.note.length > 0 ? `${this.bill.billDate} · ${this.bill.note}` : this.bill.billDate;
  }

  build() {
    Row() {
      Text(this.category.icon)
        .fontSize(22)
        .textAlign(TextAlign.Center)
        .width(40)
        .height(40)
        .borderRadius(20)
        .backgroundColor(StyleConstants.COLOR_BRAND_LIGHT)
      // 给右侧金额留足空间，备注过长时截断。
      Column() {
        Text(this.category.name)
          .fontSize(StyleConstants.FONT_BODY)
          .fontColor(StyleConstants.COLOR_TEXT)
        if (this.subText().length > 0) {
          // 允许在单词中间截断，避免长串字母被整段省略。
          Text(this.subText())
            .fontSize(StyleConstants.FONT_SMALL)
            .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .wordBreak(WordBreak.BREAK_ALL)
            .margin({ top: 2 })
        }
      }
      .layoutWeight(1)
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 12, right: 12 })

      Text(MoneyUtil.mask(MoneyUtil.formatWithSign(this.bill.amount, this.bill.type), this.hideAmount))
        .fontSize(StyleConstants.FONT_BODY)
        .fontWeight(FontWeight.Medium)
        .fontColor(this.bill.type === BillConstants.TYPE_INCOME ?
          StyleConstants.COLOR_INCOME : StyleConstants.COLOR_EXPENSE)
    }
    .width('100%')
    .height(64)
    .padding({ left: StyleConstants.PAGE_PADDING, right: StyleConstants.PAGE_PADDING })
    .onClick(() => {
      this.onItemClick(this.bill);
    })
  }
}
