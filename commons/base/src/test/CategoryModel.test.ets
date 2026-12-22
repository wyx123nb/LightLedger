import { describe, expect, it } from '@ohos/hypium';
import { BillConstants } from '../main/ets/constants/BillConstants';
import { CategoryData } from '../main/ets/model/CategoryData';
import { CategoryModel } from '../main/ets/model/CategoryModel';

function idsOf(list: CategoryData[]): string {
  return list.map((item: CategoryData) => item.id.toString()).join(',');
}

function namesOf(list: CategoryData[]): string {
  return list.map((item: CategoryData) => item.name).join(',');
}

// 图标应恰为一个 emoji（一个码点、两个 UTF-16 单元）：返回各图标码点的十六进制，不符合的记为 '?'
function iconCodePointsOf(list: CategoryData[]): string {
  const codes: string[] = [];
  for (let i = 0; i < list.length; i++) {
    const code: number | undefined = list[i].icon.codePointAt(0);
    if (code === undefined || list[i].icon.length !== 2) {
      codes.push('?');
    } else {
      codes.push(code.toString(16).toUpperCase());
    }
  }
  return codes.join(',');
}

export default function categoryModelTest() {
  describe('CategoryModelTest', () => {
    it('expenseList_hasTwelveExpenseCategories', 0, () => {
      expect(CategoryModel.EXPENSE_LIST.length).assertEqual(12);
      for (let i = 0; i < CategoryModel.EXPENSE_LIST.length; i++) {
        expect(CategoryModel.EXPENSE_LIST[i].type).assertEqual(BillConstants.TYPE_EXPENSE);
      }
    });

    it('incomeList_hasSixIncomeCategories', 0, () => {
      expect(CategoryModel.INCOME_LIST.length).assertEqual(6);
      for (let i = 0; i < CategoryModel.INCOME_LIST.length; i++) {
        expect(CategoryModel.INCOME_LIST[i].type).assertEqual(BillConstants.TYPE_INCOME);
      }
    });

    it('ids_areUniqueAcrossBothLists', 0, () => {
      const ids: Set<number> = new Set();
      for (let i = 0; i < CategoryModel.EXPENSE_LIST.length; i++) {
        ids.add(CategoryModel.EXPENSE_LIST[i].id);
      }
      for (let i = 0; i < CategoryModel.INCOME_LIST.length; i++) {
        ids.add(CategoryModel.INCOME_LIST[i].id);
      }
      expect(ids.size).assertEqual(18);
    });

    it('expenseList_matchesCategoryTable', 0, () => {
      // 分类 id 会写入数据库，id、名称、图标的对应关系不能错位
      expect(idsOf(CategoryModel.EXPENSE_LIST)).assertEqual('1,2,3,4,5,6,7,8,9,10,11,12');
      expect(namesOf(CategoryModel.EXPENSE_LIST))
        .assertEqual('餐饮,交通,购物,日用,娱乐,住房,通讯,医疗,学习,服饰,人情,其他');
      expect(iconCodePointsOf(CategoryModel.EXPENSE_LIST))
        .assertEqual('1F35C,1F68C,1F6D2,1F3EA,1F3AE,1F3E0,1F4F1,1F48A,1F4DA,1F455,1F381,1F4E6');
    });

    it('incomeList_matchesCategoryTable', 0, () => {
      expect(idsOf(CategoryModel.INCOME_LIST)).assertEqual('101,102,103,104,105,106');
      expect(namesOf(CategoryModel.INCOME_LIST)).assertEqual('工资,奖金,兼职,理财,红包,其他');
      expect(iconCodePointsOf(CategoryModel.INCOME_LIST)).assertEqual('1F4B0,1F3C6,1F4BC,1F4C8,1F9E7,1F4B5');
    });

    it('listByType_returnsListOfType', 0, () => {
      expect(idsOf(CategoryModel.listByType(BillConstants.TYPE_EXPENSE))).assertEqual('1,2,3,4,5,6,7,8,9,10,11,12');
      expect(idsOf(CategoryModel.listByType(BillConstants.TYPE_INCOME))).assertEqual('101,102,103,104,105,106');
    });

    it('findById_returnsCategoryOfId', 0, () => {
      expect(CategoryModel.findById(1).name).assertEqual('餐饮');
      expect(CategoryModel.findById(8).id).assertEqual(8);
      expect(CategoryModel.findById(8).name).assertEqual('医疗');
      expect(CategoryModel.findById(8).type).assertEqual(BillConstants.TYPE_EXPENSE);
      expect(CategoryModel.findById(12).name).assertEqual('其他');
      expect(CategoryModel.findById(101).name).assertEqual('工资');
      expect(CategoryModel.findById(105).id).assertEqual(105);
      expect(CategoryModel.findById(105).name).assertEqual('红包');
      expect(CategoryModel.findById(105).type).assertEqual(BillConstants.TYPE_INCOME);
    });

    it('findById_unknownExpenseIdFallsBackToExpenseOther', 0, () => {
      // 100 及以下属于支出号段
      const unknownIds: number[] = [-1, 0, 13, 50, 100];
      for (let i = 0; i < unknownIds.length; i++) {
        const category: CategoryData = CategoryModel.findById(unknownIds[i]);
        expect(category.id).assertEqual(12);
        expect(category.name).assertEqual('其他');
        expect(category.type).assertEqual(BillConstants.TYPE_EXPENSE);
      }
    });

    it('findById_unknownIncomeIdFallsBackToIncomeOther', 0, () => {
      // 100 以上属于收入号段
      const unknownIds: number[] = [107, 150, 999];
      for (let i = 0; i < unknownIds.length; i++) {
        const category: CategoryData = CategoryModel.findById(unknownIds[i]);
        expect(category.id).assertEqual(106);
        expect(category.name).assertEqual('其他');
        expect(category.type).assertEqual(BillConstants.TYPE_INCOME);
      }
    });

    it('findIdsByName_matchesNameSubstring', 0, () => {
      expect(JSON.stringify(CategoryModel.findIdsByName('餐'))).assertEqual('[1]');
      expect(JSON.stringify(CategoryModel.findIdsByName('餐饮'))).assertEqual('[1]');
      expect(JSON.stringify(CategoryModel.findIdsByName('金'))).assertEqual('[102]');
      // 交通、通讯
      expect(JSON.stringify(CategoryModel.findIdsByName('通'))).assertEqual('[2,7]');
    });

    it('findIdsByName_searchesBothLists', 0, () => {
      expect(JSON.stringify(CategoryModel.findIdsByName('其他'))).assertEqual('[12,106]');
    });

    it('findIdsByName_noMatchGivesEmptyList', 0, () => {
      expect(JSON.stringify(CategoryModel.findIdsByName('餐饮店'))).assertEqual('[]');
      expect(JSON.stringify(CategoryModel.findIdsByName('abc'))).assertEqual('[]');
    });

    it('findIdsByName_emptyKeywordMatchesNothing', 0, () => {
      expect(JSON.stringify(CategoryModel.findIdsByName(''))).assertEqual('[]');
    });

    it('firstId_returnsFirstCategoryOfType', 0, () => {
      expect(CategoryModel.firstId(BillConstants.TYPE_EXPENSE)).assertEqual(1);
      expect(CategoryModel.firstId(BillConstants.TYPE_INCOME)).assertEqual(101);
    });
  });
}
