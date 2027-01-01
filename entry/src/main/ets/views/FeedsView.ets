import { curves, promptAction } from '@kit.ArkUI';
import { Repository } from '../data/Repository';
import { Feed, Folder, RefreshReport } from '../model/Models';

@Observed
class FeedRowModel {
  rowKey: string;
  kind: string;
  depth: number;
  folder?: Folder;
  feed?: Feed;
  expanded: boolean;

  constructor(rowKey: string, kind: string, depth: number, folder: Folder | undefined, feed: Feed | undefined, expanded: boolean) {
    this.rowKey = rowKey;
    this.kind = kind;
    this.depth = depth;
    this.folder = folder;
    this.feed = feed;
    this.expanded = expanded;
  }
}

@CustomDialog
struct AddFeedDialog {
  controller?: CustomDialogController;
  onAdded: () => void = () => {};
  @State url: string = '';
  @State folder: string = '';
  @State adding: boolean = false;
  @State error: string = '';

  private async submit(): Promise<void> {
    if (this.adding) {
      return;
    }
    if (this.url.trim().length === 0) {
      this.error = '请输入订阅地址';
      return;
    }
    this.adding = true;
    this.error = '';
    try {
      await Repository.addFeed(this.url.trim(), this.folder.trim().length > 0 ? this.folder.trim() : undefined);
      this.adding = false;
      this.onAdded();
      this.controller?.close();
    } catch (err) {
      const e = err as Error;
      this.adding = false;
      this.error = e.message !== undefined ? e.message : '添加订阅失败';
    }
  }

  build() {
    Column({ space: 12 }) {
      Text('添加订阅')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor($r('app.color.text_primary'))
        .width('100%')
      TextInput({ text: this.url, placeholder: 'RSS 地址或 RSSHub 路由（rsshub://...）' })
        .id('add_feed_url')
        .height(46)
        .backgroundColor($r('app.color.page_bg'))
        .borderRadius(10)
        .onChange((value: string) => {
          this.url = value;
        })
      TextInput({ text: this.folder, placeholder: '目录（可选，如 技术/前端）' })
        .id('add_feed_folder')
        .height(46)
        .backgroundColor($r('app.color.page_bg'))
        .borderRadius(10)
        .onChange((value: string) => {
          this.folder = value;
        })
      if (this.error.length > 0) {
        Text(this.error)
          .fontSize(12)
          .fontColor($r('app.color.error'))
          .width('100%')
          .id('add_feed_error')
      }
      if (this.adding) {
        Row({ space: 8 }) {
          LoadingProgress().width(18).height(18).color($r('app.color.brand'))
          Text('正在抓取订阅源…').fontSize(12).fontColor($r('app.color.text_secondary'))
        }
      }
      Row({ space: 12 }) {
        Button('取消')
          .layoutWeight(1)
          .backgroundColor($r('app.color.chip_bg'))
          .fontColor($r('app.color.text_primary'))
          .enabled(!this.adding)
          .onClick(() => {
            this.controller?.close();
          })
        Button(this.adding ? '添加中…' : '添加')
          .layoutWeight(1)
          .id('add_feed_confirm')
          .enabled(!this.adding)
          .onClick(() => {
            this.submit();
          })
      }
      .width('100%')
      .margin({ top: 4 })
    }
    .width('100%')
    .padding(20)
    .backgroundColor($r('app.color.card_bg'))
    .borderRadius(20)
  }
}

@Component
struct FolderRowView {
  @ObjectLink row: FeedRowModel;
  onToggle: (folderId: string) => void = () => {};

