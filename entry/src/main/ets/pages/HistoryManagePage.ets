import { router, promptAction } from '@kit.ArkUI';
import { CoverImage } from '../components/CoverImage';
import { PageHeader } from '../components/PageHeader';
import {
  DIVIDER,
  PAGE_BG,
  PRIMARY,
  PRIMARY_SOFT,
  SUCCESS,
  SURFACE,
  TEXT_LIGHT,
  TEXT_MAIN,
  TEXT_SUB
} from '../constants/Constants';
import { DataResult, NewsItem } from '../models/Models';
import { formatDate, removeSelectedIds, toggleSelectedId } from '../utils/AppLogic';
import { NewsService } from '../utils/DataService';
import { LocalStore } from '../utils/LocalStore';

interface HistoryEntry {
  id: number;
  news: NewsItem | undefined;
}

@Entry
@Component
struct HistoryManagePage {
  @State entries: HistoryEntry[] = [];
  @State selectedIds: number[] = [];
  @State loading: boolean = true;

  aboutToAppear(): void {
    this.loadHistory();
  }

  private async loadHistory(): Promise<void> {
    this.loading = true;
    const ids: number[] = LocalStore.getHistoryIds();
    const newsResult: DataResult<NewsItem[]> = await NewsService.loadNews();
    const entries: HistoryEntry[] = [];
    for (let index: number = 0; index < ids.length; index++) {
      const id: number = ids[index];
      const news: NewsItem | undefined = newsResult.data.find((item: NewsItem) => item.id === id);
      const entry: HistoryEntry = { id: id, news: news };
      entries.push(entry);
    }
    this.entries = entries;
    this.selectedIds = [];
    this.loading = false;
  }

  private isSelected(id: number): boolean {
    return this.selectedIds.indexOf(id) >= 0;
  }

  private toggleItem(id: number): void {
    this.selectedIds = toggleSelectedId(this.selectedIds, id);
  }

  private setItemSelected(id: number, selected: boolean): void {
    const currentlySelected: boolean = this.isSelected(id);
    if (selected !== currentlySelected) {
      this.selectedIds = toggleSelectedId(this.selectedIds, id);
    }
  }

  private allSelected(): boolean {
    return this.entries.length > 0 && this.selectedIds.length === this.entries.length;
  }

  private setAllSelected(selected: boolean): void {
    if (!selected) {
      this.selectedIds = [];
      return;
    }
    const ids: number[] = [];
    for (let index: number = 0; index < this.entries.length; index++) {
      ids.push(this.entries[index].id);
    }
    this.selectedIds = ids;
  }

  private confirmClear(): void {
    if (this.selectedIds.length === 0) {
      return;
    }
    const count: number = this.selectedIds.length;
    AlertDialog.show({
      title: '清除所选观看历史',
      message: '确定删除选中的 ' + count.toString() + ' 条观看记录吗？删除后无法恢复。',
      autoCancel: true,
      alignment: DialogAlignment.Center,
      primaryButton: {
        value: '取消',
        action: () => {
        }
      },
      secondaryButton: {
        value: '确认清除',
        fontColor: PRIMARY,
        action: () => {
          this.clearSelected();
        }
      }
    });
  }

  private async clearSelected(): Promise<void> {
    if (this.selectedIds.length === 0) {
      return;
    }
    const ids: number[] = this.selectedIds.slice();
    const success: boolean = await LocalStore.removeHistory(ids);
    if (!success) {
      promptAction.showToast({ message: '本地数据库同步失败，请重试', duration: 1800 });
      return;
    }
    const remainingIds: number[] = removeSelectedIds(LocalStore.getHistoryIds(), ids);
    this.entries = this.entries.filter((entry: HistoryEntry) => remainingIds.indexOf(entry.id) >= 0);
    this.selectedIds = [];
    AppStorage.setOrCreate('history-revision', Date.now());
    promptAction.showToast({ message: '已清除 ' + ids.length.toString() + ' 条观看历史', duration: 1600 });
  }

