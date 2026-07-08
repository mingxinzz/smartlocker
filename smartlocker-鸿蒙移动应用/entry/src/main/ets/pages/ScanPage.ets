/**
 * Page 0: QR Code Scan Page
 * Entry point - scan cabinet QR code to bind device and enter role-based pages
 */
import { router, promptAction } from '@kit.ArkUI';
import { photoAccessHelper } from '@kit.MediaLibraryKit';
import { detectBarcode, scanBarcode } from '@kit.ScanKit';
import { BusinessError } from '@kit.BasicServicesKit';
import { Constants } from '../common/Constants';
import { StorageService } from '../services/StorageService';
import { NavParams } from '../model/DataModels';

@Component
export struct ScanPage {
  @State scanStatus: string = '请扫描取餐柜机身二维码绑定机柜';
  @State isProcessing: boolean = false;
  @State isDecoding: boolean = false;
  @State showManualInput: boolean = false;
  @State manualDeviceId: string = '';

  async processScanResult(value: string): Promise<void> {
    if (this.isProcessing) {
      return;
    }
    this.isProcessing = true;

    const trimmed = value.trim().toLowerCase();

    if (trimmed === Constants.ROLE_RIDER || trimmed === Constants.ROLE_CUSTOMER) {
      await StorageService.saveRole(trimmed);
      await StorageService.saveBoundDevice(Constants.DEVICE_ID);

      const navParams: NavParams = { role: trimmed };
      router.replaceUrl({
        url: 'pages/MainPage',
        params: navParams
      });
    } else {
      this.scanStatus = '无法识别的二维码，请扫描取餐柜机身二维码';
      this.isProcessing = false;
    }
  }

  async bindManualDevice(): Promise<void> {
    const deviceId: string = this.manualDeviceId.trim();
    if (!deviceId || deviceId.length === 0) {
      promptAction.showDialog({
        title: '输入错误',
        message: '请输入有效的机柜编号',
        buttons: [{ text: '确定', color: Constants.COLOR_PRIMARY }]
      });
      return;
    }
    await StorageService.saveBoundDevice(deviceId);
    const savedRole: string = await StorageService.getRole();
    const role: string = savedRole || Constants.ROLE_CUSTOMER;
    const navParams: NavParams = { role: role };
    router.replaceUrl({
      url: 'pages/MainPage',
      params: navParams
    });
  }

  /**
   * Pick an image from album and decode QR code via detectBarcode.decode()
   */
  async pickAndDecodeImage(): Promise<void> {
    if (this.isDecoding) {
      return;
    }
    this.isDecoding = true;
    this.scanStatus = '正在选取图片...';

    try {
      // Step 1: Open photo picker
      const picker = new photoAccessHelper.PhotoViewPicker();
      const pickResult: photoAccessHelper.PhotoSelectResult = await picker.select({
        MIMEType: photoAccessHelper.PhotoViewMIMETypes.IMAGE_TYPE,
        maxSelectNumber: 1
      });

      if (!pickResult.photoUris || pickResult.photoUris.length === 0) {
        this.scanStatus = '未选择图片，请重试';
        this.isDecoding = false;
        return;
      }

      const imgUri: string = pickResult.photoUris[0];
      this.scanStatus = '正在识别二维码...';

      // Step 2: Build input image from URI
      const inputImage: detectBarcode.InputImage = { uri: imgUri };

      // Step 3: Scan options - detect all barcode types
      const options: scanBarcode.ScanOptions = {};

      // Step 4: Decode barcode from static image
      const resList: scanBarcode.ScanResult[] = await detectBarcode.decode(inputImage, options);

      // Step 5: Extract QR content
      if (resList && resList.length > 0) {
        const qrContent: string = resList[0].originalValue;
        if (qrContent && qrContent.trim().length > 0) {
          await this.processScanResult(qrContent.trim());
          return;
        }
      }

      // No barcode found
      promptAction.showDialog({
        title: '绑定机柜失败',
        message: '图片中未识别到二维码，请使用正确的机柜二维码图片重试',
        buttons: [{ text: '确定', color: Constants.COLOR_PRIMARY }]
      });

    } catch (err) {
      const error = err as BusinessError;
      console.error(`Image decode error: code=${error.code}, message=${error.message}`);
      promptAction.showDialog({
        title: '绑定机柜失败',
        message: '图片解码失败，请使用正确的机柜二维码图片重试',
        buttons: [{ text: '确定', color: Constants.COLOR_PRIMARY }]
      });
    } finally {
      this.isDecoding = false;
    }
  }

