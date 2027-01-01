import { curves, promptAction } from '@kit.ArkUI';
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

@Observed
class EntryItem {
  id: number;
  title: string;
  snippet: string;
  feedTitle: string;
  folder: string;
  publishedAt: string;
  isRead: boolean;
  isStarred: boolean;
  tags: string[];

  constructor(entry: Entry) {
    this.id = entry.id;
    this.title = '(无标题)';
    this.snippet = '';
    this.feedTitle = '';
    this.folder = '';
    this.publishedAt = '';
    this.isRead = false;
    this.isStarred = false;
    this.tags = [];
    this.updateFrom(entry);
  }

  updateFrom(entry: Entry): void {
    this.title = entry.title !== undefined && entry.title.length > 0 ? entry.title : '(无标题)';
    const ai: string = entry.aiSummary !== undefined && entry.aiSummary !== null ? entry.aiSummary : '';
    this.snippet = ai.length > 0 ? ai : (entry.summary !== undefined ? entry.summary : '');
    this.feedTitle = entry.feedTitle !== undefined ? entry.feedTitle : '';
    this.folder = entry.folder !== undefined ? entry.folder : '';
    this.publishedAt = entry.publishedAt !== undefined ? entry.publishedAt : '';
    this.isRead = entry.isRead === true;
    this.isStarred = entry.isStarred === true;
    this.tags = entry.aiTags !== undefined ? entry.aiTags.slice(0, 3) : [];
  }
}

@Component
struct EntryRow {
  @ObjectLink @Watch('onItemChanged') item: EntryItem;
  @Prop index: number = 0;
  onOpen: (item: EntryItem) => void = () => {};
  onStar: (item: EntryItem) => void = () => {};
  @State starScale: number = 1;
  @State starRotate: number = 0;
  private prevStarred: boolean = false;

  aboutToAppear(): void {
    this.prevStarred = this.item.isStarred;
  }

  onItemChanged(): void {
    if (this.item.isStarred !== this.prevStarred) {
      this.prevStarred = this.item.isStarred;
      this.getUIContext().animateTo({ duration: 170, curve: curves.springMotion(0.25, 0.45) }, () => {
        this.starScale = 1.38;
        this.starRotate = -15;
      });
      setTimeout(() => {
        this.getUIContext().animateTo({ duration: 260, curve: curves.springMotion(0.5, 0.42) }, () => {
          this.starScale = 1;
          this.starRotate = 0;
        });
      }, 170);
    }
  }

  private metaLine(): string {
    const parts: string[] = [];
    if (this.item.feedTitle.length > 0) {
      parts.push(this.item.feedTitle);
    }
    if (this.item.folder.length > 0) {
      parts.push(this.item.folder);
    }
    return parts.join(' · ');
  }

