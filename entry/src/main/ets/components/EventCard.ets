import { DIVIDER, SURFACE, TEXT_LIGHT, TEXT_MAIN, TEXT_SUB } from '../constants/Constants';
import { EventItem } from '../models/Models';
import { eventStatusColor, eventStatusLabel, formatDate } from '../utils/AppLogic';
import { CoverImage } from './CoverImage';

@Component
export struct EventCard {
  @Prop item: EventItem;
  onOpen: (item: EventItem) => void = (item: EventItem): void => {};

  build() {
    Column({ space: 11 }) {
      Stack({ alignContent: Alignment.TopEnd }) {
        CoverImage({ src: this.item.coverImage, imageHeight: 128, radius: 14 })
        Text(eventStatusLabel(this.item.status))
          .fontSize(11)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .backgroundColor(eventStatusColor(this.item.status))
          .padding({ left: 10, right: 10, top: 5, bottom: 5 })
          .borderRadius(12)
          .margin(10)
      }

      Column({ space: 7 }) {
        Row({ space: 8 }) {
          Text(this.item.eventType)
            .fontSize(11)
            .fontColor('#246BFD')
            .backgroundColor('#EAF1FF')
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .borderRadius(8)
          Text(this.item.region)
            .fontSize(11)
            .fontColor(TEXT_SUB)
          Blank()
          Text(formatDate(this.item.updateTime).substring(5, 10) + ' 更新')
            .fontSize(11)
            .fontColor(TEXT_LIGHT)
        }
        .width('100%')

        Text(this.item.eventName)
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.item.latestProgress.split('\n')[0])
          .fontSize(13)
          .fontColor(TEXT_SUB)
          .lineHeight(20)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .width('100%')
    }
    .width('100%')
    .padding(12)
    .backgroundColor(SURFACE)
    .borderRadius(18)
    .border({ width: 1, color: DIVIDER })
    .onClick(() => {
      this.onOpen(this.item);
    })
  }
}
