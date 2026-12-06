import { BusinessError, Callback, emitter } from '@kit.BasicServicesKit';
import {
  BillConstants,
  BillData,
  BillStatUtil,
  CategoryShare,
  DateUtil,
  DayTotal,
  EmptyView,
  EventConstants,
  EventUtil,
  LoadingView,
  Logger,
  MoneyUtil,
  MonthSwitcher,
  SegmentTabs,
  StyleConstants,
  TitleBar
} from '@ohos/base';
import { StatConstants } from '../constants/StatConstants';
import { ChartMath, ChartPoint } from '../viewmodel/ChartMath';
import { StatViewModel } from '../viewmodel/StatViewModel';

@Component
export struct StatisticsView {
  @State yearMonth: string = DateUtil.currentYearMonth();
  // 收支类型与分段下标一致，0 支出，1 收入。
  @State statType: number = BillConstants.TYPE_EXPENSE;
  @State shares: CategoryShare[] = [];
  // 环形图按 shares 的顺序取金额（分），需替换整个数组才能刷新。
  @State panelValues: number[] = [];
  @State totalFen: number = 0;
  @State isLoading: boolean = true;
  @StorageLink('hideAmount') hideAmount: boolean = false;
  private viewModel: StatViewModel = new StatViewModel();
  // Canvas 不会随数据变化自动重绘，更新每日合计后需调用 drawChart。
  private dayTotals: DayTotal[] = [];
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  private canvasReady: boolean = false;
  // 仅采用最近一次加载的结果，避免快速切换月份或收支类型时显示旧数据。
  private loadSeq: number = 0;
  // 跨页账单变更通过事件通知，切换月份或收支类型时直接加载。
  private billChangedCallback: Callback<emitter.EventData> = (): void => {
    this.loadData();
  };
  // 隐藏金额时，画布上的纵轴标签需要单独重绘。
  private settingChangedCallback: Callback<emitter.EventData> = (): void => {
    if (this.canvasReady) {
      this.drawChart();
    }
  };

  aboutToAppear(): void {
    Logger.info('StatisticsView aboutToAppear');
    EventUtil.on(EventConstants.BILL_CHANGED, this.billChangedCallback);
    EventUtil.on(EventConstants.SETTING_CHANGED, this.settingChangedCallback);
    this.loadData();
  }

  aboutToDisappear(): void {
    EventUtil.off(EventConstants.BILL_CHANGED, this.billChangedCallback);
    EventUtil.off(EventConstants.SETTING_CHANGED, this.settingChangedCallback);
    // 使未完成的查询失效，避免视图销毁后继续绘图。
    this.loadSeq++;
    this.canvasReady = false;
  }

  private async loadData(): Promise<void> {
    const seq: number = ++this.loadSeq;
    const yearMonth: string = this.yearMonth;
    const type: number = this.statType;
    let bills: BillData[] = [];
    try {
      bills = await this.viewModel.loadMonth(yearMonth);
    } catch (err) {
      const e: BusinessError = err as BusinessError;
      Logger.error(`加载统计数据失败：code=${e.code}，message=${e.message}`);
    }
    if (seq !== this.loadSeq) {
      return;
    }
    const shares: CategoryShare[] = BillStatUtil.categoryShares(bills, type, BillConstants.SHARE_MAX_COUNT);
    const values: number[] = [];
    let total: number = 0;
    for (let i = 0; i < shares.length; i++) {
      values.push(shares[i].amount);
      total += shares[i].amount;
    }
    this.shares = shares;
    this.panelValues = values;
    this.totalFen = total;
    this.dayTotals = BillStatUtil.dailyTotals(bills, type, yearMonth);
    this.isLoading = false;
    if (this.canvasReady) {
      this.drawChart();
    }
  }

  private totalLabel(): string {
    return this.statType === BillConstants.TYPE_INCOME ? '收入合计' : '支出合计';
  }