  build() {
    Row() {
      SymbolGlyph($r('sys.symbol.chevron_right'))
        .fontSize(18)
        .fontColor([$r('app.color.text_secondary')])
        .rotate({ angle: this.row.expanded ? 90 : 0 })
        .animation({ duration: 280, curve: Curve.FastOutSlowIn })
        .margin({ right: 4 })
      Text(this.row.folder !== undefined ? this.row.folder.name : '')
        .fontSize(15)
        .fontWeight(FontWeight.Medium)
        .fontColor($r('app.color.text_primary'))
        .layoutWeight(1)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
      if (this.row.folder !== undefined && this.row.folder.unread > 0) {
        Text(this.row.folder.unread > 999 ? '999+' : `${this.row.folder.unread}`)
          .fontSize(11)
          .fontColor($r('app.color.brand'))
          .backgroundColor($r('app.color.badge_bg'))
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .borderRadius(9)
      }
    }
    .width('100%')
    .padding({ left: 12 + this.row.depth * 16, right: 16, top: 12, bottom: 8 })
    .id(`folder_${this.row.folder !== undefined ? this.row.folder.id : ''}`)
    .transition(TransitionEffect.OPACITY
      .combine(TransitionEffect.translate({ y: -8 }))
      .animation({ duration: 260, curve: Curve.FastOutSlowIn }))
    .onClick(() => {
      if (this.row.folder !== undefined) {
        this.onToggle(this.row.folder.id);
      }
    })
  }
}

@Component
struct FeedRowView {
  @ObjectLink row: FeedRowModel;
  @Prop index: number = 0;
  onOpenFeed: (feedId: number) => void = () => {};
  onRefresh: (feed: Feed) => void = () => {};
  onMarkRead: (feed: Feed) => void = () => {};
  onDelete: (feed: Feed) => void = () => {};
  @State menuOpen: boolean = false;

  build() {
    Row() {
      if (this.row.feed !== undefined && this.row.feed.iconUrl !== undefined && this.row.feed.iconUrl !== null && this.row.feed.iconUrl.length > 0) {
        Image(this.row.feed.iconUrl)
          .width(34)
          .height(34)
          .borderRadius(17)
          .objectFit(ImageFit.Cover)
          .backgroundColor($r('app.color.brand_soft'))
      } else {
        Text(this.row.feed !== undefined && this.row.feed.title !== undefined ? this.row.feed.title.substring(0, 1) : '?')
          .width(34)
          .height(34)
          .textAlign(TextAlign.Center)
          .fontSize(14)
          .fontColor($r('app.color.brand'))
          .backgroundColor($r('app.color.brand_soft'))
          .borderRadius(17)
      }
      Column() {
        Text(this.row.feed !== undefined && this.row.feed.title !== undefined && this.row.feed.title.length > 0 ? this.row.feed.title
          : (this.row.feed !== undefined && this.row.feed.url !== undefined ? this.row.feed.url : ''))
          .fontSize(15)
          .fontColor($r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .width('100%')
        if (this.row.feed !== undefined && this.row.feed.lastError !== undefined && this.row.feed.lastError !== null && this.row.feed.lastError.length > 0) {
          Text(`同步异常：${this.row.feed.lastError}`)
            .fontSize(11)
            .fontColor($r('app.color.error'))
            .maxLines(1)
            .textOverflow({ overflow: TextOverflow.Ellipsis })
            .width('100%')
        }
      }
      .layoutWeight(1)
      .margin({ left: 10 })
      .alignItems(HorizontalAlign.Start)

      if (this.row.feed !== undefined && this.row.feed.unread !== undefined && this.row.feed.unread > 0) {
        Text(this.row.feed.unread > 999 ? '999+' : `${this.row.feed.unread}`)
          .fontSize(11)
          .fontColor($r('app.color.brand'))
          .backgroundColor($r('app.color.badge_bg'))
          .padding({ left: 6, right: 6, top: 2, bottom: 2 })
          .borderRadius(9)
          .margin({ left: 6 })
          .transition(TransitionEffect.OPACITY.animation({ duration: 220 }))
      }
      SymbolGlyph($r('sys.symbol.ellipsis_circle'))
        .fontSize(20)
        .fontColor([$r('app.color.text_secondary')])
        .padding(8)
        .id(`feed_menu_${this.row.feed !== undefined ? this.row.feed.id : ''}`)
        .bindMenu([
          {
            value: '刷新',
            action: () => {
              if (this.row.feed !== undefined) {
                this.onRefresh(this.row.feed);
              }
            },
          },
          {
            value: '全部标为已读',
            action: () => {
              if (this.row.feed !== undefined) {
                this.onMarkRead(this.row.feed);
              }
            },
          },
          {
            value: '取消订阅',
            action: () => {
              if (this.row.feed !== undefined) {
                this.onDelete(this.row.feed);
              }
            },
          },
        ])
    }
    .width('100%')
    .padding({ left: 12 + this.row.depth * 16, right: 4, top: 9, bottom: 9 })
    .alignItems(VerticalAlign.Center)
    .id(`feed_${this.row.feed !== undefined ? this.row.feed.id : ''}`)
    .transition(TransitionEffect.OPACITY
      .combine(TransitionEffect.translate({ y: 14 }))
      .animation({ duration: 320, delay: Math.min(this.index, 8) * 24, curve: Curve.FastOutSlowIn }))
    .onClick(() => {
      if (this.row.feed !== undefined) {
        this.onOpenFeed(this.row.feed.id);
      }
    })
  }
}

@Component
export struct FeedsView {
  onOpenFeed: (feedId: number) => void = () => {};
  @State folders: Folder[] = [];
  @State feeds: Feed[] = [];
  @State rows: FeedRowModel[] = [];
  @State collapsedIds: string[] = [];
  @State loading: boolean = false;
  @State error: string = '';
  @State refreshing: boolean = false;
  @State refreshText: string = '';
  @State fabShown: boolean = false;
  private rowCache: Map<string, FeedRowModel> = new Map();
  private addDialog: CustomDialogController = new CustomDialogController({
    builder: AddFeedDialog({
      onAdded: () => {
        this.load();
      },
    }),
    autoCancel: true,
    alignment: DialogAlignment.Center,
    customStyle: true,
  });

