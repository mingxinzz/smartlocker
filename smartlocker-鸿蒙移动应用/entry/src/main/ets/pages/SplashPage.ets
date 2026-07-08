/**
 * Splash screen - shows startpage.png as launch screen
 * Auto-navigates to main page after delay, or tap to skip
 */
import { router } from '@kit.ArkUI';

@Entry
@Component
export struct SplashPage {
  private timerId: number = -1;
  private hasNavigated: boolean = false;

  async navigateToNext(): Promise<void> {
    if (this.hasNavigated) {
      return;
    }
    this.hasNavigated = true;
    if (this.timerId !== -1) {
      clearTimeout(this.timerId);
      this.timerId = -1;
    }

    router.replaceUrl({ url: 'pages/Index' });
  }

  aboutToAppear(): void {
    // Auto-navigate after 3 seconds
    this.timerId = setTimeout(() => {
      this.navigateToNext();
    }, 3000);
  }

  aboutToDisappear(): void {
    if (this.timerId !== -1) {
      clearTimeout(this.timerId);
      this.timerId = -1;
    }
  }

  build() {
    Column() {
      Image($r('app.media.startpage'))
        .width('100%')
        .height('100%')
        .objectFit(ImageFit.Cover)
        .onClick(() => {
          this.navigateToNext();
        })
    }
    .width('100%')
    .height('100%')
  }
}
