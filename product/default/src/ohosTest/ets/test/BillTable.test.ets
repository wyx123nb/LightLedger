import { relationalStore } from '@kit.ArkData';
import { common } from '@kit.AbilityKit';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { afterAll, beforeAll, beforeEach, describe, expect, it } from '@ohos/hypium';
import { BillConstants, BillData, BillTable, CommonConstants, Rdb, TableConfig } from '@ohos/base';

// 测试账单的标记：备注以 uitest_ 开头，日期在 2098-12-31 ~ 2099-02-01 之间，不会与真实账单混淆
const NOTE_PREFIX: string = 'uitest_';
const FIRST_TEST_DATE: string = '2098-12-31';
const LAST_TEST_DATE: string = '2099-02-01';
// 测试账单统一使用的创建时间（2099-01-01 的毫秒时间戳）
const TEST_CREATE_TIME: number = 4070908800000;
// 没有备注的测试行带不上备注标记，它们的日期都在这个月份里，创建时间都是 TEST_CREATE_TIME
const UNMARKED_ROW_MONTH: string = '2099-01';
const TABLE: TableConfig = CommonConstants.BILL_TABLE;

// 测试框架提供的应用上下文，交给 BillTable.init 使用
function appContext(): common.Context {
  return abilityDelegatorRegistry.getAbilityDelegator().getAppContext();
}

// 直接访问数据库，独立检查表结构和清理测试数据。数据库异常交由测试框架报告。

// relationalStore 不接受 getAppContext() 返回的对象（报 Illegal context），
// 要像数据层那样再取一次应用级上下文，打开的才是应用运行时使用的同一个数据库文件
const openStore = async (): Promise<relationalStore.RdbStore> => {
  return relationalStore.getRdbStore(appContext().getApplicationContext(), CommonConstants.STORE_CONFIG);
};

// 按备注前缀和日期范围清理带标记的测试账单。
const removeTestRows = async (): Promise<void> => {
  const store: relationalStore.RdbStore = await openStore();
  const marked: relationalStore.RdbPredicates = new relationalStore.RdbPredicates(TABLE.tableName);
  // GLOB 区分大小写，且其中的下划线不是通配符
  marked.glob('note', NOTE_PREFIX + '*').between('billDate', FIRST_TEST_DATE, LAST_TEST_DATE);
  await store.delete(marked);
  // 无备注的测试行须同时匹配创建时间和测试日期，避免误删其他账单。
  const unmarked: relationalStore.RdbPredicates = new relationalStore.RdbPredicates(TABLE.tableName);
  unmarked.equalTo('createTime', TEST_CREATE_TIME).like('billDate', UNMARKED_ROW_MONTH + '-%');
  await store.delete(unmarked);
};

// 无备注的测试行在用例结束时按 id 单独删除。
const removeRow = async (id: number): Promise<void> => {
  const store: relationalStore.RdbStore = await openStore();
  const predicates: relationalStore.RdbPredicates = new relationalStore.RdbPredicates(TABLE.tableName);
  predicates.equalTo('id', id);
  await store.delete(predicates);
};

// 直接写入一行，返回行 id；数据库拒绝写入时返回 -1
const rawInsert = async (note: string | null, imagePath: string | null): Promise<number> => {
  const store: relationalStore.RdbStore = await openStore();
  const bucket: relationalStore.ValuesBucket = {
    'type': BillConstants.TYPE_EXPENSE,
    'amount': 100,
    'categoryId': 1,
    'note': note,
    'billDate': '2099-01-10',
    'imagePath': imagePath,
    'createTime': TEST_CREATE_TIME
  };
  try {
    return await store.insert(TABLE.tableName, bucket);
  } catch (err) {
    return -1;
  }
};

// 生成一条测试账单：12.50 元的支出，分类为“其他”，备注为 uitest_ 加上给定标签
function newBill(tag: string, billDate: string): BillData {
  const bill: BillData = new BillData();
  bill.type = BillConstants.TYPE_EXPENSE;
  bill.amount = 1250;
  bill.categoryId = 12;
  bill.note = NOTE_PREFIX + tag;
  bill.billDate = billDate;
  bill.createTime = TEST_CREATE_TIME;
  return bill;
}

