export class BillData {
  // 主键，-1 表示尚未保存
  id: number = -1;
  // 类型：0 支出，1 收入
  type: number = 0;
  // 金额，单位为分
  amount: number = 0;
  // 分类 id，见 CategoryModel
  categoryId: number = 1;
  note: string = '';
  // 账单日期，YYYY-MM-DD
  billDate: string = '';
  // 票据图片文件名，没有图片时为空串
  imagePath: string = '';
  // 创建时间，毫秒时间戳
  createTime: number = 0;
}