  aboutToAppear(): void {
    this.load();
    setTimeout(() => {
      this.getUIContext().animateTo({ duration: 420, curve: curves.springMotion(0.5, 0.55) }, () => {
        this.fabShown = true;
      });
    }, 60);
  }

  private async load(): Promise<void> {
    if (this.feeds.length === 0) {
      this.loading = true;
    }
    this.error = '';
    try {
      const foldersResponse = await Repository.folders();
      this.folders = foldersResponse.folders;
      this.feeds = await Repository.feeds();
      this.getUIContext().animateTo({ duration: 320, curve: Curve.FastOutSlowIn }, () => {
        this.rebuildRows();
      });
    } catch (err) {
      const e = err as Error;
      this.error = e.message !== undefined ? e.message : '加载订阅失败';
    } finally {
      this.loading = false;
    }
  }

  private folderRowModel(folder: Folder, depth: number): FeedRowModel {
    const key: string = 'folder_' + folder.id;
    let model: FeedRowModel | undefined = this.rowCache.get(key);
    if (model === undefined) {
      model = new FeedRowModel(key, 'folder', depth, folder, undefined, true);
      this.rowCache.set(key, model);
    }
    model.depth = depth;
    model.folder = folder;
    model.expanded = !this.collapsedIds.includes(folder.id);
    return model;
  }

  private feedRowModel(feed: Feed, depth: number): FeedRowModel {
    const key: string = 'feed_' + feed.id;
    let model: FeedRowModel | undefined = this.rowCache.get(key);
    if (model === undefined) {
      model = new FeedRowModel(key, 'feed', depth, undefined, feed, true);
      this.rowCache.set(key, model);
    }
    model.depth = depth;
    model.feed = feed;
    return model;
  }

  private addFolderRows(
    rows: FeedRowModel[],
    folder: Folder,
    depth: number,
    childFolders: Map<string, Folder[]>,
    feedByFolder: Map<string, Feed[]>,
  ): void {
    const model: FeedRowModel = this.folderRowModel(folder, depth);
    rows.push(model);
    if (!model.expanded) {
      return;
    }
    const children: Folder[] = childFolders.get(folder.id) ?? [];
    for (const child of children) {
      this.addFolderRows(rows, child, depth + 1, childFolders, feedByFolder);
    }
    const ownFeeds: Feed[] = feedByFolder.get(folder.id) ?? [];
    for (const feed of ownFeeds) {
      rows.push(this.feedRowModel(feed, depth + 1));
    }
  }