  private totalText(): string {
    return MoneyUtil.mask(MoneyUtil.format(this.totalFen), this.hideAmount);
  }

  // 环形图的满刻度不能为 0。
  private panelMax(): number {
    return Math.max(this.totalFen, 1);
  }

  // 排行变化时旧行可能被复用，按当前排名取色才能与环形图对应。
  private shareColor(categoryId: number): string {
    for (let i = 0; i < this.shares.length; i++) {
      if (this.shares[i].categoryId === categoryId) {
        return StyleConstants.CHART_COLORS[i % StyleConstants.CHART_COLORS.length];
      }
    }
    return StyleConstants.CHART_COLORS[0];
  }

  private chartPoints(values: number[], maxValue: number): ChartPoint[] {
    return ChartMath.points(values, maxValue, this.ctx.width, this.ctx.height, StatConstants.CHART_PADDING_LEFT,
      StatConstants.CHART_PADDING_TOP, StatConstants.CHART_PADDING_RIGHT, StatConstants.CHART_PADDING_BOTTOM);
  }

  private drawChart(): void {
    this.ctx.clearRect(0, 0, this.ctx.width, this.ctx.height);
    const values: number[] = [];
    for (let i = 0; i < this.dayTotals.length; i++) {
      values.push(MoneyUtil.fenToYuan(this.dayTotals[i].amount));
    }
    const maxValue: number = ChartMath.maxOf(values);
    const axisMax: number = ChartMath.niceMax(maxValue);
    const points: ChartPoint[] = this.chartPoints(values, axisMax);
    this.drawGrid(axisMax);
    this.drawDayLabels(points);
    if (maxValue > 0) {
      this.drawTrendLine(points, values);
    } else if (!this.isLoading) {
      // 首次加载完成前不显示空数据提示。
      this.drawEmptyText();
    }
  }

  private drawGrid(axisMax: number): void {
    const gridValues: number[] = [];
    for (let i = 0; i <= StatConstants.GRID_LINES; i++) {
      gridValues.push(axisMax * i / StatConstants.GRID_LINES);
    }
    // 网格线与折线共用纵坐标换算，保证刻度对齐。
    const gridPoints: ChartPoint[] = this.chartPoints(gridValues, axisMax);
    const left: number = StatConstants.CHART_PADDING_LEFT;
    const right: number = this.ctx.width - StatConstants.CHART_PADDING_RIGHT;
    this.ctx.lineWidth = StatConstants.GRID_LINE_WIDTH;
    this.ctx.font = StatConstants.AXIS_FONT;
    this.ctx.textAlign = 'right';
    this.ctx.fillStyle = StyleConstants.COLOR_TEXT_SECONDARY;
    for (let i = 0; i < gridPoints.length; i++) {
      const y: number = gridPoints[i].y;
      this.ctx.strokeStyle = i === 0 ? StyleConstants.COLOR_TEXT_SECONDARY : StyleConstants.COLOR_DIVIDER;
      this.ctx.beginPath();
      this.ctx.moveTo(left, y);
      this.ctx.lineTo(right, y);
      this.ctx.stroke();
      this.ctx.fillText(this.hideAmount ? '**' : ChartMath.axisLabel(gridValues[i]),
        left - StatConstants.Y_LABEL_GAP, y + StatConstants.Y_LABEL_BASELINE_OFFSET,
        left - StatConstants.Y_LABEL_EDGE_GAP);
    }
    this.ctx.strokeStyle = StyleConstants.COLOR_TEXT_SECONDARY;
    this.ctx.beginPath();
    this.ctx.moveTo(left, gridPoints[gridPoints.length - 1].y);
    this.ctx.lineTo(left, gridPoints[0].y);
    this.ctx.stroke();
  }