  @Builder
  historyRow(entry: HistoryEntry) {
    Row({ space: 10 }) {
      Checkbox({ name: 'history-' + entry.id.toString(), group: 'history-manage-items' })
        .select(this.isSelected(entry.id))
        .selectedColor(PRIMARY)
        .unselectedColor('#A8B0BD')
        .width(24)
        .height(24)
        .onChange((selected: boolean) => {
          this.setItemSelected(entry.id, selected);
        })

      if (entry.news !== undefined) {
        Column() {
          CoverImage({ src: entry.news.coverImage, imageHeight: 72, radius: 10 })
        }
        .width(108)
        .height(72)
      } else {
        Stack({ alignContent: Alignment.Center }) {
          Text('历')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(PRIMARY)
        }
        .width(108)
        .height(72)
        .backgroundColor(PRIMARY_SOFT)
        .borderRadius(10)
      }

      Column({ space: 5 }) {
        Text(entry.news === undefined ? '已失效新闻 #' + entry.id.toString() : entry.news.title)
          .fontSize(14)
          .fontWeight(FontWeight.Bold)
          .fontColor(TEXT_MAIN)
          .lineHeight(20)
          .maxLines(2)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
        if (entry.news !== undefined) {
          Text(entry.news.categoryName + ' · ' + entry.news.sourceName)
            .fontSize(11)
            .fontColor(TEXT_SUB)
            .maxLines(1)
        } else {
          Text('该记录仍可勾选并从本地数据库删除')
            .fontSize(11)
            .fontColor(TEXT_SUB)
            .maxLines(1)
        }
        Text(entry.news === undefined ? '本地历史记录' : formatDate(entry.news.publishTime))
          .fontSize(10)
          .fontColor(TEXT_LIGHT)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .onClick(() => {
        this.toggleItem(entry.id);
      })
    }
    .width('100%')
    .padding(11)
    .backgroundColor(this.isSelected(entry.id) ? '#FFF5F2' : SURFACE)
    .borderRadius(14)
    .border({ width: 1, color: this.isSelected(entry.id) ? '#F2C6BF' : DIVIDER })
  }

  build() {
    Column() {
      PageHeader({
        title: '观看历史管理',
        subtitle: '勾选要删除的新闻记录',
        badgeText: this.entries.length.toString() + ' 条',
        badgeColor: PRIMARY,
        badgeBackground: PRIMARY_SOFT
      })

      if (this.loading) {
        Progress({ value: 55, total: 100, type: ProgressType.Linear })
          .width('100%')
          .height(2)
          .color(PRIMARY)
      }

      if (this.entries.length === 0 && !this.loading) {
        Column({ space: 12 }) {
          Stack({ alignContent: Alignment.Center }) {
            Text('阅')
              .fontSize(26)
              .fontWeight(FontWeight.Bold)
              .fontColor(PRIMARY)
          }
          .width(64)
          .height(64)
          .backgroundColor(PRIMARY_SOFT)
          .borderRadius(20)

          Text('暂无观看历史')
            .fontSize(20)
            .fontWeight(FontWeight.Bold)
            .fontColor(TEXT_MAIN)
          Text('阅读新闻后会自动记录在这里，之后可以逐条选择并删除。')
            .fontSize(13)
            .fontColor(TEXT_SUB)
            .lineHeight(20)
            .textAlign(TextAlign.Center)
            .width('78%')
          Button('返回我的')
            .height(42)
            .fontSize(14)
            .fontColor('#FFFFFF')
            .backgroundColor(PRIMARY)
            .borderRadius(13)
            .onClick(() => {
              router.back();
            })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .padding({ bottom: 55 })
      } else {
        Row({ space: 8 }) {
          Checkbox({ name: 'select-all-history', group: 'history-manage-all' })
            .select(this.allSelected())
            .selectedColor(PRIMARY)
            .unselectedColor('#A8B0BD')
            .width(24)
            .height(24)
            .onChange((selected: boolean) => {
              this.setAllSelected(selected);
            })
          Text('全选')
            .fontSize(14)
            .fontWeight(FontWeight.Medium)
            .fontColor(TEXT_MAIN)
          Blank()
          Text('已选 ' + this.selectedIds.length.toString() + ' / ' + this.entries.length.toString())
            .fontSize(12)
            .fontColor(this.selectedIds.length > 0 ? PRIMARY : TEXT_SUB)
          if (this.selectedIds.length > 0) {
            Text('取消选择')
              .fontSize(12)
              .fontWeight(FontWeight.Medium)
              .fontColor(SUCCESS)
              .onClick(() => {
                this.setAllSelected(false);
              })
          }
        }
        .width('100%')
        .padding({ left: 16, right: 16, top: 11, bottom: 9 })

        List({ space: 9 }) {
          ForEach(this.entries, (entry: HistoryEntry) => {
            ListItem() {
              this.historyRow(entry)
            }
            .padding({ left: 14, right: 14 })
          }, (entry: HistoryEntry) => entry.id.toString())
        }
        .width('100%')
        .layoutWeight(1)
        .padding({ top: 2, bottom: 12 })
        .scrollBar(BarState.Off)
        .edgeEffect(EdgeEffect.Spring)
      }

      Column() {
        Button(this.selectedIds.length > 0 ? '清除所选（' + this.selectedIds.length.toString() + '）' : '清除所选')
          .width('100%')
          .height(48)
          .fontSize(15)
          .fontWeight(FontWeight.Bold)
          .fontColor('#FFFFFF')
          .backgroundColor(this.selectedIds.length > 0 ? PRIMARY : '#C7CDD6')
          .borderRadius(14)
          .enabled(this.selectedIds.length > 0)
          .opacity(this.selectedIds.length > 0 ? 1.0 : 0.72)
          .onClick(() => {
            this.confirmClear();
          })
      }
      .width('100%')
      .padding({ left: 14, right: 14, top: 9, bottom: 10 })
      .backgroundColor(SURFACE)
      .border({ width: { top: 1 }, color: DIVIDER })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(PAGE_BG)
  }
}