  private rebuildRows(): void {
    const childFolders: Map<string, Folder[]> = new Map();
    for (const folder of this.folders) {
      const parentKey: string = folder.parentId !== undefined && folder.parentId !== null ? folder.parentId : '';
      const list: Folder[] = childFolders.get(parentKey) ?? [];
      list.push(folder);
      childFolders.set(parentKey, list);
    }
    childFolders.forEach((list: Folder[]) => {
      list.sort((a: Folder, b: Folder) => (a.position ?? 0) - (b.position ?? 0));
    });
    const feedByFolder: Map<string, Feed[]> = new Map();
    for (const feed of this.feeds) {
      let key: string = '';
      if (feed.folderId !== undefined && feed.folderId !== null) {
        key = feed.folderId;
      } else if (feed.folder !== undefined && feed.folder.length > 0) {
        const match: Folder | undefined = this.folders.find((f: Folder) => f.path === feed.folder);
        if (match !== undefined) {
          key = match.id;
        }
      }
      const list: Feed[] = feedByFolder.get(key) ?? [];
      list.push(feed);
      feedByFolder.set(key, list);
    }
    const rows: FeedRowModel[] = [];
    const roots: Folder[] = childFolders.get('') ?? [];
    for (const root of roots) {
      this.addFolderRows(rows, root, 0, childFolders, feedByFolder);
    }
    const rootFeeds: Feed[] = feedByFolder.get('') ?? [];
    for (const feed of rootFeeds) {
      rows.push(this.feedRowModel(feed, 0));
    }
    this.rows = rows;
  }

  private toggleFolder(folderId: string): void {
    const next: string[] = [];
    let found: boolean = false;
    for (const id of this.collapsedIds) {
      if (id === folderId) {
        found = true;
      } else {
        next.push(id);
      }
    }
    if (!found) {
      next.push(folderId);
    }
    this.getUIContext().animateTo({ duration: 320, curve: Curve.FastOutSlowIn }, () => {
      this.collapsedIds = next;
      this.rebuildRows();
    });
  }

  private async refreshFeed(feed: Feed): Promise<void> {
    try {
      const report: RefreshReport = await Repository.refreshFeed(feed.id);
      const name: string = feed.title !== undefined && feed.title.length > 0 ? feed.title : feed.url ?? '';
      const suffix: string = report.notModified === true ? '无更新' : `新增 ${report.newEntries ?? 0} 篇`;
      promptAction.showToast({ message: `${name}：${suffix}` });
    } catch (err) {
      const e = err as Error;
      promptAction.showToast({ message: e.message !== undefined ? e.message : '刷新失败' });
    }
    await this.load();
  }

  private async refreshAll(): Promise<void> {
    if (this.refreshing) {
      return;
    }
    this.refreshing = true;
    let done: number = 0;
    let added: number = 0;
    const total: number = this.feeds.length;
    this.getUIContext().animateTo({ duration: 220, curve: Curve.FastOutSlowIn }, () => {
      this.refreshText = `正在刷新 0 / ${total}`;
    });
    for (const feed of this.feeds) {
      this.refreshText = `正在刷新 ${done} / ${total}`;
      try {
        const report: RefreshReport = await Repository.refreshFeed(feed.id);
        added += report.newEntries ?? 0;
      } catch (err) {
        // keep going with the remaining feeds
      }
      done += 1;
    }
    this.getUIContext().animateTo({ duration: 220, curve: Curve.FastOutSlowIn }, () => {
      this.refreshText = '';
    });
    this.refreshing = false;
    promptAction.showToast({ message: `已刷新 ${done} 个订阅源，新增 ${added} 篇文章` });
    await this.load();
  }

