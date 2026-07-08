/**
 * Page 2: Customer Pickup Page (顾客取餐)
 */
import { promptAction } from '@kit.ArkUI';
import { Constants } from '../common/Constants';
import { ApiService } from '../services/ApiService';
import { StorageService } from '../services/StorageService';
import { DeviceShadowResponse } from '../model/DataModels';

@Component
export struct CustomerPickupPage {
  @Prop role: string = Constants.ROLE_CUSTOMER;
  @State pickupCode: string = '';
  @State isLoading: boolean = false;
  @State statusText: string = '';
  @State isSuccess: boolean = false;
  @State canPickup: boolean = false;
  private hasCheckedStatus: boolean = false;

  onSwitchRole?: () => void;

  async aboutToAppear(): Promise<void> {
    await this.checkOrderStatus();
  }

  async checkOrderStatus(): Promise<void> {
    if (this.hasCheckedStatus) {
      return;
    }
    this.hasCheckedStatus = true;
    try {
      const orderStatus = await ApiService.getOrderStatus();
      if (orderStatus === 'deposited') {
        promptAction.showDialog({
          title: '有待取外卖',
          message: '柜中有待取外卖，请输入取餐码取餐',
          buttons: [{ text: '知道了', color: Constants.COLOR_PRIMARY }]
        });
      } else if (orderStatus === 'expired') {
        promptAction.showDialog({
          title: '外卖已超时',
          message: '该外卖存放时间已超时，请联系客服处理',
          buttons: [{ text: '联系客服', color: Constants.COLOR_PRIMARY }]
        });
      }
    } catch (e) { /* non-critical */ }
  }

  async doPickup(): Promise<void> {
    if (!this.canPickup || this.isLoading) { return; }
    this.isLoading = true;
    this.statusText = '正在获取设备信息...';
    try {
      const currentCode = await ApiService.getCurrentCode();
      if (currentCode === '' || currentCode === '-1') {
        this.pickupCode = '';
        this.canPickup = false;
        promptAction.showDialog({
          title: '无法取餐',
          message: '当前没有待取外卖，请确认柜号是否正确',
          buttons: [{ text: '知道了', color: Constants.COLOR_PRIMARY }]
        });
        this.statusText = '';
        this.isLoading = false; return;
      }
      if (currentCode !== this.pickupCode) {
        this.pickupCode = '';
        this.canPickup = false;
        promptAction.showDialog({
          title: '取餐码错误',
          message: '您输入的取餐码不正确，请核对后重新输入',
          buttons: [{ text: '重新输入', color: Constants.COLOR_PRIMARY }]
        });
        this.statusText = '';
        this.isLoading = false; return;
      }
      this.statusText = '正在开启柜门...';
      const openResult = await ApiService.openDoor();
      if (!openResult.success) {
        this.pickupCode = '';
        this.canPickup = false;
        promptAction.showDialog({
          title: '取餐失败',
          message: openResult.error || '柜门开启失败，请重试',
          buttons: [{ text: '确定', color: Constants.COLOR_PRIMARY }]
        });
        this.statusText = '';
        this.isLoading = false; return;
      }
      // Capture device info before clearing
      let compartmentId = '';
      let orderId = '';
      let storeDuration = '';
      try {
        const shadowResult = await ApiService.getDeviceShadow();
        if (shadowResult.success && shadowResult.data) {
          const shadow = shadowResult.data as DeviceShadowResponse;
          if (shadow.shadow && shadow.shadow.length > 0) {
            const props = shadow.shadow[0].reported.properties;
            compartmentId = props.compartment_id || '';
            orderId = props.order_id || `ORD${Date.now()}`;
            storeDuration = props.store_duration || '';
          }
        }
      } catch (e) { /* non-critical */ }

      this.statusText = '正在更新状态...';
      await ApiService.setCode(-1);
      await StorageService.markAsPickedUp(this.pickupCode);
      const savedCode: string = this.pickupCode;
      this.pickupCode = '';
      this.canPickup = false;
      this.isSuccess = true;
      this.statusText = '';
      promptAction.showDialog({
        title: '取餐成功', message: `取餐码：${savedCode}\n柜门已开启，请取出您的外卖并关闭柜门`,
        buttons: [{ text: '确定', color: Constants.COLOR_PRIMARY }]
      });
      // 取餐时只需要开门，不自动关门
    } catch (err) {
      this.pickupCode = '';
      this.canPickup = false;
      promptAction.showDialog({
        title: '操作异常', message: JSON.stringify(err),
        buttons: [{ text: '确定', color: Constants.COLOR_PRIMARY }]
      });
      this.statusText = '';
    } finally { this.isLoading = false; }
  }

