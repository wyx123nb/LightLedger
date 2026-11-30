import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { BillConstants } from '../../constants/BillConstants';
import { CommonConstants } from '../../constants/CommonConstants';
import { BillData } from '../../model/BillData';
import { CategoryModel } from '../../model/CategoryModel';
import { Logger } from '../../utils/Logger';
import { Rdb } from '../Rdb';

// 写入失败返回 -1。查询失败与无匹配记录使用相同的返回值，具体原因见日志。
export class BillTable {
  private static rdb: Rdb = new Rdb(CommonConstants.BILL_TABLE.tableName, CommonConstants.BILL_TABLE.sqlCreate,
    CommonConstants.BILL_TABLE.columns);

  // 应用启动时初始化，重复调用会复用已打开的数据库。
  static async init(context: common.Context): Promise<void> {
    await BillTable.rdb.getRdbStore(context);
  }

  // 返回新账单的 id，不回写传入的对象。
  static async insertData(bill: BillData): Promise<number> {
    return BillTable.rdb.insertData(BillTable.generateBucket(bill));
  }

  // 返回插入条数，空列表返回 0。
  static async batchInsert(bills: BillData[]): Promise<number> {
    if (bills.length === 0) {
      return 0;
    }
    const buckets: Array<relationalStore.ValuesBucket> = [];
    for (let i = 0; i < bills.length; i++) {
      buckets.push(BillTable.generateBucket(bills[i]));
    }
    return BillTable.rdb.batchInsertData(buckets);
  }

  // 按 id 更新，返回受影响的行数。0 表示账单不存在。
  static async updateData(bill: BillData): Promise<number> {
    const predicates: relationalStore.RdbPredicates = BillTable.newPredicates();
    predicates.equalTo('id', bill.id);
    return BillTable.rdb.updateData(predicates, BillTable.generateBucket(bill));
  }

  // 返回删除行数，0 表示账单不存在。
  static async deleteData(id: number): Promise<number> {
    const predicates: relationalStore.RdbPredicates = BillTable.newPredicates();
    predicates.equalTo('id', id);
    return BillTable.rdb.deleteData(predicates);
  }

  static async deleteAll(): Promise<number> {
    return BillTable.rdb.deleteData(BillTable.newPredicates());
  }

  // 按 id 查询，查不到返回 null
  static async queryById(id: number): Promise<BillData | null> {
    const predicates: relationalStore.RdbPredicates = BillTable.newPredicates();
    predicates.equalTo('id', id);
    const bills: BillData[] = await BillTable.queryList(predicates);
    return bills.length > 0 ? bills[0] : null;
  }

  // 按 YYYY-MM 查询，日期倒序，同一天内 id 较大的排在前面。
  static async queryByMonth(yearMonth: string): Promise<BillData[]> {
    const predicates: relationalStore.RdbPredicates = BillTable.newPredicates();
    predicates.like('billDate', yearMonth + '-%').orderByDesc('billDate').orderByDesc('id');
    return BillTable.queryList(predicates);
  }

  // 按备注或分类名搜索，TYPE_ALL 包含收支两类。最多返回最近 SEARCH_LIMIT 条。
  // 空关键字跳过文本筛选，只有通配符时则返回空列表。
  static async search(keyword: string, type: number): Promise<BillData[]> {
    // 移除 LIKE 通配符，避免 % 和 _ 扩大匹配范围。
    const kw: string = keyword.split('%').join('').split('_').join('');
    if (keyword.length > 0 && kw.length === 0) {
      return [];
    }
    const predicates: relationalStore.RdbPredicates = BillTable.newPredicates();
    if (kw.length > 0) {
      // 将“备注匹配或分类匹配”括起来，再按收支类型筛选。
      const categoryIds: number[] = CategoryModel.findIdsByName(kw);
      predicates.beginWrap().contains('note', kw);
      if (categoryIds.length > 0) {
        predicates.or().in('categoryId', categoryIds);
      }
      predicates.endWrap();
    }
    if (type >= 0) {
      predicates.equalTo('type', type);
    }
    predicates.orderByDesc('billDate').orderByDesc('id').limitAs(BillConstants.SEARCH_LIMIT);
    return BillTable.queryList(predicates);
  }

  // 查询失败也返回 0。
  static async count(): Promise<number> {
    const rs: relationalStore.ResultSet | null = await BillTable.rdb.query(BillTable.newPredicates());
    if (rs === null) {
      return 0;
    }
    let total: number = 0;
    try {
      total = rs.rowCount;
    } catch (err) {
      BillTable.logReadFailure(err as BusinessError);
    } finally {
      BillTable.closeResultSet(rs);
    }
    return total;
  }

  private static newPredicates(): relationalStore.RdbPredicates {
    return new relationalStore.RdbPredicates(CommonConstants.BILL_TABLE.tableName);
  }

  // 读取任一行失败时丢弃整批结果，避免返回不完整的账单。
  private static async queryList(predicates: relationalStore.RdbPredicates): Promise<BillData[]> {
    const rs: relationalStore.ResultSet | null = await BillTable.rdb.query(predicates);
    if (rs === null) {
      return [];
    }
    let bills: BillData[] = [];
    try {
      while (rs.goToNextRow()) {
        bills.push(BillTable.rowToBill(rs));
      }
    } catch (err) {
      BillTable.logReadFailure(err as BusinessError);
      bills = [];
    } finally {
      BillTable.closeResultSet(rs);
    }
    return bills;
  }

  // id 由数据库自增，写入时省略。
  private static generateBucket(bill: BillData): relationalStore.ValuesBucket {
    const bucket: relationalStore.ValuesBucket = {
      'type': bill.type,
      'amount': bill.amount,
      'categoryId': bill.categoryId,
      'note': bill.note,
      'billDate': bill.billDate,
      'imagePath': bill.imagePath,
      'createTime': bill.createTime
    };
    return bucket;
  }

  /**
   * 结果集的当前行 -> 账单对象
   *
   * @throws { BusinessError } 读取某一列失败时抛出，由调用方统一捕获
   */
  private static rowToBill(rs: relationalStore.ResultSet): BillData {
    const bill: BillData = new BillData();
    bill.id = rs.getLong(rs.getColumnIndex('id'));
    bill.type = rs.getLong(rs.getColumnIndex('type'));
    bill.amount = rs.getLong(rs.getColumnIndex('amount'));
    bill.categoryId = rs.getLong(rs.getColumnIndex('categoryId'));
    bill.note = rs.getString(rs.getColumnIndex('note'));
    bill.billDate = rs.getString(rs.getColumnIndex('billDate'));
    bill.imagePath = rs.getString(rs.getColumnIndex('imagePath'));
    bill.createTime = rs.getLong(rs.getColumnIndex('createTime'));
    return bill;
  }

  private static closeResultSet(rs: relationalStore.ResultSet): void {
    try {
      rs.close();
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.warn(`关闭结果集失败：code=${e.code}，message=${e.message}`);
    }
  }

  private static logReadFailure(err: BusinessError): void {
    Logger.error(`读取账单失败：code=${err.code}，message=${err.message}`);
  }
}
