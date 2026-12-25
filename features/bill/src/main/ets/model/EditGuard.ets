// 由视图提供两个回调，页面在退出前读取表单的实时状态。
export class EditGuard {
  isDirty: () => boolean = (): boolean => false;
  isBusy: () => boolean = (): boolean => false;
}