  private drawDayLabels(points: ChartPoint[]): void {
    const baseline: number =
      this.ctx.height - StatConstants.CHART_PADDING_BOTTOM + StatConstants.X_LABEL_BASELINE_OFFSET;
    this.ctx.font = StatConstants.AXIS_FONT;
    this.ctx.textAlign = 'center';
    this.ctx.fillStyle = StyleConstants.COLOR_TEXT_SECONDARY;
    for (let i = 0; i < points.length; i++) {
      const day: number = this.dayTotals[i].day;
      if (day === 1 || day % StatConstants.X_LABEL_STEP === 0) {
        this.ctx.fillText(day.toString(), points[i].x, baseline);
      }
    }
  }

  private drawTrendLine(points: ChartPoint[], values: number[]): void {
    const color: string = this.statType === BillConstants.TYPE_INCOME ?
      StyleConstants.COLOR_INCOME : StyleConstants.COLOR_EXPENSE;
    this.ctx.strokeStyle = color;
    this.ctx.lineWidth = StatConstants.TREND_LINE_WIDTH;
    this.ctx.beginPath();
    for (let i = 1; i < points.length; i++) {
      // 每段单独起笔，避免折线在锐角处的接合超出绘图区
      this.ctx.moveTo(points[i - 1].x, points[i - 1].y);
      this.ctx.lineTo(points[i].x, points[i].y);
    }
    this.ctx.stroke();
    this.ctx.fillStyle = color;
    for (let i = 0; i < points.length; i++) {
      if (values[i] > 0) {
        this.ctx.beginPath();
        this.ctx.arc(points[i].x, points[i].y, StatConstants.DOT_RADIUS, 0, Math.PI * 2);
        this.ctx.fill();
      }
    }
  }

  private drawEmptyText(): void {
    const top: number = StatConstants.CHART_PADDING_TOP;
    const bottom: number = this.ctx.height - StatConstants.CHART_PADDING_BOTTOM;
    // 提示放在格子中间以避开横线。格数为偶数时取中线正上方的格子。
    const rowHeight: number = (bottom - top) / StatConstants.GRID_LINES;
    const centerY: number = bottom - rowHeight * (Math.floor(StatConstants.GRID_LINES / 2) + 0.5);
    const centerX: number =
      (StatConstants.CHART_PADDING_LEFT + this.ctx.width - StatConstants.CHART_PADDING_RIGHT) / 2;
    this.ctx.font = StatConstants.EMPTY_FONT;
    this.ctx.textAlign = 'center';
    this.ctx.fillStyle = StyleConstants.COLOR_TEXT_SECONDARY;
    this.ctx.fillText(StatConstants.EMPTY_TEXT, centerX, centerY + StatConstants.EMPTY_TEXT_BASELINE_OFFSET);
  }

  @Builder
  ShareRow(share: CategoryShare) {
    Row() {
      Text(share.icon)
        .fontSize(StatConstants.SHARE_ICON_FONT)
        .textAlign(TextAlign.Center)
        .width(StatConstants.SHARE_ICON_SIZE)
        .height(StatConstants.SHARE_ICON_SIZE)
        .borderRadius(StatConstants.SHARE_ICON_SIZE / 2)
        .backgroundColor(StyleConstants.COLOR_BRAND_LIGHT)
      Column() {
        Row() {
          Text(share.name)
            .fontSize(StyleConstants.FONT_BODY)
            .fontColor(StyleConstants.COLOR_TEXT)
          Text(`${share.percent.toFixed(1)}%`)
            .fontSize(StyleConstants.FONT_SMALL)
            .fontColor(StyleConstants.COLOR_TEXT_SECONDARY)
            .margin({ left: 8 })
          Text(MoneyUtil.mask(MoneyUtil.format(share.amount), this.hideAmount))
            .maxFontSize(StyleConstants.FONT_BODY)
            .minFontSize(StyleConstants.AMOUNT_MIN_FONT)
            .maxLines(1)
            .fontWeight(FontWeight.Medium)
            .fontColor(StyleConstants.COLOR_TEXT)
            .textAlign(TextAlign.End)
            .layoutWeight(1)
            .margin({ left: 12 })
        }
        .width('100%')

        Progress({
          value: ChartMath.barValue(share.percent, share.amount),
          total: 100,
          type: ProgressType.Linear
        })
          .color(this.shareColor(share.categoryId))
          .width('100%')
          .margin({ top: 8 })
      }
      .layoutWeight(1)
      .margin({ left: 12 })
    }
    .width('100%')
    .height(StatConstants.SHARE_ROW_HEIGHT)
  }