  build() {
    Column() {
      Row() {
        Row() {
          Row()
            .width(8)
            .height(8)
            .borderRadius(4)
            .backgroundColor($r('app.color.brand'))
            .margin({ top: 7, right: 10 })
            .scale({ x: this.item.isRead ? 0 : 1, y: this.item.isRead ? 0 : 1 })
            .opacity(this.item.isRead ? 0 : 1)
            .animation({ duration: 280, curve: Curve.FastOutSlowIn })
          Column() {
            Text(this.item.title)
              .fontSize(16)
              .fontWeight(this.item.isRead ? FontWeight.Normal : FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis })
              .width('100%')
            if (this.item.snippet.length > 0) {
              Text(this.item.snippet)
                .fontSize(13)
                .fontColor($r('app.color.text_secondary'))
                .maxLines(2)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .margin({ top: 4 })
                .width('100%')
            }
            Row() {
              Text(this.metaLine())
                .fontSize(11)
                .fontColor($r('app.color.brand'))
                .maxLines(1)
                .textOverflow({ overflow: TextOverflow.Ellipsis })
                .layoutWeight(1)
              Text(TimeFormat.relative(this.item.publishedAt))
                .fontSize(11)
                .fontColor($r('app.color.text_tertiary'))
                .margin({ left: 6 })
            }
            .width('100%')
            .margin({ top: 6 })

            if (this.item.tags.length > 0) {
              Row({ space: 6 }) {
                ForEach(this.item.tags, (tag: string) => {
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
        }
        .layoutWeight(1)
        .onClick(() => {
          this.onOpen(this.item);
        })

        SymbolGlyph(this.item.isStarred ? $r('sys.symbol.star_fill') : $r('sys.symbol.star'))
          .fontSize(22)
          .fontColor([this.item.isStarred ? $r('app.color.star_active') : $r('app.color.text_tertiary')])
          .animation({ duration: 220, curve: Curve.FastOutSlowIn })
          .scale({ x: this.starScale, y: this.starScale })
          .rotate({ angle: this.starRotate })
          .padding(8)
          .id(`entry_star_${this.item.id}`)
          .onClick(() => {
            this.onStar(this.item);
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
    .transition(TransitionEffect.OPACITY
      .combine(TransitionEffect.translate({ y: 18 }))
      .animation({ duration: 340, delay: Math.min(this.index, 8) * 26, curve: Curve.FastOutSlowIn }))
  }
}

@Component
export struct ArticlesView {
  @Prop @Watch('onStreamChanged') stream: string = 'all';
  onOpenEntry: (entryId: number) => void = () => {};
  @State entries: EntryItem[] = [];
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

  private applyEntries(pageEntries: Entry[]): void {
    const existing: Map<number, EntryItem> = new Map();
    for (const item of this.entries) {
      existing.set(item.id, item);
    }
    const next: EntryItem[] = [];
    for (const entry of pageEntries) {
      const old: EntryItem | undefined = existing.get(entry.id);
      if (old !== undefined) {
        old.updateFrom(entry);
        next.push(old);
      } else {
        next.push(new EntryItem(entry));
      }
    }
    this.getUIContext().animateTo({ duration: 320, curve: Curve.FastOutSlowIn }, () => {
      this.entries = next;
    });
  }

  private async loadCounts(): Promise<void> {
    try {
      const next: Counts = await Repository.counts();
      this.getUIContext().animateTo({ duration: 260, curve: Curve.FastOutSlowIn }, () => {
        this.counts = next;
      });
    } catch (err) {
      // counts are best-effort
    }
  }

  private async fetchPage(): Promise<void> {
    if (this.semantic && this.appliedQuery.length > 0) {
      const result: SemanticResult = await Repository.semanticSearch(this.appliedQuery, 30);
      this.applyEntries(result.entries);
      this.hasMore = false;
      this.getUIContext().animateTo({ duration: 260, curve: Curve.FastOutSlowIn }, () => {
        this.semanticModel = result.model;
      });
      return;
    }
    const page = await Repository.entries(this.activeStream, this.appliedQuery, PAGE_SIZE, 0);
    this.applyEntries(page.entries);
    this.hasMore = page.hasMore;
    if (this.semanticModel.length > 0) {
      this.getUIContext().animateTo({ duration: 220, curve: Curve.FastOutSlowIn }, () => {
        this.semanticModel = '';
      });
    }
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
    this.getUIContext().animateTo({ duration: 200, curve: Curve.FastOutSlowIn }, () => {
      this.loadingMore = true;
    });
    try {
      const page = await Repository.entries(this.activeStream, this.appliedQuery, PAGE_SIZE, this.entries.length);
      const appended: EntryItem[] = [];
      for (const entry of page.entries) {
        appended.push(new EntryItem(entry));
      }
      this.getUIContext().animateTo({ duration: 320, curve: Curve.FastOutSlowIn }, () => {
        this.entries = this.entries.concat(appended);
      });
      this.hasMore = page.hasMore;
    } catch (err) {
      const e = err as Error;
      this.error = e.message !== undefined ? e.message : '加载更多失败';
    } finally {
      this.getUIContext().animateTo({ duration: 200, curve: Curve.FastOutSlowIn }, () => {
        this.loadingMore = false;
      });
    }
  }

  private async toggleStar(item: EntryItem): Promise<void> {
    try {
      const updated: Entry = await Repository.patchEntry(item.id, undefined, !item.isStarred);
      item.updateFrom(updated);
      await this.loadCounts();
    } catch (err) {
      const e = err as Error;
      promptAction.showToast({ message: e.message !== undefined ? e.message : '操作失败' });
    }
  }

  private async markAllRead(): Promise<void> {
    try {
      await Repository.markAllRead(this.activeStream);
      await this.refreshAll();
    } catch (err) {
      const e = err as Error;
      promptAction.showToast({ message: e.message !== undefined ? e.message : '操作失败' });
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
    this.refreshAll();
  }

  private toggleSemantic(): void {
    this.semantic = !this.semantic;
    if (this.appliedQuery.length > 0) {
      this.refreshAll();
    }
  }

  private clearSearch(): void {
    this.queryInput = '';
    this.appliedQuery = '';
    this.refreshAll();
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
            .transition(TransitionEffect.OPACITY
              .combine(TransitionEffect.scale({ x: 0.7, y: 0.7 }))
              .animation({ duration: 260, curve: Curve.FastOutSlowIn }))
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
          .rotate({ angle: this.refreshing ? 360 : 0 })
          .animation({ duration: 700, curve: Curve.EaseInOut })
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
            .transition(TransitionEffect.OPACITY.combine(TransitionEffect.scale({ x: 0.6, y: 0.6 }))
              .animation({ duration: 200, curve: Curve.FastOutSlowIn }))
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
          .transition(TransitionEffect.OPACITY
            .combine(TransitionEffect.translate({ y: -6 }))
            .animation({ duration: 240, curve: Curve.FastOutSlowIn }))
      }

      // Content
      Stack({ alignContent: Alignment.Center }) {
        if (this.loading && this.entries.length === 0) {
          LoadingProgress()
            .width(40)
            .height(40)
            .color($r('app.color.brand'))
            .id('articles_loading')
            .transition(TransitionEffect.OPACITY.animation({ duration: 220 }))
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
          .transition(TransitionEffect.OPACITY.animation({ duration: 240 }))
        } else if (this.entries.length === 0) {
          Text('暂无文章')
            .fontSize(15)
            .fontColor($r('app.color.text_secondary'))
            .id('articles_empty')
            .transition(TransitionEffect.OPACITY.animation({ duration: 240 }))
        } else {
          Refresh({ refreshing: $$this.refreshing }) {
            List() {
              ForEach(this.entries, (item: EntryItem, index: number) => {
                ListItem() {
                  EntryRow({
                    item: item,
                    index: index,
                    onOpen: (target: EntryItem) => {
                      this.onOpenEntry(target.id);
                    },
                    onStar: (target: EntryItem) => {
                      this.toggleStar(target);
                    },
                  })
                }
              }, (item: EntryItem) => `${item.id}`)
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
            .transition(TransitionEffect.OPACITY.animation({ duration: 280, curve: Curve.FastOutSlowIn }))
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
}
