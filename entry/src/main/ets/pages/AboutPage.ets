import { router } from '@kit.ArkUI';
import {
  DIVIDER,
  NAVY,
  PAGE_BG,
  PRIMARY,
  SURFACE,
  TEXT_LIGHT,
  TEXT_MAIN,
  TEXT_SUB
} from '../constants/Constants';

interface FeatureItem {
  number: string;
  title: string;
  detail: string;
}

const FEATURES: FeatureItem[] = [
  { number: '01', title: '真实数据链路', detail: '新闻、分类、事件和 AI 问答优先请求课程项目后端；接口失败自动降级到本地真实响应副本。' },
  { number: '02', title: '五种角色', detail: '普通用户、编辑、审核、管理员、研判分析员拥有不同的“我的”工作入口。' },
  { number: '03', title: '事件追踪', detail: '按追踪状态筛选事件，查看背景、最新进展、时间线与可点击的关联新闻。' },
  { number: '04', title: '本地持久化', detail: '收藏与观看历史通过 relationalStore 保存，应用重启后仍可读取。' },
  { number: '05', title: '引用可核验', detail: 'AI 回答附带来源新闻卡片，可直接进入新闻详情核对事实。' },
  { number: '06', title: 'ArkTS 实验覆盖', detail: '状态管理、声明式布局、动画、路由传参、网络请求、数据库与自动化测试均已落位。' }
];

@Entry
@Component
struct AboutPage {
  build() {
    Column() {
      Row({ space: 10 }) {
        Text('‹')
          .fontSize(34)
          .fontColor(TEXT_MAIN)
          .width(42)
          .height(54)
          .textAlign(TextAlign.Center)
          .onClick(() => {
            router.back();
          })
        Text('关于新闻事件通')
          .fontSize(19)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
      }
      .width('100%')
      .padding({ left: 10, right: 14 })
      .backgroundColor(SURFACE)

      Scroll() {
        Column({ space: 15 }) {
          Column({ space: 9 }) {
            Text('N')
              .fontSize(28)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
              .width(62)
              .height(62)
              .textAlign(TextAlign.Center)
              .backgroundColor(PRIMARY)
              .borderRadius(19)
            Text('新闻事件通')
              .fontSize(25)
              .fontWeight(FontWeight.Bold)
              .fontColor('#FFFFFF')
            Text('HarmonyOS 移动端 · v1.0.0')
              .fontSize(12)
              .fontColor('#FFFFFFB8')
            Text('复用 Web 版新闻事件管理系统后端，为移动场景重新组织新闻阅读、事件追踪与 AI 研判流程。')
              .fontSize(13)
              .fontColor('#FFFFFFD9')
              .textAlign(TextAlign.Center)
              .lineHeight(21)
              .width('86%')
          }
          .width('100%')
          .padding({ top: 28, bottom: 28 })
          .backgroundColor(NAVY)
          .borderRadius(20)
          .alignItems(HorizontalAlign.Center)

          Column({ space: 11 }) {
            Text('项目能力')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT_MAIN)
              .width('100%')
            ForEach(FEATURES, (feature: FeatureItem) => {
              Row({ space: 12 }) {
                Text(feature.number)
                  .fontSize(13)
                  .fontWeight(FontWeight.Bold)
                  .fontColor(PRIMARY)
                  .width(36)
                  .height(36)
                  .textAlign(TextAlign.Center)
                  .backgroundColor('#FFF0ED')
                  .borderRadius(11)
                Column({ space: 3 }) {
                  Text(feature.title)
                    .fontSize(14)
                    .fontWeight(FontWeight.Bold)
                    .fontColor(TEXT_MAIN)
                  Text(feature.detail)
                    .fontSize(12)
                    .fontColor(TEXT_SUB)
                    .lineHeight(19)
                }
                .alignItems(HorizontalAlign.Start)
                .layoutWeight(1)
              }
              .width('100%')
              .alignItems(VerticalAlign.Top)
              .padding({ top: 8, bottom: 8 })
              .border({ width: { bottom: 1 }, color: DIVIDER })
            }, (feature: FeatureItem) => feature.number)
          }
          .width('100%')
          .padding(16)
          .backgroundColor(SURFACE)
          .borderRadius(17)
          .border({ width: 1, color: DIVIDER })

          Column({ space: 6 }) {
            Text('数据与接口')
              .fontSize(14)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT_MAIN)
              .width('100%')
            Text('后端地址：http://124.223.214.39/api')
              .fontSize(12)
              .fontColor(TEXT_SUB)
              .width('100%')
            Text('演示账号：admin / editor / reviewer / analyst / user，密码均为 123456。')
              .fontSize(12)
              .fontColor(TEXT_SUB)
              .lineHeight(19)
              .width('100%')
          }
          .width('100%')
          .padding(15)
          .backgroundColor('#FFF8EC')
          .borderRadius(15)

          Text('本应用用于 HarmonyOS 课程项目展示与学习')
            .fontSize(10)
            .fontColor(TEXT_LIGHT)
            .padding({ bottom: 20 })
        }
        .width('100%')
        .padding({ left: 14, right: 14, top: 14 })
      }
      .width('100%')
      .layoutWeight(1)
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
  }
}
