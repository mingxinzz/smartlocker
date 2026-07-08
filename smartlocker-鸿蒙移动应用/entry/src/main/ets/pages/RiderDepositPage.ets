/**
 * Page 1: Rider Deposit Meal Page (骑手存餐)
 */
import { promptAction } from '@kit.ArkUI';
import { Constants } from '../common/Constants';
import { ApiService } from '../services/ApiService';
import { StorageService } from '../services/StorageService';
import { DepositRecord, DeviceShadowResponse } from '../model/DataModels';

@Component
export struct RiderDepositPage {
  @Prop role: string = Constants.ROLE_RIDER;
  @State phoneTail: string = '';
  @State isLoading: boolean = false;
  @State statusText: string = '';
  @State isSuccess: boolean = false;
  @State canDeposit: boolean = false;

  onSwitchRole?: () => void;

  async doDeposit(): Promise<void> {
    if (!this.canDeposit || this.isLoading) {
      return;
    }
    this.isLoading = true;
    this.statusText = '正在获取设备信息...';
    try {
      const orderStatus = await ApiService.getOrderStatus();
      if (orderStatus === 'deposited' || orderStatus === 'expired') {
        this.phoneTail = '';
        this.canDeposit = false;
        promptAction.showDialog({
          title: '无法存餐',
          message: '当前外卖柜已被占用，请选择其他空闲柜门',
          buttons: [{ text: '知道了', color: Constants.COLOR_PRIMARY }]
        });
        this.statusText = '';
        this.isLoading = false;
        return;
      }
      this.statusText = '正在开启柜门...';
      const openResult = await ApiService.openDoor();
      if (!openResult.success) {
        this.phoneTail = '';
        this.canDeposit = false;
        promptAction.showDialog({
          title: '存餐失败', message: openResult.error || '柜门开启失败',
          buttons: [{ text: '确定', color: Constants.COLOR_PRIMARY }]
        });
        this.statusText = '';
        this.isLoading = false;
        return;
      }
      this.statusText = '正在设置取餐码...';
      const codeResult = await ApiService.setCode(this.phoneTail);
      if (!codeResult.success) {
        this.phoneTail = '';
        this.canDeposit = false;
        promptAction.showDialog({
          title: '存餐失败', message: codeResult.error || '设置取餐码失败',
          buttons: [{ text: '确定', color: Constants.COLOR_PRIMARY }]
        });
        await ApiService.forceLock();
        this.statusText = '';
        this.isLoading = false;
        return;
      }
      // Capture device info for the record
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
            storeDuration = props.store_duration || '0s';
          }
        }
      } catch (e) { /* non-critical */ }

      const record: DepositRecord = {
        id: `DP${Date.now()}`, type: 'deposit',
        phoneTail: this.phoneTail, code: this.phoneTail,
        timestamp: Date.now(), status: 'pending',
        compartmentId: compartmentId, orderId: orderId, storeDuration: storeDuration
      };
      await StorageService.addRecord(record);
      const savedCode: string = this.phoneTail;
      this.phoneTail = '';
      this.canDeposit = false;
      this.isSuccess = true;
      this.statusText = '';
      promptAction.showDialog({
        title: '存餐成功', message: `取餐码：${savedCode}\n柜门已开启，请放入外卖并关闭柜门`,
        buttons: [{ text: '确定', color: Constants.COLOR_PRIMARY }]
      });
      // 存餐时只需要开门，不自动关门
    } catch (err) {
      this.phoneTail = '';
      this.canDeposit = false;
      promptAction.showDialog({
        title: '操作异常', message: JSON.stringify(err),
        buttons: [{ text: '确定', color: Constants.COLOR_PRIMARY }]
      });
      this.statusText = '';
    } finally {
      this.isLoading = false;
    }
  }

  resetForm(): void {
    this.phoneTail = '';
    this.canDeposit = false;
    this.statusText = '';
    this.isSuccess = false;
  }

  build() {
    Column() {
      Row() {
        Row() {
          Text('骑').fontSize(16).fontWeight(FontWeight.Bold).fontColor(Constants.COLOR_WHITE)
            .width(40).height(40).borderRadius(20)
            .backgroundColor(Constants.COLOR_PRIMARY).textAlign(TextAlign.Center)
          Column() {
            Text('骑手存餐').fontSize(17).fontWeight(FontWeight.Bold).fontColor(Constants.COLOR_TEXT_PRIMARY)
            Text('当前角色').fontSize(12).fontColor(Constants.COLOR_TEXT_SECONDARY)
          }.alignItems(HorizontalAlign.Start).margin({ left: 12 })
        }
        Blank()
        Button('切换为顾客').height(32).fontSize(13)
          .backgroundColor(Constants.COLOR_WHITE).fontColor(Constants.COLOR_PRIMARY)
          .border({ width: 1, color: Constants.COLOR_PRIMARY, style: BorderStyle.Solid })
          .borderRadius(16).onClick(() => { if (this.onSwitchRole) { this.onSwitchRole(); } })
      }.width('100%').padding({ left: 20, right: 20, top: 16, bottom: 12 }).backgroundColor(Constants.COLOR_WHITE)

      Divider().height(1).color(Constants.COLOR_BORDER)

      Column() {
        Row() {
          Text('输入顾客').fontSize(16).fontColor(Constants.COLOR_TEXT_PRIMARY)
          Text('真实手机号').fontSize(16).fontColor(Constants.COLOR_ERROR).fontWeight(FontWeight.Bold)
          Text('后4位').fontSize(16).fontColor(Constants.COLOR_TEXT_PRIMARY)
        }.margin({ top: 40, bottom: 24 })

        Stack() {
          Row() {
            ForEach([0, 1, 2, 3], (index: number) => {
              Column() {
                Text(this.phoneTail.length > index ? this.phoneTail[index] : '')
                  .fontSize(32).fontWeight(FontWeight.Bold).fontColor(Constants.COLOR_TEXT_PRIMARY)
              }.width(56).height(60).borderRadius(10)
              .border({ width: this.phoneTail.length === index ? 2 : 1,
                color: this.phoneTail.length === index ? Constants.COLOR_PRIMARY : Constants.COLOR_BORDER })
              .backgroundColor(this.phoneTail.length > index ? Constants.COLOR_PRIMARY_LIGHT : '#FAFAFA')
              .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
            })
          }.width('100%').justifyContent(FlexAlign.SpaceEvenly).padding({ left: 20, right: 20 })

          TextInput({ text: this.phoneTail })
            .width('100%').height(60).maxLength(4).type(InputType.Number)
            .opacity(0).focusable(true).focusOnTouch(true)
            .onChange((value: string) => {
              const filtered = value.replace(/[^0-9]/g, '');
              this.phoneTail = filtered.slice(0, 4);
              this.canDeposit = this.phoneTail.length === 4;
            })
        }.width('100%')

        if (this.statusText) {
          Text(this.statusText).fontSize(14).fontColor(Constants.COLOR_TEXT_SECONDARY)
            .textAlign(TextAlign.Center).width('85%').margin({ top: 20 })
        }
      }.width('100%').layoutWeight(1).backgroundColor(Constants.COLOR_BG).alignItems(HorizontalAlign.Center)

      Column() {
        if (this.isSuccess) {
          Button('继续存餐').width('90%').height(50).fontSize(17).fontWeight(FontWeight.Medium)
            .backgroundColor(Constants.COLOR_PRIMARY).fontColor(Constants.COLOR_WHITE).borderRadius(25)
            .onClick(() => { this.resetForm(); })
        } else {
          Button(this.isLoading ? '处理中...' : '存餐').width('90%').height(50).fontSize(17)
            .fontWeight(FontWeight.Medium)
            .backgroundColor(this.canDeposit ? Constants.COLOR_PRIMARY : Constants.COLOR_DISABLED)
            .fontColor(Constants.COLOR_WHITE).borderRadius(25)
            .enabled(this.canDeposit && !this.isLoading)
            .onClick(() => { this.doDeposit(); })
        }
        Text(this.canDeposit ? '点击存餐，柜门将自动开启' : '请输入4位手机号后开启存餐')
          .fontSize(12).fontColor(Constants.COLOR_TEXT_SECONDARY).margin({ top: 10, bottom: 20 })
      }.width('100%').backgroundColor(Constants.COLOR_WHITE).padding({ top: 16 }).alignItems(HorizontalAlign.Center)
    }.width('100%').height('100%')
  }
}