  private async markFeedRead(feed: Feed): Promise<void> {
    try {
      await Repository.markFeedRead(feed.id);
      promptAction.showToast({ message: '已全部标为已读' });
    } catch (err) {
      const e = err as Error;
      promptAction.showToast({ message: e.message !== undefined ? e.message : '操作失败' });
    }
    await this.load();
  }

  private async deleteFeed(feed: Feed): Promise<void> {
    try {
      await Repository.deleteFeed(feed.id);
      promptAction.showToast({ message: '已取消订阅' });
    } catch (err) {
      const e = err as Error;
      promptAction.showToast({ message: e.message !== undefined ? e.message : '删除失败' });
    }
    await this.load();
  }

  build() {
    Column() {
      Row() {
        Text('订阅')
          .fontSize(30)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.text_primary'))
        Blank()
        if (this.refreshing) {
          LoadingProgress().width(24).height(24).color($r('app.color.brand')).padding(8)
        } else {
          SymbolGlyph($r('sys.symbol.arrow_clockwise'))
            .fontSize(22)
            .fontColor([$r('app.color.text_primary')])
            .padding(8)
            .id('feeds_refresh_all')
            .onClick(() => {
              this.refreshAll();
            })
        }
        SymbolGlyph($r('sys.symbol.plus'))
          .fontSize(22)
          .fontColor([$r('app.color.text_primary')])
          .padding(8)
          .id('feeds_add')
          .scale({ x: this.fabShown ? 1 : 0.6, y: this.fabShown ? 1 : 0.6 })
          .opacity(this.fabShown ? 1 : 0)
          .onClick(() => {
            this.addDialog.open();
          })
      }
      .width('100%')
      .padding({ left: 16, right: 8, top: 8, bottom: 8 })

      if (this.refreshText.length > 0) {
        Text(this.refreshText)
          .fontSize(12)
          .fontColor($r('app.color.brand'))
          .width('100%')
          .padding({ left: 16, bottom: 4 })
          .id('feeds_refresh_text')
          .transition(TransitionEffect.OPACITY
            .combine(TransitionEffect.translate({ y: -6 }))
            .animation({ duration: 240, curve: Curve.FastOutSlowIn }))
      }

      Stack({ alignContent: Alignment.Center }) {
        if (this.loading && this.rows.length === 0) {
          LoadingProgress().width(40).height(40).color($r('app.color.brand')).id('feeds_loading')
        } else if (this.error.length > 0 && this.rows.length === 0) {
          Column({ space: 10 }) {
            Text(this.error)
              .fontSize(14)
              .fontColor($r('app.color.error'))
              .padding({ left: 24, right: 24 })
              .id('feeds_error')
            Button('重试').onClick(() => {
              this.load();
            })
          }
        } else if (this.rows.length === 0) {
          Text('还没有订阅源，点击右上角 + 添加')
            .fontSize(15)
            .fontColor($r('app.color.text_secondary'))
            .id('feeds_empty')
        } else {
          Refresh({ refreshing: $$this.loading }) {
            List() {
              ForEach(this.rows, (row: FeedRowModel, index: number) => {
                ListItem() {
                  if (row.kind === 'folder') {
                    FolderRowView({
                      row: row,
                      onToggle: (folderId: string) => {
                        this.toggleFolder(folderId);
                      },
                    })
                  } else {
                    FeedRowView({
                      row: row,
                      index: index,
                      onOpenFeed: (feedId: number) => {
                        this.onOpenFeed(feedId);
                      },
                      onRefresh: (feed: Feed) => {
                        this.refreshFeed(feed);
                      },
                      onMarkRead: (feed: Feed) => {
                        this.markFeedRead(feed);
                      },
                      onDelete: (feed: Feed) => {
                        this.deleteFeed(feed);
                      },
                    })
                  }
                }
              }, (row: FeedRowModel) => row.rowKey)
            }
            .width('100%')
            .height('100%')
            .scrollBar(BarState.Off)
            .edgeEffect(EdgeEffect.Spring)
          }
          .onRefreshing(() => {
            this.load();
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
