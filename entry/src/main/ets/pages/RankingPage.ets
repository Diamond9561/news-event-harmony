import { router } from '@kit.ArkUI';
import { CoverImage } from '../components/CoverImage';
import {
  DIVIDER,
  NAVY,
  PAGE_BG,
  PRIMARY,
  PRIMARY_SOFT,
  SURFACE,
  TEXT_LIGHT,
  TEXT_MAIN,
  TEXT_SUB
} from '../constants/Constants';
import { DataResult, NewsItem, RouteIdParams } from '../models/Models';
import { MOCK_NEWS } from '../testdata/MockData';
import { formatCount, formatDate, heatScore } from '../utils/AppLogic';
import { NewsService } from '../utils/DataService';
import { LocalStore } from '../utils/LocalStore';

@Entry
@Component
struct RankingPage {
  @State news: NewsItem[] = MOCK_NEWS.slice().sort((left: NewsItem, right: NewsItem) =>
    heatScore(right) - heatScore(left));
  @State loading: boolean = true;
  @State offline: boolean = false;

  aboutToAppear(): void {
    this.loadRanking();
  }

  private async loadRanking(): Promise<void> {
    this.loading = true;
    const result: DataResult<NewsItem[]> = await NewsService.loadNews();
    this.news = result.data.slice().sort((left: NewsItem, right: NewsItem) =>
      heatScore(right) - heatScore(left));
    this.offline = result.offline;
    this.loading = false;
  }

  private openNews(item: NewsItem): void {
    LocalStore.addHistory(item.id);
    const params: RouteIdParams = { id: item.id };
    router.pushUrl({ url: 'pages/NewsDetailPage', params: params });
  }

  @Builder
  podiumCard(item: NewsItem, rank: number) {
    Column({ space: 6 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        CoverImage({ src: item.coverImage, imageHeight: 92, radius: 12 })
        Text(rank.toString())
          .fontSize(12)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .width(25)
          .height(25)
          .textAlign(TextAlign.Center)
          .backgroundColor(rank === 1 ? PRIMARY : (rank === 2 ? '#F39B2D' : '#687386'))
          .borderRadius(9)
          .margin(6)
      }
      .width('100%')
      .height(92)

      Text(item.title)
        .fontSize(12)
        .fontWeight(FontWeight.Bold)
        .fontColor(TEXT_MAIN)
        .lineHeight(17)
        .maxLines(2)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .width('100%')
      Text(formatCount(Math.round(heatScore(item))))
        .fontSize(10)
        .fontColor(PRIMARY)
        .width('100%')
    }
    .layoutWeight(1)
    .alignItems(HorizontalAlign.Start)
    .onClick(() => {
      this.openNews(item);
    })
  }

  build() {
    Column() {
      Row({ space: 10 }) {
        Text('‹')
          .fontSize(34)
          .fontColor(TEXT_MAIN)
          .width(42)
          .height(52)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            router.back();
          })
        Column({ space: 1 }) {
          Text('新闻热度排行')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(TEXT_MAIN)
          Text('浏览、点赞与重要议题综合计算')
            .fontSize(10)
            .fontColor(TEXT_SUB)
        }
        .alignItems(HorizontalAlign.Start)
        .layoutWeight(1)
        Text(this.offline ? '本地' : '实时')
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.offline ? '#9B5600' : '#13764A')
          .backgroundColor(this.offline ? '#FFF2D9' : '#E5F7EE')
          .padding({ left: 8, right: 8, top: 4, bottom: 4 })
          .borderRadius(8)
      }
      .width('100%')
      .padding({ left: 10, right: 14, top: 0, bottom: 0 })
      .backgroundColor(SURFACE)

      if (this.loading) {
        Progress({ value: 55, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(2)
          .color(PRIMARY)
      }

      List() {
        if (this.news.length >= 3) {
          ListItem() {
            Row({ space: 8 }) {
              this.podiumCard(this.news[1], 2)
              this.podiumCard(this.news[0], 1)
              this.podiumCard(this.news[2], 3)
            }
            .alignItems(VerticalAlign.Top)
            .width('100%')
            .padding(14)
            .backgroundColor('#FFF9F2')
            .borderRadius(18)
            .border({ width: 1, color: '#F3E6D3' })
          }
          .padding({ left: 14, right: 14, top: 14, bottom: 8 })
        }

        ListItem() {
          Row() {
            Text('完整榜单')
              .fontSize(17)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT_MAIN)
            Blank()
            Text('热度值')
              .fontSize(11)
              .fontColor(TEXT_LIGHT)
          }
          .width('100%')
          .padding({ left: 16, right: 16, top: 12, bottom: 4 })
        }

        ForEach(this.news, (item: NewsItem, index: number) => {
          ListItem() {
            Row({ space: 10 }) {
              Column({ space: 2 }) {
                Text((index + 1).toString())
                  .fontSize(index < 3 ? 21 : 17)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(index < 3 ? PRIMARY : TEXT_LIGHT)
                if (index < 3) {
                  Text('TOP')
                    .fontSize(7)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(PRIMARY)
                }
              }
              .width(30)

              Column() {
                CoverImage({ src: item.coverImage, imageHeight: 66, radius: 10 })
              }
              .width(98)
              .height(66)

              Column({ space: 5 }) {
                Text(item.title)
                  .fontSize(14)
                  .fontWeight(FontWeight.Medium)
                  .fontColor(TEXT_MAIN)
                  .lineHeight(19)
                  .maxLines(2)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                Row({ space: 5 }) {
                  Text(item.categoryName)
                    .fontSize(9)
                    .fontColor(PRIMARY)
                    .backgroundColor(PRIMARY_SOFT)
                    .padding({ left: 5, right: 5, top: 2, bottom: 2 })
                    .borderRadius(5)
                  Text(formatCount(item.viewCount) + ' 浏览')
                    .fontSize(10)
                    .fontColor(TEXT_LIGHT)
                  Text(formatDate(item.publishTime).substring(5, 10))
                    .fontSize(10)
                    .fontColor(TEXT_LIGHT)
                }
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Text(formatCount(Math.round(heatScore(item))))
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor(TEXT_SUB)
            }
            .width('100%')
            .padding(11)
            .backgroundColor(SURFACE)
            .borderRadius(14)
            .border({ width: 1, color: DIVIDER })
            .onClick(() => {
              this.openNews(item);
            })
          }
          .padding({ left: 14, right: 14, top: 5, bottom: 5 })
        }, (item: NewsItem) => item.id.toString())
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ bottom: 18 })
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
  }
}
