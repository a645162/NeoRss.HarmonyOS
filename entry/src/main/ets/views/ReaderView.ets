import { common, Want } from '@kit.AbilityKit';
import { pasteboard } from '@kit.BasicServicesKit';
import { promptAction } from '@kit.ArkUI';
import { Repository } from '../data/Repository';
import { Entry } from '../model/Models';
import { TimeFormat } from '../common/TimeFormat';
import { ContentBlock, HtmlBlocks } from '../common/HtmlBlocks';

@Component
export struct ReaderView {
  entryId: number = 0;
  onBack: () => void = () => {};
  @State entry: Entry | null = null;
  @State loading: boolean = true;
  @State error: string = '';
  @State analyzing: boolean = false;
  @State blocks: ContentBlock[] = [];

  aboutToAppear(): void {
    this.load();
  }

  private async load(): Promise<void> {
    this.loading = true;
    this.error = '';
    try {
      const detail: Entry = await Repository.entry(this.entryId);
      this.entry = detail;
      this.blocks = HtmlBlocks.parse(detail.contentHtml ?? '', detail.feedSiteUrl ?? detail.url ?? '');
      if (detail.isRead !== true) {
        try {
          this.entry = await Repository.patchEntry(detail.id, true, undefined);
        } catch (err) {
          // keeping the entry readable even if the read receipt fails
        }
      }
    } catch (err) {
      const e = err as Error;
      this.error = e.message !== undefined ? e.message : '加载文章失败';
    } finally {
      this.loading = false;
    }
  }

  private async toggleStar(): Promise<void> {
    const current: Entry | null = this.entry;
    if (current === null) {
      return;
    }
    try {
      this.entry = await Repository.patchEntry(current.id, undefined, !(current.isStarred === true));
    } catch (err) {
      const e = err as Error;
      promptAction.showToast({ message: e.message !== undefined ? e.message : '操作失败' });
    }
  }

  private async toggleRead(): Promise<void> {
    const current: Entry | null = this.entry;
    if (current === null) {
      return;
    }
    try {
      this.entry = await Repository.patchEntry(current.id, !(current.isRead === true), undefined);
    } catch (err) {
      const e = err as Error;
      promptAction.showToast({ message: e.message !== undefined ? e.message : '操作失败' });
    }
  }

  private async analyze(): Promise<void> {
    const current: Entry | null = this.entry;
    if (current === null || this.analyzing) {
      return;
    }
    this.analyzing = true;
    try {
      const analyzed: Entry = await Repository.analyzeEntry(current.id);
      this.entry = analyzed;
      this.blocks = HtmlBlocks.parse(analyzed.contentHtml ?? '', analyzed.feedSiteUrl ?? analyzed.url ?? '');
    } catch (err) {
      const e = err as Error;
      promptAction.showToast({ message: e.message !== undefined ? e.message : 'AI 分析失败' });
    } finally {
      this.analyzing = false;
    }
  }

  private openInBrowser(): void {
    const current: Entry | null = this.entry;
    if (current === null || current.url === undefined || current.url === null || current.url.length === 0) {
      return;
    }
    const context = getContext(this) as common.UIAbilityContext;
    const want: Want = { action: 'ohos.want.action.viewData', uri: current.url };
    context.startAbility(want).catch((err: Error) => {
      promptAction.showToast({ message: '无法打开浏览器' });
    });
  }

