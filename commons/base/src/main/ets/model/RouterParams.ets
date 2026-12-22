
// 记账编辑页参数，billId 为 -1 表示新建
export class BillEditParams {
  billId: number = -1;
}

export class BillDetailParams {
  billId: number = -1;
}

export class ConvertResult {
  // 换算出的人民币金额文本，如 '12.50'
  cnyAmount: string = '';
  // 结果生成时间（毫秒），用作一次性标记，避免重复回填
  resultTime: number = 0;
}
