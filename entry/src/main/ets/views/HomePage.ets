import { router, promptAction } from '@kit.ArkUI';
import { CoverImage } from '../components/CoverImage';
import { NewsCard } from '../components/NewsCard';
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
import { DataResult, NewsItem, RouteIdParams, User } from '../models/Models';
import { MOCK_NEWS } from '../testdata/MockData';
import { filterNews } from '../utils/AppLogic';
import { NewsService } from '../utils/DataService';
import { LocalStore } from '../utils/LocalStore';

const EMPTY_USER: User = { id: 0, username: '', realName: '读者', roleCode: 'USER', token: '' };

@Component
export struct HomePage {
  @StorageProp('my-user') currentUser: User = EMPTY_USER;
  @State news: NewsItem[] = MOCK_NEWS.slice();
  @State displayNews: NewsItem[] = MOCK_NEWS.slice();
  @State viewedIds: number[] = [];
  @State keyword: string = '';
  @State loading: boolean = true;
  @State offline: boolean = false;
  @State isRefreshing: boolean = false;
  @State swipeTargetId: number = 0;
  private bannerController: SwiperController = new SwiperController();

  aboutToAppear(): void {
    this.viewedIds = LocalStore.getHistoryIds();
    this.loadData(false);
  }

  private async loadData(showFallbackToast: boolean): Promise<void> {
    this.loading = true;
    const result: DataResult<NewsItem[]> = await NewsService.loadNews();
    this.news = result.data;
    this.offline = result.offline;
    this.applyFilter();
    this.loading = false;
    if (result.offline && showFallbackToast) {
      promptAction.showToast({ message: '网络不可用，已切换为本地模拟数据', duration: 2200 });
    }
  }

  private applyFilter(): void {
    this.displayNews = filterNews(this.news, this.keyword, 0);
  }

  private openDetail(item: NewsItem): void {
    const index: number = this.viewedIds.indexOf(item.id);
    if (index < 0) {
      this.viewedIds = [item.id].concat(this.viewedIds);
    }
    LocalStore.addHistory(item.id);
    const params: RouteIdParams = { id: item.id };
    router.pushUrl({ url: 'pages/NewsDetailPage', params: params });
  }

  private hideNews(id: number): void {
    this.news = this.news.filter((item: NewsItem) => item.id !== id);
    this.applyFilter();
    promptAction.showToast({ message: '已从当前列表隐藏，下拉刷新可恢复', duration: 1800 });
  }

  private isViewed(id: number): boolean {
    return this.viewedIds.indexOf(id) >= 0;
  }