  private async copyLink(): Promise<void> {
    const current: Entry | null = this.entry;
    if (current === null || current.url === undefined || current.url === null || current.url.length === 0) {
      return;
    }
    try {
      const data: pasteboard.PasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, current.url);
      await pasteboard.getSystemPasteboard().setData(data);
      promptAction.showToast({ message: '已复制链接' });
    } catch (err) {
      promptAction.showToast({ message: '复制失败' });
    }
  }

  private metaLine(current: Entry): string {
    const parts: string[] = [];
    if (current.feedTitle !== undefined && current.feedTitle.length > 0) {
      parts.push(current.feedTitle);
    }
    if (current.author !== undefined && current.author !== null && current.author.length > 0) {
      parts.push(current.author);
    }
    const abs: string = TimeFormat.absolute(current.publishedAt);
    if (abs.length > 0) {
      parts.push(abs);
    }
    return parts.join(' · ');
  }

  build() {
    Column() {
      // Top bar
      Row() {
        SymbolGlyph($r('sys.symbol.arrow_left'))
          .fontSize(22)
          .fontColor([$r('app.color.text_primary')])
          .padding(10)
          .id('reader_back')
          .onClick(() => {
            this.onBack();
          })
        Text(this.entry !== null && this.entry.feedTitle !== undefined ? this.entry.feedTitle : '阅读')
          .fontSize(17)
          .fontWeight(FontWeight.Medium)
          .fontColor($r('app.color.text_primary'))
          .maxLines(1)
          .textOverflow({ overflow: TextOverflow.Ellipsis })
          .layoutWeight(1)
        if (this.entry !== null) {
          SymbolGlyph(this.entry.isStarred === true ? $r('sys.symbol.star_fill') : $r('sys.symbol.star'))
            .fontSize(22)
            .fontColor([this.entry.isStarred === true ? $r('app.color.star_active') : $r('app.color.text_secondary')])
            .padding(10)
            .id('reader_star')
            .onClick(() => {
              this.toggleStar();
            })
          if (this.analyzing) {
            LoadingProgress().width(24).height(24).color($r('app.color.brand')).margin({ left: 4, right: 4 })
          } else {
            Text('AI')
              .fontSize(15)
              .fontWeight(FontWeight.Medium)
              .fontColor($r('app.color.brand'))
              .padding({ left: 10, right: 10, top: 8, bottom: 8 })
              .id('reader_analyze')
              .onClick(() => {
                this.analyze();
              })
          }
          SymbolGlyph($r('sys.symbol.ellipsis_circle'))
            .fontSize(22)
            .fontColor([$r('app.color.text_primary')])
            .padding(10)
            .id('reader_menu')
            .bindMenu([
              {
                value: '在浏览器打开',
                action: () => {
                  this.openInBrowser();
                },
              },
              {
                value: '复制链接',
                action: () => {
                  this.copyLink();
                },
              },
              {
                value: this.entry.isRead === true ? '标为未读' : '标为已读',
                action: () => {
                  this.toggleRead();
                },
              },
            ])
        }
      }
      .width('100%')
      .height(56)
      .padding({ left: 4, right: 4 })
      .alignItems(VerticalAlign.Center)
      .backgroundColor($r('app.color.page_bg'))

      if (this.loading && this.entry === null) {
        Column() {
          LoadingProgress().width(40).height(40).color($r('app.color.brand')).id('reader_loading')
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.error.length > 0 && this.entry === null) {
        Column({ space: 10 }) {
          Text(this.error)
            .fontSize(14)
            .fontColor($r('app.color.error'))
            .padding({ left: 24, right: 24 })
            .id('reader_error')
          Button('重试').id('reader_retry').onClick(() => {
            this.load();
          })
        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
      } else if (this.entry !== null) {
        Scroll() {
          Column() {
            Text(this.entry.title !== undefined && this.entry.title.length > 0 ? this.entry.title : '(无标题)')
              .fontSize(24)
              .fontWeight(FontWeight.Bold)
              .fontColor($r('app.color.text_primary'))
              .width('100%')
              .id('reader_title')
            Text(this.metaLine(this.entry))
              .fontSize(12)
              .fontColor($r('app.color.text_secondary'))
              .width('100%')
              .margin({ top: 8 })

            if ((this.entry.aiSummary !== undefined && this.entry.aiSummary !== null && this.entry.aiSummary.length > 0) ||
              (this.entry.aiTags !== undefined && this.entry.aiTags.length > 0)) {
              Column() {
                Row() {
                  Text('AI 摘要')
                    .fontSize(13)
                    .fontWeight(FontWeight.Medium)
                    .fontColor($r('app.color.brand'))
                  if (this.entry.aiScore !== undefined && this.entry.aiScore !== null) {
                    Text(`相关度 ${Math.round(this.entry.aiScore)}`)
                      .fontSize(12)
                      .fontColor($r('app.color.text_secondary'))
                      .margin({ left: 8 })
                      .id('reader_ai_score')
                  }
                }
                .width('100%')
                if (this.entry.aiSummary !== undefined && this.entry.aiSummary !== null && this.entry.aiSummary.length > 0) {
                  Text(this.entry.aiSummary)
                    .fontSize(14)
                    .fontColor($r('app.color.text_primary'))
                    .lineHeight(22)
                    .width('100%')
                    .margin({ top: 6 })
                    .id('reader_ai_summary')
                }
                if (this.entry.aiTags !== undefined && this.entry.aiTags.length > 0) {
                  Row({ space: 6 }) {
                    ForEach(this.entry.aiTags, (tag: string) => {
                      Text(tag)
                        .fontSize(11)
                        .fontColor($r('app.color.text_secondary'))
                        .backgroundColor($r('app.color.brand_soft'))
                        .padding({ left: 6, right: 6, top: 2, bottom: 2 })
                        .borderRadius(6)
                    }, (tag: string) => tag)
                  }
                  .width('100%')
                  .margin({ top: 10 })
                }
              }
              .width('100%')
              .padding(14)
              .margin({ top: 16 })
              .backgroundColor($r('app.color.card_bg'))
              .borderRadius(16)
            }

            if (this.blocks.length > 0) {
              Column() {
                ForEach(this.blocks, (block: ContentBlock) => {
                  if (block.kind === 'image' && block.url !== undefined) {
                    Image(block.url)
                      .width('100%')
                      .objectFit(ImageFit.Contain)
                      .borderRadius(12)
                      .constraintSize({ minHeight: 80, maxHeight: 420 })
                      .margin({ top: 10 })
                  } else if (block.text !== undefined) {
                    Text(block.text)
                      .fontSize(16)
                      .lineHeight(28)
                      .fontColor($r('app.color.text_primary'))
                      .width('100%')
                      .margin({ top: 10 })
                  }
                }, (block: ContentBlock, index: number) => `${index}-${block.kind}-${block.url ?? ''}-${(block.text ?? '').substring(0, 16)}`)
              }
              .width('100%')
              .margin({ top: 4 })
              .id('reader_content')
            } else if (this.entry.summary !== undefined && this.entry.summary.length > 0) {
              Text(this.entry.summary)
                .fontSize(16)
                .fontColor($r('app.color.text_primary'))
                .lineHeight(26)
                .width('100%')
                .margin({ top: 12 })
            }
            Row().height(40)
          }
          .width('100%')
          .padding({ left: 18, right: 18, top: 8 })
          .alignItems(HorizontalAlign.Start)
        }
        .width('100%')
        .layoutWeight(1)
        .scrollBar(BarState.Off)
        .align(Alignment.Top)
        .edgeEffect(EdgeEffect.Spring)
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
    .id('reader_screen')
  }
}
