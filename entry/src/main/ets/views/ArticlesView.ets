import { Chip } from '../components/Chip';
import { Repository } from '../data/Repository';
import { Counts, Entry, SemanticResult } from '../model/Models';
import { TimeFormat } from '../common/TimeFormat';

interface StreamOption {
  key: string;
  label: string;
}

const STREAMS: StreamOption[] = [
  { key: 'all', label: '全部' },
  { key: 'unread', label: '未读' },
  { key: 'starred', label: '星标' },
  { key: 'ai', label: 'AI' },
];

const PAGE_SIZE: number = 50;

@Component
export struct ArticlesView {
  @Prop @Watch('onStreamChanged') stream: string = 'all';
  onOpenEntry: (entryId: number) => void = () => {};
  @State entries: Entry[] = [];
  @State counts: Counts = { total: 0, unread: 0, starred: 0, feeds: 0 };
  @State loading: boolean = false;
  @State loadingMore: boolean = false;
  @State refreshing: boolean = false;
  @State error: string = '';
  @State hasMore: boolean = false;
  @State queryInput: string = '';
  @State appliedQuery: string = '';
  @State semantic: boolean = false;
  @State semanticModel: string = '';
  @State activeStream: string = 'all';

  aboutToAppear(): void {
    this.activeStream = this.stream;
    this.refreshAll();
  }

  onStreamChanged(): void {
    this.activeStream = this.stream;
    this.refreshAll();
  }

  private async loadCounts(): Promise<void> {
    try {
      this.counts = await Repository.counts();
    } catch (err) {
      // counts are best-effort
    }
  }

  private async fetchPage(): Promise<void> {
    if (this.semantic && this.appliedQuery.length > 0) {
      const result: SemanticResult = await Repository.semanticSearch(this.appliedQuery, 30);
      this.entries = result.entries;
      this.hasMore = false;
      this.semanticModel = result.model;
      return;
    }
    const page = await Repository.entries(this.activeStream, this.appliedQuery, PAGE_SIZE, 0);
    this.entries = page.entries;
    this.hasMore = page.hasMore;
    this.semanticModel = '';
  }

  private async refreshAll(): Promise<void> {
    this.refreshing = true;
    this.error = '';
    if (this.entries.length === 0) {
      this.loading = true;
    }
    try {
      await this.fetchPage();
      await this.loadCounts();
    } catch (err) {
      const e = err as Error;
      this.error = e.message !== undefined ? e.message : '加载失败';
    } finally {
      this.loading = false;
      this.refreshing = false;
    }
  }

  private async loadMore(): Promise<void> {
    if (this.loadingMore || this.loading || !this.hasMore || this.semantic) {
      return;
    }
    this.loadingMore = true;
    try {
      const page = await Repository.entries(this.activeStream, this.appliedQuery, PAGE_SIZE, this.entries.length);
      this.entries = this.entries.concat(page.entries);
      this.hasMore = page.hasMore;
    } catch (err) {
      const e = err as Error;
      this.error = e.message !== undefined ? e.message : '加载更多失败';
    } finally {
      this.loadingMore = false;
    }
  }

  private async toggleRead(entry: Entry): Promise<void> {
    try {
      const updated: Entry = await Repository.patchEntry(entry.id, !(entry.isRead === true), undefined);
      this.replaceEntry(updated);
      await this.loadCounts();
    } catch (err) {
      const e = err as Error;
      this.error = e.message !== undefined ? e.message : '操作失败';
    }
  }

  private async toggleStar(entry: Entry): Promise<void> {
    try {
      const updated: Entry = await Repository.patchEntry(entry.id, undefined, !(entry.isStarred === true));
      this.replaceEntry(updated);
      await this.loadCounts();
    } catch (err) {
      const e = err as Error;
      this.error = e.message !== undefined ? e.message : '操作失败';
    }
  }

  private replaceEntry(updated: Entry): void {
    const next: Entry[] = [];
    for (const item of this.entries) {
      next.push(item.id === updated.id ? updated : item);
    }
    this.entries = next;
  }

  private async markAllRead(): Promise<void> {
    try {
      await Repository.markAllRead(this.activeStream);
      await this.refreshAll();
    } catch (err) {
      const e = err as Error;
      this.error = e.message !== undefined ? e.message : '操作失败';
    }
  }