// 生成一条指定类型和分类的测试账单
function newTypedBill(tag: string, billDate: string, type: number, categoryId: number): BillData {
  const bill: BillData = newBill(tag, billDate);
  bill.type = type;
  bill.categoryId = categoryId;
  return bill;
}

// 按 id 查询，查不到时当前用例失败
async function findBill(id: number): Promise<BillData> {
  const bill: BillData | null = await BillTable.queryById(id);
  expect(bill).not().assertNull();
  return bill as BillData;
}

// 把账单写成一行文本（不含 id），便于整体比较各个字段
function fieldsOf(bill: BillData): string {
  return [bill.type.toString(), bill.amount.toString(), bill.categoryId.toString(), bill.note, bill.billDate,
    bill.imagePath, bill.createTime.toString()].join('|');
}

// 此处的条件应与清理带标记账单时一致。
function isTestRow(bill: BillData): boolean {
  return bill.note.startsWith(NOTE_PREFIX) && bill.billDate >= FIRST_TEST_DATE && bill.billDate <= LAST_TEST_DATE;
}

// 只保留本测试创建的账单，并写成 "标签,标签" 的形式，便于同时断言内容与顺序；
// 模拟器上已有的其他账单会被忽略，测试结果不受它们影响
function tagsOf(list: BillData[]): string {
  return list.filter((bill: BillData) => isTestRow(bill))
    .map((bill: BillData) => bill.note.substring(NOTE_PREFIX.length))
    .join(',');
}

