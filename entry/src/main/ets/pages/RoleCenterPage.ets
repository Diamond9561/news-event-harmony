import { router, promptAction } from '@kit.ArkUI';
import { PageHeader } from '../components/PageHeader';
import {
  DIVIDER,
  PAGE_BG,
  PRIMARY,
  PRIMARY_SOFT,
  SURFACE,
  TEXT_LIGHT,
  TEXT_MAIN,
  TEXT_SUB
} from '../constants/Constants';
import {
  DataResult,
  EventItem,
  NewsItem,
  RoleRouteParams,
  RouteIdParams
} from '../models/Models';
import { MOCK_EVENTS, MOCK_NEWS } from '../testdata/MockData';
import { formatDate } from '../utils/AppLogic';
import { EventService, NewsService } from '../utils/DataService';
import { LocalStore } from '../utils/LocalStore';
import {
  buildRoleCenter,
  findRoleSection,
  RoleCenterData,
  RoleChart,
  RoleChartItem,
  RoleMetric,
  RoleRecord,
  RoleSection,
  RoleTable,
  RoleTableRow
} from '../utils/RoleCenter';

@CustomDialog
struct RejectReasonDialog {
  controller?: CustomDialogController;
  newsTitle: string = '';
  @State reason: string = '';
  onConfirm: (reason: string) => void = (reason: string): void => {};

  build() {
    Column({ space: 14 }) {
      Text('填写驳回理由')
        .fontSize(19)
        .fontWeight(FontWeight.Bold)
        .fontColor(TEXT_MAIN)
        .width('100%')
      Text(this.newsTitle)
        .fontSize(13)
        .fontColor(TEXT_SUB)
        .lineHeight(20)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
      TextInput({ text: $$this.reason, placeholder: '请输入具体驳回原因（至少 2 个字）' })
        .width('100%')
        .height(76)
        .fontSize(14)
        .placeholderColor(TEXT_SUB)
        .backgroundColor('#F3F5F9')
        .borderRadius(12)
        .padding(12)
        .onChange((value: string) => {
          this.reason = value;
        })
      Row({ space: 10 }) {
        Button('取消')
          .layoutWeight(1)
          .height(44)
          .fontColor(TEXT_MAIN)
          .backgroundColor('#EDF0F5')
          .borderRadius(12)
          .onClick(() => {
            this.controller?.close();
          })
        Button('确认驳回')
          .layoutWeight(1)
          .height(44)
          .fontColor('#FFFFFF')
          .backgroundColor(PRIMARY)
          .borderRadius(12)
          .enabled(this.reason.trim().length >= 2)
          .opacity(this.reason.trim().length >= 2 ? 1.0 : 0.45)
          .onClick(() => {
            this.onConfirm(this.reason.trim());
            this.controller?.close();
          })
      }
      .width('100%')
    }
    .width('88%')
    .padding(18)
    .backgroundColor(SURFACE)
    .borderRadius(18)
  }
}

@Entry
@Component
struct RoleCenterPage {
  @State roleCode: string = 'USER';
  @State sectionKey: string = 'history';
  @State news: NewsItem[] = MOCK_NEWS.slice();
  @State events: EventItem[] = MOCK_EVENTS.slice();
  @State roleData: RoleCenterData = buildRoleCenter('USER', MOCK_NEWS, MOCK_EVENTS, [], [], []);
  @State section: RoleSection = buildRoleCenter('USER', MOCK_NEWS, MOCK_EVENTS, [], [], []).sections[0];
  @State loading: boolean = true;
  @State rejectNewsTitle: string = '';
  private pageTitle: string = '个人中心';
  private rejectNewsId: number = 0;
  private rejectController: CustomDialogController = new CustomDialogController({
    builder: RejectReasonDialog({
      newsTitle: this.rejectNewsTitle,
      onConfirm: (reason: string): void => {
        this.saveDecision(this.rejectNewsId, 'rejected', reason);
      }
    }),
    autoCancel: true,
    customStyle: true,
    alignment: DialogAlignment.Center
  });

