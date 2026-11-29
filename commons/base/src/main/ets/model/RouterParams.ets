// BillEditParams 用于记账，ConvertResult 用于返回换算结果。

// billId 为 -1 时新建账单
export class BillEditParams {
  billId: number = -1;
}

export class BillDetailParams {
  billId: number = -1;
}

export class ConvertResult {
  // 换算出的人民币金额文本，如 '12.50'
  cnyAmount: string = '';
  // 用毫秒时间戳识别已回填的结果
  resultTime: number = 0;
}
