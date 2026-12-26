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
  // 当前查看的月份 'YYYY-MM'
  @State yearMonth: string = DateUtil.currentYearMonth();
  // 当前统计的账单类型，同时是收支分段的下标：两者取值相同，0 支出，1 收入
  @State statType: number = BillConstants.TYPE_EXPENSE;
  // 分类占比，按金额从大到小排列，每次加载后整体替换
  @State shares: CategoryShare[] = [];
  // 按 shares 的顺序传入金额（分）。加载后替换整个数组以刷新环形图。
  @State panelValues: number[] = [];
  // 当月该类型账单的金额合计（分）
  @State totalFen: number = 0;
  @State isLoading: boolean = true;
  @StorageLink('hideAmount') hideAmount: boolean = false;
  private viewModel: StatViewModel = new StatViewModel();
  // Canvas 不随状态自动更新，日合计变化后要重画。
  private dayTotals: DayTotal[] = [];
  private settings: RenderingContextSettings = new RenderingContextSettings(true);
  private ctx: CanvasRenderingContext2D = new CanvasRenderingContext2D(this.settings);
  // 画布是否已经就绪：就绪之前不能绘制
  private canvasReady: boolean = false;
  // 加载序号：每发起一次加载加一，只采用最新一次加载的结果
  private loadSeq: number = 0;
  // 订阅账单变更，保留回调引用供取消订阅。
  private billChangedCallback: Callback<emitter.EventData> = (): void => {
    this.loadData();
  };
  // 切换金额显示时需重绘纵轴。
  private settingChangedCallback: Callback<emitter.EventData> = (): void => {
    if (this.canvasReady) {
      this.drawChart();
    }
  };

  aboutToAppear(): void {
    Logger.info('StatisticsView aboutToAppear');
    EventUtil.on(EventConstants.BILL_CHANGED, this.billChangedCallback);
    EventUtil.on(EventConstants.SETTING_CHANGED, this.settingChangedCallback);
    // 首次打开统计页时加载，切换页签后保留视图，后续通过事件刷新。
    this.loadData();
  }

  aboutToDisappear(): void {
    EventUtil.off(EventConstants.BILL_CHANGED, this.billChangedCallback);
    EventUtil.off(EventConstants.SETTING_CHANGED, this.settingChangedCallback);
    // 视图销毁后，挂起的查询不能再更新状态或画布。
    this.loadSeq++;
    this.canvasReady = false;
  }

  private async loadData(): Promise<void> {
    const seq: number = ++this.loadSeq;
    // 本次查询和统计使用相同的月份与类型。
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
      // 切换月份或类型后忽略旧结果。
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

  // 用各段总金额作为环形图满刻度，最小为 1。
  private panelMax(): number {
    return Math.max(this.totalFen, 1);
  }

  // 行组件可能被复用，按分类在当前列表中的位置取色，使排行与环形图一致。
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

  // 画布就绪后重画网格、标签和折线。整月为零时改画空状态提示。
  private drawChart(): void {
    this.ctx.clearRect(0, 0, this.ctx.width, this.ctx.height);
    // 每天的金额换算成元；纵轴上限取不小于最大值的“整齐”数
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
      // 第一次加载还没完成时不写“暂无数据”，那时只是数据还没到
      this.drawEmptyText();
    }
  }

  // 网格线、坐标轴与纵轴金额：横线从下到上共 GRID_LINES + 1 条，最下面一条是横轴
  private drawGrid(axisMax: number): void {
    const gridValues: number[] = [];
    for (let i = 0; i <= StatConstants.GRID_LINES; i++) {
      gridValues.push(axisMax * i / StatConstants.GRID_LINES);
    }
    // 各条横线的 y 用与折线相同的换算得到（这里用不上 x）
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
      // 纵轴标签右对齐，限制在左侧留白内。金额隐藏时用 ** 代替。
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

  // 横轴日期：1 号以及每隔 X_LABEL_STEP 天（5、10、15……）写一个，位于当天那个点的正下方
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

  // 折线与圆点：折线依次连接每一天，圆点只画在有金额的日子上；支出用支出色，收入用收入色
  private drawTrendLine(points: ChartPoint[], values: number[]): void {
    const color: string = this.statType === BillConstants.TYPE_INCOME ?
      StyleConstants.COLOR_INCOME : StyleConstants.COLOR_EXPENSE;
    this.ctx.strokeStyle = color;
    this.ctx.lineWidth = StatConstants.TREND_LINE_WIDTH;
    this.ctx.beginPath();
    for (let i = 1; i < points.length; i++) {
      // 分段起笔，避免尖角处的接缝超出绘图区。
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

  // 没有数据时的提示：写在绘图区中间，左右居中，上下落在两条横线之间，不被横线穿过
  private drawEmptyText(): void {
    const top: number = StatConstants.CHART_PADDING_TOP;
    const bottom: number = this.ctx.height - StatConstants.CHART_PADDING_BOTTOM;
    // 横线把绘图区从下到上分成 GRID_LINES 格，取居中的一格（格数为偶数时是中线上面那一格）的中心
    const rowHeight: number = (bottom - top) / StatConstants.GRID_LINES;
    const centerY: number = bottom - rowHeight * (Math.floor(StatConstants.GRID_LINES / 2) + 0.5);
    const centerX: number =
      (StatConstants.CHART_PADDING_LEFT + this.ctx.width - StatConstants.CHART_PADDING_RIGHT) / 2;
    this.ctx.font = StatConstants.EMPTY_FONT;
    this.ctx.textAlign = 'center';
    this.ctx.fillStyle = StyleConstants.COLOR_TEXT_SECONDARY;
    this.ctx.fillText(StatConstants.EMPTY_TEXT, centerX, centerY + StatConstants.EMPTY_TEXT_BASELINE_OFFSET);
  }

  // 排行颜色和金额显示随当前视图状态更新，不写入统计数据。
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

              // 分类排行：占比的内容有变化时按内容生成的键重新创建对应的行
              ForEach(this.shares, (share: CategoryShare) => {
                this.ShareRow(share)
              }, (share: CategoryShare) => JSON.stringify(share))
            }
          }
          .width('100%')
          .padding(StyleConstants.PAGE_PADDING)
          .borderRadius(StyleConstants.CARD_RADIUS)
          .backgroundColor(StyleConstants.COLOR_CARD)

          // 每日趋势。画布始终挂在界面上，不放进条件分支：没有数据时也由它自己画出提示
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
