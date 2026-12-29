import { router, promptAction } from '@kit.ArkUI';
import { CoverImage } from '../components/CoverImage';
import { ImagePreviewDialog } from '../components/ImagePreviewDialog';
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
import { DataResult, NewsItem, RouteIdParams } from '../models/Models';
import { MOCK_NEWS } from '../testdata/MockData';
import { formatCount, formatDate, splitParagraphs } from '../utils/AppLogic';
import { NewsService } from '../utils/DataService';
import { LocalStore } from '../utils/LocalStore';

@Entry
@Component
struct NewsDetailPage {
  @State item: NewsItem = MOCK_NEWS[0];
  @State relatedNews: NewsItem[] = [];
  @State loading: boolean = true;
  @State offline: boolean = false;
  @State liked: boolean = false;
  @State likeCount: number = 0;
  @State favorite: boolean = false;
  @State likeScale: number = 1.0;
  @State previewUrl: string = '';
  @State previewCaption: string = '图片预览';
  private newsId: number = 0;
  private previewController: CustomDialogController = new CustomDialogController({
    builder: ImagePreviewDialog({ imageUrl: this.previewUrl, caption: this.previewCaption }),
    autoCancel: true,
    customStyle: true,
    alignment: DialogAlignment.Center
  });

  aboutToAppear(): void {
    const params: RouteIdParams = router.getParams() as RouteIdParams;
    this.newsId = params === undefined ? 0 : params.id;
    const cached: NewsItem | undefined = MOCK_NEWS.find((news: NewsItem) => news.id === this.newsId);
    if (cached !== undefined) {
      this.item = cached;
      this.likeCount = cached.likeCount;
    }
    this.favorite = LocalStore.isFavorite(this.newsId);
    LocalStore.addHistory(this.newsId);
    this.loadDetail();
  }

  private async loadDetail(): Promise<void> {
    this.loading = true;
    const result: DataResult<NewsItem | undefined> = await NewsService.loadNewsDetail(this.newsId);
    if (result.data !== undefined) {
      this.item = result.data;
      this.likeCount = result.data.likeCount;
      this.offline = result.offline;
      this.favorite = LocalStore.isFavorite(result.data.id);
      if (result.data.eventId !== undefined) {
        this.relatedNews = await NewsService.loadRelatedNews(result.data.eventId, result.data.id);
      }
    } else {
      promptAction.showToast({ message: '这条新闻暂不可用', duration: 1800 });
    }
    this.loading = false;
  }

  private openPreview(url: string, caption: string): void {
    this.previewUrl = url;
    this.previewCaption = caption;
    this.previewController.open();
  }

  private toggleLike(): void {
    this.liked = !this.liked;
    this.likeCount = this.likeCount + (this.liked ? 1 : -1);
    animateTo({ duration: 150, curve: Curve.EaseOut }, () => {
      this.likeScale = 1.22;
    });
    animateTo({ duration: 180, delay: 160, curve: Curve.EaseOut }, () => {
      this.likeScale = 1.0;
    });
  }

  private async toggleFavorite(): Promise<void> {
    this.favorite = await LocalStore.toggleFavorite(this.item.id);
    promptAction.showToast({
      message: this.favorite ? '已收藏，可在“我的收藏”查看' : '已取消收藏',
      duration: 1500
    });
  }

  private openRelated(news: NewsItem): void {
    const params: RouteIdParams = { id: news.id };
    router.pushUrl({ url: 'pages/NewsDetailPage', params: params });
  }

