// 路由返回前调用 mark()。上一页位置重叠的控件用 isBlocked() 忽略连点的第二下。
export class TapGuard {
  // 预留连点间隔，过后恢复正常操作。
  static readonly BLOCK_MS: number = 500;
  // 0 表示尚未标记。
  private static markedAt: number = 0;

  static mark(): void {
    TapGuard.markedAt = Date.now();
  }

  static isBlocked(): boolean {
    return TapGuard.isWithin(Date.now(), TapGuard.markedAt, TapGuard.BLOCK_MS);
  }

  // 时间窗包含起点、不含终点。未标记或系统时钟回拨时不拦截。
  static isWithin(now: number, markedAt: number, windowMs: number): boolean {
    return markedAt > 0 && now >= markedAt && now - markedAt < windowMs;
  }
}