  resetForm(): void {
    this.pickupCode = '';
    this.canPickup = false;
    this.statusText = '';
    this.isSuccess = false;
  }

  build() {
    Column() {
      Row() {
        Row() {
          Text('客').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Constants.COLOR_WHITE)
            .width(40).height(40).borderRadius(20)
            .backgroundColor(Constants.COLOR_PRIMARY).textAlign(TextAlign.Center)
          Column() {
            Text('顾客取餐').fontSize(17).fontWeight(FontWeight.Bold).fontColor(Constants.COLOR_TEXT_PRIMARY)
            Text('当前角色').fontSize(12).fontColor(Constants.COLOR_TEXT_SECONDARY)
          }.alignItems(HorizontalAlign.Start).margin({ left: 12 })
        }
        Blank()
        Button('切换为骑手').height(32).fontSize(13)
          .backgroundColor(Constants.COLOR_WHITE).fontColor(Constants.COLOR_PRIMARY)
          .border({ width: 1, color: Constants.COLOR_PRIMARY, style: BorderStyle.Solid })
          .borderRadius(16).onClick(() => { if (this.onSwitchRole) { this.onSwitchRole(); } })
      }.width('100%').padding({ left: 20, right: 20, top: 16, bottom: 12 }).backgroundColor(Constants.COLOR_WHITE)

      Divider().height(1).color(Constants.COLOR_BORDER)

      Column() {
        Text('请输入取餐码').fontSize(16).fontColor(Constants.COLOR_TEXT_PRIMARY)
          .margin({ top: 40, bottom: 24 })

        Stack() {
          Row() {
            ForEach([0, 1, 2, 3], (index: number) => {
              Column() {
                Text(this.pickupCode.length > index ? '●' : '')
                  .fontSize(24).fontColor(Constants.COLOR_PRIMARY)
              }.width(56).height(60).borderRadius(10)
              .border({ width: this.pickupCode.length === index ? 2 : 1,
                color: this.pickupCode.length === index ? Constants.COLOR_PRIMARY : Constants.COLOR_BORDER })
              .backgroundColor(this.pickupCode.length > index ? Constants.COLOR_PRIMARY_LIGHT : '#FAFAFA')
              .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
            })
          }.width('100%').justifyContent(FlexAlign.SpaceEvenly).padding({ left: 20, right: 20 })

          TextInput({ text: this.pickupCode })
            .width('100%').height(60).maxLength(4).type(InputType.Number)
            .opacity(0).focusable(true).focusOnTouch(true)
            .onChange((value: string) => {
              const filtered = value.replace(/[^0-9]/g, '');
              this.pickupCode = filtered.slice(0, 4);
              this.canPickup = this.pickupCode.length === 4;
            })
        }.width('100%')

        if (this.statusText) {
          Text(this.statusText).fontSize(14).fontColor(Constants.COLOR_TEXT_SECONDARY)
            .textAlign(TextAlign.Center).width('85%').margin({ top: 20 })
        }
      }.width('100%').layoutWeight(1).backgroundColor(Constants.COLOR_BG).alignItems(HorizontalAlign.Center)

      Column() {
        if (this.isSuccess) {
          Button('继续取餐').width('90%').height(50).fontSize(17).fontWeight(FontWeight.Medium)
            .backgroundColor(Constants.COLOR_PRIMARY).fontColor(Constants.COLOR_WHITE).borderRadius(25)
            .onClick(() => { this.resetForm(); })
        } else {
          Button(this.isLoading ? '处理中...' : '取餐').width('90%').height(50).fontSize(17)
            .fontWeight(FontWeight.Medium)
            .backgroundColor(this.canPickup ? Constants.COLOR_PRIMARY : Constants.COLOR_DISABLED)
            .fontColor(Constants.COLOR_WHITE).borderRadius(25)
            .enabled(this.canPickup && !this.isLoading)
            .onClick(() => { this.doPickup(); })
        }
        Text(this.canPickup ? '点击取餐，柜门将自动开启' : '请输入4位取餐码开启柜门')
          .fontSize(12).fontColor(Constants.COLOR_TEXT_SECONDARY).margin({ top: 10, bottom: 20 })
      }.width('100%').backgroundColor(Constants.COLOR_WHITE).padding({ top: 16 }).alignItems(HorizontalAlign.Center)
    }.width('100%').height('100%')
  }
}
