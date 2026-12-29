import { IMAGE_BASE_URL, NAVY, PRIMARY } from '../constants/Constants';

@Component
export struct CoverImage {
  @Prop src: string = '';
  @Prop imageHeight: number = 180;
  @Prop radius: number = 14;
  @State failed: boolean = false;

  private resolveUrl(): string {
    if (this.src.indexOf('http://') === 0 || this.src.indexOf('https://') === 0) {
      return this.src;
    }
    return IMAGE_BASE_URL + this.src;
  }

  build() {
    Stack({ alignContent: Alignment.Center }) {
      if (this.src.length > 0 && !this.failed) {
        Image(this.resolveUrl())
          .width('100%')
          .height(this.imageHeight)
          .objectFit(ImageFit.Cover)
          .alt($r('app.media.startIcon'))
          .onError(() => {
            this.failed = true;
          })
      } else {
        Column({ space: 6 }) {
          Text('NEWS EVENT')
            .fontSize(12)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFFCC')
            .letterSpacing(2)
          Text('新闻事件通')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor('#FFFFFF')
          Text('图片暂不可用')
            .fontSize(11)
            .fontColor('#FFFFFFAA')
        }
        .width('100%')
        .height(this.imageHeight)
        .justifyContent(FlexAlign.Center)
        .linearGradient({
          angle: 135,
          colors: [[NAVY, 0.0], [PRIMARY, 1.0]]
        })
      }
    }
    .width('100%')
    .height(this.imageHeight)
    .borderRadius(this.radius)
    .clip(true)
    .backgroundColor('#E9EDF3')
  }
}
