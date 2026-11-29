import { BillConstants } from '../constants/BillConstants';
import { CategoryData } from './CategoryData';

// 账单按分类 id 存储，已有分类不能改号。两个列表的末项都须保留为“其他”。
export class CategoryModel {
  static readonly EXPENSE_LIST: CategoryData[] = [
    { id: 1, name: '餐饮', icon: '🍜', type: BillConstants.TYPE_EXPENSE },
    { id: 2, name: '交通', icon: '🚌', type: BillConstants.TYPE_EXPENSE },
    { id: 3, name: '购物', icon: '🛒', type: BillConstants.TYPE_EXPENSE },
    { id: 4, name: '日用', icon: '🏪', type: BillConstants.TYPE_EXPENSE },
    { id: 5, name: '娱乐', icon: '🎮', type: BillConstants.TYPE_EXPENSE },
    { id: 6, name: '住房', icon: '🏠', type: BillConstants.TYPE_EXPENSE },
    { id: 7, name: '通讯', icon: '📱', type: BillConstants.TYPE_EXPENSE },
    { id: 8, name: '医疗', icon: '💊', type: BillConstants.TYPE_EXPENSE },
    { id: 9, name: '学习', icon: '📚', type: BillConstants.TYPE_EXPENSE },
    { id: 10, name: '服饰', icon: '👕', type: BillConstants.TYPE_EXPENSE },
    { id: 11, name: '人情', icon: '🎁', type: BillConstants.TYPE_EXPENSE },
    { id: 12, name: '其他', icon: '📦', type: BillConstants.TYPE_EXPENSE }
  ];
  static readonly INCOME_LIST: CategoryData[] = [
    { id: 101, name: '工资', icon: '💰', type: BillConstants.TYPE_INCOME },
    { id: 102, name: '奖金', icon: '🏆', type: BillConstants.TYPE_INCOME },
    { id: 103, name: '兼职', icon: '💼', type: BillConstants.TYPE_INCOME },
    { id: 104, name: '理财', icon: '📈', type: BillConstants.TYPE_INCOME },
    { id: 105, name: '红包', icon: '🧧', type: BillConstants.TYPE_INCOME },
    { id: 106, name: '其他', icon: '💵', type: BillConstants.TYPE_INCOME }
  ];
  private static readonly EXPENSE_ID_MAX: number = 100;

  static listByType(type: number): CategoryData[] {
    return type === BillConstants.TYPE_INCOME ? CategoryModel.INCOME_LIST : CategoryModel.EXPENSE_LIST;
  }

  // 未知 id 按号段归入收入或支出的“其他”。
  static findById(id: number): CategoryData {
    const list: CategoryData[] =
      id > CategoryModel.EXPENSE_ID_MAX ? CategoryModel.INCOME_LIST : CategoryModel.EXPENSE_LIST;
    for (let i = 0; i < list.length; i++) {
      if (list[i].id === id) {
        return list[i];
      }
    }
    return list[list.length - 1];
  }

  // 匹配结果先列支出，再列收入。空关键字不匹配任何分类。
  static findIdsByName(keyword: string): number[] {
    const ids: number[] = [];
    if (keyword.length === 0) {
      return ids;
    }
    const all: CategoryData[] = CategoryModel.EXPENSE_LIST.concat(CategoryModel.INCOME_LIST);
    for (let i = 0; i < all.length; i++) {
      if (all[i].name.includes(keyword)) {
        ids.push(all[i].id);
      }
    }
    return ids;
  }

  // 某类型的第一个分类 id，用作默认选中项
  static firstId(type: number): number {
    return CategoryModel.listByType(type)[0].id;
  }
}
