import { common, ConfigurationConstant } from '@kit.AbilityKit';
import { ApiError } from '../data/ApiClient';
import { Repository } from '../data/Repository';
import { Session } from '../data/Session';
import { ReaderParam } from '../common/ReaderParam';
import { User } from '../model/Models';
import { PushManager } from '../push/PushManager';
import { HomeView } from '../views/HomeView';
import { LoginView } from '../views/LoginView';
import { ReaderView } from '../views/ReaderView';

@Entry
@Component
struct Index {
  @State stage: string = 'loading';
  @StorageLink('openEntryId') @Watch('onOpenEntryChanged') openEntryId: number = 0;
  private stack: NavPathStack = new NavPathStack();

  aboutToAppear(): void {
    const context = getContext(this) as common.UIAbilityContext;
    Session.init(context.getApplicationContext());
    this.applyColorMode(Session.getThemeMode());
    this.bootstrap();
  }

  onPageShow(): void {
    this.consumeOpenEntry();
  }

  onOpenEntryChanged(): void {
    this.consumeOpenEntry();
  }

  private setStage(next: string): void {
    if (this.stage === next) {
      return;
    }
    this.getUIContext().animateTo({ duration: 360, curve: Curve.FastOutSlowIn }, () => {
      this.stage = next;
    });
  }

  private async bootstrap(): Promise<void> {
    if (Session.getToken().length === 0) {
      this.setStage('login');
      return;
    }
    try {
      const user: User = await Repository.me();
      Session.setUserName(user.displayName !== undefined && user.displayName !== null && user.displayName.length > 0
        ? user.displayName : user.email);
      Session.setUserId(user.id);
      Session.setAdmin(user.isAdmin === true);
      this.setStage('home');
      this.consumeOpenEntry();
      PushManager.sync();
    } catch (err) {
      const e = err as ApiError;
      if (e.code === 401) {
        Session.clearAuth();
        this.setStage('login');
      } else if (Session.getUserId().length > 0) {
        this.setStage('home');
        this.consumeOpenEntry();
      } else {
        this.setStage('login');
      }
    }
  }

  private consumeOpenEntry(): void {
    if (this.stage === 'home' && this.openEntryId > 0) {
      const entryId: number = this.openEntryId;
      this.openEntryId = 0;
      this.stack.pushPathByName('reader', new ReaderParam(entryId));
    }
  }

  private applyColorMode(mode: string): void {
    const context = getContext(this) as common.UIAbilityContext;
    let colorMode: ConfigurationConstant.ColorMode = ConfigurationConstant.ColorMode.COLOR_MODE_NOT_SET;
    if (mode === 'dark') {
      colorMode = ConfigurationConstant.ColorMode.COLOR_MODE_DARK;
    } else if (mode === 'light') {
      colorMode = ConfigurationConstant.ColorMode.COLOR_MODE_LIGHT;
    }
    try {
      context.getApplicationContext().setColorMode(colorMode);
    } catch (err) {
      // unsupported on some test environments
    }
  }

  private handleLoggedIn(): void {
    this.setStage('home');
    this.consumeOpenEntry();
    PushManager.sync();
  }

  private handleLogout(): void {
    this.setStage('login');
    this.stack.clear();
  }

  @Builder
  pageMap(name: string, param: object) {
    if (name === 'reader') {
      NavDestination() {
        ReaderView({
          entryId: (param as ReaderParam).entryId,
          onBack: () => {
            this.stack.pop();
          },
        })
      }
      .hideTitleBar(true)
      .backgroundColor($r('app.color.page_bg'))
    }
  }

  build() {
    Navigation(this.stack) {
      Stack() {
        if (this.stage === 'loading') {
          LoadingProgress()
            .width(40)
            .height(40)
            .color($r('app.color.brand'))
            .transition(TransitionEffect.OPACITY.animation({ duration: 220 }))
        } else if (this.stage === 'login') {
          Column() {
            LoginView({
              onLoggedIn: (user: User) => {
                this.handleLoggedIn();
              },
            })
          }
          .width('100%')
          .height('100%')
          .transition(TransitionEffect.OPACITY
            .combine(TransitionEffect.translate({ y: 18 }))
            .animation({ duration: 380, delay: 40, curve: Curve.FastOutSlowIn }))
        } else {
          Column() {
            HomeView({
              onOpenEntry: (entryId: number) => {
                this.stack.pushPathByName('reader', new ReaderParam(entryId));
              },
              onLogout: () => {
                this.handleLogout();
              },
              onThemeChange: (mode: string) => {
                this.applyColorMode(mode);
              },
            })
          }
          .width('100%')
          .height('100%')
          .transition(TransitionEffect.OPACITY
            .combine(TransitionEffect.translate({ y: 18 }))
            .animation({ duration: 380, delay: 40, curve: Curve.FastOutSlowIn }))
        }
      }
      .width('100%')
      .height('100%')
      .backgroundColor($r('app.color.page_bg'))
    }
    .mode(NavigationMode.Stack)
    .hideTitleBar(true)
    .navDestination(this.pageMap)
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
  }
}
