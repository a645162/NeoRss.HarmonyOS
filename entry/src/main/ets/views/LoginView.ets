import { User } from '../model/Models';
import { Repository } from '../data/Repository';
import { Session } from '../data/Session';

@Component
export struct LoginView {
  onLoggedIn: (user: User) => void = () => {};
  @State serverUrl: string = Session.getBaseUrl();
  @State email: string = '';
  @State password: string = '';
  @State loading: boolean = false;
  @State error: string = '';
  @State appeared: boolean = false;

  aboutToAppear(): void {
    setTimeout(() => {
      this.getUIContext().animateTo({ duration: 460, curve: Curve.FastOutSlowIn }, () => {
        this.appeared = true;
      });
    }, 60);
  }

  private setError(message: string): void {
    this.getUIContext().animateTo({ duration: 240, curve: Curve.FastOutSlowIn }, () => {
      this.error = message;
    });
  }

  private async submit(): Promise<void> {
    if (this.loading) {
      return;
    }
    if (this.email.trim().length === 0 || this.password.length === 0) {
      this.setError('请输入邮箱和密码');
      return;
    }
    this.loading = true;
    this.setError('');
    try {
      const result = await Repository.login(this.serverUrl, this.email.trim(), this.password);
      Session.setUserName(result.user.displayName !== undefined && result.user.displayName !== null
        ? result.user.displayName : result.user.email);
      Session.setUserId(result.user.id);
      Session.setAdmin(result.user.isAdmin === true);
      this.onLoggedIn(result.user);
    } catch (err) {
      const e = err as Error;
      this.setError(e.message !== undefined ? e.message : '登录失败');
    } finally {
      this.loading = false;
    }
  }

  build() {
    Scroll() {
      Column() {
        Text('NeoRss')
          .fontSize(36)
          .fontWeight(FontWeight.Bold)
          .fontColor($r('app.color.brand'))
        Text('自托管 RSS 信息中枢')
          .fontSize(14)
          .fontColor($r('app.color.text_secondary'))
          .margin({ top: 6 })

        Column({ space: 12 }) {
          TextInput({ text: this.serverUrl, placeholder: '服务器地址' })
            .id('login_url')
            .height(48)
            .backgroundColor($r('app.color.card_bg'))
            .borderRadius(12)
            .onChange((value: string) => {
              this.serverUrl = value;
            })
          TextInput({ text: this.email, placeholder: '邮箱' })
            .id('login_email')
            .height(48)
            .backgroundColor($r('app.color.card_bg'))
            .borderRadius(12)
            .onChange((value: string) => {
              this.email = value;
            })
          TextInput({ text: this.password, placeholder: '密码' })
            .id('login_password')
            .type(InputType.Password)
            .height(48)
            .backgroundColor($r('app.color.card_bg'))
            .borderRadius(12)
            .onChange((value: string) => {
              this.password = value;
            })
        }
        .width('100%')
        .margin({ top: 36 })

        if (this.error.length > 0) {
          Text(this.error)
            .fontSize(13)
            .fontColor($r('app.color.error'))
            .width('100%')
            .margin({ top: 10 })
            .id('login_error')
            .transition(TransitionEffect.OPACITY
              .combine(TransitionEffect.translate({ y: -8 }))
              .animation({ duration: 240, curve: Curve.FastOutSlowIn }))
        }

        Button(this.loading ? '登录中…' : '登录')
          .id('login_submit')
          .width('100%')
          .height(48)
          .margin({ top: 24 })
          .enabled(!this.loading)
          .scale({ x: this.loading ? 0.98 : 1, y: this.loading ? 0.98 : 1 })
          .animation({ duration: 180, curve: Curve.FastOutSlowIn })
          .onClick(() => {
            this.submit();
          })

        Text('支持任意自托管 NeoRss 服务，登录凭据仅保存在本机。')
          .fontSize(12)
          .fontColor($r('app.color.text_tertiary'))
          .margin({ top: 16 })
      }
      .width('100%')
      .padding({ left: 24, right: 24, top: 96 })
      .opacity(this.appeared ? 1 : 0)
      .translate({ y: this.appeared ? 0 : 48 })
      .animation({ duration: 460, curve: Curve.FastOutSlowIn })
    }
    .width('100%')
    .height('100%')
    .backgroundColor($r('app.color.page_bg'))
    .scrollBar(BarState.Off)
  }
}