  aboutToAppear(): void {
    const params: RoleRouteParams = router.getParams() as RoleRouteParams;
    if (params !== undefined) {
      this.roleCode = params.roleCode;
      this.sectionKey = params.sectionKey;
      this.pageTitle = params.title;
    }
    this.refreshSection();
    this.loadData();
  }

  private refreshSection(): void {
    this.roleData = buildRoleCenter(this.roleCode, this.news, this.events,
      LocalStore.getHistoryIds(), LocalStore.getFavoriteIds(), LocalStore.getReviewDecisions());
    const target: RoleSection | undefined = findRoleSection(this.roleData, this.sectionKey);
    if (target !== undefined) {
      this.section = target;
    }
  }

  private async loadData(): Promise<void> {
    this.loading = true;
    const newsPromise: Promise<DataResult<NewsItem[]>> = NewsService.loadNews();
    const eventPromise: Promise<DataResult<EventItem[]>> = EventService.loadEvents();
    const newsResult: DataResult<NewsItem[]> = await newsPromise;
    const eventResult: DataResult<EventItem[]> = await eventPromise;
    this.news = newsResult.data;
    this.events = eventResult.data;
    this.refreshSection();
    this.loading = false;
  }

  private openRecord(record: RoleRecord): void {
    if (record.newsId > 0) {
      LocalStore.addHistory(record.newsId);
      const params: RouteIdParams = { id: record.newsId };
      router.pushUrl({ url: 'pages/NewsDetailPage', params: params });
    } else if (record.eventId > 0) {
      const params: RouteIdParams = { id: record.eventId };
      router.pushUrl({ url: 'pages/EventDetailPage', params: params });
    }
  }

  private openMetric(metric: RoleMetric): void {
    const target: RoleSection | undefined = findRoleSection(this.roleData, metric.targetKey);
    if (target !== undefined) {
      this.section = target;
      this.sectionKey = target.key;
      this.pageTitle = metric.label;
    }
  }

  private confirmApprove(record: RoleRecord): void {
    AlertDialog.show({
      title: '通过审核',
      message: '确认通过《' + record.title + '》吗？通过后将从待办移入审核记录。',
      autoCancel: true,
      alignment: DialogAlignment.Center,
      primaryButton: { value: '取消', action: () => {} },
      secondaryButton: {
        value: '确认通过',
        fontColor: PRIMARY,
        action: () => {
          this.saveDecision(record.newsId, 'approved', '来源、正文与图片核对通过');
        }
      }
    });
  }

  private openReject(record: RoleRecord): void {
    this.rejectNewsId = record.newsId;
    this.rejectNewsTitle = record.title;
    this.rejectController.open();
  }

  private async saveDecision(newsId: number, decision: string, reason: string): Promise<void> {
    const success: boolean = await LocalStore.saveReviewDecision(newsId, decision, reason);
    if (!success) {
      promptAction.showToast({ message: '审核决定保存失败，请重试', duration: 1800 });
      return;
    }
    this.refreshSection();
    promptAction.showToast({
      message: decision === 'approved' ? '审核通过，已移入审核记录' : '已驳回并记录理由', duration: 1800
    });
  }

  private maxChartValue(chart: RoleChart): number {
    let maxValue: number = 0;
    for (let index: number = 0; index < chart.items.length; index++) {
      if (chart.items[index].value > maxValue) {
        maxValue = chart.items[index].value;
      }
    }
    return maxValue;
  }

  private chartWidth(chart: RoleChart, value: number): string {
    const maxValue: number = this.maxChartValue(chart);
    return (maxValue > 0 ? value / maxValue * 100 : 0) + '%';
  }

  private displayTime(time: string): string {
    return time.length >= 10 ? formatDate(time) : time;
  }

  @Builder
  metricCard(metric: RoleMetric) {
    Column({ space: 5 }) {
      Text(metric.value.toString())
        .fontSize(25)
        .fontWeight(FontWeight.Bold)
        .fontColor(metric.color)
      Text(metric.label)
        .fontSize(11)
        .fontColor(TEXT_SUB)
      Text('查看明细  ›')
        .fontSize(9)
        .fontColor(metric.color)
    }
    .width('31.5%')
    .padding({ top: 12, bottom: 11 })
    .margin({ bottom: 8 })
    .backgroundColor(SURFACE)
    .borderRadius(14)
    .border({ width: 1, color: DIVIDER })
    .onClick(() => {
      this.openMetric(metric);
    })
  }

