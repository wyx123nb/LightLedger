// BillEditView 注册回调，页面在离开前才检查表单是否有改动、是否正在保存。
export class EditGuard {
  isDirty: () => boolean = (): boolean => false;
  isBusy: () => boolean = (): boolean => false;
}