  build() {
    Stack() {
      Column() {
        // Main content area
        Column() {
          // Decorative line
          Divider()
            .width(50)
            .height(3)
            .color(Constants.COLOR_PRIMARY)
            .borderRadius(1.5)
            .margin({ top: 24, bottom: 32 })

          // ---- Status text ----
          Text(this.scanStatus)
            .fontSize(17)
            .fontWeight(FontWeight.Medium)
            .fontColor(this.scanStatus.includes('成功') ?
              Constants.COLOR_SUCCESS : Constants.COLOR_TEXT_SECONDARY)
            .textAlign(TextAlign.Center)
            .width('85%')
            .margin({ bottom: 36 })

          // ---- Buttons (vertical) ----

          // Primary: Scan QR code (deep orange, taller)
          Button() {
            Row() {
              Text('⊞')
                .fontSize(24)
                .fontWeight(FontWeight.Lighter)
                .fontColor(Constants.COLOR_WHITE)
              Text('开始扫码')
                .fontSize(18)
                .fontWeight(FontWeight.Bold)
                .fontColor(Constants.COLOR_WHITE)
                .margin({ left: 10 })
            }
            .justifyContent(FlexAlign.Center)
          }
          .width('85%')
          .height(56)
          .backgroundColor(Constants.COLOR_PRIMARY_DARK)
          .borderRadius(28)
          .margin({ bottom: 12 })
          .shadow({ radius: 8, color: 'rgba(232,150,26,0.35)', offsetX: 0, offsetY: 4 })
          .enabled(!this.isDecoding)
          .onClick(() => {
            this.pickAndDecodeImage();
          })

          // Secondary: Upload image
          Button() {
            Row() {
              Text('+')
                .fontSize(22)
                .fontWeight(FontWeight.Lighter)
                .fontColor(Constants.COLOR_PRIMARY)
              Text('上传图片')
                .fontSize(16)
                .fontColor(Constants.COLOR_PRIMARY)
                .margin({ left: 8 })
            }
            .justifyContent(FlexAlign.Center)
          }
          .width('85%')
          .height(48)
          .backgroundColor(Constants.COLOR_WHITE)
          .border({ width: 1.5, color: Constants.COLOR_PRIMARY, style: BorderStyle.Solid })
          .borderRadius(24)
          .enabled(!this.isDecoding)
          .margin({ bottom: 12 })
          .onClick(() => {
            this.pickAndDecodeImage();
          })

          // Tertiary: Manual input fallback
          Button() {
            Row() {
              Text('手动输入机柜编号')
                .fontSize(16)
                .fontColor(Constants.COLOR_TEXT_SECONDARY)
                .margin({ left: 8 })
            }
            .justifyContent(FlexAlign.Center)
          }
          .width('85%')
          .height(44)
          .backgroundColor(Constants.COLOR_WHITE)
          .border({ width: 1, color: Constants.COLOR_BORDER, style: BorderStyle.Solid })
          .borderRadius(22)
          .enabled(!this.isDecoding)
          .margin({ bottom: 28 })
          .onClick(() => {
            this.showManualInput = true;
          })

        }
        .width('100%')
        .layoutWeight(1)
        .justifyContent(FlexAlign.Center)
        .alignItems(HorizontalAlign.Center)
        .backgroundColor(Constants.COLOR_WHITE)
        .padding({ left: 24, right: 24, top: 40, bottom: 20 })

        // ---- Bottom: Help / Support section ----
        Divider().height(1).color(Constants.COLOR_BORDER).margin({ left: 24, right: 24 })

        Row() {
          Text('需要帮助？')
            .fontSize(13)
            .fontColor(Constants.COLOR_TEXT_SECONDARY)
          Text('联系客服')
            .fontSize(13)
            .fontWeight(FontWeight.Medium)
            .fontColor(Constants.COLOR_PRIMARY)
            .margin({ left: 6 })
            .onClick(() => {
              promptAction.showDialog({
                title: '客服热线',
                message: '客服电话：无\n工作时间：09:00 - 21:00',
                buttons: [{ text: '知道了', color: Constants.COLOR_PRIMARY }]
              });
            })
        }
        .width('100%')
        .justifyContent(FlexAlign.Center)
        .alignItems(VerticalAlign.Center)
        .padding({ top: 16, bottom: 24 })
        .backgroundColor(Constants.COLOR_WHITE)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(Constants.COLOR_WHITE)

      // ---- Manual input overlay ----
      if (this.showManualInput) {
        Column() {
          Column()
            .width('100%').layoutWeight(1)
            .backgroundColor('rgba(0,0,0,0.5)')
            .onClick(() => { this.showManualInput = false; })

          Column() {
            Text('手动输入机柜编号')
              .fontSize(18).fontWeight(FontWeight.Bold)
              .fontColor(Constants.COLOR_TEXT_PRIMARY)
              .margin({ top: 20, bottom: 8 })

            Text('请输入取餐柜机身上的设备编号')
              .fontSize(13)
              .fontColor(Constants.COLOR_TEXT_SECONDARY)
              .margin({ bottom: 16 })

            TextInput({ text: this.manualDeviceId, placeholder: '输入机柜编号，如：A_01' })
              .width('100%').height(46).fontSize(15)
              .backgroundColor(Constants.COLOR_BG).borderRadius(8)
              .border({ width: 1, color: Constants.COLOR_BORDER })
              .padding({ left: 14, right: 14 })
              .onChange((value: string) => { this.manualDeviceId = value; })

            Row() {
              Button('取消')
                .layoutWeight(1).height(44).fontSize(15)
                .backgroundColor(Constants.COLOR_WHITE)
                .fontColor(Constants.COLOR_TEXT_SECONDARY)
                .border({ width: 1, color: Constants.COLOR_BORDER, style: BorderStyle.Solid })
                .borderRadius(22)
                .onClick(() => { this.showManualInput = false; this.manualDeviceId = ''; })

              Blank().width(14)

              Button('确认绑定')
                .layoutWeight(1).height(44).fontSize(15)
                .backgroundColor(Constants.COLOR_PRIMARY)
                .fontColor(Constants.COLOR_WHITE)
                .borderRadius(22)
                .onClick(() => { this.bindManualDevice(); })
            }
            .width('100%')
            .margin({ top: 20, bottom: 20 })
          }
          .width('100%')
          .backgroundColor(Constants.COLOR_WHITE)
          .borderRadius({ topLeft: 16, topRight: 16 })
          .padding({ left: 20, right: 20 })
        }
        .width('100%').height('100%')
      }
    }
    .width('100%')
    .height('100%')
  }
}
