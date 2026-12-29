import { SURFACE, TEXT_MAIN, TEXT_SUB } from '../constants/Constants';
import { CoverImage } from './CoverImage';

@CustomDialog
export struct ImagePreviewDialog {
  controller?: CustomDialogController;
  @Prop imageUrl: string = '';
  @Prop caption: string = '图片预览';

  build() {
    Column({ space: 14 }) {
      Row() {
        Text('图片预览')
          .fontSize(18)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
        Blank()
        Text('×')
          .fontSize(28)
          .fontColor(TEXT_SUB)
          .onClick(() => {
            this.controller?.close();
          })
      }
      .width('100%')

      CoverImage({ src: this.imageUrl, imageHeight: 290, radius: 14 })
      Text(this.caption)
        .fontSize(13)
        .fontColor(TEXT_SUB)
        .lineHeight(20)
        .width('100%')
      Button('关闭预览')
        .width('100%')
        .height(44)
        .backgroundColor('#14213D')
        .borderRadius(12)
        .onClick(() => {
          this.controller?.close();
        })
    }
    .padding(18)
    .backgroundColor(SURFACE)
    .borderRadius(20)
  }
}
