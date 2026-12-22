import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { BillConstants } from '../../constants/BillConstants';
import { CommonConstants } from '../../constants/CommonConstants';
import { BillData } from '../../model/BillData';
import { CategoryModel } from '../../model/CategoryModel';
import { Logger } from '../../utils/Logger';
import { Rdb } from '../Rdb';

// 数据库操作失败时按方法返回 -1、null、空列表或 0，失败原因见日志。
export class BillTable {
  private static rdb: Rdb = new Rdb(CommonConstants.BILL_TABLE.tableName, CommonConstants.BILL_TABLE.sqlCreate,
    CommonConstants.BILL_TABLE.columns);

  // 应用启动时初始化，可重复调用。
  static async init(context: common.Context): Promise<void> {
    await BillTable.rdb.getRdbStore(context);
  }

  // 新增账单，返回新账单的 id；失败返回 -1。不会改动传入的对象
  static async insertData(bill: BillData): Promise<number> {
    return BillTable.rdb.insertData(BillTable.generateBucket(bill));
  }

  // 批量新增，返回新增的条数；失败返回 -1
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

  // 按 bill.id 修改账单，返回受影响的行数（1 为成功，0 表示没有这条账单）；失败返回 -1
  static async updateData(bill: BillData): Promise<number> {
    const predicates: relationalStore.RdbPredicates = BillTable.newPredicates();
    predicates.equalTo('id', bill.id);
    return BillTable.rdb.updateData(predicates, BillTable.generateBucket(bill));
  }

  // 按 id 删除账单，返回删除的行数（0 表示没有这条账单）；失败返回 -1
  static async deleteData(id: number): Promise<number> {
    const predicates: relationalStore.RdbPredicates = BillTable.newPredicates();
    predicates.equalTo('id', id);
    return BillTable.rdb.deleteData(predicates);
  }

  // 删除全部账单，返回删除的行数；失败返回 -1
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

  // 查询某个月（'YYYY-MM'）的账单：日期新的在前，同一天内后记的在前
  static async queryByMonth(yearMonth: string): Promise<BillData[]> {
    const predicates: relationalStore.RdbPredicates = BillTable.newPredicates();
    predicates.like('billDate', yearMonth + '-%').orderByDesc('billDate').orderByDesc('id');
    return BillTable.queryList(predicates);
  }

  // 搜索账单：备注包含关键字，或分类名称包含关键字；type 为 0、1 时只看该类型，TYPE_ALL 不限类型。
  // 关键字为空时不按关键字筛选；关键字里的 % 和 _ 会被忽略。排序与 queryByMonth 相同，最多返回 SEARCH_LIMIT 条
  static async search(keyword: string, type: number): Promise<BillData[]> {
    // 去掉模糊匹配通配符，避免扩大搜索范围。
    const kw: string = keyword.split('%').join('').split('_').join('');
    if (keyword.length > 0 && kw.length === 0) {
      // 仅含通配符时不查询，避免匹配所有账单。
      return [];
    }
    const predicates: relationalStore.RdbPredicates = BillTable.newPredicates();
    if (kw.length > 0) {
      // “备注或分类匹配”用括号包成一个整体，再与后面的类型条件相与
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

  // 执行查询并把结果集转换成账单列表；读取失败时返回空列表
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

  // 账单对象 -> 一行数据。不含 id：id 由数据库自增生成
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

  // 关闭结果集；关闭失败只记录日志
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
