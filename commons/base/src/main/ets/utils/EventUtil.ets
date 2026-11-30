import { Callback, emitter } from '@kit.BasicServicesKit';

// 进程内事件的编号和含义见 EventConstants。
export class EventUtil {
  static emit(eventId: number): void {
    const event: emitter.InnerEvent = { eventId: eventId };
    emitter.emit(event);
  }

  // 订阅方需保留回调引用，退订时传入同一个函数。
  static on(eventId: number, callback: Callback<emitter.EventData>): void {
    const event: emitter.InnerEvent = { eventId: eventId };
    emitter.on(event, callback);
  }

  // 只移除指定回调，保留同一事件的其他订阅。
  static off(eventId: number, callback: Callback<emitter.EventData>): void {
    emitter.off(eventId, callback);
  }
}