  private selectStream(key: string): void {
    if (this.activeStream === key) {
      return;
    }
    this.activeStream = key;
    this.refreshAll();
  }

  private submitSearch(): void {
    this.appliedQuery = this.queryInput.trim();
    this.semanticModel = '';
    this.refreshAll();
  }

  private toggleSemantic(): void {
    this.semantic = !this.semantic;
    this.semanticModel = '';
    if (this.appliedQuery.length > 0) {
      this.refreshAll();
    }
  }

  private clearSearch(): void {
    this.queryInput = '';
    this.appliedQuery = '';
    this.semanticModel = '';
    this.refreshAll();
  }

  private snippet(entry: Entry): string {
    if (entry.aiSummary !== undefined && entry.aiSummary !== null && entry.aiSummary.length > 0) {
      return entry.aiSummary;
    }
    return entry.summary !== undefined ? entry.summary : '';
  }

  private metaLine(entry: Entry): string {
    const parts: string[] = [];
    if (entry.feedTitle !== undefined && entry.feedTitle.length > 0) {
      parts.push(entry.feedTitle);
    }
    if (entry.folder !== undefined && entry.folder.length > 0) {
      parts.push(entry.folder);
    }
    return parts.join(' · ');
  }

  build() {
    Column() {
      // Top bar
      Row() {
        Text('NeoRss')
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        if (this.counts.unread > 0) {
          Text(`${this.counts.unread} 未读`)
            .fontSize(12)
            .fontColor($r('app.color.brand'))
            .backgroundColor($r('app.color.badge_bg'))
            .padding({ left: 8, right: 8, top: 3, bottom: 3 })
            .borderRadius(10)
            .margin({ left: 10 })
            .id('articles_unread')
        }
        Blank()
        SymbolGlyph($r('sys.symbol.checkmark'))
          .fontSize(22)
          .fontColor([$r('app.color.text_primary')])
          .padding(8)
          .id('articles_mark_all')
          .onClick(() => {
            this.markAllRead();
          })
        SymbolGlyph($r('sys.symbol.arrow_clockwise'))
          .fontSize(22)
          .fontColor([$r('app.color.text_primary')])
          .padding(8)
          .id('articles_refresh')
          .onClick(() => {
            this.refreshAll();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 8, top: 8, bottom: 4 })

      // Stream chips
      Scroll() {
        Row({ space: 8 }) {
          ForEach(STREAMS, (item: StreamOption) => {
            Chip({
              label: item.label,
              selected: this.activeStream === item.key,
              chipId: `stream_${item.key}`,
              onTap: () => {
                this.selectStream(item.key);
              },
            })
          }, (item: StreamOption) => item.key)
        }
        .padding({ left: 16, right: 16 })
      }
      .scrollable(ScrollDirection.Horizontal)
      .scrollBar(BarState.Off)
      .width('100%')

      // Search row
      Row({ space: 8 }) {
        Search({ value: this.queryInput, placeholder: '搜索标题 / 摘要' })
          .id('articles_search')
          .layoutWeight(1)
          .height(40)
          .backgroundColor($r('app.color.card_bg'))
          .borderRadius(12)
          .onChange((value: string) => {
            this.queryInput = value;
          })
          .onSubmit((value: string) => {
            this.queryInput = value;
            this.submitSearch();
          })
        if (this.queryInput.length > 0) {
          SymbolGlyph($r('sys.symbol.xmark'))
            .fontSize(16)
            .fontColor([$r('app.color.text_secondary')])
            .padding(6)
            .onClick(() => {
              this.clearSearch();
            })
        }
        Chip({
          label: '语义',
          selected: this.semantic,
          chipId: 'semantic_toggle',
          onTap: () => {
            this.toggleSemantic();
          },
        })
      }
      .width('100%')
      .padding({ left: 16, right: 12, top: 8, bottom: 4 })
      .alignItems(VerticalAlign.Center)

      if (this.semantic && this.appliedQuery.length > 0 && this.semanticModel.length > 0) {
        Text(`语义检索 · ${this.semanticModel}`)
          .fontSize(12)
          .fontColor($r('app.color.brand'))
          .width('100%')
          .padding({ left: 16, top: 2, bottom: 2 })
      }

      // Content
      Stack({ alignContent: Alignment.Center }) {
        if (this.loading && this.entries.length === 0) {
          Column() {
            LoadingProgress().width(40).height(40).color($r('app.color.brand')).id('articles_loading')
          }
        } else if (this.error.length > 0 && this.entries.length === 0) {
          Column({ space: 10 }) {
            Text(this.error)
              .fontSize(14)
              .fontColor($r('app.color.error'))
              .padding({ left: 24, right: 24 })
              .id('articles_error')
            Button('重试').id('articles_retry').onClick(() => {
              this.refreshAll();
            })
          }
        } else if (this.entries.length === 0) {
          Text('暂无文章')
            .fontSize(15)
            .fontColor($r('app.color.text_secondary'))
            .id('articles_empty')
        } else {
          Refresh({ refreshing: $$this.refreshing }) {
            List() {
              ForEach(this.entries, (item: Entry) => {
                ListItem() {
                  this.entryRow(item)
                }
              }, (item: Entry) => `${item.id}-${item.isRead}-${item.isStarred}-${item.aiSummary ?? ''}`)
              ListItem() {
                Row() {
                  if (this.loadingMore) {
                    LoadingProgress().width(22).height(22).color($r('app.color.brand'))
                  } else if (this.hasMore) {
                    Text('加载更多')
                      .fontSize(13)
                      .fontColor($r('app.color.brand'))
                      .onClick(() => {
                        this.loadMore();
                      })
                  } else {
                    Text('没有更多了')
                      .fontSize(12)
                      .fontColor($r('app.color.text_tertiary'))
                  }
                }
                .width('100%')
                .justifyContent(FlexAlign.Center)
                .padding(16)
              }
            }
            .width('100%')
            .height('100%')
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
            .onReachEnd(() => {
              this.loadMore();
            })
          }
          .onRefreshing(() => {
            this.refreshAll();
          })
          .layoutWeight(1)
          .width('100%')
        }
      }
      .layoutWeight(1)
      .width('100%')
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
  }

  @Builder
  entryRow(item: Entry) {
    Column() {
      Row() {
        if (item.isRead !== true) {
          Row()
            .width(8)
            .height(8)
            .borderRadius(4)
            .backgroundColor($r('app.color.brand'))
            .margin({ top: 7, right: 10 })
        }
        Column() {
          Text(item.title !== undefined && item.title.length > 0 ? item.title : '(无标题)')
            .fontSize(16)
            .fontWeight(item.isRead === true ? FontWeight.Normal : FontWeight.Bold)
            .fontColor($r('app.color.text_primary'))
            .maxLines(2)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
          if (this.snippet(item).length > 0) {
            Text(this.snippet(item))
              .fontSize(13)
              .fontColor($r('app.color.text_secondary'))
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .margin({ top: 4 })
              .width('100%')
          }
          Row() {
            Text(this.metaLine(item))
              .fontSize(11)
              .fontColor($r('app.color.brand'))
              .maxLines(1)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .layoutWeight(1)
            Text(TimeFormat.relative(item.publishedAt))
              .fontSize(11)
              .fontColor($r('app.color.text_tertiary'))
              .margin({ left: 6 })
          }
          .width('100%')
          .margin({ top: 6 })

          if (item.aiTags !== undefined && item.aiTags.length > 0) {
            Row({ space: 6 }) {
              ForEach(item.aiTags.slice(0, 3), (tag: string) => {
                Text(tag)
                  .fontSize(11)
                  .fontColor($r('app.color.text_secondary'))
                  .backgroundColor($r('app.color.brand_soft'))
                  .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                  .borderRadius(6)
              }, (tag: string) => tag)
            }
            .width('100%')
            .margin({ top: 6 })
          }
        }
        .layoutWeight(1)
        .alignItems(HorizontalAlign.Start)

        SymbolGlyph(item.isStarred === true ? $r('sys.symbol.star_fill') : $r('sys.symbol.star'))
          .fontSize(22)
          .fontColor([item.isStarred === true ? $r('app.color.star_active') : $r('app.color.text_tertiary')])
          .padding(8)
          .id(`entry_star_${item.id}`)
          .onClick(() => {
            this.toggleStar(item);
          })
      }
      .width('100%')
      .padding({ top: 12, bottom: 12, left: 16, right: 8 })
      .alignItems(VerticalAlign.Top)

      Divider()
        .color($r('app.color.divider'))
        .strokeWidth(0.5)
        .margin({ left: 16 })
    }
    .width('100%')
    .onClick(() => {
      this.onOpenEntry(item.id);
    })
  }
}