export default function billTableTest() {
  describe('BillTableTest', () => {
    beforeAll(async () => {
      await BillTable.init(appContext());
    });

    // 每个用例都从没有测试账单的状态开始。
    // 断言失败时 hypium 不会执行该用例的 afterEach，所以清理放在 beforeEach 和 afterAll
    beforeEach(async () => {
      await removeTestRows();
    });

    afterAll(async () => {
      await removeTestRows();
    });

    it('billLifecycle_insertQueryUpdateSearchDelete', 0, async () => {
      const id: number = await BillTable.insertData(newBill('lifecycle lunch', '2099-01-08'));
      expect(id).assertLarger(0);
      const saved: BillData = await findBill(id);
      expect(saved.id).assertEqual(id);
      expect(fieldsOf(saved)).assertEqual('0|1250|12|uitest_lifecycle lunch|2099-01-08||4070908800000');
      saved.amount = 2000;
      saved.note = NOTE_PREFIX + 'lifecycle dinner';
      expect(await BillTable.updateData(saved)).assertEqual(1);
      const monthBills: BillData[] = await BillTable.queryByMonth('2099-01');
      expect(tagsOf(monthBills)).assertEqual('lifecycle dinner');
      expect(monthBills[0].amount).assertEqual(2000);
      expect(tagsOf(await BillTable.search('dinner', BillConstants.TYPE_ALL))).assertEqual('lifecycle dinner');
      expect(tagsOf(await BillTable.search('lunch', BillConstants.TYPE_ALL))).assertEqual('');
      expect(await BillTable.deleteData(id)).assertEqual(1);
      expect(await BillTable.queryById(id)).assertNull();
      expect(tagsOf(await BillTable.queryByMonth('2099-01'))).assertEqual('');
    });

    it('init_calledAgain_keepsExistingData', 0, async () => {
      const id: number = await BillTable.insertData(newBill('before second init', '2099-01-17'));
      await BillTable.init(appContext());
      expect((await findBill(id)).note).assertEqual('uitest_before second init');
    });

    it('insertData_thenQueryById_returnsEveryField', 0, async () => {
      const bill: BillData = new BillData();
      bill.type = BillConstants.TYPE_INCOME;
      // 金额上限超出 32 位整数范围，确认读写不丢精度
      bill.amount = BillConstants.MAX_AMOUNT_FEN;
      bill.categoryId = 101;
      bill.note = NOTE_PREFIX + '工资 salary';
      bill.billDate = '2099-01-05';
      bill.imagePath = 'receipt_4070908800000.jpg';
      bill.createTime = 4070908800123;
      const id: number = await BillTable.insertData(bill);
      const saved: BillData = await findBill(id);
      expect(saved.id).assertEqual(id);
      expect(fieldsOf(saved))
        .assertEqual('1|9999999999|101|uitest_工资 salary|2099-01-05|receipt_4070908800000.jpg|4070908800123');
      // 传入的对象不会被改动，id 通过返回值取得
      expect(bill.id).assertEqual(-1);
    });

    it('insertData_assignsIncreasingIds', 0, async () => {
      const first: number = await BillTable.insertData(newBill('first', '2099-01-02'));
      const second: number = await BillTable.insertData(newBill('second', '2099-01-02'));
      expect(first).assertLarger(0);
      expect(second).assertLarger(first);
    });

    it('insertData_withoutNoteAndImage_readsBackEmptyStrings', 0, async () => {
      const bill: BillData = newBill('', '2099-01-09');
      bill.note = '';
      const id: number = await BillTable.insertData(bill);
      try {
        const saved: BillData = await findBill(id);
        expect(saved.note).assertEqual('');
        expect(saved.imagePath).assertEqual('');
      } finally {
        await removeRow(id);
      }
    });

    it('insertData_rowRejectedByDatabase_returnsMinusOne', 0, async () => {
      const bill: BillData = newBill('rejected', '2099-01-12');
      // NaN 写入数据库时会变成 NULL，违反 amount 列的 NOT NULL 约束
      bill.amount = NaN;
      expect(await BillTable.insertData(bill)).assertEqual(-1);
      expect(tagsOf(await BillTable.queryByMonth('2099-01'))).assertEqual('');
    });

    it('schema_omittedNoteAndImagePath_defaultToEmptyString', 0, async () => {
      // 直接写入一行且不提供 note、imagePath 两列，由建表语句中的 DEFAULT '' 补上
      const store: relationalStore.RdbStore = await openStore();
      const bucket: relationalStore.ValuesBucket = {
        'type': BillConstants.TYPE_EXPENSE,
        'amount': 100,
        'categoryId': 1,
        'billDate': '2099-01-10',
        'createTime': TEST_CREATE_TIME
      };
      const id: number = await store.insert(TABLE.tableName, bucket);
      try {
        const saved: BillData = await findBill(id);
        expect(saved.note).assertEqual('');
        expect(saved.imagePath).assertEqual('');
      } finally {
        await removeRow(id);
      }
    });

    it('schema_nullNoteOrImagePath_isRejected', 0, async () => {
      const nullNoteId: number = await rawInsert(null, '');
      const nullImageId: number = await rawInsert(NOTE_PREFIX + 'null image', null);
      // 万一写入成功，先删掉没有备注的那一行，再断言
      await removeRow(nullNoteId);
      expect(nullNoteId).assertEqual(-1);
      expect(nullImageId).assertEqual(-1);
    });

    it('queryById_unknownId_returnsNull', 0, async () => {
      expect(await BillTable.queryById(-1)).assertNull();
      // 已删除账单的 id 同样查不到
      const id: number = await BillTable.insertData(newBill('gone', '2099-01-03'));
      await BillTable.deleteData(id);
      expect(await BillTable.queryById(id)).assertNull();
    });

    it('updateData_changesOnlyTheGivenBill', 0, async () => {
      const targetId: number = await BillTable.insertData(newBill('target', '2099-01-06'));
      const otherId: number = await BillTable.insertData(newBill('other', '2099-01-06'));
      const edited: BillData = new BillData();
      edited.id = targetId;
      edited.type = BillConstants.TYPE_INCOME;
      edited.amount = 300000;
      edited.categoryId = 102;
      edited.note = NOTE_PREFIX + 'target edited';
      edited.billDate = '2099-01-07';
      edited.imagePath = 'receipt_1.png';
      edited.createTime = TEST_CREATE_TIME + 1;
      expect(await BillTable.updateData(edited)).assertEqual(1);
      expect(fieldsOf(await findBill(targetId)))
        .assertEqual('1|300000|102|uitest_target edited|2099-01-07|receipt_1.png|4070908800001');
      expect(fieldsOf(await findBill(otherId))).assertEqual('0|1250|12|uitest_other|2099-01-06||4070908800000');
    });

    it('updateData_unknownId_returnsZero', 0, async () => {
      // 尚未保存的账单 id 为 -1，不会更新任何行
      expect(await BillTable.updateData(newBill('never saved', '2099-01-06'))).assertEqual(0);
      expect(tagsOf(await BillTable.queryByMonth('2099-01'))).assertEqual('');
    });

    it('deleteData_removesOnlyThatBill', 0, async () => {
      await BillTable.insertData(newBill('keep', '2099-01-04'));
      const dropId: number = await BillTable.insertData(newBill('drop', '2099-01-04'));
      expect(await BillTable.deleteData(dropId)).assertEqual(1);
      expect(await BillTable.queryById(dropId)).assertNull();
      expect(tagsOf(await BillTable.queryByMonth('2099-01'))).assertEqual('keep');
      // 再删一次：已经没有可删的行
      expect(await BillTable.deleteData(dropId)).assertEqual(0);
    });

    it('batchInsert_insertsEveryBill', 0, async () => {
      const bills: BillData[] =
        [newBill('batch 1', '2099-01-13'), newBill('batch 2', '2099-01-14'), newBill('batch 3', '2099-01-15')];
      expect(await BillTable.batchInsert(bills)).assertEqual(3);
      expect(tagsOf(await BillTable.queryByMonth('2099-01'))).assertEqual('batch 3,batch 2,batch 1');
    });

    it('batchInsert_emptyList_returnsZero', 0, async () => {
      const before: number = await BillTable.count();
      expect(await BillTable.batchInsert([])).assertEqual(0);
      expect(await BillTable.count()).assertEqual(before);
    });

    it('count_followsInsertAndDelete', 0, async () => {
      // 模拟器上可能已有真实账单，所以只比较相对变化
      const before: number = await BillTable.count();
      const id: number = await BillTable.insertData(newBill('count 1', '2099-01-16'));
      await BillTable.insertData(newBill('count 2', '2099-01-16'));
      expect(await BillTable.count()).assertEqual(before + 2);
      await BillTable.deleteData(id);
      expect(await BillTable.count()).assertEqual(before + 1);
    });

    it('queryByMonth_excludesNeighbouringMonths', 0, async () => {
      // 上月最后一天和下月第一天的账单不应出现在本月结果里
      await BillTable.batchInsert([newBill('dec31', '2098-12-31'), newBill('jan01', '2099-01-01'),
        newBill('jan31', '2099-01-31'), newBill('feb01', '2099-02-01')]);
      expect(tagsOf(await BillTable.queryByMonth('2099-01'))).assertEqual('jan31,jan01');
      expect(tagsOf(await BillTable.queryByMonth('2098-12'))).assertEqual('dec31');
      expect(tagsOf(await BillTable.queryByMonth('2099-02'))).assertEqual('feb01');
    });

    it('queryByMonth_sortsByDateThenIdDescending', 0, async () => {
      // 插入顺序故意打乱；同一天的两条账单，后插入的排在前面
      await BillTable.insertData(newBill('day15 early', '2099-01-15'));
      await BillTable.insertData(newBill('day20', '2099-01-20'));
      await BillTable.insertData(newBill('day03', '2099-01-03'));
      await BillTable.insertData(newBill('day15 late', '2099-01-15'));
      expect(tagsOf(await BillTable.queryByMonth('2099-01'))).assertEqual('day20,day15 late,day15 early,day03');
    });

    it('queryByMonth_monthWithoutBills_returnsEmptyList', 0, async () => {
      await BillTable.insertData(newBill('other month', '2099-01-21'));
      expect((await BillTable.queryByMonth('1900-01')).length).assertEqual(0);
    });

    it('search_matchesNoteKeyword', 0, async () => {
      await BillTable.insertData(newBill('alpha', '2099-01-22'));
      await BillTable.insertData(newBill('beta', '2099-01-22'));
      expect(tagsOf(await BillTable.search('alpha', BillConstants.TYPE_ALL))).assertEqual('alpha');
      // 关键字出现在备注中间也算匹配
      expect(tagsOf(await BillTable.search('et', BillConstants.TYPE_ALL))).assertEqual('beta');
    });

    it('search_matchesCategoryName', 0, async () => {
      await BillTable.insertData(newTypedBill('bus', '2099-01-23', BillConstants.TYPE_EXPENSE, 2));
      await BillTable.insertData(newTypedBill('noodles', '2099-01-23', BillConstants.TYPE_EXPENSE, 1));
      await BillTable.insertData(newTypedBill('misc income', '2099-01-24', BillConstants.TYPE_INCOME, 106));
      await BillTable.insertData(newTypedBill('misc expense', '2099-01-25', BillConstants.TYPE_EXPENSE, 12));
      // 备注里没有“交通”，靠分类名称匹配
      expect(tagsOf(await BillTable.search('交通', BillConstants.TYPE_ALL))).assertEqual('bus');
      // 分类名称只需包含关键字
      expect(tagsOf(await BillTable.search('餐', BillConstants.TYPE_ALL))).assertEqual('noodles');
      // “其他”同时是支出分类 12 和收入分类 106 的名称
      expect(tagsOf(await BillTable.search('其他', BillConstants.TYPE_ALL))).assertEqual('misc expense,misc income');
    });

    it('search_filtersByType', 0, async () => {
      await BillTable.insertData(newTypedBill('gamma out', '2099-01-26', BillConstants.TYPE_EXPENSE, 12));
      await BillTable.insertData(newTypedBill('gamma in', '2099-01-26', BillConstants.TYPE_INCOME, 106));
      expect(tagsOf(await BillTable.search('gamma', BillConstants.TYPE_EXPENSE))).assertEqual('gamma out');
      expect(tagsOf(await BillTable.search('gamma', BillConstants.TYPE_INCOME))).assertEqual('gamma in');
      expect(tagsOf(await BillTable.search('gamma', BillConstants.TYPE_ALL))).assertEqual('gamma in,gamma out');
    });

    it('search_combinesKeywordAndTypeWithAnd', 0, async () => {
      // 支出：分类是“交通”；收入：只有备注里带“交通”
      await BillTable.insertData(newTypedBill('taxi', '2099-01-27', BillConstants.TYPE_EXPENSE, 2));
      await BillTable.insertData(newTypedBill('交通补贴', '2099-01-27', BillConstants.TYPE_INCOME, 101));
      // “备注或分类匹配”必须作为一个整体再与类型条件相与，否则备注匹配的收入会混进支出结果
      expect(tagsOf(await BillTable.search('交通', BillConstants.TYPE_EXPENSE))).assertEqual('taxi');
      expect(tagsOf(await BillTable.search('交通', BillConstants.TYPE_INCOME))).assertEqual('交通补贴');
      expect(tagsOf(await BillTable.search('交通', BillConstants.TYPE_ALL))).assertEqual('交通补贴,taxi');
    });

    it('search_emptyKeyword_filtersByTypeOnly', 0, async () => {
      await BillTable.insertData(newTypedBill('plain out', '2099-01-28', BillConstants.TYPE_EXPENSE, 12));
      await BillTable.insertData(newTypedBill('plain in', '2099-01-28', BillConstants.TYPE_INCOME, 106));
      expect(tagsOf(await BillTable.search('', BillConstants.TYPE_ALL))).assertEqual('plain in,plain out');
      expect(tagsOf(await BillTable.search('', BillConstants.TYPE_INCOME))).assertEqual('plain in');
    });

    it('search_ignoresWildcardCharactersInKeyword', 0, async () => {
      await BillTable.insertData(newBill('abc', '2099-01-29'));
      // % 和 _ 若被当作通配符，'a%c' 与 'a_c' 都会匹配到 'abc'
      expect(tagsOf(await BillTable.search('a%c', BillConstants.TYPE_ALL))).assertEqual('');
      expect(tagsOf(await BillTable.search('a_c', BillConstants.TYPE_ALL))).assertEqual('');
      // 去掉通配符后剩下的部分照常参与匹配
      expect(tagsOf(await BillTable.search('%ab_', BillConstants.TYPE_ALL))).assertEqual('abc');
    });

    it('search_wildcardOnlyKeyword_returnsNothing', 0, async () => {
      await BillTable.insertData(newBill('anything', '2099-01-29'));
      expect((await BillTable.search('%', BillConstants.TYPE_ALL)).length).assertEqual(0);
      expect((await BillTable.search('_', BillConstants.TYPE_ALL)).length).assertEqual(0);
      expect((await BillTable.search('%_%', BillConstants.TYPE_ALL)).length).assertEqual(0);
    });

    it('search_noMatch_returnsEmptyList', 0, async () => {
      await BillTable.insertData(newBill('something', '2099-01-30'));
      expect((await BillTable.search('zzqxjvk', BillConstants.TYPE_ALL)).length).assertEqual(0);
    });

    it('search_sortsByDateThenIdDescending', 0, async () => {
      await BillTable.insertData(newBill('delta early', '2099-01-10'));
      await BillTable.insertData(newBill('delta next month', '2099-02-01'));
      await BillTable.insertData(newBill('delta last month', '2098-12-31'));
      await BillTable.insertData(newBill('delta late', '2099-01-10'));
      expect(tagsOf(await BillTable.search('delta', BillConstants.TYPE_ALL)))
        .assertEqual('delta next month,delta late,delta early,delta last month');
    });

    it('search_returnsAtMostSearchLimitRows', 0, async () => {
      const bills: BillData[] = [];
      for (let i = 0; i < BillConstants.SEARCH_LIMIT + 5; i++) {
        bills.push(newBill('limitprobe ' + i.toString(), '2099-01-11'));
      }
      expect(await BillTable.batchInsert(bills)).assertEqual(BillConstants.SEARCH_LIMIT + 5);
      const found: BillData[] = await BillTable.search('limitprobe', BillConstants.TYPE_ALL);
      expect(found.length).assertEqual(BillConstants.SEARCH_LIMIT);
      // 同一天的账单按 id 倒序，被截掉的是最早插入的 5 条
      expect(found[0].note).assertEqual('uitest_limitprobe 204');
      expect(found[found.length - 1].note).assertEqual('uitest_limitprobe 5');
    });

    it('rdb_withoutStore_returnsFailureValues', 0, async () => {
      // 没有调用过 getRdbStore 的 Rdb：各操作返回失败值，而不是抛出异常
      const rdb: Rdb = new Rdb(TABLE.tableName, TABLE.sqlCreate, TABLE.columns);
      const predicates: relationalStore.RdbPredicates = new relationalStore.RdbPredicates(TABLE.tableName);
      predicates.equalTo('id', -1);
      const bucket: relationalStore.ValuesBucket = { 'note': NOTE_PREFIX + 'never written' };
      expect(rdb.isReady()).assertFalse();
      expect(await rdb.insertData(bucket)).assertEqual(-1);
      expect(await rdb.batchInsertData([bucket])).assertEqual(-1);
      expect(await rdb.updateData(predicates, bucket)).assertEqual(-1);
      expect(await rdb.deleteData(predicates)).assertEqual(-1);
      expect(await rdb.query(predicates)).assertNull();
    });

    it('rdb_openedOnExistingTable_keepsRows', 0, async () => {
      // 相当于应用第二次启动：表已存在时再次建表不会影响已有数据
      const id: number = await BillTable.insertData(newBill('kept', '2099-01-18'));
      const rdb: Rdb = new Rdb(TABLE.tableName, TABLE.sqlCreate, TABLE.columns);
      await rdb.getRdbStore(appContext());
      expect(rdb.isReady()).assertTrue();
      expect((await findBill(id)).note).assertEqual('uitest_kept');
    });
  });
}