  @Builder
  chartCard(chart: RoleChart) {
    Column({ space: 9 }) {
      Column({ space: 2 }) {
        Text(chart.title)
          .fontSize(16)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
          .width('100%')
        Text(chart.subtitle)
          .fontSize(10)
          .fontColor(TEXT_SUB)
          .width('100%')
      }
      ForEach(chart.items, (item: RoleChartItem) => {
        Row({ space: 7 }) {
          Text(item.label)
            .fontSize(11)
            .fontColor(TEXT_SUB)
            .width(66)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
          Stack({ alignContent: Alignment.Start }) {
            Row().width('100%').height(9).backgroundColor('#EDF0F5').borderRadius(5)
            Row().width(this.chartWidth(chart, item.value)).height(9).backgroundColor(item.color).borderRadius(5)
          }
          .layoutWeight(1)
          .height(9)
          Text(item.value.toString())
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor(item.color)
            .width(30)
            .textAlign(TextAlign.End)
        }
        .width('100%')
      }, (item: RoleChartItem) => chart.key + '-' + item.label)
    }
    .width('100%')
    .padding(13)
    .backgroundColor(SURFACE)
    .borderRadius(15)
    .border({ width: 1, color: DIVIDER })
  }

  @Builder
  researchTable(table: RoleTable) {
    Column({ space: 8 }) {
      Text(table.title)
        .fontSize(16)
        .fontWeight(FontWeight.Bold)
        .fontColor(TEXT_MAIN)
        .width('100%')
      Row() {
        ForEach(table.columns, (column: string, index: number) => {
          Text(column)
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor(TEXT_SUB)
            .width(index === 0 ? '40%' : '20%')
            .textAlign(index === 0 ? TextAlign.Start : TextAlign.Center)
        }, (column: string) => table.title + '-col-' + column)
      }
      .width('100%')
      .padding({ top: 7, bottom: 7 })
      Divider().color(DIVIDER)
      ForEach(table.rows, (row: RoleTableRow) => {
        Row() {
          ForEach(row.cells, (cell: string, index: number) => {
            Text(cell)
              .fontSize(10)
              .fontColor(index === 0 ? TEXT_MAIN : TEXT_SUB)
              .fontWeight(index === 0 ? FontWeight.Medium : FontWeight.Regular)
              .width(index === 0 ? '40%' : '20%')
              .maxLines(index === 0 ? 2 : 1)
              .textAlign(index === 0 ? TextAlign.Start : TextAlign.Center)
          }, (cell: string, index: number) => row.key + '-cell-' + index.toString())
        }
        .width('100%')
        .padding({ top: 7, bottom: 7 })
        .border({ width: { bottom: 1 }, color: '#EEF1F5' })
      }, (row: RoleTableRow) => row.key)
    }
    .width('100%')
    .padding(13)
    .backgroundColor(SURFACE)
    .borderRadius(15)
    .border({ width: 1, color: DIVIDER })
  }

