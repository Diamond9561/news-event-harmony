import { router, promptAction } from '@kit.ArkUI';
import { CoverImage } from '../components/CoverImage';
import { CompactNewsRow } from '../components/NewsCard';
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
import { DataResult, EventItem, NewsItem, RouteIdParams, TimelineItem } from '../models/Models';
import { MOCK_EVENTS, MOCK_NEWS } from '../testdata/MockData';
import {
  buildTimeline,
  eventStatusColor,
  eventStatusLabel,
  formatDate
} from '../utils/AppLogic';
import { EventService, NewsService } from '../utils/DataService';

@Entry
@Component
struct EventDetailPage {
  @State event: EventItem = MOCK_EVENTS[0];
  @State timeline: TimelineItem[] = [];
  @State relatedNews: NewsItem[] = [];
  @State loading: boolean = true;
  @State offline: boolean = false;
  private eventId: number = 0;

  aboutToAppear(): void {
    const params: RouteIdParams = router.getParams() as RouteIdParams;
    this.eventId = params === undefined ? 0 : params.id;
    const cached: EventItem | undefined = MOCK_EVENTS.find((item: EventItem) => item.id === this.eventId);
    if (cached !== undefined) {
      this.event = cached;
      this.timeline = buildTimeline(cached);
      this.relatedNews = MOCK_NEWS.filter((news: NewsItem) => news.eventId === cached.id).slice(0, 5);
    }
    this.loadDetail();
  }

  private async loadDetail(): Promise<void> {
    this.loading = true;
    const eventsResult: DataResult<EventItem[]> = await EventService.loadEvents();
    const target: EventItem | undefined = eventsResult.data.find((item: EventItem) => item.id === this.eventId);
    if (target !== undefined) {
      this.event = target;
      this.timeline = buildTimeline(target);
    }
    const newsResult: DataResult<NewsItem[]> = await NewsService.loadNews();
    this.relatedNews = newsResult.data.filter((news: NewsItem) => news.eventId === this.eventId).slice(0, 5);
    this.offline = eventsResult.offline || newsResult.offline;
    this.loading = false;
  }

  private openNews(news: NewsItem): void {
    const params: RouteIdParams = { id: news.id };
    router.pushUrl({ url: 'pages/NewsDetailPage', params: params });
  }

  @Builder
  sectionTitle(eyebrow: string, title: string) {
    Column({ space: 4 }) {
      Text(eyebrow)
        .fontSize(10)
        .fontWeight(FontWeight.Bold)
        .fontColor(PRIMARY)
        .letterSpacing(1.2)
        .width('100%')
      Text(title)
        .fontSize(20)
        .fontWeight(FontWeight.Bold)
        .fontColor(TEXT_MAIN)
        .width('100%')
    }
    .width('100%')
  }

