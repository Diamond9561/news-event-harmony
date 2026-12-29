import { router, promptAction } from '@kit.ArkUI';
import { CompactNewsRow } from '../components/NewsCard';
import {
  BLUE,
  DIVIDER,
  NAVY,
  PAGE_BG,
  PRIMARY,
  PRIMARY_SOFT,
  SUCCESS,
  SURFACE,
  TEXT_LIGHT,
  TEXT_MAIN,
  TEXT_SUB,
  WARNING
} from '../constants/Constants';
import { CategoryItem, DataResult, EventItem, NewsItem, RouteIdParams } from '../models/Models';
import { MOCK_CATEGORIES, MOCK_EVENTS, MOCK_NEWS } from '../testdata/MockData';
import {
  buildDashboard,
  CategoryAnalytics,
  DashboardAnalytics,
  StatusAnalytics
} from '../utils/Analytics';
import { EventService, NewsService } from '../utils/DataService';
import { LocalStore } from '../utils/LocalStore';

const CATEGORY_COLORS: string[] = [
  PRIMARY, '#F08A42', '#F2B134', BLUE, '#4D8DFF',
  '#29A6A6', '#159957', '#7C5CE6', '#D45D9E', '#768397'
];

@Component
export struct DataPage {
  @State dashboard: DashboardAnalytics = buildDashboard(MOCK_NEWS, MOCK_EVENTS, MOCK_CATEGORIES);
  @State categoryBarValues: number[] = [];
  @State statusBarValues: number[] = [];
  @State chinaBarValue: number = 0;
  @State internationalBarValue: number = 0;
  @State loading: boolean = true;
  @State offline: boolean = false;

  aboutToAppear(): void {
    this.loadDashboard(false);
  }

  private resetBars(): void {
    const categoryZeros: number[] = [];
    for (let index: number = 0; index < this.dashboard.categories.length; index++) {
      categoryZeros.push(0);
    }
    const statusZeros: number[] = [];
    for (let index: number = 0; index < this.dashboard.statuses.length; index++) {
      statusZeros.push(0);
    }
    this.categoryBarValues = categoryZeros;
    this.statusBarValues = statusZeros;
    this.chinaBarValue = 0;
    this.internationalBarValue = 0;
  }

  private playBarAnimation(): void {
    const categoryTargets: number[] = [];
    for (let index: number = 0; index < this.dashboard.categories.length; index++) {
      categoryTargets.push(this.dashboard.categories[index].ratio);
    }
    const statusTargets: number[] = [];
    for (let index: number = 0; index < this.dashboard.statuses.length; index++) {
      statusTargets.push(this.dashboard.statuses[index].ratio);
    }
    animateTo({ duration: 700, curve: Curve.EaseOut }, () => {
      this.categoryBarValues = categoryTargets;
      this.statusBarValues = statusTargets;
      this.chinaBarValue = this.dashboard.region.chinaRatio;
      this.internationalBarValue = this.dashboard.region.internationalRatio;
    });
  }

  private scheduleAnimation(): void {
    this.resetBars();
    setTimeout(() => {
      this.playBarAnimation();
    }, 80);
  }

  private async loadDashboard(showToast: boolean): Promise<void> {
    this.loading = true;
    this.scheduleAnimation();
    const newsPromise: Promise<DataResult<NewsItem[]>> = NewsService.loadNews();
    const eventPromise: Promise<DataResult<EventItem[]>> = EventService.loadEvents();
    const categoryPromise: Promise<DataResult<CategoryItem[]>> = NewsService.loadCategories();
    const newsResult: DataResult<NewsItem[]> = await newsPromise;
    const eventResult: DataResult<EventItem[]> = await eventPromise;
    const categoryResult: DataResult<CategoryItem[]> = await categoryPromise;
    this.dashboard = buildDashboard(newsResult.data, eventResult.data, categoryResult.data);
    this.offline = newsResult.offline || eventResult.offline || categoryResult.offline;
    this.loading = false;
    this.scheduleAnimation();
    if (this.offline && showToast) {
      promptAction.showToast({ message: '数据接口不可用，已切换为本地真实副本', duration: 2000 });
    }
  }

  private barWidth(value: number): string {
    return Math.max(0, Math.min(1, value)) * 100 + '%';
  }

  private categoryRatio(index: number): number {
    return index < this.categoryBarValues.length ? this.categoryBarValues[index] : 0;
  }

