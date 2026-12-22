import { Callback, emitter } from '@kit.BasicServicesKit';

// 事件只通知变更，订阅方自行读取数据。事件编号见 EventConstants。
export class EventUtil {
  static emit(eventId: number): void {
    const event: emitter.InnerEvent = { eventId: eventId };
    emitter.emit(event);
  }

  // 订阅事件。callback 要保存为成员变量，取消订阅时必须传入同一个引用
  static on(eventId: number, callback: Callback<emitter.EventData>): void {
    const event: emitter.InnerEvent = { eventId: eventId };
    emitter.on(event, callback);
  }

  // 取消订阅：只移除这一个回调，不影响同一事件的其他订阅方
  static off(eventId: number, callback: Callback<emitter.EventData>): void {
    emitter.off(eventId, callback);
  }
}
