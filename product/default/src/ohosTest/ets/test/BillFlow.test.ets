import { Want } from '@kit.AbilityKit';
import { abilityDelegatorRegistry, Component, Driver, ON, On } from '@kit.TestKit';
import { afterAll, beforeAll, describe, expect, it } from '@ohos/hypium';
import { BillConstants, BillData, BillTable } from '@ohos/base';

const BUNDLE_NAME: string = 'com.example.lightledger';
const ABILITY_NAME: string = 'EntryAbility';
// 给测试备注加上 uitest_flow_ 前缀和本次运行的时间戳。
const NOTE_PREFIX: string = 'uitest_flow_';
// 搜索会忽略下划线，先按不带下划线的片段查找，再核对完整前缀。
const NOTE_KEYWORD: string = 'flow';
const AMOUNT_TEXT: string = '12.34';
const AMOUNT_FEN: number = 1234;
const ID_HOME_ADD: string = 'home_add_btn';
const ID_TAB_BILL: string = 'tab_bill';
const ID_TITLE_BACK: string = 'title_back_btn';
const ID_EDIT_AMOUNT: string = 'edit_amount_input';
const ID_EDIT_NOTE: string = 'edit_note_input';
const ID_EDIT_SAVE: string = 'edit_save_btn';
const ID_DETAIL_DELETE: string = 'detail_delete_btn';
const ID_DIALOG_CANCEL: string = 'dialog_cancel_btn';
const ID_DIALOG_CONFIRM: string = 'dialog_confirm_btn';
const TEXT_INVALID_AMOUNT: string = '请输入正确的金额（大于0，最多两位小数）';
const TEXT_LEAVE_CONFIRM: string = '当前内容尚未保存，确定要离开吗？';
// 等待时间均为毫秒，条件满足即结束。
const START_WAIT_MS: number = 10000;
const PAGE_WAIT_MS: number = 5000;
const SHORT_WAIT_MS: number = 3000;
const POLL_MS: number = 200;
// 为返回动画和离开确认框留出时间。
const BACK_SETTLE_MS: number = 1000;
const HOME_ROUNDS: number = 8;
const KEYBOARD_ROUNDS: number = 3;

// 界面操作出错时让测试框架直接报告异常。

const byId = (id: string): On => {
  return ON.id(id);
};

const byText = (text: string): On => {
  return ON.text(text);
};

const waitFor = async (driver: Driver, target: On, timeoutMs: number): Promise<Component | null> => {
  const component: Component | null | undefined = await driver.waitForComponent(target, timeoutMs);
  return component === undefined ? null : component;
};

const exists = async (driver: Driver, target: On): Promise<boolean> => {
  const component: Component | null = await waitFor(driver, target, 0);
  return component !== null;
};

const waitGone = async (driver: Driver, target: On, timeoutMs: number): Promise<boolean> => {
  const deadline: number = Date.now() + timeoutMs;
  while (await exists(driver, target)) {
    if (Date.now() >= deadline) {
      return false;
    }
    await driver.delayMs(POLL_MS);
  }
  return true;
};

const tap = async (driver: Driver, target: On, timeoutMs: number): Promise<boolean> => {
  const component: Component | null = await waitFor(driver, target, timeoutMs);
  if (component === null) {
    return false;
  }
  await component.click();
  return true;
};

// 切换动画期间新旧页面可能同时可见，需等新组件出现且旧组件消失。
const arrived = async (driver: Driver, arrivedId: string, leftId: string): Promise<boolean> => {
  const component: Component | null = await waitFor(driver, byId(arrivedId), PAGE_WAIT_MS);
  if (component === null) {
    return false;
  }
  return waitGone(driver, byId(leftId), PAGE_WAIT_MS);
};

// 先清空再输入，避免输入方式不同导致新内容接在原文后面。
const typeInto = async (driver: Driver, id: string, text: string): Promise<string> => {
  const field: Component | null = await waitFor(driver, byId(id), SHORT_WAIT_MS);
  if (field === null) {
    return '';
  }
  const before: string = await field.getText();
  if (before.length > 0) {
    await field.clearText();
  }
  await field.inputText(text);
  // 重新查找组件，读取输入后的值。
  const typed: Component | null = await waitFor(driver, byId(id), SHORT_WAIT_MS);
  if (typed === null) {
    return '';
  }
  return typed.getText();
};