  @Builder
  recordContent(record: RoleRecord) {
    Column({ space: 7 }) {
      Row({ space: 7 }) {
        if (record.pinned) {
          Text('♥').fontSize(15).fontColor(PRIMARY)
        }
        Text(record.title)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
          .lineHeight(21)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        Text(record.badge)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor(record.badgeColor)
          .backgroundColor(record.badge === '重点关注' || record.badge === '已驳回' ? PRIMARY_SOFT : '#F0F3F8')
          .padding({ left: 7, right: 7, top: 4, bottom: 4 })
          .borderRadius(8)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      if (record.operationType.length > 0) {
        Text('操作人：' + record.actor)
          .fontSize(12).fontColor(TEXT_SUB).width('100%')
        Text('操作类型：' + record.operationType + ' · 操作对象：' + record.objectName)
          .fontSize(12).fontColor(TEXT_SUB).lineHeight(18).width('100%')
      } else {
        Text(record.subtitle)
          .fontSize(12)
          .fontColor(TEXT_SUB)
          .lineHeight(18)
          .width('100%')
      }
      Row() {
        Text(this.displayTime(record.time))
          .fontSize(10)
          .fontColor(TEXT_LIGHT)
        Blank()
        if (record.newsId > 0 || record.eventId > 0) {
          Text(record.newsId > 0 ? '查看新闻  ›' : '查看事件  ›')
            .fontSize(11)
            .fontWeight(FontWeight.Medium)
            .fontColor(PRIMARY)
        }
      }
      .width('100%')
    }
    .width('100%')
    .onClick(() => {
      this.openRecord(record);
    })
  }

  @Builder
  recordCard(record: RoleRecord) {
    Column({ space: 10 }) {
      this.recordContent(record)
      if (this.roleCode === 'REVIEWER' && this.section.key === 'pending') {
        Row({ space: 9 }) {
          Button('通过')
            .layoutWeight(1)
            .height(38)
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor('#159957')
            .borderRadius(10)
            .onClick(() => {
              this.confirmApprove(record);
            })
          Button('驳回并填写理由')
            .layoutWeight(1)
            .height(38)
            .fontSize(13)
            .fontWeight(FontWeight.Bold)
            .fontColor(PRIMARY)
            .backgroundColor(PRIMARY_SOFT)
            .borderRadius(10)
            .onClick(() => {
              this.openReject(record);
            })
        }
        .width('100%')
      }
    }
    .width('100%')
    .padding(13)
    .backgroundColor(SURFACE)
    .borderRadius(14)
    .border({ width: 1, color: record.pinned ? '#F2C6BF' : DIVIDER })
  }

  build() {
    Column() {
      PageHeader({
        title: this.pageTitle,
        subtitle: this.roleData.heading,
        badgeText: this.section.records.length.toString() + ' 条',
        badgeColor: PRIMARY,
        badgeBackground: PRIMARY_SOFT
      })

      if (this.loading) {
        Progress({ value: 55, total: 100, type: ProgressType.Linear })
          .width('100%').height(2).color(PRIMARY)
      }

      Scroll() {
        Column({ space: 12 }) {
          Column({ space: 4 }) {
            Text(this.section.title).fontSize(20).fontWeight(FontWeight.Bold).fontColor(TEXT_MAIN).width('100%')
            Text(this.section.subtitle).fontSize(12).fontColor(TEXT_SUB).lineHeight(19).width('100%')
          }
          .width('100%')

          if (this.section.kind === 'stats') {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
              ForEach(this.section.metrics, (metric: RoleMetric) => {
                this.metricCard(metric)
              }, (metric: RoleMetric) => metric.key)
            }
            .width('100%')
            if (this.section.charts !== undefined) {
              ForEach(this.section.charts, (chart: RoleChart) => {
                this.chartCard(chart)
              }, (chart: RoleChart) => chart.key)
            }
            if (this.section.table !== undefined) {
              this.researchTable(this.section.table)
            }
            Text('统计明细记录 · ' + this.section.records.length.toString() + ' 条')
              .fontSize(13).fontWeight(FontWeight.Bold).fontColor(TEXT_MAIN).width('100%').padding({ top: 5 })
          }

          if (this.section.records.length === 0) {
            Column({ space: 10 }) {
              Text('暂无记录').fontSize(19).fontWeight(FontWeight.Bold).fontColor(TEXT_MAIN)
              Text(this.section.emptyText).fontSize(13).fontColor(TEXT_SUB).lineHeight(20)
                .textAlign(TextAlign.Center).width('82%')
            }
            .width('100%').padding({ top: 65, bottom: 65 })
          } else {
            ForEach(this.section.records, (record: RoleRecord) => {
              this.recordCard(record)
            }, (record: RoleRecord) => this.section.key + '-' + record.key)
          }
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 14, bottom: 24 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
  }
}
