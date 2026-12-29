import { router } from '@kit.ArkUI';
import { SURFACE, TEXT_MAIN, TEXT_SUB } from '../constants/Constants';

@Component
export struct PageHeader {
  @Prop title: string = '';
  @Prop subtitle: string = '';
  @Prop badgeText: string = '';
  @Prop badgeColor: string = TEXT_SUB;
  @Prop badgeBackground: string = '#EEF1F6';
  onBack: () => void = (): void => {
    router.back();
  };

  build() {
    Row({ space: 8 }) {
      Button('‹')
        .type(ButtonType.Normal)
        .width(46)
        .height(50)
        .padding(0)
        .fontSize(34)
        .fontWeight(FontWeight.Regular)
        .fontColor(TEXT_MAIN)
        .backgroundColor('#00000000')
        .accessibilityText('返回上一页')
        .onClick(() => {
          this.onBack();
        })

      Column({ space: 2 }) {
        Text(this.title)
          .fontSize(this.subtitle.length > 0 ? 20 : 18)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        if (this.subtitle.length > 0) {
          Text(this.subtitle)
            .fontSize(10)
            .fontColor(TEXT_SUB)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
        }
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      if (this.badgeText.length > 0) {
        Text(this.badgeText)
          .fontSize(10)
          .fontWeight(FontWeight.Bold)
          .fontColor(this.badgeColor)
          .backgroundColor(this.badgeBackground)
          .padding({ left: 9, right: 9, top: 5, bottom: 5 })
          .borderRadius(9)
          .maxLines(1)
      }
    }
    .width('100%')
    .constraintSize({ minHeight: 58 })
    .padding({ left: 8, right: 14, top: 4, bottom: 4 })
    .backgroundColor(SURFACE)
    .zIndex(10)
  }
}