// 保存按钮被键盘遮挡时按返回。若页面收到返回并弹出离开确认框，点取消以保留表单。
const hideKeyboard = async (driver: Driver): Promise<boolean> => {
  for (let round = 0; round < KEYBOARD_ROUNDS; round++) {
    if (await exists(driver, byId(ID_DIALOG_CANCEL))) {
      await tap(driver, byId(ID_DIALOG_CANCEL), 0);
      await waitGone(driver, byId(ID_DIALOG_CANCEL), SHORT_WAIT_MS);
    } else if (await exists(driver, byId(ID_EDIT_SAVE))) {
      return true;
    } else if (await exists(driver, byId(ID_EDIT_AMOUNT))) {
      // 先确认仍在记账页。
      await driver.pressBack();
      // 等待键盘收起或确认框出现。
      if (await waitFor(driver, byId(ID_DIALOG_CANCEL), BACK_SETTLE_MS) === null) {
        await waitFor(driver, byId(ID_EDIT_SAVE), SHORT_WAIT_MS);
      }
    } else {
      return false;
    }
  }
  return await exists(driver, byId(ID_EDIT_SAVE)) && !await exists(driver, byId(ID_DIALOG_CANCEL));
};

// 根据返回箭头、金额框或弹窗识别页面后再操作。未识别到应用窗口时只等待，以免返回键落到其他窗口。
const openHome = async (driver: Driver): Promise<boolean> => {
  const want: Want = { bundleName: BUNDLE_NAME, abilityName: ABILITY_NAME };
  await abilityDelegatorRegistry.getAbilityDelegator().startAbility(want);
  // 先等首次启动完成，再处理上次停留的页面。
  await waitFor(driver, byId(ID_HOME_ADD), START_WAIT_MS);
  for (let round = 0; round < HOME_ROUNDS; round++) {
    const onPushedPage: boolean =
      await exists(driver, byId(ID_TITLE_BACK)) || await exists(driver, byId(ID_EDIT_AMOUNT));
    if (!onPushedPage && await exists(driver, byId(ID_HOME_ADD))) {
      return true;
    }
    if (await exists(driver, byText(TEXT_LEAVE_CONFIRM))) {
      // 各确认框共用按钮 id，先用正文确认这是离开提示。
      await tap(driver, byId(ID_DIALOG_CONFIRM), 0);
      await waitGone(driver, byText(TEXT_LEAVE_CONFIRM), SHORT_WAIT_MS);
    } else if (onPushedPage) {
      await driver.pressBack();
      await driver.delayMs(BACK_SETTLE_MS);
    } else if (await exists(driver, byId(ID_TAB_BILL))) {
      await tap(driver, byId(ID_TAB_BILL), 0);
      await waitFor(driver, byId(ID_HOME_ADD), SHORT_WAIT_MS);
    } else {
      await driver.delayMs(POLL_MS);
    }
  }
  return false;
};

async function flowBills(): Promise<BillData[]> {
  const found: BillData[] = await BillTable.search(NOTE_KEYWORD, BillConstants.TYPE_ALL);
  return found.filter((bill: BillData) => bill.note.startsWith(NOTE_PREFIX));
}

async function billsNoted(note: string): Promise<BillData[]> {
  const bills: BillData[] = await flowBills();
  return bills.filter((bill: BillData) => bill.note === note);
}

async function removeFlowBills(): Promise<void> {
  const bills: BillData[] = await flowBills();
  for (let i = 0; i < bills.length; i++) {
    await BillTable.deleteData(bills[i].id);
  }
}

