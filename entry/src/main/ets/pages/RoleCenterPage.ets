import { router } from '@kit.ArkUI';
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
  RoleMetric,
  RoleRecord,
  RoleSection
} from '../utils/RoleCenter';

@Entry
@Component
struct RoleCenterPage {
  @State roleCode: string = 'USER';
  @State sectionKey: string = 'history';
  @State news: NewsItem[] = MOCK_NEWS.slice();
  @State events: EventItem[] = MOCK_EVENTS.slice();
  @State roleData: RoleCenterData = buildRoleCenter('USER', MOCK_NEWS, MOCK_EVENTS, [], []);
  @State section: RoleSection = buildRoleCenter('USER', MOCK_NEWS, MOCK_EVENTS, [], []).sections[0];
  @State loading: boolean = true;
  private pageTitle: string = '个人中心';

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
      LocalStore.getHistoryIds(), LocalStore.getFavoriteIds());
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

  private metricWidth(): string {
    return this.section.metrics.length >= 5 ? '31%' : '31.5%';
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
    }
    .width(this.metricWidth())
    .padding({ top: 13, bottom: 13 })
    .margin({ bottom: 8 })
    .backgroundColor(SURFACE)
    .borderRadius(14)
    .border({ width: 1, color: DIVIDER })
  }

  @Builder
  recordCard(record: RoleRecord) {
    Column({ space: 8 }) {
      Row({ space: 7 }) {
        if (record.pinned) {
          Text('♥')
            .fontSize(15)
            .fontColor(PRIMARY)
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
          .backgroundColor(record.badge === '重点关注' ? PRIMARY_SOFT : '#F0F3F8')
          .padding({ left: 7, right: 7, top: 4, bottom: 4 })
          .borderRadius(8)
      }
      .width('100%')
      .alignItems(VerticalAlign.Top)

      Text(record.subtitle)
        .fontSize(12)
        .fontColor(TEXT_SUB)
        .lineHeight(18)
        .width('100%')
      Row() {
        Text(formatDate(record.time))
          .fontSize(10)
          .fontColor(TEXT_LIGHT)
        Blank()
        Text(record.newsId > 0 ? '查看新闻  ›' : (record.eventId > 0 ? '查看事件  ›' : ''))
          .fontSize(11)
          .fontWeight(FontWeight.Medium)
          .fontColor(PRIMARY)
      }
      .width('100%')
    }
    .width('100%')
    .padding(13)
    .backgroundColor(SURFACE)
    .borderRadius(14)
    .border({ width: 1, color: record.pinned ? '#F2C6BF' : DIVIDER })
    .onClick(() => {
      this.openRecord(record);
    })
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
          .width('100%')
          .height(2)
          .color(PRIMARY)
      }

      Scroll() {
        Column({ space: 12 }) {
          Column({ space: 4 }) {
            Text(this.section.title)
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT_MAIN)
              .width('100%')
            Text(this.section.subtitle)
              .fontSize(12)
              .fontColor(TEXT_SUB)
              .lineHeight(19)
              .width('100%')
          }
          .width('100%')

          if (this.section.kind === 'stats') {
            Flex({ wrap: FlexWrap.Wrap, justifyContent: FlexAlign.SpaceBetween }) {
              ForEach(this.section.metrics, (metric: RoleMetric) => {
                this.metricCard(metric)
              }, (metric: RoleMetric) => metric.key)
            }
            .width('100%')
            Text('统计明细记录 · ' + this.section.records.length.toString() + ' 条')
              .fontSize(13)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT_MAIN)
              .width('100%')
              .padding({ top: 5 })
          }

          if (this.section.records.length === 0) {
            Column({ space: 10 }) {
              Text('暂无记录')
                .fontSize(19)
                .fontWeight(FontWeight.Bold)
                .fontColor(TEXT_MAIN)
              Text(this.section.emptyText)
                .fontSize(13)
                .fontColor(TEXT_SUB)
                .lineHeight(20)
                .textAlign(TextAlign.Center)
                .width('82%')
            }
            .width('100%')
            .padding({ top: 65, bottom: 65 })
          } else {
            ForEach(this.section.records, (record: RoleRecord) => {
              this.recordCard(record)
            }, (record: RoleRecord) => record.key)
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
