import { router, promptAction } from '@kit.ArkUI';
import { NewsCard } from '../components/NewsCard';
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
import { CategoryItem, DataResult, NewsItem, RouteIdParams } from '../models/Models';
import { MOCK_CATEGORIES, MOCK_NEWS } from '../testdata/MockData';
import { NewsService } from '../utils/DataService';
import { LocalStore } from '../utils/LocalStore';

@Component
export struct CategoryPage {
  @State categories: CategoryItem[] = MOCK_CATEGORIES.slice();
  @State news: NewsItem[] = MOCK_NEWS.slice();
  @State visibleNews: NewsItem[] = MOCK_NEWS.slice();
  @State selectedCategoryId: number = 10;
  @State loading: boolean = true;
  @State offline: boolean = false;

  aboutToAppear(): void {
    this.loadData(false);
  }

  private async loadData(showToast: boolean): Promise<void> {
    this.loading = true;
    const newsResult: DataResult<NewsItem[]> = await NewsService.loadNews();
    const categoryResult: DataResult<CategoryItem[]> = await NewsService.loadCategories();
    this.news = newsResult.data;
    this.categories = categoryResult.data;
    this.offline = newsResult.offline || categoryResult.offline;
    this.applyCategory();
    this.loading = false;
    if (this.offline && showToast) {
      promptAction.showToast({ message: '分类接口不可用，已切换为本地数据', duration: 2000 });
    }
  }

  private selectCategory(id: number): void {
    this.selectedCategoryId = id;
    this.applyCategory();
  }

  private applyCategory(): void {
    if (this.selectedCategoryId === 10) {
      this.visibleNews = this.news.slice();
    } else {
      this.visibleNews = this.news.filter((item: NewsItem) => item.categoryId === this.selectedCategoryId);
    }
  }

  private selectedName(): string {
    const selected: CategoryItem | undefined = this.categories.find((item: CategoryItem) =>
      item.id === this.selectedCategoryId);
    return selected === undefined ? '新闻资讯' : selected.categoryName;
  }

  private openDetail(item: NewsItem): void {
    LocalStore.addHistory(item.id);
    const params: RouteIdParams = { id: item.id };
    router.pushUrl({ url: 'pages/NewsDetailPage', params: params });
  }

  @Builder
  categoryTab(item: CategoryItem) {
    Column({ space: 7 }) {
      Text(item.categoryName)
        .fontSize(15)
        .fontWeight(this.selectedCategoryId === item.id ? FontWeight.Bold : FontWeight.Regular)
        .fontColor(this.selectedCategoryId === item.id ? PRIMARY : TEXT_SUB)
      Row()
        .width(this.selectedCategoryId === item.id ? 24 : 0)
        .height(3)
        .backgroundColor(PRIMARY)
        .borderRadius(2)
    }
    .padding({ left: 13, right: 13, top: 11, bottom: 7 })
    .onClick(() => {
      this.selectCategory(item.id);
    })
  }

  build() {
    Column() {
      Column({ space: 4 }) {
        Row() {
          Column({ space: 3 }) {
            Text('分类资讯')
              .fontSize(26)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT_MAIN)
            Text('九大领域与新闻资讯，一屏快速切换')
              .fontSize(12)
              .fontColor(TEXT_SUB)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)
          Text(this.offline ? '离线' : '在线')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor(this.offline ? '#9B5600' : '#13764A')
            .backgroundColor(this.offline ? '#FFF2D9' : '#E5F7EE')
            .padding({ left: 9, right: 9, top: 5, bottom: 5 })
            .borderRadius(10)
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 18, bottom: 12 })

      Scroll() {
        Row() {
          ForEach(this.categories, (item: CategoryItem) => {
            this.categoryTab(item)
          }, (item: CategoryItem) => item.id.toString())
        }
        .padding({ left: 6, right: 6 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
      .width('100%')
      .backgroundColor(SURFACE)
      .border({ width: { top: 1, bottom: 1 }, color: DIVIDER })

      Row() {
        Text(this.selectedName())
          .fontSize(17)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
        Text('  ·  ' + this.visibleNews.length.toString() + ' 条')
          .fontSize(12)
          .fontColor(TEXT_LIGHT)
        Blank()
        Text('点击查看详情')
          .fontSize(11)
          .fontColor(TEXT_LIGHT)
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 14, bottom: 8 })

      if (this.loading) {
        Progress({ value: 55, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(2)
          .color(PRIMARY)
      }

      List({ space: 10 }) {
        ForEach(this.visibleNews, (item: NewsItem) => {
          ListItem() {
            Column() {
              NewsCard({ item: item, onOpen: (news: NewsItem) => this.openDetail(news) })
            }
            .padding({ left: 16, right: 16 })
          }
        }, (item: NewsItem) => item.id.toString())

        if (this.visibleNews.length === 0) {
          ListItem() {
            Column({ space: 10 }) {
              Text('该分类暂时没有新闻')
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
                .fontColor(TEXT_MAIN)
              Text('下拉数据更新后会在这里出现')
                .fontSize(13)
                .fontColor(TEXT_SUB)
              Button('刷新分类')
                .height(38)
                .fontSize(13)
                .fontColor(PRIMARY)
                .backgroundColor(PRIMARY_SOFT)
                .borderRadius(12)
                .onClick(() => {
                  this.loadData(true);
                })
            }
            .width('100%')
            .padding({ top: 65, bottom: 65 })
          }
        }
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ top: 2, bottom: 12 })
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
  }
}
