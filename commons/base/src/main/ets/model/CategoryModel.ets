import { BillConstants } from '../constants/BillConstants';
import { CategoryData } from './CategoryData';

// 分类 id 会写入数据库，已有 id 不能改动；两个列表的最后一项都是“其他”
export class CategoryModel {
  // 支出分类，id 为 1..12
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
  // 收入分类，id 为 101..106
  static readonly INCOME_LIST: CategoryData[] = [
    { id: 101, name: '工资', icon: '💰', type: BillConstants.TYPE_INCOME },
    { id: 102, name: '奖金', icon: '🏆', type: BillConstants.TYPE_INCOME },
    { id: 103, name: '兼职', icon: '💼', type: BillConstants.TYPE_INCOME },
    { id: 104, name: '理财', icon: '📈', type: BillConstants.TYPE_INCOME },
    { id: 105, name: '红包', icon: '🧧', type: BillConstants.TYPE_INCOME },
    { id: 106, name: '其他', icon: '💵', type: BillConstants.TYPE_INCOME }
  ];
  // 支出号段的最大 id，大于它的 id 属于收入号段
  private static readonly EXPENSE_ID_MAX: number = 100;

  // 某类型的分类列表：收入返回收入分类，其余返回支出分类
  static listByType(type: number): CategoryData[] {
    return type === BillConstants.TYPE_INCOME ? CategoryModel.INCOME_LIST : CategoryModel.EXPENSE_LIST;
  }

  // 按 id 查分类；id 不存在时返回同一号段的“其他”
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

  // 名称包含关键字的分类 id（支出在前，收入在后）；关键字为空时不匹配任何分类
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