  private statusRatio(index: number): number {
    return index < this.statusBarValues.length ? this.statusBarValues[index] : 0;
  }

  private categoryColor(index: number): string {
    return CATEGORY_COLORS[index % CATEGORY_COLORS.length];
  }

  private openNews(item: NewsItem): void {
    LocalStore.addHistory(item.id);
    const params: RouteIdParams = { id: item.id };
    router.pushUrl({ url: 'pages/NewsDetailPage', params: params });
  }

  @Builder
  summaryCard(value: string, label: string, color: string) {
    Column({ space: 4 }) {
      Text(value)
        .fontSize(23)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
      Text(label)
        .fontSize(10)
        .fontColor(TEXT_SUB)
    }
    .layoutWeight(1)
    .padding({ top: 12, bottom: 12 })
    .backgroundColor(SURFACE)
    .borderRadius(14)
    .border({ width: 1, color: DIVIDER })
  }

  @Builder
  sectionHeader(title: string, subtitle: string) {
    Row() {
      Column({ space: 2 }) {
        Text(title)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
        Text(subtitle)
          .fontSize(11)
          .fontColor(TEXT_SUB)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
    }
    .width('100%')
  }

  @Builder
  categoryRow(item: CategoryAnalytics, index: number) {
    Row({ space: 8 }) {
      Text(item.name)
        .fontSize(12)
        .fontWeight(item.code === 'news' ? FontWeight.Bold : FontWeight.Regular)
        .fontColor(item.code === 'news' ? PRIMARY : TEXT_MAIN)
        .width(54)
        .maxLines(1)
      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(10)
          .backgroundColor('#EDF0F5')
          .borderRadius(5)
        Row()
          .width(this.barWidth(this.categoryRatio(index)))
          .height(10)
          .backgroundColor(this.categoryColor(index))
          .borderRadius(5)
      }
      .layoutWeight(1)
      .height(10)

      Text(item.count.toString() + ' 条')
        .fontSize(11)
        .fontWeight(FontWeight.Medium)
        .fontColor(TEXT_SUB)
        .width(40)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .height(29)
  }

  @Builder
  statusRow(item: StatusAnalytics, index: number) {
    Row({ space: 8 }) {
      Row({ space: 5 }) {
        Row()
          .width(7)
          .height(7)
          .backgroundColor(item.color)
          .borderRadius(4)
        Text(item.label)
          .fontSize(12)
          .fontColor(TEXT_MAIN)
          .maxLines(1)
      }
      .width(82)

      Stack({ alignContent: Alignment.Start }) {
        Row()
          .width('100%')
          .height(10)
          .backgroundColor('#EDF0F5')
          .borderRadius(5)
        Row()
          .width(this.barWidth(this.statusRatio(index)))
          .height(10)
          .backgroundColor(item.color)
          .borderRadius(5)
      }
      .layoutWeight(1)
      .height(10)

      Text(item.count.toString())
        .fontSize(12)
        .fontWeight(FontWeight.Bold)
        .fontColor(item.color)
        .width(28)
        .textAlign(TextAlign.End)
    }
    .width('100%')
    .height(32)
  }

  build() {
    Column() {
      Column({ space: 12 }) {
        Row({ space: 10 }) {
          Column({ space: 3 }) {
            Row({ space: 7 }) {
              Text('数据洞察')
                .fontSize(26)
                .fontWeight(FontWeight.Bold)
                .fontColor(TEXT_MAIN)
              Text(this.offline ? '本地数据' : '实时数据')
                .fontSize(10)
                .fontWeight(FontWeight.Bold)
                .fontColor(this.offline ? '#9B5600' : '#13764A')
                .backgroundColor(this.offline ? '#FFF2D9' : '#E5F7EE')
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .borderRadius(9)
            }
            Text('新闻结构、事件状态、热度与地区分布')
              .fontSize(12)
              .fontColor(TEXT_SUB)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Button('刷新')
            .height(36)
            .fontSize(12)
            .fontColor(PRIMARY)
            .backgroundColor(PRIMARY_SOFT)
            .borderRadius(11)
            .enabled(!this.loading)
            .onClick(() => {
              this.loadDashboard(true);
            })
        }
        .width('100%')

        if (this.loading) {
          Progress({ value: 55, total: 100, type: ProgressType.Linear })
            .width('100%')
            .height(2)
            .color(PRIMARY)
        }
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 17, bottom: 8 })

      Scroll() {
        Column({ space: 13 }) {
          Row({ space: 8 }) {
            this.summaryCard(this.dashboard.totalNews.toString(), '新闻总数', PRIMARY)
            this.summaryCard(this.dashboard.totalEvents.toString(), '事件总数', BLUE)
            this.summaryCard(this.dashboard.region.chinaPercentText, '中国新闻占比', SUCCESS)
          }
          .width('100%')

          Column({ space: 10 }) {
            this.sectionHeader('新闻分类占比', '新闻资讯为全部新闻汇总，其余为 9 个分类条数')
            ForEach(this.dashboard.categories, (item: CategoryAnalytics, index: number) => {
              this.categoryRow(item, index)
            }, (item: CategoryAnalytics) => 'category-' + item.id.toString())
          }
          .width('100%')
          .padding(14)
          .backgroundColor(SURFACE)
          .borderRadius(17)
          .border({ width: 1, color: DIVIDER })

          Column({ space: 10 }) {
            this.sectionHeader('事件状态统计', '追踪中、阶段性完成、已结束与暂停追踪')
            ForEach(this.dashboard.statuses, (item: StatusAnalytics, index: number) => {
              this.statusRow(item, index)
            }, (item: StatusAnalytics) => 'status-' + item.status)
          }
          .width('100%')
          .padding(14)
          .backgroundColor(SURFACE)
          .borderRadius(17)
          .border({ width: 1, color: DIVIDER })

          Column({ space: 12 }) {
            this.sectionHeader('中国 / 国际占比', '按新闻 region 字段统计，非中国地区归入国际')
            Row() {
              Row()
                .width(this.barWidth(this.chinaBarValue))
                .height(16)
                .backgroundColor(BLUE)
              Row()
                .width(this.barWidth(this.internationalBarValue))
                .height(16)
                .backgroundColor(PRIMARY)
            }
            .width('100%')
            .height(16)
            .backgroundColor('#EDF0F5')
            .borderRadius(8)
            .clip(true)

            Row({ space: 8 }) {
              Column({ space: 3 }) {
                Row({ space: 6 }) {
                  Row().width(9).height(9).backgroundColor(BLUE).borderRadius(5)
                  Text('中国')
                    .fontSize(13)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(TEXT_MAIN)
                }
                Text(this.dashboard.region.chinaCount.toString() + ' 条 · ' +
                  this.dashboard.region.chinaPercentText)
                  .fontSize(11)
                  .fontColor(TEXT_SUB)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Column({ space: 3 }) {
                Row({ space: 6 }) {
                  Row().width(9).height(9).backgroundColor(PRIMARY).borderRadius(5)
                  Text('国际')
                    .fontSize(13)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(TEXT_MAIN)
                }
                Text(this.dashboard.region.internationalCount.toString() + ' 条 · ' +
                  this.dashboard.region.internationalPercentText)
                  .fontSize(11)
                  .fontColor(TEXT_SUB)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
            }
            .width('100%')
          }
          .width('100%')
          .padding(14)
          .backgroundColor(SURFACE)
          .borderRadius(17)
          .border({ width: 1, color: DIVIDER })

          Column({ space: 8 }) {
            Row() {
              Column({ space: 2 }) {
                Text('热度排行 Top10')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(TEXT_MAIN)
                Text('点击任意新闻进入详情')
                  .fontSize(11)
                  .fontColor(TEXT_SUB)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Text('TOP 10')
                .fontSize(10)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
                .backgroundColor(NAVY)
                .padding({ left: 9, right: 9, top: 5, bottom: 5 })
                .borderRadius(9)
            }
            .width('100%')

            ForEach(this.dashboard.topNews, (item: NewsItem, index: number) => {
              CompactNewsRow({ item: item, rank: index + 1, onOpen: (news: NewsItem) => this.openNews(news) })
            }, (item: NewsItem) => 'dashboard-top-' + item.id.toString())
          }
          .width('100%')
          .padding(14)
          .backgroundColor(SURFACE)
          .borderRadius(17)
          .border({ width: 1, color: DIVIDER })

          Text('数据优先读取后端接口；接口失败时自动使用本地真实响应副本，图表数字随数据源同步计算。')
            .fontSize(10)
            .fontColor(TEXT_LIGHT)
            .lineHeight(17)
            .textAlign(TextAlign.Center)
            .width('100%')
            .padding({ left: 14, right: 14, bottom: 14 })
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 5, bottom: 12 })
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