  build() {
    Column() {
      RelativeContainer() {
        Text('‹')
          .id('back')
          .fontSize(34)
          .fontColor(TEXT_MAIN)
          .width(52)
          .height(52)
          .textAlign(TextAlign.Center)
          .alignRules({
            top: { anchor: '__container__', align: VerticalAlign.Top },
            left: { anchor: '__container__', align: HorizontalAlign.Start }
          })
          .onClick(() => {
            router.back();
          })
        Text('事件详情')
          .id('title')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
          .width('100%')
          .height(52)
          .textAlign(TextAlign.Center)
          .alignRules({
            top: { anchor: '__container__', align: VerticalAlign.Top },
            middle: { anchor: '__container__', align: HorizontalAlign.Center }
          })
        Text(this.offline ? '本地' : '在线')
          .id('status')
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.offline ? '#9B5600' : '#13764A')
          .backgroundColor(this.offline ? '#FFF2D9' : '#E5F7EE')
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(8)
          .margin({ right: 14, top: 15 })
          .alignRules({
            top: { anchor: '__container__', align: VerticalAlign.Top },
            right: { anchor: '__container__', align: HorizontalAlign.End }
          })
      }
      .width('100%')
      .height(52)
      .backgroundColor(SURFACE)

      if (this.loading) {
        Progress({ value: 45, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(2)
          .color(PRIMARY)
      }

      Scroll() {
        Column({ space: 16 }) {
          Stack({ alignContent: Alignment.TopEnd }) {
            CoverImage({ src: this.event.coverImage, imageHeight: 222, radius: 18 })
            Text(eventStatusLabel(this.event.status))
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .backgroundColor(eventStatusColor(this.event.status))
              .padding({ left: 11, right: 11, top: 6, bottom: 6 })
              .borderRadius(13)
              .margin(13)
          }
          .width('100%')
          .height(222)

          Column({ space: 11 }) {
            Row({ space: 7 }) {
              Text(this.event.eventType)
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor('#246BFD')
                .backgroundColor('#EAF1FF')
                .padding({ left: 9, right: 9, top: 4, bottom: 4 })
                .borderRadius(8)
              Text(this.event.region)
                .fontSize(11)
                .fontColor(TEXT_SUB)
                .backgroundColor('#EEF1F5')
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .borderRadius(8)
              Text(this.event.focusLevel === 'high' ? '高关注' : (this.event.focusLevel === 'watch' ? '持续观察' : '常规追踪'))
                .fontSize(11)
                .fontColor(PRIMARY)
                .backgroundColor(PRIMARY_SOFT)
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .borderRadius(8)
            }
            .width('100%')

            Text(this.event.eventName)
              .fontSize(26)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT_MAIN)
              .lineHeight(35)
              .width('100%')

            Row({ space: 8 }) {
              Column({ space: 2 }) {
                Text('开始追踪')
                  .fontSize(10)
                  .fontColor(TEXT_LIGHT)
                Text(formatDate(this.event.startTime).substring(0, 10))
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(TEXT_MAIN)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Column({ space: 2 }) {
                Text('最近更新')
                  .fontSize(10)
                  .fontColor(TEXT_LIGHT)
                Text(formatDate(this.event.updateTime).substring(0, 10))
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(TEXT_MAIN)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Column({ space: 2 }) {
                Text('关联新闻')
                  .fontSize(10)
                  .fontColor(TEXT_LIGHT)
                Text(this.relatedNews.length.toString() + ' 条')
                  .fontSize(12)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(PRIMARY)
              }
              .alignItems(HorizontalAlign.Start)
            }
            .width('100%')
            .padding({ top: 10, bottom: 2 })
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)

          Column({ space: 11 }) {
            this.sectionTitle('BACKGROUND', '事件背景')
            Text(this.event.description.split('\n')[0])
              .fontSize(15)
              .fontColor(TEXT_SUB)
              .lineHeight(25)
              .width('100%')
          }
          .width('100%')
          .padding(15)
          .backgroundColor(SURFACE)
          .borderRadius(16)
          .border({ width: 1, color: DIVIDER })

          Column({ space: 11 }) {
            Row() {
              Text('最新进展')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(TEXT_MAIN)
              Blank()
              Text(eventStatusLabel(this.event.status))
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor(eventStatusColor(this.event.status))
            }
            .width('100%')
            Text(this.event.latestProgress)
              .fontSize(14)
              .fontColor(TEXT_SUB)
              .lineHeight(24)
              .width('100%')
          }
          .width('100%')
          .padding(15)
          .backgroundColor('#FFF7F4')
          .borderRadius(16)
          .border({ width: 1, color: '#F4D8D2' })

          Column({ space: 12 }) {
            this.sectionTitle('TIMELINE', '事件时间线')
            ForEach(this.timeline, (node: TimelineItem, index: number) => {
              Row({ space: 12 }) {
                Column() {
                  Stack({ alignContent: Alignment.Center }) {
                    Text((index + 1).toString())
                      .fontSize(10)
                      .fontWeight(FontWeight.Bold)
                      .fontColor('#FFFFFF')
                  }
                  .width(26)
                  .height(26)
                  .backgroundColor(index === 0 ? PRIMARY : '#14213D')
                  .borderRadius(13)
                  if (index < this.timeline.length - 1) {
                    Divider()
                      .vertical(true)
                      .strokeWidth(2)
                      .color('#DCE2EA')
                      .height(78)
                      .margin({ top: 4 })
                  }
                }
                .width(26)

                Column({ space: 5 }) {
                  Text(node.time)
                    .fontSize(10)
                    .fontColor(TEXT_LIGHT)
                  Text(node.title)
                    .fontSize(15)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(TEXT_MAIN)
                  Text(node.detail)
                    .fontSize(13)
                    .fontColor(TEXT_SUB)
                    .lineHeight(21)
                    .maxLines(4)
                    .textOverflow({ overflow: TextOverflow.Ellipsis })
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
                .padding({ bottom: 13 })
              }
              .alignItems(VerticalAlign.Top)
              .width('100%')
            }, (node: TimelineItem, index: number) => this.event.id.toString() + '-timeline-' + index.toString())
          }
          .width('100%')
          .padding(15)
          .backgroundColor(SURFACE)
          .borderRadius(16)
          .border({ width: 1, color: DIVIDER })

          Column({ space: 11 }) {
            Row() {
              Text('关联新闻')
                .fontSize(19)
                .fontWeight(FontWeight.Bold)
                .fontColor(TEXT_MAIN)
              Blank()
              Text('点击阅读全文')
                .fontSize(11)
                .fontColor(TEXT_LIGHT)
            }
            .width('100%')
            if (this.relatedNews.length === 0) {
              Text('该事件暂无关联新闻，后续报道将自动归入这里。')
                .fontSize(13)
                .fontColor(TEXT_SUB)
                .lineHeight(21)
                .width('100%')
                .padding({ top: 15, bottom: 15 })
            } else {
              ForEach(this.relatedNews, (news: NewsItem) => {
                CompactNewsRow({ item: news, onOpen: (target: NewsItem) => this.openNews(target) })
              }, (news: NewsItem) => 'event-news-' + news.id.toString())
            }
          }
          .width('100%')
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 14, bottom: 26 })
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
