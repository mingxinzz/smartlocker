/**
 * Page 4: My Profile Page (我的个人中心)
 * User profile, wallet, consumption details, account info, role switch
 */
import { promptAction } from '@kit.ArkUI';
import { router } from '@kit.ArkUI';
import { Constants } from '../common/Constants';
import { StorageService } from '../services/StorageService';

@Component
export struct ProfilePage {
  @Prop role: string = Constants.ROLE_RIDER;
  @State accountName: string = '用户';

  onSwitchRole?: () => void;

  getRoleLabel(): string {
    return this.role === Constants.ROLE_RIDER ? '骑手' : '顾客';
  }

  async handleSwitchRole(): Promise<void> {
    const newRole = this.role === Constants.ROLE_RIDER ?
      Constants.ROLE_CUSTOMER : Constants.ROLE_RIDER;
    await StorageService.saveRole(newRole);
    if (this.onSwitchRole) {
      this.onSwitchRole();
    }
    promptAction.showToast({
      message: `已切换为${newRole === Constants.ROLE_RIDER ? '骑手' : '顾客'}身份`,
      duration: 1500
    });
  }

  build() {
    Column() {
      // User header info
      Column() {
        Row() {
          // Avatar icon
          Text(this.getRoleLabel().charAt(0))
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(Constants.COLOR_PRIMARY)
            .width(52)
            .height(52)
            .borderRadius(26)
            .backgroundColor('rgba(255,255,255,0.9)')
            .textAlign(TextAlign.Center)

          // Name and role tag
          Column() {
            Text(this.accountName)
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Constants.COLOR_WHITE)

            Row() {
              Text(this.getRoleLabel())
                .fontSize(11)
                .fontColor(Constants.COLOR_PRIMARY)
                .padding({ left: 10, right: 10, top: 3, bottom: 3 })
                .backgroundColor('rgba(255, 255, 255, 0.9)')
                .borderRadius(10)
            }
            .margin({ top: 6 })
          }
          .alignItems(HorizontalAlign.Start)
          .margin({ left: 16 })
          .layoutWeight(1)

          // Switch identity button
          Button('切换身份')
            .height(32)
            .fontSize(13)
            .backgroundColor('rgba(255, 255, 255, 0.25)')
            .fontColor(Constants.COLOR_WHITE)
            .border({ width: 1, color: 'rgba(255, 255, 255, 0.5)', style: BorderStyle.Solid })
            .borderRadius(16)
            .onClick(() => {
              this.handleSwitchRole();
            })
        }
        .width('100%')
        .padding({ left: 20, right: 20, top: 10, bottom: 10 })
      }
      .width('100%')
      .padding({ top: 30, bottom: 24 })
      .backgroundColor(Constants.COLOR_PRIMARY)

      // Function list
      List() {
        // Wallet balance
        ListItem() {
          Row() {
            Text('¥')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Constants.COLOR_PRIMARY)
              .width(36)
              .height(36)
              .borderRadius(8)
              .backgroundColor(Constants.COLOR_PRIMARY_LIGHT)
              .textAlign(TextAlign.Center)
            Text('钱包余额')
              .fontSize(16)
              .fontColor(Constants.COLOR_TEXT_PRIMARY)
              .margin({ left: 14 })
            Blank()
            Row() {
              Text('0.00 元')
                .fontSize(14)
                .fontColor(Constants.COLOR_TEXT_SECONDARY)
              Text('>')
                .fontSize(16)
                .fontColor(Constants.COLOR_TEXT_SECONDARY)
                .margin({ left: 6 })
            }
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 18, bottom: 18 })
          .backgroundColor(Constants.COLOR_WHITE)
          .onClick(() => {
            promptAction.showToast({ message: '充值功能开发中', duration: 1500 });
          })
        }

        ListItem() {
          Divider().height(1).color(Constants.COLOR_BORDER).margin({ left: 70 })
        }

