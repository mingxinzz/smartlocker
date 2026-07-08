/**
 * Main Page with bottom tab navigation
 * Three tabs: Home (role-based), Records, Profile
 */
import { router } from '@kit.ArkUI';
import { promptAction } from '@kit.ArkUI';
import { Constants } from '../common/Constants';
import { StorageService } from '../services/StorageService';
import { NavParams } from '../model/DataModels';
import { RiderDepositPage } from './RiderDepositPage';
import { CustomerPickupPage } from './CustomerPickupPage';
import { RecordsPage } from './RecordsPage';
import { ProfilePage } from './ProfilePage';

@Entry
@Component
struct MainPage {
  @State currentTab: number = 0;
  @State currentRole: string = Constants.ROLE_RIDER;
  private readonly tabTitles: string[] = ['首页', '存/取餐记录', '我的'];
  private readonly tabIcons: string[] = ['◉', '☰', '◎'];

  async aboutToAppear(): Promise<void> {
    const savedRole = await StorageService.getRole();
    this.currentRole = savedRole || Constants.ROLE_RIDER;

    const params = router.getParams() as NavParams;
    if (params && params.role) {
      this.currentRole = params.role;
      await StorageService.saveRole(this.currentRole);
    }
  }

  async handleSwitchRole(): Promise<void> {
    const newRole = this.currentRole === Constants.ROLE_RIDER ?
      Constants.ROLE_CUSTOMER : Constants.ROLE_RIDER;
    this.currentRole = newRole;
    await StorageService.saveRole(newRole);
    promptAction.showToast({
      message: `已切换为${newRole === Constants.ROLE_RIDER ? '骑手' : '顾客'}身份`,
      duration: 1500
    });
  }

  @Builder
  TabBarBuilder(index: number) {
    Column() {
      Text(this.tabIcons[index])
        .fontSize(22)
        .fontColor(this.currentTab === index ?
          Constants.COLOR_PRIMARY : Constants.COLOR_TEXT_SECONDARY)
        .fontWeight(this.currentTab === index ? FontWeight.Bold : FontWeight.Normal)
        .height(24)
        .textAlign(TextAlign.Center)

      Text(this.tabTitles[index])
        .fontSize(10)
        .fontWeight(this.currentTab === index ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.currentTab === index ?
          Constants.COLOR_PRIMARY : Constants.COLOR_TEXT_SECONDARY)
        .height(14)
        .textAlign(TextAlign.Center)
    }
    .width('100%')
    .padding({ top: 6 })
    .alignItems(HorizontalAlign.Center)
    .onClick(() => {
      this.currentTab = index;
    })
  }

  build() {
    Stack() {
      Column() {
        Tabs({ barPosition: BarPosition.End, index: this.currentTab }) {
          TabContent() {
            if (this.currentRole === Constants.ROLE_RIDER) {
              RiderDepositPage({
                role: this.currentRole,
                onSwitchRole: (): void => {
                  this.handleSwitchRole();
                }
              })
            } else {
              CustomerPickupPage({
                role: this.currentRole,
                onSwitchRole: (): void => {
                  this.handleSwitchRole();
                }
              })
            }
          }
          .tabBar(this.TabBarBuilder(0))

          TabContent() {
            RecordsPage({ role: this.currentRole, currentTab: this.currentTab })
          }
          .tabBar(this.TabBarBuilder(1))

          TabContent() {
            ProfilePage({
              role: this.currentRole,
              onSwitchRole: (): void => {
                this.handleSwitchRole();
              }
            })
          }
          .tabBar(this.TabBarBuilder(2))
        }
        .barHeight(56)
        .barBackgroundColor(Constants.COLOR_WHITE)
        .width('100%')
        .layoutWeight(1)
        .scrollable(false)
        .animationDuration(200)
        .onChange((index: number) => {
          this.currentTab = index;
        })
      }
      .width('100%')
      .height('100%')

      // ---- AI Assistant Floating Action Button ----
      Button() {
        Column() {
          Text('🤖')
            .fontSize(22)
          Text('AI')
            .fontSize(9)
            .fontWeight(FontWeight.Bold)
            .margin({ top: 1 })
        }
        .width(52)
        .height(52)
        .borderRadius(26)
        .backgroundColor(Constants.COLOR_PRIMARY)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .shadow({
          radius: 12,
          color: 'rgba(245,166,35,0.45)',
          offsetX: 0,
          offsetY: 4
        })
      }
      .width(52)
      .height(52)
      .borderRadius(26)
      .position({ right: 20, bottom: 76 })
      .onClick(() => {
        router.pushUrl({ url: 'pages/AiChatPage' });
      })
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Constants.COLOR_BG)
  }
}
