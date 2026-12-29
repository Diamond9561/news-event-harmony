import { PAGE_BG, PRIMARY, SURFACE, TEXT_LIGHT, TEXT_SUB } from '../constants/Constants';
import { CategoryPage } from '../views/CategoryPage';
import { DataPage } from '../views/DataPage';
import { EventPage } from '../views/EventPage';
import { HomePage } from '../views/HomePage';
import { MinePage } from '../views/MinePage';

@Entry
@Component
struct MainPage {
  @StorageLink('main-tab-index') currentIndex: number = 0;

  @Builder
  tabBarBuilder(index: number, title: string, icon: string) {
    Column({ space: 3 }) {
      Text(icon)
        .fontSize(16)
        .fontWeight(this.currentIndex === index ? FontWeight.Bold : FontWeight.Medium)
        .fontColor(this.currentIndex === index ? PRIMARY : TEXT_LIGHT)
        .width(28)
        .height(24)
        .textAlign(TextAlign.Center)
        .backgroundColor(this.currentIndex === index ? '#FFF0ED' : '#00000000')
        .borderRadius(8)
      Text(title)
        .fontSize(10)
        .fontWeight(this.currentIndex === index ? FontWeight.Bold : FontWeight.Regular)
        .fontColor(this.currentIndex === index ? PRIMARY : TEXT_SUB)
    }
    .justifyContent(FlexAlign.Center)
    .width('100%')
    .height(62)
  }

  build() {
    Tabs({ barPosition: BarPosition.End, index: this.currentIndex }) {
      TabContent() {
        HomePage()
      }
      .tabBar(this.tabBarBuilder(0, '首页', '首'))

      TabContent() {
        CategoryPage()
      }
      .tabBar(this.tabBarBuilder(1, '分类', '类'))

      TabContent() {
        EventPage()
      }
      .tabBar(this.tabBarBuilder(2, '事件', '事'))

      TabContent() {
        DataPage()
      }
      .tabBar(this.tabBarBuilder(3, '数据', '数'))

      TabContent() {
        MinePage()
      }
      .tabBar(this.tabBarBuilder(4, '我的', '我'))
    }
    .barMode(BarMode.Fixed)
    .barHeight(68)
    .barBackgroundColor(SURFACE)
    .divider({ strokeWidth: 0.5, color: '#E8ECF2' })
    .scrollable(false)
    .animationDuration(220)
    .onChange((index: number) => {
      this.currentIndex = index;
      AppStorage.setOrCreate('main-tab-index', index);
    })
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
  }
}
