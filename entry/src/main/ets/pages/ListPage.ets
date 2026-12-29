import { router } from '@kit.ArkUI';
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
import { DataResult, ListRouteParams, NewsItem, RouteIdParams } from '../models/Models';
import { MOCK_NEWS } from '../testdata/MockData';
import { heatScore } from '../utils/AppLogic';
import { NewsService } from '../utils/DataService';
import { LocalStore } from '../utils/LocalStore';

@Entry
@Component
struct ListPage {
  @State title: string = '我的内容';
  @State listType: string = 'recommend';
  @State news: NewsItem[] = MOCK_NEWS.slice();
  @State visibleNews: NewsItem[] = MOCK_NEWS.slice(0, 8);
  @State loading: boolean = true;

  aboutToAppear(): void {
    const params: ListRouteParams = router.getParams() as ListRouteParams;
    if (params !== undefined) {
      this.title = params.title;
      this.listType = params.type;
    }
    this.applyType();
    this.loadData();
  }

  private async loadData(): Promise<void> {
    this.loading = true;
    const result: DataResult<NewsItem[]> = await NewsService.loadNews();
    this.news = result.data;
    this.applyType();
    this.loading = false;
  }

  private newsById(id: number): NewsItem | undefined {
    return this.news.find((item: NewsItem) => item.id === id);
  }

  private itemsFromIds(ids: number[]): NewsItem[] {
    const items: NewsItem[] = [];
    for (let index: number = 0; index < ids.length; index++) {
      const item: NewsItem | undefined = this.newsById(ids[index]);
      if (item !== undefined) {
        items.push(item);
      }
    }
    return items;
  }

  private applyType(): void {
    if (this.listType === 'favorites') {
      this.visibleNews = this.itemsFromIds(LocalStore.getFavoriteIds());
    } else if (this.listType === 'history') {
      this.visibleNews = this.itemsFromIds(LocalStore.getHistoryIds());
    } else if (this.listType === 'messages') {
      this.visibleNews = this.news.slice().sort((left: NewsItem, right: NewsItem) =>
        heatScore(right) - heatScore(left)).slice(0, 6);
    } else if (this.listType === 'follows' || this.listType === 'analyst') {
      this.visibleNews = this.news.filter((item: NewsItem) => item.eventId !== undefined).slice(0, 12);
    } else if (this.listType === 'editor') {
      this.visibleNews = this.news.slice(0, 10);
    } else if (this.listType === 'reviewer') {
      this.visibleNews = this.news.slice(5, 15);
    } else if (this.listType === 'admin') {
      this.visibleNews = this.news.slice(0, 12);
    } else {
      this.visibleNews = this.news.slice().sort((left: NewsItem, right: NewsItem) =>
        heatScore(right) - heatScore(left)).slice(0, 8);
    }
  }

  private subtitle(): string {
    switch (this.listType) {
      case 'favorites':
        return '收藏内容保存在本机 relationalStore，离线也能再次打开';
      case 'history':
        return '按最近阅读顺序排列，点击任意新闻继续阅读';
      case 'messages':
        return '重要事件与高热度报道进展提醒';
      case 'editor':
        return '近期发布稿件与编辑工作队列';
      case 'reviewer':
        return '待复核内容与发布质量检查';
      case 'admin':
        return '全站新闻与事件运行概览';
      case 'analyst':
        return '持续追踪事件及关联报道';
      case 'follows':
        return '已关注领域的最新报道';
      default:
        return '结合热度与事件价值整理的阅读推荐';
    }
  }

  private openNews(item: NewsItem): void {
    LocalStore.addHistory(item.id);
    const params: RouteIdParams = { id: item.id };
    router.pushUrl({ url: 'pages/NewsDetailPage', params: params });
  }

  private goDiscover(): void {
    AppStorage.setOrCreate('main-tab-index', 0);
    router.back();
  }

  build() {
    Column() {
      Row({ space: 10 }) {
        Text('‹')
          .fontSize(34)
          .fontColor(TEXT_MAIN)
          .width(42)
          .height(58)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            router.back();
          })
        Column({ space: 2 }) {
          Text(this.title)
            .fontSize(21)
            .fontWeight(FontWeight.Bold)
            .fontColor(TEXT_MAIN)
          Text(this.subtitle())
            .fontSize(10)
            .fontColor(TEXT_SUB)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)

        Text(this.visibleNews.length.toString() + ' 条')
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor(PRIMARY)
          .backgroundColor(PRIMARY_SOFT)
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .borderRadius(9)
      }
      .width('100%')
      .padding({ left: 10, right: 14, top: 0, bottom: 0 })
      .backgroundColor(SURFACE)

      if (this.loading) {
        Progress({ value: 50, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(2)
          .color(PRIMARY)
      }

      if (this.listType === 'messages') {
        Row({ space: 9 }) {
          Text('通知')
            .fontSize(11)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(PRIMARY)
            .padding({ left: 8, right: 8, top: 4, bottom: 4 })
            .borderRadius(8)
          Text('今日为你整理了 ' + this.visibleNews.length.toString() + ' 条值得关注的事件与报道')
            .fontSize(12)
            .fontColor(TEXT_MAIN)
            .layoutWeight(1)
        }
        .width('100%')
        .padding(12)
        .backgroundColor('#FFF6EC')
        .borderRadius(13)
        .margin({ left: 14, right: 14, top: 12 })
      }

      if (this.listType === 'admin') {
        Row({ space: 8 }) {
          this.statBox(this.news.length.toString(), '新闻')
          this.statBox('25', '事件')
          this.statBox('5', '角色')
          this.statBox('82', '已发布')
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 12 })
      }

      if (this.visibleNews.length === 0) {
        Column({ space: 12 }) {
          Text(this.listType === 'favorites' ? '还没有收藏新闻' : '还没有观看记录')
            .fontSize(19)
            .fontWeight(FontWeight.Bold)
            .fontColor(TEXT_MAIN)
          Text(this.listType === 'favorites' ? '打开任意新闻详情，点击底部“收藏”即可在这里找到。' :
            '阅读新闻后会自动记录在这里，方便稍后继续阅读。')
            .fontSize(13)
            .fontColor(TEXT_SUB)
            .textAlign(TextAlign.Center)
            .lineHeight(20)
            .width('78%')
          Button('去首页发现新闻')
            .height(42)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor(PRIMARY)
            .borderRadius(13)
            .onClick(() => {
              this.goDiscover();
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .padding({ bottom: 60 })
      } else {
        List({ space: 9 }) {
          ForEach(this.visibleNews, (item: NewsItem, index: number) => {
            ListItem() {
              CompactNewsRow({
                item: item,
                rank: this.listType === 'favorites' || this.listType === 'history' ? 0 : index + 1,
                onOpen: (news: NewsItem) => this.openNews(news)
              })
            }
            .padding({ left: 14, right: 14 })
          }, (item: NewsItem) => this.listType + '-' + item.id.toString())
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ top: 12, bottom: 18 })
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
  }

  @Builder
  statBox(value: string, label: string) {
    Column({ space: 2 }) {
      Text(value)
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(PRIMARY)
      Text(label)
        .fontSize(9)
        .fontColor(TEXT_SUB)
    }
    .layoutWeight(1)
    .padding({ top: 8, bottom: 8 })
    .backgroundColor(SURFACE)
    .borderRadius(10)
    .border({ width: 1, color: DIVIDER })
  }
}
