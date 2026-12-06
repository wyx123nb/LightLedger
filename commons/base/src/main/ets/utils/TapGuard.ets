// 连续点击时，第二下可能落在刚返回的页面上。
// 返回前调用 mark()，上一页中位置重叠的控件在处理点击前检查 isBlocked()。
export class TapGuard {
  static readonly BLOCK_MS: number = 500;
  private static markedAt: number = 0;

  static mark(): void {
    TapGuard.markedAt = Date.now();
  }

  static isBlocked(): boolean {
    return TapGuard.isWithin(Date.now(), TapGuard.markedAt, TapGuard.BLOCK_MS);
  }

  // 拦截区间为 [markedAt, markedAt + windowMs)。
  // 尚未标记或系统时间回拨到标记之前时放行。
  static isWithin(now: number, markedAt: number, windowMs: number): boolean {
    return markedAt > 0 && now >= markedAt && now - markedAt < windowMs;
  }
}
