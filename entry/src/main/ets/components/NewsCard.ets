import {
  DIVIDER,
  PRIMARY,
  PRIMARY_SOFT,
  SURFACE,
  TEXT_LIGHT,
  TEXT_MAIN,
  TEXT_SUB
} from '../constants/Constants';
import { NewsItem } from '../models/Models';
import { formatCount, formatDate } from '../utils/AppLogic';
import { CoverImage } from './CoverImage';

@Extend(Text)
function cardTitleStyle() {
  .fontSize(16)
  .fontWeight(FontWeight.Bold)
  .fontColor(TEXT_MAIN)
  .lineHeight(22)
  .maxLines(2)
  .textOverflow({ overflow: TextOverflow.Ellipsis })
}

@Extend(Text)
function mutedTextStyle() {
  .fontSize(11)
  .fontColor(TEXT_LIGHT)
  .maxLines(1)
  .textOverflow({ overflow: TextOverflow.Ellipsis })
}

@Styles
function newsCardSurface() {
  .width('100%')
  .padding(12)
  .backgroundColor(SURFACE)
  .borderRadius(16)
  .border({ width: 1, color: DIVIDER })
}

@Component
export struct NewsCard {
  @Prop item: NewsItem;
  @Prop viewed: boolean = false;
  onOpen: (item: NewsItem) => void = (item: NewsItem): void => {};

  private heatText(): string {
    return formatCount(this.item.viewCount) + ' 浏览  ·  ' + formatCount(this.item.likeCount) + ' 赞';
  }

  build() {
    Row({ space: 12 }) {
      Stack({ alignContent: Alignment.TopStart }) {
        CoverImage({ src: this.item.coverImage, imageHeight: 86, radius: 11 })
        Text(this.item.categoryName)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .backgroundColor(this.item.categoryId <= 3 ? PRIMARY : '#246BFD')
          .padding({ left: 7, right: 7, top: 3, bottom: 3 })
          .borderRadius(8)
          .margin(6)
      }
      .width(124)
      .height(86)

      Column({ space: 7 }) {
        Row({ space: 6 }) {
          if (this.viewed) {
            Text('已看过')
              .fontSize(10)
              .fontColor(TEXT_SUB)
              .backgroundColor('#EEF1F5')
              .padding({ left: 6, right: 6, top: 2, bottom: 2 })
              .borderRadius(6)
          }
          Text(this.item.sourceName)
            .mutedTextStyle()
        }
        .width('100%')

        Text(this.item.title)
          .cardTitleStyle()
        Blank()
        Row() {
          Text(this.heatText())
            .fontSize(11)
            .fontColor(TEXT_SUB)
          Blank()
          Text(formatDate(this.item.publishTime).substring(5, 10))
            .mutedTextStyle()
        }
        .width('100%')
      }
      .alignItems(HorizontalAlign.Start)
      .height(86)
      .layoutWeight(1)
    }
    .newsCardSurface()
    .onClick(() => {
      this.onOpen(this.item);
    })
  }
}

@Component
export struct CompactNewsRow {
  @Prop item: NewsItem;
  @Prop rank: number = 0;
  onOpen: (item: NewsItem) => void = (item: NewsItem): void => {};

  build() {
    Row({ space: 10 }) {
      if (this.rank > 0) {
        Text(this.rank.toString())
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.rank <= 3 ? PRIMARY : TEXT_LIGHT)
          .width(24)
          .textAlign(TextAlign.Center)
      }
      Column({ space: 4 }) {
        Text(this.item.title)
          .fontSize(14)
          .fontWeight(FontWeight.Medium)
          .fontColor(TEXT_MAIN)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .lineHeight(20)
        Text(this.item.sourceName + '  ·  ' + formatCount(this.item.viewCount) + ' 浏览')
          .fontSize(11)
          .fontColor(TEXT_LIGHT)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      Text('›')
        .fontSize(22)
        .fontColor(TEXT_LIGHT)
    }
    .width('100%')
    .padding({ left: 14, right: 14, top: 12, bottom: 12 })
    .backgroundColor(SURFACE)
    .borderRadius(14)
    .onClick(() => {
      this.onOpen(this.item);
    })
  }
}
