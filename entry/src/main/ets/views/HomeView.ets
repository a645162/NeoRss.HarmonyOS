import { ArticlesView } from './ArticlesView';
import { FeedsView } from './FeedsView';
import { SettingsView } from './SettingsView';

@Component
export struct HomeView {
  onOpenEntry: (entryId: number) => void = () => {};
  onLogout: () => void = () => {};
  onThemeChange: (mode: string) => void = () => {};
  @State activeTab: number = 0;
  @State articlesStream: string = 'all';
  private tabsController: TabsController = new TabsController();

  @Builder
  tabBuilder(title: string, icon: Resource, index: number, tabId: string) {
    Column({ space: 2 }) {
      SymbolGlyph(icon)
        .fontSize(24)
        .fontColor([this.activeTab === index ? $r('app.color.brand') : $r('app.color.text_secondary')])
        .scale({ x: this.activeTab === index ? 1.12 : 1, y: this.activeTab === index ? 1.12 : 1 })
        .animation({ duration: 260, curve: Curve.FastOutSlowIn })
      Text(title)
        .fontSize(11)
        .fontColor(this.activeTab === index ? $r('app.color.brand') : $r('app.color.text_secondary'))
        .animation({ duration: 220, curve: Curve.FastOutSlowIn })
    }
    .width('100%')
    .height(52)
    .justifyContent(FlexAlign.Center)
    .id(tabId)
  }

  build() {
    Tabs({ barPosition: BarPosition.End, index: this.activeTab, controller: this.tabsController }) {
      TabContent() {
        ArticlesView({
          stream: this.articlesStream,
          onOpenEntry: (entryId: number) => {
            this.onOpenEntry(entryId);
          },
        })
      }
      .tabBar(this.tabBuilder('文章', $r('sys.symbol.doc_text'), 0, 'tab_articles'))

      TabContent() {
        FeedsView({
          onOpenFeed: (feedId: number) => {
            this.articlesStream = `feed:${feedId}`;
            this.activeTab = 0;
            this.tabsController.changeIndex(0);
          },
        })
      }
      .tabBar(this.tabBuilder('订阅', $r('sys.symbol.list_bullet'), 1, 'tab_feeds'))

      TabContent() {
        SettingsView({
          onLogout: () => {
            this.onLogout();
          },
          onThemeChange: (mode: string) => {
            this.onThemeChange(mode);
          },
        })
      }
      .tabBar(this.tabBuilder('设置', $r('sys.symbol.gearshape'), 2, 'tab_settings'))
    }
    .barHeight(56)
    .animationDuration(300)
    .barBackgroundColor($r('app.color.card_bg'))
    .backgroundColor($r('app.color.page_bg'))
    .onChange((index: number) => {
      this.activeTab = index;
    })
    .width('100%')
    .height('100%')
  }
}
