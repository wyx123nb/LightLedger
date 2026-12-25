import { common } from '@kit.AbilityKit';
import { Callback, emitter } from '@kit.BasicServicesKit';
import { fileIo } from '@kit.CoreFileKit';
import { abilityDelegatorRegistry } from '@kit.TestKit';
import { afterAll, beforeAll, describe, expect, it } from '@ohos/hypium';
import { EventUtil, FileUtil, PreferencesUtil } from '@ohos/base';

// 只读写带 uitest_pref_ 或 uitest_receipt_ 前缀的测试数据，避免影响应用设置和票据。
const PREF_PREFIX: string = 'uitest_pref_';
const KEY_STRING: string = PREF_PREFIX + 'string';
const KEY_NUMBER: string = PREF_PREFIX + 'number';
const KEY_BOOLEAN: string = PREF_PREFIX + 'boolean';
const KEY_MISSING: string = PREF_PREFIX + 'missing';
const KEY_MISMATCH: string = PREF_PREFIX + 'mismatch';
const TEST_KEYS: string[] = [KEY_STRING, KEY_NUMBER, KEY_BOOLEAN, KEY_MISSING, KEY_MISMATCH];
const RECEIPT_PREFIX: string = 'uitest_receipt_';
const RUN_STAMP: string = Date.now().toString();
const BUNDLE_NAME: string = 'com.example.lightledger';
const FILE_SIZE: number = 1000;
// 测试事件避开应用占用的 1001 至 1004，每个用例单独使用一个 id。
const EVENT_SINGLE: number = 9901;
const EVENT_PAIR: number = 9902;
const EVENT_OFF_ONE: number = 9903;
const EVENT_OFF_ALL: number = 9904;
// 只用来确认“此前发布的事件都已送达”的事件 id，见 eventsDelivered
const EVENT_BARRIER: number = 9909;

function appContext(): common.Context {
  return abilityDelegatorRegistry.getAbilityDelegator().getAppContext();
}

function receiptName(usage: string): string {
  return RECEIPT_PREFIX + usage + RUN_STAMP + '.png';
}

function receiptUri(fileName: string): string {
  return 'file://' + BUNDLE_NAME + FileUtil.receiptPath(appContext(), fileName);
}

async function removeTestKeys(): Promise<void> {
  for (let i = 0; i < TEST_KEYS.length; i++) {
    await PreferencesUtil.delete(TEST_KEYS[i]);
  }
}

// 直接用文件接口准备数据和核对结果，出错时交给测试框架报告。

const writeReceipt = async (fileName: string, size: number): Promise<number> => {
  const buffer: ArrayBuffer = new ArrayBuffer(size);
  const bytes: Uint8Array = new Uint8Array(buffer);
  for (let i = 0; i < size; i++) {
    bytes[i] = i % 251;
  }
  const file: fileIo.File = await fileIo.open(FileUtil.receiptPath(appContext(), fileName),
    fileIo.OpenMode.READ_WRITE | fileIo.OpenMode.CREATE | fileIo.OpenMode.TRUNC);
  try {
    return await fileIo.write(file.fd, buffer);
  } finally {
    await fileIo.close(file);
  }
};

const receiptExists = async (fileName: string): Promise<boolean> => {
  return fileIo.access(FileUtil.receiptPath(appContext(), fileName));
};

const receiptSize = async (fileName: string): Promise<number> => {
  const stat: fileIo.Stat = await fileIo.stat(FileUtil.receiptPath(appContext(), fileName));
  return stat.size;
};

// 只删除带测试前缀的文件。clearReceipts 会一并删除实际票据。
const removeTestReceipts = async (): Promise<void> => {
  const dir: string = FileUtil.receiptDir(appContext());
  const dirExists: boolean = await fileIo.access(dir);
  if (!dirExists) {
    return;
  }
  const names: string[] = await fileIo.listFile(dir);
  for (let i = 0; i < names.length; i++) {
    if (names[i].startsWith(RECEIPT_PREFIX)) {
      await FileUtil.deleteReceipt(appContext(), names[i]);
    }
  }
};

