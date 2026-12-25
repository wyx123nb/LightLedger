// 离开时用这六项与初始值比较。编辑已有账单时以读取后的内容为准。
export class EditSnapshot {
  amountText: string = '';
  // 账单类型：0 支出，1 收入
  type: number = 0;
  categoryId: number = 1;
  // 账单日期 'YYYY-MM-DD'
  billDate: string = '';
  note: string = '';
  // 票据图片的文件名，空字符串表示没有票据
  imageName: string = '';

  // 保留空格和金额的输入格式，逐项比较原值。
  sameAs(other: EditSnapshot): boolean {
    return this.amountText === other.amountText &&
      this.type === other.type &&
      this.categoryId === other.categoryId &&
      this.billDate === other.billDate &&
      this.note === other.note &&
      this.imageName === other.imageName;
  }
}
