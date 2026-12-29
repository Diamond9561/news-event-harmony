import { router, promptAction } from '@kit.ArkUI';
import { EventCard } from '../components/EventCard';
import { PAGE_BG, PRIMARY, PRIMARY_SOFT, SURFACE, TEXT_LIGHT, TEXT_MAIN, TEXT_SUB } from '../constants/Constants';
import { DataResult, EventItem, RouteIdParams } from '../models/Models';
import { MOCK_EVENTS } from '../testdata/MockData';
import { eventStatusLabel, filterEvents } from '../utils/AppLogic';
import { EventService } from '../utils/DataService';

interface StatusFilter {
  code: string;
  label: string;
}

const STATUS_FILTERS: StatusFilter[] = [
  { code: 'all', label: '全部' },
  { code: 'tracking', label: '追踪中' },
  { code: 'phase_completed', label: '阶段性完成' },
  { code: 'ended', label: '已结束' },
  { code: 'paused', label: '暂停追踪' }
];

@Component
export struct EventPage {
  @State events: EventItem[] = MOCK_EVENTS.slice();
  @State visibleEvents: EventItem[] = MOCK_EVENTS.slice();
  @State selectedStatus: string = 'all';
  @State loading: boolean = true;
  @State offline: boolean = false;

  aboutToAppear(): void {
    this.loadEvents(false);
  }

  private async loadEvents(showToast: boolean): Promise<void> {
    this.loading = true;
    const result: DataResult<EventItem[]> = await EventService.loadEvents();
    this.events = result.data;
    this.offline = result.offline;
    this.visibleEvents = filterEvents(this.events, this.selectedStatus);
    this.loading = false;
    if (result.offline && showToast) {
      promptAction.showToast({ message: '事件接口不可用，已展示本地事件', duration: 2000 });
    }
  }

  private chooseStatus(status: string): void {
    this.selectedStatus = status;
    this.visibleEvents = filterEvents(this.events, status);
  }

  private openEvent(item: EventItem): void {
    const params: RouteIdParams = { id: item.id };
    router.pushUrl({ url: 'pages/EventDetailPage', params: params });
  }

  private statusCount(status: string): number {
    return filterEvents(this.events, status).length;
  }

  @Builder
  filterChip(filter: StatusFilter) {
    Column({ space: 2 }) {
      Text(filter.label)
        .fontSize(12)
        .fontWeight(this.selectedStatus === filter.code ? FontWeight.Bold : FontWeight.Regular)
        .fontColor(this.selectedStatus === filter.code ? '#FFFFFF' : TEXT_SUB)
      Text(this.statusCount(filter.code).toString())
        .fontSize(10)
        .fontColor(this.selectedStatus === filter.code ? '#FFFFFFCC' : TEXT_LIGHT)
    }
    .padding({ left: 12, right: 12, top: 8, bottom: 8 })
    .backgroundColor(this.selectedStatus === filter.code ? PRIMARY : SURFACE)
    .borderRadius(13)
    .margin({ right: 8, bottom: 8 })
    .onClick(() => {
      this.chooseStatus(filter.code);
    })
  }

  build() {
    Column() {
      Column({ space: 12 }) {
        Row() {
          Column({ space: 3 }) {
            Text('事件追踪')
              .fontSize(26)
              .fontWeight(FontWeight.Bold)
              .fontColor(TEXT_MAIN)
            Text('持续观察新闻背后的发展脉络')
              .fontSize(12)
              .fontColor(TEXT_SUB)
          }
          .alignItems(HorizontalAlign.Start)
          .layoutWeight(1)

          Column({ space: 1 }) {
            Text(this.events.length.toString())
              .fontSize(20)
              .fontWeight(FontWeight.Bold)
              .fontColor(PRIMARY)
            Text('个事件')
              .fontSize(10)
              .fontColor(TEXT_SUB)
          }
          .padding({ left: 13, right: 13, top: 7, bottom: 7 })
          .backgroundColor(PRIMARY_SOFT)
          .borderRadius(12)
        }
        .width('100%')

        Flex({ wrap: FlexWrap.Wrap }) {
          ForEach(STATUS_FILTERS, (filter: StatusFilter) => {
            this.filterChip(filter)
          }, (filter: StatusFilter) => filter.code)
        }
        .width('100%')
      }
      .width('100%')
      .padding({ left: 16, right: 16, top: 18, bottom: 8 })
      .backgroundColor(PAGE_BG)

      if (this.offline) {
        Row({ space: 6 }) {
          Text('离线')
            .fontSize(10)
            .fontWeight(FontWeight.Bold)
            .fontColor('#9B5600')
          Text('在线事件接口暂不可用，正在展示真实响应的本地副本')
            .fontSize(11)
            .fontColor('#9B5600')
            .layoutWeight(1)
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 8, bottom: 8 })
        .backgroundColor('#FFF4DD')
      }

      List({ space: 12 }) {
        ForEach(this.visibleEvents, (item: EventItem) => {
          ListItem() {
            EventCard({ item: item, onOpen: (event: EventItem) => this.openEvent(event) })
          }
          .padding({ left: 16, right: 16 })
        }, (item: EventItem) => item.id.toString())

        if (this.visibleEvents.length === 0) {
          ListItem() {
            Column({ space: 10 }) {
              Text('当前筛选下暂无事件')
                .fontSize(17)
                .fontWeight(FontWeight.Bold)
                .fontColor(TEXT_MAIN)
              Text('切换到“全部”查看全部追踪事件')
                .fontSize(13)
                .fontColor(TEXT_SUB)
              Button('查看全部')
                .height(38)
                .fontSize(13)
                .fontColor('#FFFFFF')
                .backgroundColor(PRIMARY)
                .borderRadius(12)
                .onClick(() => {
                  this.chooseStatus('all');
                })
            }
            .width('100%')
            .padding({ top: 70, bottom: 70 })
          }
        }

        if (this.loading) {
          ListItem() {
            Row({ space: 8 }) {
              LoadingProgress()
                .width(20)
                .height(20)
                .color(PRIMARY)
              Text('正在同步事件状态…')
                .fontSize(12)
                .fontColor(TEXT_SUB)
            }
            .justifyContent(FlexAlign.Center)
            .width('100%')
            .padding(18)
          }
        }
      }
      .width('100%')
      .layoutWeight(1)
      .padding({ top: 4, bottom: 12 })
      .scrollBar(BarState.Off)
      .edgeEffect(EdgeEffect.Spring)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
  }
}
