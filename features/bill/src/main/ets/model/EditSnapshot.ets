// 新建时以默认值为准，编辑时以加载完成后的表单为准。
export class EditSnapshot {
  amountText: string = '';
  // 0 表示支出，1 表示收入。
  type: number = 0;
  categoryId: number = 1;
  // 日期格式为 YYYY-MM-DD。
  billDate: string = '';
  note: string = '';
  // 空字符串表示没有票据。
  imageName: string = '';

  // 按输入原文比较，保留空格和金额格式的差异。
  sameAs(other: EditSnapshot): boolean {
    return this.amountText === other.amountText &&
      this.type === other.type &&
      this.categoryId === other.categoryId &&
      this.billDate === other.billDate &&
      this.note === other.note &&
      this.imageName === other.imageName;
  }
}