// 系统事件按发布顺序送达。另发一条事件并等它到达，再核对前面的回调。此处直接调用系统接口，避免因被测方法失效而一直等待。
const eventsDelivered = (): Promise<void> => {
  return new Promise<void>((resolve: () => void) => {
    const barrier: emitter.InnerEvent = { eventId: EVENT_BARRIER };
    const callback: Callback<emitter.EventData> = (): void => {
      emitter.off(EVENT_BARRIER, callback);
      resolve();
    };
    emitter.on(barrier, callback);
    emitter.emit(barrier);
  });
};

export default function baseUtilsTest() {
  describe('BaseUtilsTest', () => {
    // 设备测试要自行初始化首选项，并清除上一次中断时残留的测试数据。
    beforeAll(async () => {
      await PreferencesUtil.init(appContext());
      await removeTestKeys();
      await removeTestReceipts();
    });

    // 断言失败也要清理测试数据。
    afterAll(async () => {
      await removeTestKeys();
      await removeTestReceipts();
    });

    it('preferences_putString_readsBackUntilDeleted', 0, async () => {
      expect(await PreferencesUtil.putString(KEY_STRING, '午餐 lunch')).message('写入字符串应返回 true').assertTrue();
      expect(await PreferencesUtil.getString(KEY_STRING, 'none')).message('应读回写入的字符串')
        .assertEqual('午餐 lunch');
      expect(await PreferencesUtil.delete(KEY_STRING)).message('删除已有的键应返回 true').assertTrue();
      expect(await PreferencesUtil.getString(KEY_STRING, 'none')).message('删除后应读到默认值').assertEqual('none');
    });

    it('preferences_putNumber_readsBackUntilDeleted', 0, async () => {
      expect(await PreferencesUtil.putNumber(KEY_NUMBER, 1234.5)).message('写入数值应返回 true').assertTrue();
      expect(await PreferencesUtil.getNumber(KEY_NUMBER, -1)).message('应读回写入的数值').assertEqual(1234.5);
      expect(await PreferencesUtil.delete(KEY_NUMBER)).message('删除已有的键应返回 true').assertTrue();
      expect(await PreferencesUtil.getNumber(KEY_NUMBER, -1)).message('删除后应读到默认值').assertEqual(-1);
    });

    it('preferences_putBoolean_readsBackUntilDeleted', 0, async () => {
      expect(await PreferencesUtil.putBoolean(KEY_BOOLEAN, true)).message('写入布尔值应返回 true').assertTrue();
      expect(await PreferencesUtil.getBoolean(KEY_BOOLEAN, false)).message('应读回写入的布尔值').assertTrue();
      expect(await PreferencesUtil.delete(KEY_BOOLEAN)).message('删除已有的键应返回 true').assertTrue();
      expect(await PreferencesUtil.getBoolean(KEY_BOOLEAN, false)).message('删除后应读到默认值').assertFalse();
    });

    it('preferences_missingKey_returnsDefault', 0, async () => {
      expect(await PreferencesUtil.getString(KEY_MISSING, 'fallback')).message('没有保存过的键应读到默认字符串')
        .assertEqual('fallback');
      expect(await PreferencesUtil.getNumber(KEY_MISSING, 42)).message('没有保存过的键应读到默认数值').assertEqual(42);
      expect(await PreferencesUtil.getBoolean(KEY_MISSING, true)).message('没有保存过的键应读到默认布尔值').assertTrue();
      // 删除一个本来就不存在的键也算成功
      expect(await PreferencesUtil.delete(KEY_MISSING)).message('删除不存在的键应返回 true').assertTrue();
    });

    it('preferences_typeMismatch_returnsDefault', 0, async () => {
      expect(await PreferencesUtil.putString(KEY_MISMATCH, 'text')).message('写入字符串应返回 true').assertTrue();
      expect(await PreferencesUtil.getNumber(KEY_MISMATCH, -1)).message('字符串按数值读应得到默认值').assertEqual(-1);
      expect(await PreferencesUtil.getBoolean(KEY_MISMATCH, true)).message('字符串按布尔值读应得到默认值').assertTrue();
      expect(await PreferencesUtil.putNumber(KEY_MISMATCH, 5)).message('写入数值应返回 true').assertTrue();
      expect(await PreferencesUtil.getString(KEY_MISMATCH, 'fallback')).message('数值按字符串读应得到默认值')
        .assertEqual('fallback');
      expect(await PreferencesUtil.getBoolean(KEY_MISMATCH, false)).message('数值按布尔值读应得到默认值').assertFalse();
      expect(await PreferencesUtil.putBoolean(KEY_MISMATCH, true)).message('写入布尔值应返回 true').assertTrue();
      expect(await PreferencesUtil.getString(KEY_MISMATCH, 'fallback')).message('布尔值按字符串读应得到默认值')
        .assertEqual('fallback');
      expect(await PreferencesUtil.getNumber(KEY_MISMATCH, -1)).message('布尔值按数值读应得到默认值').assertEqual(-1);
      expect(await PreferencesUtil.delete(KEY_MISMATCH)).message('删除已有的键应返回 true').assertTrue();
    });

    it('fileUtil_receiptDir_endsWithReceipts', 0, () => {
      const dir: string = FileUtil.receiptDir(appContext());
      expect(dir.endsWith('/receipts')).message('票据目录应是 filesDir 下的 receipts 目录').assertTrue();
      expect(FileUtil.receiptPath(appContext(), 'a.png')).message('票据文件的路径应是票据目录加文件名')
        .assertEqual(dir + '/a.png');
    });

    it('fileUtil_ensureReceiptDir_calledTwice_keepsDirectoryAndFiles', 0, async () => {
      const name: string = receiptName('keep_');
      await FileUtil.ensureReceiptDir(appContext());
      expect(await fileIo.access(FileUtil.receiptDir(appContext()))).message('调用后票据目录应存在').assertTrue();
      expect(await writeReceipt(name, FILE_SIZE)).message('应能在票据目录里写入测试文件').assertEqual(FILE_SIZE);
      // 目录已存在时再调用一次：不出错，目录里的文件也还在
      await FileUtil.ensureReceiptDir(appContext());
      expect(await receiptExists(name)).message('再次调用后目录里的文件应还在').assertTrue();
      expect(await FileUtil.deleteReceipt(appContext(), name)).message('测试文件应能删除').assertTrue();
    });

    it('fileUtil_toImageSrc_buildsFileAddress', 0, () => {
      const name: string = receiptName('');
      const src: string = FileUtil.toImageSrc(appContext(), name);
      expect(src.startsWith('file://')).message('图片地址应以 file:// 开头').assertTrue();
      expect(src.endsWith('/receipts/' + name)).message('图片地址应以票据目录里的文件名结尾').assertTrue();
      expect(FileUtil.toImageSrc(appContext(), '')).message('文件名为空时图片地址应为空串').assertEqual('');
    });

    it('fileUtil_deleteReceipt_removesOnlyThatFile', 0, async () => {
      const name: string = receiptName('');
      const other: string = receiptName('other_');
      await FileUtil.ensureReceiptDir(appContext());
      expect(await writeReceipt(name, FILE_SIZE)).message('应能在票据目录里写入测试文件').assertEqual(FILE_SIZE);
      expect(await writeReceipt(other, FILE_SIZE)).message('应能在票据目录里写入第二个测试文件').assertEqual(FILE_SIZE);
      expect(await FileUtil.deleteReceipt(appContext(), name)).message('删除存在的文件应返回 true').assertTrue();
      expect(await receiptExists(name)).message('被删除的文件不应还在').assertFalse();
      expect(await receiptExists(other)).message('目录里的其他文件不应被删除').assertTrue();
      // 再删一次：文件已经不在，返回 false 而不是抛出异常；文件名为空同样返回 false
      expect(await FileUtil.deleteReceipt(appContext(), name)).message('删除不存在的文件应返回 false').assertFalse();
      expect(await FileUtil.deleteReceipt(appContext(), '')).message('文件名为空时应返回 false').assertFalse();
      expect(await FileUtil.deleteReceipt(appContext(), other)).message('第二个测试文件应能删除').assertTrue();
    });

    it('fileUtil_copyUriToReceipts_copiesSourceFile', 0, async () => {
      const source: string = receiptName('src_');
      const copy: string = receiptName('copy_');
      await FileUtil.ensureReceiptDir(appContext());
      expect(await writeReceipt(source, FILE_SIZE)).message('应能在票据目录里写入来源文件').assertEqual(FILE_SIZE);
      expect(await FileUtil.copyUriToReceipts(appContext(), receiptUri(source), copy))
        .message('来源图片存在时复制应返回 true').assertTrue();
      expect(await receiptSize(copy)).message('复制出的文件应与来源文件一样大').assertEqual(FILE_SIZE);
      expect(await FileUtil.deleteReceipt(appContext(), source)).message('来源文件应能删除').assertTrue();
      expect(await FileUtil.deleteReceipt(appContext(), copy)).message('复制出的文件应能删除').assertTrue();
    });

    it('fileUtil_copyUriToReceipts_missingSource_leavesNoFile', 0, async () => {
      const missing: string = receiptName('missing_');
      const copy: string = receiptName('copy_missing_');
      expect(await FileUtil.copyUriToReceipts(appContext(), receiptUri(missing), copy))
        .message('来源图片不存在时复制应返回 false').assertFalse();
      expect(await receiptExists(copy)).message('复制失败后票据目录里不应留下目标文件').assertFalse();
    });

    it('eventUtil_emit_runsSubscriberOnce', 0, async () => {
      let received: number = 0;
      const callback: Callback<emitter.EventData> = (): void => {
        received++;
      };
      EventUtil.on(EVENT_SINGLE, callback);
      try {
        EventUtil.emit(EVENT_SINGLE);
        await eventsDelivered();
        expect(received).message('发布一次事件，订阅的回调应执行一次').assertEqual(1);
      } finally {
        EventUtil.off(EVENT_SINGLE, callback);
      }
    });

    it('eventUtil_emit_runsEverySubscriber', 0, async () => {
      let first: number = 0;
      let second: number = 0;
      const firstCallback: Callback<emitter.EventData> = (): void => {
        first++;
      };
      const secondCallback: Callback<emitter.EventData> = (): void => {
        second++;
      };
      EventUtil.on(EVENT_PAIR, firstCallback);
      EventUtil.on(EVENT_PAIR, secondCallback);
      try {
        EventUtil.emit(EVENT_PAIR);
        await eventsDelivered();
        expect(first).message('同一事件的第一个订阅回调应执行一次').assertEqual(1);
        expect(second).message('同一事件的第二个订阅回调应执行一次').assertEqual(1);
      } finally {
        EventUtil.off(EVENT_PAIR, firstCallback);
        EventUtil.off(EVENT_PAIR, secondCallback);
      }
    });

    it('eventUtil_off_keepsOtherSubscriber', 0, async () => {
      let removed: number = 0;
      let kept: number = 0;
      const removedCallback: Callback<emitter.EventData> = (): void => {
        removed++;
      };
      const keptCallback: Callback<emitter.EventData> = (): void => {
        kept++;
      };
      EventUtil.on(EVENT_OFF_ONE, removedCallback);
      EventUtil.on(EVENT_OFF_ONE, keptCallback);
      try {
        EventUtil.off(EVENT_OFF_ONE, removedCallback);
        EventUtil.emit(EVENT_OFF_ONE);
        await eventsDelivered();
        expect(removed).message('已取消订阅的回调不应被执行').assertEqual(0);
        expect(kept).message('没有取消订阅的回调应执行一次').assertEqual(1);
      } finally {
        EventUtil.off(EVENT_OFF_ONE, removedCallback);
        EventUtil.off(EVENT_OFF_ONE, keptCallback);
      }
    });

    it('eventUtil_off_stopsDelivery', 0, async () => {
      let received: number = 0;
      const callback: Callback<emitter.EventData> = (): void => {
        received++;
      };
      EventUtil.on(EVENT_OFF_ALL, callback);
      try {
        EventUtil.emit(EVENT_OFF_ALL);
        await eventsDelivered();
        expect(received).message('取消订阅之前回调应收到事件').assertEqual(1);
        EventUtil.off(EVENT_OFF_ALL, callback);
        EventUtil.emit(EVENT_OFF_ALL);
        await eventsDelivered();
        expect(received).message('取消订阅之后回调不应再收到事件').assertEqual(1);
      } finally {
        EventUtil.off(EVENT_OFF_ALL, callback);
      }
    });
  });
}