export default function billFlowTest() {
  describe('BillFlowTest', () => {
    // 先初始化数据库，清除上次中断遗留的测试账单。
    beforeAll(async () => {
      await BillTable.init(abilityDelegatorRegistry.getAbilityDelegator().getAppContext());
      await removeFlowBills();
    });

    // 断言失败时仍需删除测试账单。
    afterAll(async () => {
      await removeFlowBills();
    });

    // 界面流程耗时较长，aa test 的单例超时需覆盖整个流程。
    it('addBill_appearsInHomeList_thenDeletedThroughDetailPage', 0, async () => {
      const driver: Driver = Driver.create();
      const note: string = NOTE_PREFIX + Date.now().toString();

      expect(await openHome(driver)).message('启动应用后应停在首页的账单页签').assertTrue();

      expect(await tap(driver, byId(ID_HOME_ADD), 0)).message('首页应有“记一笔”按钮').assertTrue();
      expect(await arrived(driver, ID_EDIT_SAVE, ID_HOME_ADD)).message('点“记一笔”后应进入记账页').assertTrue();

      // 先填写带标记的备注，即使零金额误入库也能清理。
      expect(await typeInto(driver, ID_EDIT_NOTE, note)).message('备注输入框里应是刚输入的备注').assertEqual(note);
      expect(await hideKeyboard(driver)).message('输入备注后应能收起键盘、露出“保存”按钮').assertTrue();

      // 金额为 0：点“保存”后提示金额不正确，留在记账页，账单没有保存
      expect(await typeInto(driver, ID_EDIT_AMOUNT, '0')).message('金额输入框里应是 0').assertEqual('0');
      expect(await hideKeyboard(driver)).message('输入金额 0 后应能收起键盘、露出“保存”按钮').assertTrue();
      expect(await tap(driver, byId(ID_EDIT_SAVE), 0)).message('记账页应有“保存”按钮').assertTrue();
      expect(await waitFor(driver, byText(TEXT_INVALID_AMOUNT), SHORT_WAIT_MS) !== null)
        .message('金额为 0 时点“保存”应提示金额不正确').assertTrue();
      expect(await exists(driver, byId(ID_EDIT_SAVE))).message('金额为 0 时点“保存”后应留在记账页').assertTrue();
      expect(await exists(driver, byId(ID_HOME_ADD))).message('金额为 0 时点“保存”后不应回到首页').assertFalse();
      expect((await billsNoted(note)).length).message('金额为 0 的账单不应写入数据库').assertEqual(0);

      // 把金额改成 12.34：点“保存”后回到首页，列表里出现这笔账单
      expect(await typeInto(driver, ID_EDIT_AMOUNT, AMOUNT_TEXT)).message('金额输入框里应是 12.34')
        .assertEqual(AMOUNT_TEXT);
      expect(await hideKeyboard(driver)).message('输入金额 12.34 后应能收起键盘、露出“保存”按钮').assertTrue();
      expect(await tap(driver, byId(ID_EDIT_SAVE), 0)).message('记账页应有“保存”按钮').assertTrue();
      expect(await arrived(driver, ID_HOME_ADD, ID_EDIT_SAVE)).message('保存成功后应回到首页').assertTrue();
      expect(await waitFor(driver, byText(note), PAGE_WAIT_MS) !== null)
        .message('首页列表里应出现刚保存的账单').assertTrue();
      const saved: BillData[] = await billsNoted(note);
      expect(saved.length).message('数据库里应恰好有一笔带这个备注的账单').assertEqual(1);
      expect(saved[0].amount).message('保存的金额应是 12.34 元，即 1234 分').assertEqual(AMOUNT_FEN);

      // 按备注点开这笔账单；确认详情页显示的就是它，才去删除
      expect(await tap(driver, byText(note), 0)).message('应能在首页列表里点到刚保存的账单').assertTrue();
      expect(await arrived(driver, ID_DETAIL_DELETE, ID_HOME_ADD)).message('点账单后应进入详情页').assertTrue();
      expect(await exists(driver, byText(note))).message('详情页显示的应是刚保存的账单').assertTrue();

      // 点“删除”并在弹窗里确认：回到首页，列表里不再有这笔账单
      expect(await tap(driver, byId(ID_DETAIL_DELETE), 0)).message('详情页应有“删除”按钮').assertTrue();
      expect(await tap(driver, byId(ID_DIALOG_CONFIRM), SHORT_WAIT_MS)).message('点“删除”后应弹出确认弹窗').assertTrue();
      expect(await arrived(driver, ID_HOME_ADD, ID_DETAIL_DELETE)).message('确认删除后应回到首页').assertTrue();
      expect(await waitGone(driver, byText(note), PAGE_WAIT_MS)).message('删除后首页列表里不应再有这笔账单').assertTrue();
      expect((await billsNoted(note)).length).message('删除后数据库里不应再有这笔账单').assertEqual(0);
    });
  });
}
