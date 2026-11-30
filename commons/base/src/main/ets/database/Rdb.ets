import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { CommonConstants } from '../constants/CommonConstants';
import { Logger } from '../utils/Logger';

// 每个实例对应一张表。
// 数据库未就绪或操作失败时记录日志，写操作返回 -1，查询返回 null。
export class Rdb {
  private static readonly FAILED: number = -1;
  private rdbStore: relationalStore.RdbStore | null = null;
  private tableName: string;
  private sqlCreateTable: string;
  private columns: Array<string>;

  constructor(tableName: string, sqlCreateTable: string, columns: Array<string>) {
    this.tableName = tableName;
    this.sqlCreateTable = sqlCreateTable;
    this.columns = columns;
  }

  // 首次打开时建表，后续调用复用已打开的数据库。
  async getRdbStore(context: common.Context): Promise<void> {
    if (this.rdbStore !== null) {
      return;
    }
    try {
      // 各模块通过应用上下文访问同一份数据库。
      const appContext: common.Context = context.getApplicationContext();
      const store: relationalStore.RdbStore =
        await relationalStore.getRdbStore(appContext, CommonConstants.STORE_CONFIG);
      await store.executeSql(this.sqlCreateTable);
      this.rdbStore = store;
      Logger.info(`数据库已就绪：${CommonConstants.STORE_CONFIG.name}，表 ${this.tableName}，` +
        `databaseDir=${appContext.databaseDir}`);
    } catch (err) {
      this.logFailure('getRdbStore', err as BusinessError);
    }
  }

  isReady(): boolean {
    return this.rdbStore !== null;
  }

  // 成功时返回新增行的 id。
  async insertData(data: relationalStore.ValuesBucket): Promise<number> {
    const store: relationalStore.RdbStore | null = this.readyStore('insertData');
    if (store === null) {
      return Rdb.FAILED;
    }
    try {
      return await store.insert(this.tableName, data);
    } catch (err) {
      this.logFailure('insertData', err as BusinessError);
      return Rdb.FAILED;
    }
  }

  // 返回实际插入的行数。
  async batchInsertData(list: Array<relationalStore.ValuesBucket>): Promise<number> {
    const store: relationalStore.RdbStore | null = this.readyStore('batchInsertData');
    if (store === null) {
      return Rdb.FAILED;
    }
    try {
      return await store.batchInsert(this.tableName, list);
    } catch (err) {
      this.logFailure('batchInsertData', err as BusinessError);
      return Rdb.FAILED;
    }
  }

  // 返回更新行数，0 表示没有匹配的行。
  async updateData(predicates: relationalStore.RdbPredicates, data: relationalStore.ValuesBucket): Promise<number> {
    const store: relationalStore.RdbStore | null = this.readyStore('updateData');
    if (store === null) {
      return Rdb.FAILED;
    }
    try {
      return await store.update(data, predicates);
    } catch (err) {
      this.logFailure('updateData', err as BusinessError);
      return Rdb.FAILED;
    }
  }

  // 返回删除行数，0 表示没有匹配的行。
  async deleteData(predicates: relationalStore.RdbPredicates): Promise<number> {
    const store: relationalStore.RdbStore | null = this.readyStore('deleteData');
    if (store === null) {
      return Rdb.FAILED;
    }
    try {
      return await store.delete(predicates);
    } catch (err) {
      this.logFailure('deleteData', err as BusinessError);
      return Rdb.FAILED;
    }
  }

  // 查询全部列。调用方负责关闭返回的结果集。
  async query(predicates: relationalStore.RdbPredicates): Promise<relationalStore.ResultSet | null> {
    const store: relationalStore.RdbStore | null = this.readyStore('query');
    if (store === null) {
      return null;
    }
    try {
      return await store.query(predicates, this.columns);
    } catch (err) {
      this.logFailure('query', err as BusinessError);
      return null;
    }
  }

  private readyStore(action: string): relationalStore.RdbStore | null {
    if (this.rdbStore === null) {
      Logger.warn(`数据库未就绪，${action} 未执行（表 ${this.tableName}）`);
    }
    return this.rdbStore;
  }

  private logFailure(action: string, err: BusinessError): void {
    Logger.error(`${action} 失败（表 ${this.tableName}）：code=${err.code}，message=${err.message}`);
  }
}