        // Consumption details
        ListItem() {
          Row() {
            Text('≡')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Constants.COLOR_PRIMARY)
              .width(36)
              .height(36)
              .borderRadius(8)
              .backgroundColor(Constants.COLOR_PRIMARY_LIGHT)
              .textAlign(TextAlign.Center)
            Text('消费明细')
              .fontSize(16)
              .fontColor(Constants.COLOR_TEXT_PRIMARY)
              .margin({ left: 14 })
            Blank()
            Row() {
              Text('查看详情')
                .fontSize(14)
                .fontColor(Constants.COLOR_TEXT_SECONDARY)
              Text('>')
                .fontSize(16)
                .fontColor(Constants.COLOR_TEXT_SECONDARY)
                .margin({ left: 6 })
            }
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 18, bottom: 18 })
          .backgroundColor(Constants.COLOR_WHITE)
          .onClick(() => {
            promptAction.showToast({ message: '消费明细开发中', duration: 1500 });
          })
        }

        // Section divider
        ListItem() {
          Column()
            .width('100%')
            .height(10)
            .backgroundColor(Constants.COLOR_BG)
        }

        // Account info
        ListItem() {
          Row() {
            Text('☏')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Constants.COLOR_PRIMARY)
              .width(36)
              .height(36)
              .borderRadius(8)
              .backgroundColor(Constants.COLOR_PRIMARY_LIGHT)
              .textAlign(TextAlign.Center)
            Text('账户信息')
              .fontSize(16)
              .fontColor(Constants.COLOR_TEXT_PRIMARY)
              .margin({ left: 14 })
            Blank()
            Row() {
              Text('手机号实名认证')
                .fontSize(14)
                .fontColor(Constants.COLOR_TEXT_SECONDARY)
              Text('>')
                .fontSize(16)
                .fontColor(Constants.COLOR_TEXT_SECONDARY)
                .margin({ left: 6 })
            }
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 18, bottom: 18 })
          .backgroundColor(Constants.COLOR_WHITE)
          .onClick(() => {
            promptAction.showToast({ message: '账户信息开发中', duration: 1500 });
          })
        }

        ListItem() {
          Divider().height(1).color(Constants.COLOR_BORDER).margin({ left: 70 })
        }

        // About
        ListItem() {
          Row() {
            Text('i')
              .fontSize(18)
              .fontWeight(FontWeight.Bold)
              .fontColor(Constants.COLOR_PRIMARY)
              .width(36)
              .height(36)
              .borderRadius(8)
              .backgroundColor(Constants.COLOR_PRIMARY_LIGHT)
              .textAlign(TextAlign.Center)
              .fontStyle(FontStyle.Italic)
            Text('关于')
              .fontSize(16)
              .fontColor(Constants.COLOR_TEXT_PRIMARY)
              .margin({ left: 14 })
            Blank()
            Row() {
              Text('v1.0.0')
                .fontSize(14)
                .fontColor(Constants.COLOR_TEXT_SECONDARY)
              Text('>')
                .fontSize(16)
                .fontColor(Constants.COLOR_TEXT_SECONDARY)
                .margin({ left: 6 })
            }
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 18, bottom: 18 })
          .backgroundColor(Constants.COLOR_WHITE)
          .onClick(() => {
            promptAction.showToast({ message: '智能外卖取餐柜 v1.0.0', duration: 2000 });
          })
        }

        // Section divider
        ListItem() {
          Column()
            .width('100%')
            .height(10)
            .backgroundColor(Constants.COLOR_BG)
        }

        // Logout
        ListItem() {
          Row() {
            Text('退出登录')
              .fontSize(16)
              .fontColor(Constants.COLOR_ERROR)
          }
          .width('100%')
          .padding({ left: 20, right: 20, top: 18, bottom: 18 })
          .backgroundColor(Constants.COLOR_WHITE)
          .justifyContent(FlexAlign.Center)
          .onClick(() => {
            promptAction.showDialog({
              title: '确认退出',
              message: '退出后将返回扫码页面',
              buttons: [
                { text: '取消', color: Constants.COLOR_TEXT_SECONDARY },
                {
                  text: '确认退出',
                  color: Constants.COLOR_ERROR,
                }
              ]
            }).then(() => {
              router.replaceUrl({ url: 'pages/Index' });
            });
          })
        }
      }
      .width('100%')
      .layoutWeight(1)
      .backgroundColor(Constants.COLOR_BG)
      .edgeEffect(EdgeEffect.None)
    }
    .width('100%')
    .height('100%')
  }
}