  @Builder
  imageBlock(src: string, caption: string, credit: string) {
    Column({ space: 6 }) {
      CoverImage({ src: src, imageHeight: 210, radius: 16 })
        .onClick(() => {
          this.openPreview(src, caption);
        })
      Row({ space: 6 }) {
        Text(caption.length > 0 ? caption : '点击图片可放大查看')
          .fontSize(11)
          .fontColor(TEXT_SUB)
          .layoutWeight(1)
        Text('点击放大')
          .fontSize(10)
          .fontColor(PRIMARY)
      }
      .width('100%')
      if (credit.length > 0) {
        Text(credit)
          .fontSize(10)
          .fontColor(TEXT_LIGHT)
          .width('100%')
      }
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

        Text('新闻详情')
          .id('title')
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
          .height(52)
          .width('100%')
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
        Column({ space: 14 }) {
          this.imageBlock(this.item.coverImage,
            this.item.imageCaption === undefined ? '新闻封面图' : this.item.imageCaption,
            this.item.imageCredit === undefined ? '' : this.item.imageCredit)

          Column({ space: 10 }) {
            Row({ space: 7 }) {
              Text(this.item.categoryName)
                .fontSize(11)
                .fontWeight(FontWeight.Bold)
                .fontColor('#FFFFFF')
                .backgroundColor(PRIMARY)
                .padding({ left: 9, right: 9, top: 4, bottom: 4 })
                .borderRadius(8)
              Text(this.item.region)
                .fontSize(11)
                .fontColor(TEXT_SUB)
                .backgroundColor('#EEF1F5')
                .padding({ left: 8, right: 8, top: 4, bottom: 4 })
                .borderRadius(8)
            }
            Text(this.item.title)
              .fontSize(25)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT_MAIN)
              .lineHeight(34)
              .width('100%')
              .copyOption(CopyOptions.LocalDevice)

            Row({ space: 8 }) {
              Text(this.item.sourceName)
                .fontSize(12)
                .fontWeight(FontWeight.Medium)
                .fontColor(TEXT_MAIN)
              Text(formatDate(this.item.publishTime))
                .fontSize(11)
                .fontColor(TEXT_LIGHT)
              Blank()
              Text(formatCount(this.item.viewCount) + ' 浏览')
                .fontSize(11)
                .fontColor(TEXT_LIGHT)
            }
            .width('100%')
          }
          .width('100%')
          .alignItems(HorizontalAlign.Start)

          Column({ space: 7 }) {
            Text('导读')
              .fontSize(12)
              .fontWeight(FontWeight.Bold)
              .fontColor(PRIMARY)
              .width('100%')
            Text(this.item.summary)
              .fontSize(14)
              .fontColor(TEXT_SUB)
              .lineHeight(23)
              .width('100%')
          }
          .width('100%')
          .padding(14)
          .backgroundColor('#FFF4F1')
          .borderRadius(14)
          .border({ width: { left: 3 }, color: PRIMARY })

          Column({ space: 16 }) {
            ForEach(splitParagraphs(this.item.content), (paragraph: string, index: number) => {
              Text(paragraph)
                .fontSize(16)
                .fontColor(TEXT_MAIN)
                .lineHeight(29)
                .width('100%')
                .copyOption(CopyOptions.LocalDevice)
            }, (paragraph: string, index: number) => this.item.id.toString() + '-' + index.toString())
          }
          .width('100%')

          if (this.item.contentImage.length > 0) {
            this.imageBlock(this.item.contentImage,
              this.item.contentImageCaption === undefined ? '新闻现场配图' : this.item.contentImageCaption,
              this.item.contentImageCredit === undefined ? '' : this.item.contentImageCredit)
          }

          if (this.item.keyPoints !== undefined && this.item.keyPoints.length > 0) {
            Column({ space: 10 }) {
              Text('信息要点')
                .fontSize(16)
                .fontWeight(FontWeight.Bold)
                .fontColor(TEXT_MAIN)
                .width('100%')
              ForEach(splitParagraphs(this.item.keyPoints), (point: string, index: number) => {
                Row({ space: 9 }) {
                  Text((index + 1).toString())
                    .fontSize(11)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(PRIMARY)
                    .width(22)
                    .height(22)
                    .textAlign(TextAlign.Center)
                    .backgroundColor(PRIMARY_SOFT)
                    .borderRadius(7)
                  Text(point)
                    .fontSize(14)
                    .fontColor(TEXT_SUB)
                    .lineHeight(22)
                    .layoutWeight(1)
                }
                .alignItems(VerticalAlign.Top)
                .width('100%')
              }, (point: string, index: number) => this.item.id.toString() + '-point-' + index.toString())
            }
            .width('100%')
            .padding(14)
            .backgroundColor(SURFACE)
            .borderRadius(15)
            .border({ width: 1, color: DIVIDER })
          }

          if (this.relatedNews.length > 0) {
            Column({ space: 9 }) {
              Row() {
                Text('相关新闻')
                  .fontSize(18)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(TEXT_MAIN)
                Blank()
                Text(this.item.eventName === undefined ? '延伸阅读' : this.item.eventName)
                  .fontSize(11)
                  .fontColor(TEXT_LIGHT)
                  .maxLines(1)
                  .textOverflow({ overflow: TextOverflow.Ellipsis })
                  .constraintSize({ maxWidth: '55%' })
              }
              .width('100%')
              ForEach(this.relatedNews, (news: NewsItem) => {
                CompactNewsRow({ item: news, onOpen: (target: NewsItem) => this.openRelated(target) })
              }, (news: NewsItem) => 'related-' + news.id.toString())
            }
            .width('100%')
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 14, bottom: 24 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)

      Row({ space: 10 }) {
        Button() {
          Row({ space: 6 }) {
            Text(this.liked ? '已赞' : '点赞')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.liked ? PRIMARY : TEXT_SUB)
            Text(formatCount(this.likeCount))
              .fontSize(12)
              .fontColor(TEXT_LIGHT)
          }
        }
        .layoutWeight(1)
        .height(44)
        .backgroundColor(this.liked ? PRIMARY_SOFT : '#F1F3F7')
        .borderRadius(13)
        .scale({ x: this.likeScale, y: this.likeScale })
        .onClick(() => {
          this.toggleLike();
        })

        Button() {
          Row({ space: 6 }) {
            Text(this.favorite ? '已收藏' : '收藏')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(this.favorite ? '#FFFFFF' : TEXT_MAIN)
          }
        }
        .layoutWeight(1)
        .height(44)
        .backgroundColor(this.favorite ? PRIMARY : '#EEF1F6')
        .borderRadius(13)
        .onClick(() => {
          this.toggleFavorite();
        })

        Button('返回')
          .width(86)
          .height(44)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .backgroundColor('#14213D')
          .borderRadius(13)
          .onClick(() => {
            router.back();
          })
      }
      .width('100%')
      .padding({ left: 12, right: 12, top: 9, bottom: 9 })
      .backgroundColor(SURFACE)
      .border({ width: { top: 1 }, color: DIVIDER })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
  }
}