  build() {
    Column() {
      TitleBar({ title: '统计', showBack: false })
      Column() {
        MonthSwitcher({
          yearMonth: this.yearMonth,
          onMonthChange: (): void => {
            this.loadData();
          }
        })
        SegmentTabs({
          labels: ['支出', '收入'],
          selectedIndex: this.statType,
          onSelect: (): void => {
            this.loadData();
          }
        })
          .margin({ top: 8 })
      }
      .width('100%')
      .padding({
        left: StyleConstants.PAGE_PADDING,
        right: StyleConstants.PAGE_PADDING,
        top: 8,
        bottom: 12
      })
      .backgroundColor(StyleConstants.COLOR_CARD)

      Scroll() {
        Column() {
          Column() {
            Text(`${this.totalLabel()} ${this.totalText()}`)
              .id('stat_total_text')
              .fontSize(StyleConstants.FONT_BODY)
              .fontWeight(FontWeight.Medium)
              .fontColor(StyleConstants.COLOR_TEXT)
              .width('100%')
            if (this.isLoading) {
              LoadingView()
            } else if (this.shares.length === 0) {
              EmptyView({ message: StatConstants.EMPTY_TEXT })
            } else {
              Stack() {
                DataPanel({ values: this.panelValues, max: this.panelMax(), type: DataPanelType.Circle })
                  .id('stat_data_panel')
                  .width(StatConstants.PANEL_SIZE)
                  .height(StatConstants.PANEL_SIZE)
                  .valueColors(StyleConstants.CHART_COLORS)
                Text(this.totalText())
                  .maxFontSize(StatConstants.PANEL_TEXT_MAX_FONT)
                  .minFontSize(StyleConstants.AMOUNT_MIN_FONT)
                  .maxLines(1)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(StyleConstants.COLOR_TEXT)
                  .textAlign(TextAlign.Center)
                  .width(StatConstants.PANEL_TEXT_WIDTH)
              }
              .margin({ top: 16, bottom: 8 })

              // 分类金额或占比变化时，用内容作为键让对应行重建。
              ForEach(this.shares, (share: CategoryShare) => {
                this.ShareRow(share)
              }, (share: CategoryShare) => JSON.stringify(share))
            }
          }
          .width('100%')
          .padding(StyleConstants.PAGE_PADDING)
          .borderRadius(StyleConstants.CARD_RADIUS)
          .backgroundColor(StyleConstants.COLOR_CARD)

          // 空数据提示也由画布绘制，始终保留 Canvas。
          Column() {
            Text('每日趋势')
              .fontSize(StyleConstants.FONT_BODY)
              .fontWeight(FontWeight.Medium)
              .fontColor(StyleConstants.COLOR_TEXT)
              .width('100%')
            Canvas(this.ctx)
              .id('stat_trend_canvas')
              .width('100%')
              .height(StatConstants.CHART_HEIGHT)
              .margin({ top: 8 })
              .onReady(() => {
                this.canvasReady = true;
                this.drawChart();
              })
          }
          .width('100%')
          .padding(StyleConstants.PAGE_PADDING)
          .margin({ top: 12 })
          .borderRadius(StyleConstants.CARD_RADIUS)
          .backgroundColor(StyleConstants.COLOR_CARD)
        }
        .width('100%')
        .padding(StyleConstants.PAGE_PADDING)
      }
      .layoutWeight(1)
      .align(Alignment.Top)
      .scrollBar(BarState.Off)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(StyleConstants.COLOR_BG)
  }
}