  @Builder
  refreshIndicator() {
    Row({ space: 8 }) {
      LoadingProgress()
        .width(22)
        .height(22)
        .color(PRIMARY)
      Text(this.isRefreshing ? '正在获取最新报道…' : '下拉刷新新闻')
        .fontSize(12)
        .fontColor(TEXT_SUB)
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height(48)
  }

  @Builder
  swipeDelete() {
    Button('隐藏')
      .width(72)
      .height('100%')
      .fontSize(13)
      .fontColor('#FFFFFF')
      .backgroundColor(PRIMARY)
      .borderRadius(14)
      .onClick(() => {
        this.hideNews(this.swipeTargetId);
      })
  }

  @Builder
  carouselCard(item: NewsItem) {
    Stack({ alignContent: Alignment.BottomStart }) {
      CoverImage({ src: item.coverImage, imageHeight: 196, radius: 18 })
      Column({ space: 6 }) {
        Row({ space: 7 }) {
          Text(item.categoryName)
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
            .backgroundColor(PRIMARY)
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .borderRadius(8)
          Text('焦点')
            .fontSize(10)
            .fontColor('#FFFFFFCC')
        }
        Text(item.title)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .lineHeight(24)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(item.sourceName + '  ·  ' + item.publishTime.substring(5, 10))
          .fontSize(11)
          .fontColor('#FFFFFFB8')
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
      .padding({ left: 64, right: 64, top: 38, bottom: 18 })
      .linearGradient({ angle: 180, colors: [['#00000000', 0.0], ['#07101FCC', 0.60], ['#07101FEB', 1.0]] })
      .borderRadius(18)
    }
    .height(196)
    .onClick(() => {
      this.openDetail(item);
    })
  }

  @Builder
  sectionTitle(title: string, subtitle: string) {
    Row() {
      Column({ space: 2 }) {
        Text(title)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
        Text(subtitle)
          .fontSize(11)
          .fontColor(TEXT_LIGHT)
      }
      .alignItems(HorizontalAlign.Start)
      Blank()
      Text(this.offline ? '本地数据' : '实时更新')
        .fontSize(10)
        .fontColor(this.offline ? '#A65B00' : '#13764A')
        .backgroundColor(this.offline ? '#FFF2D9' : '#E5F7EE')
        .padding({ left: 8, right: 8, top: 4, bottom: 4 })
        .borderRadius(9)
    }
    .width('100%')
  }

  build() {
    Refresh({ refreshing: $$this.isRefreshing, builder: this.refreshIndicator() }) {
      List() {
        ListItem() {
          Column({ space: 14 }) {
            Row({ space: 10 }) {
              Stack({ alignContent: Alignment.Center }) {
                Text(this.currentUser.realName.length > 0 ? this.currentUser.realName.substring(0, 1) : '新')
                  .fontSize(16)
                  .fontWeight(FontWeight.Bold)
                  .fontColor('#FFFFFF')
              }
              .width(42)
              .height(42)
              .backgroundColor(NAVY)
              .borderRadius(14)

              Column({ space: 2 }) {
                Text('早上好，' + (this.currentUser.realName.length > 0 ? this.currentUser.realName : '读者'))
                  .fontSize(17)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(TEXT_MAIN)
                Text('今天也有值得关注的新变化')
                  .fontSize(12)
                  .fontColor(TEXT_SUB)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)

              Stack({ alignContent: Alignment.Center }) {
                Text('热')
                  .fontSize(14)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(PRIMARY)
              }
              .width(42)
              .height(42)
              .backgroundColor(PRIMARY_SOFT)
              .borderRadius(14)
              .onClick(() => {
                router.pushUrl({ url: 'pages/RankingPage' });
              })
            }
            .width('100%')

            Search({ value: this.keyword, placeholder: '搜索新闻标题、来源或事件' })
              .width('100%')
              .height(46)
              .textFont({ size: 14 })
              .placeholderColor(TEXT_LIGHT)
              .backgroundColor(SURFACE)
              .borderRadius(14)
              .onChange((value: string) => {
                this.keyword = value;
                this.applyFilter();
              })
              .onSubmit((value: string) => {
                this.keyword = value;
                this.applyFilter();
              })
          }
          .padding({ left: 16, right: 16, top: 14, bottom: 4 })
        }

        if (this.keyword.trim().length === 0) {
          ListItem() {
            RelativeContainer() {
              Swiper(this.bannerController) {
                ForEach(this.news.slice(0, 8), (item: NewsItem) => {
                  this.carouselCard(item)
                }, (item: NewsItem) => item.id.toString())
              }
              .id('bannerSwiper')
              .autoPlay(true)
              .interval(3500)
              .loop(true)
              .indicator(true)
              .indicatorStyle({ color: '#FFFFFF66', selectedColor: PRIMARY })
              .padding({ left: 16, right: 16 })
              .height(196)
              .width('100%')
              .alignRules({
                top: { anchor: '__container__', align: VerticalAlign.Top },
                left: { anchor: '__container__', align: HorizontalAlign.Start }
              })

              Button() {
                Stack({ alignContent: Alignment.Center }) {
                  Text('‹')
                    .fontSize(26)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#D9FFFFFF')
                    .lineHeight(30)
                    .textAlign(TextAlign.Center)
                    .translate({ x: 0, y: -1 })
                }
                .width('100%')
                .height('100%')
              }
                .id('bannerPrevious')
                .type(ButtonType.Circle)
                .width(34)
                .height(34)
                .padding(0)
                .backgroundColor('#4D14213D')
                .border({ width: 1, color: '#40FFFFFF' })
                .alignRules({
                  left: { anchor: '__container__', align: HorizontalAlign.Start },
                  top: { anchor: '__container__', align: VerticalAlign.Top }
                })
                .margin({ left: 32, top: 81 })
                .zIndex(2)
                .accessibilityText('上一张轮播图')
                .onClick(() => {
                  this.bannerController.showPrevious();
                })

              Button() {
                Stack({ alignContent: Alignment.Center }) {
                  Text('›')
                    .fontSize(26)
                    .fontWeight(FontWeight.Bold)
                    .fontColor('#D9FFFFFF')
                    .lineHeight(30)
                    .textAlign(TextAlign.Center)
                    .translate({ x: 0, y: -1 })
                }
                .width('100%')
                .height('100%')
              }
                .id('bannerNext')
                .type(ButtonType.Circle)
                .width(34)
                .height(34)
                .padding(0)
                .backgroundColor('#4D14213D')
                .border({ width: 1, color: '#40FFFFFF' })
                .alignRules({
                  right: { anchor: '__container__', align: HorizontalAlign.End },
                  top: { anchor: '__container__', align: VerticalAlign.Top }
                })
                .margin({ right: 32, top: 81 })
                .zIndex(2)
                .accessibilityText('下一张轮播图')
                .onClick(() => {
                  this.bannerController.showNext();
                })
            }
            .width('100%')
            .height(196)
          }

          ListItem() {
            Row({ space: 12 }) {
              Column({ space: 2 }) {
                Text('新闻热度排行')
                  .fontSize(15)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(TEXT_MAIN)
                Text('看看大家正在关注什么')
                  .fontSize(11)
                  .fontColor(TEXT_SUB)
              }
              .alignItems(HorizontalAlign.Start)
              .layoutWeight(1)
              Text('查看榜单  ›')
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(PRIMARY)
            }
            .width('100%')
            .padding(14)
            .backgroundColor('#FFF8EC')
            .borderRadius(14)
            .margin({ left: 16, right: 16, top: 12 })
            .onClick(() => {
              router.pushUrl({ url: 'pages/RankingPage' });
            })
          }
        }

        ListItem() {
          Column({ space: 3 }) {
            this.sectionTitle(this.keyword.trim().length > 0 ? '搜索结果' : '最新报道',
              this.keyword.trim().length > 0 ? '找到 ' + this.displayNews.length.toString() + ' 条相关内容' :
                '共 ' + this.displayNews.length.toString() + ' 条新闻 · 左滑可隐藏单条')
          }
          .padding({ left: 16, right: 16, top: 23, bottom: 8 })
        }

        if (this.displayNews.length === 0) {
          ListItem() {
            Column({ space: 10 }) {
              Text('没有找到相关新闻')
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
                .fontColor(TEXT_MAIN)
              Text('试试“新能源”“体育”或清空搜索词')
                .fontSize(13)
                .fontColor(TEXT_SUB)
              Button('清空搜索')
                .height(38)
                .fontSize(13)
                .fontColor(PRIMARY)
                .backgroundColor(PRIMARY_SOFT)
                .borderRadius(12)
                .onClick(() => {
                  this.keyword = '';
                  this.applyFilter();
                })
            }
            .width('100%')
            .padding({ top: 48, bottom: 48 })
          }
        }

        ForEach(this.displayNews, (item: NewsItem) => {
          ListItem() {
            NewsCard({ item: item, viewed: this.isViewed(item.id), onOpen: (news: NewsItem) => this.openDetail(news) })
              .padding({ left: 16, right: 16, top: 5, bottom: 5 })
          }
          .swipeAction({
            end: {
              builder: this.swipeDelete,
              onEnterActionArea: () => {
                this.swipeTargetId = item.id;
              },
              onAction: () => {
                this.hideNews(item.id);
              }
            }
          })
        }, (item: NewsItem) => item.id.toString())

        if (this.loading) {
          ListItem() {
            Row({ space: 8 }) {
              LoadingProgress()
                .width(20)
                .height(20)
                .color(PRIMARY)
              Text('正在同步在线新闻…')
                .fontSize(12)
                .fontColor(TEXT_SUB)
            }
            .justifyContent(FlexAlign.Center)
            .padding(18)
          }
        }
      }
      .divider({ strokeWidth: 0.5, color: DIVIDER, startMargin: 16, endMargin: 16 })
      .width('100%')
      .height('100%')
      .backgroundColor(PAGE_BG)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .onRefreshing(() => {
      this.loadData(true).then(() => {
        this.isRefreshing = false;
        promptAction.showToast({ message: '刷新完成', duration: 1200 });
      });
    })
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
  }
}
