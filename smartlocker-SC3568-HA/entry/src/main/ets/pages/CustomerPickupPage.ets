/**
 * 柜机取餐首页（扫码 + 数字键盘取餐页）
 * 支持扫码跳转 App / 数字键盘输入 4 位取餐码开柜
 */
import { router } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { apiService } from '../services/ApiService'
import {
  CABINET_NAME,
  CUSTOMER_SERVICE_PHONE,
  PICKUP_CODE_LENGTH,
  COLOR_PRIMARY,
  COLOR_WHITE,
  COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY,
  COLOR_DISABLED,
  COLOR_DANGER,
  COLOR_BG_GRAY
} from '../common/AppConstants'

const DOMAIN = 0x0005
const TAG = 'CustomerPickupPage'

@Entry
@Component
struct CustomerPickupPage {
  @State pickupCode: string = ''
  @State showKeyboard: boolean = false
  @State showSuccessDialog: boolean = false
  @State showErrorDialog: boolean = false
  @State errorMessage: string = ''
  @State openedCompartmentId: string = ''
  @State isLoading: boolean = false
  @State spinAngle: number = 0
  @State temperature: string = '--'
  @State humidity: string = '--'
  @State isOnline: boolean = true

  private readonly keypadNumbers: string[][] = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9']
  ]

  private spinTimer: number = -1

  aboutToAppear(): void {
    this.fetchDeviceEnv()
    setInterval(() => { this.fetchDeviceEnv() }, 30000)
    // 慢速旋转动画（仅 LoadingOverlay 可见时生效）
    this.spinTimer = setInterval(() => {
      this.spinAngle = (this.spinAngle + 12) % 360
    }, 100)
  }

  aboutToDisappear(): void {
    if (this.spinTimer >= 0) {
      clearInterval(this.spinTimer)
    }
  }

  async fetchDeviceEnv(): Promise<void> {
    try {
      const deviceShadow = await apiService.getDeviceShadow()
      if (deviceShadow && deviceShadow.shadow.length > 0) {
        const props = deviceShadow.shadow[0].reported?.properties
        if (props) {
          this.temperature = `${props.temperature}°C`
          this.humidity = `${props.humidity}%`
        }
      }
      this.isOnline = apiService.hasValidToken()
    } catch (err) {
      hilog.error(DOMAIN, TAG, `fetchDeviceEnv error: ${JSON.stringify(err)}`)
      this.isOnline = apiService.hasValidToken()
    }
  }

  build() {
    Stack() {
      Column() {
        // 1. 顶部状态栏
        this.StatusBar()

        // 2. 主内容区
        Scroll() {
          Column() {
            // 标题
            Text('顾客取餐')
              .fontSize(32)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_PRIMARY)
              .textAlign(TextAlign.Center)
              .margin({ top: 30, bottom: 8 })

            Text('扫码自动跳转存取餐页面')
              .fontSize(16)
              .fontColor(COLOR_TEXT_SECONDARY)
              .margin({ bottom: 24 })

            // 二维码区域
            this.QRCodeArea()

            // 取餐码输入 + 数字键盘
            this.PickupCodeSection()

            // 底部客服
            this.BottomBar()
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
        }
        .scrollBar(BarState.Off)
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(COLOR_WHITE)

      // 取餐成功弹窗
      if (this.showSuccessDialog) {
        this.SuccessDialog()
      }

      // 取餐失败弹窗
      if (this.showErrorDialog) {
        this.ErrorDialog()
      }

      // 加载遮罩
      if (this.isLoading) {
        this.LoadingOverlay()
      }

      // 弹出式数字键盘（底部浮动，不挤压内容）
      if (this.showKeyboard) {
        Column() {
          Blank()
          Column() {
            this.NumericKeypad()
          }
          .width('100%')
          .backgroundColor(COLOR_WHITE)
          .borderRadius({ topLeft: 20, topRight: 20 })
          .padding({ top: 20, bottom: 30 })
        }
        .width('100%')
        .height('100%')
        .backgroundColor('#00000050')
        .onClick(() => { this.showKeyboard = false })
      }
    }
    .width('100%')
    .height('100%')
    .gesture(
      LongPressGesture({ repeat: false, duration: 3000 })
        .onAction(() => {
          hilog.info(DOMAIN, TAG, 'Long press → fault report')
          router.pushUrl({ url: 'pages/FaultReportPage' }).catch((err: Error) => {
            hilog.error(DOMAIN, TAG, `Navigate failed: ${JSON.stringify(err)}`)
          })
        })
    )
  }

  // ========== 顶部状态栏 ==========
  @Builder
  StatusBar() {
    Row() {
      Column() {
        Text(`温度 ${this.temperature}`)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT_PRIMARY)
        Text(`湿度 ${this.humidity}`)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT_PRIMARY)
      }
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 8 })

      Blank()

      Text(CABINET_NAME)
        .fontSize(22)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLOR_TEXT_PRIMARY)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Blank()

      Row() {
        Image($r('app.media.ic_signal'))
          .width(24)
          .height(24)
          .fillColor(this.isOnline ? '#67C23A' : COLOR_DANGER)
        Circle({ width: 8, height: 8 })
          .fill(this.isOnline ? '#67C23A' : COLOR_DANGER)
          .margin({ left: 4 })
      }
      .margin({ right: 8 })
    }
    .width('100%')
    .height(60)
    .padding({ left: 16, right: 16 })
    .backgroundColor(COLOR_BG_GRAY)
    .borderRadius({ bottomLeft: 12, bottomRight: 12 })
  }

  // ========== 二维码区域 ==========
  @Builder
  QRCodeArea() {
    Column() {
      Stack() {
        Rect({ width: 260, height: 260 })
          .fill(COLOR_WHITE)
          .stroke(COLOR_PRIMARY)
          .strokeWidth(3)
          .radius(16)

        Column() {
          Image($r('app.media.customer'))
            .width(200)
            .height(200)
            .objectFit(ImageFit.Contain)

          Text('顾客取餐码')
            .fontSize(14)
            .fontColor(COLOR_TEXT_SECONDARY)
            .margin({ top: 8 })
        }
        .alignItems(HorizontalAlign.Center)
      }
      .width(280)
      .height(280)
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
    .margin({ bottom: 16 })
  }

  // ========== 取餐码输入 + 数字键盘 ==========
  @Builder
  PickupCodeSection() {
    Column() {
      Divider()
        .strokeWidth(1)
        .color('#EEEEEE')
        .margin({ top: 10, bottom: 16 })

      // 输入取餐码标题行（含返回功能）
      Row() {
        Image($r('app.media.ic_back'))
          .width(22)
          .height(22)
          .fillColor(COLOR_PRIMARY)

        Text('输入取餐码')
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT_PRIMARY)
          .margin({ left: 6 })
      }
      .width('90%')
      .margin({ bottom: 12 })
      .onClick(() => { this.showKeyboard = !this.showKeyboard })

      // 4 位取餐码显示框
      Row() {
        ForEach([0, 1, 2, 3], (index: number) => {
          Column() {
            Text(index < this.pickupCode.length ? '●' : '')
              .fontSize(28)
              .fontColor(COLOR_PRIMARY)
          }
          .width(56)
          .height(56)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .border({
            width: 2,
            color: index < this.pickupCode.length ? COLOR_PRIMARY : '#DDDDDD',
            style: BorderStyle.Solid
          })
          .borderRadius(8)
          .backgroundColor(index < this.pickupCode.length ? '#FFF3E0' : COLOR_WHITE)
          .margin({ left: index > 0 ? 10 : 0 })
        })
      }
      .margin({ bottom: 20 })
      .onClick(() => { this.showKeyboard = true })

      Text('点击上方「输入取餐码」展开数字键盘')
        .fontSize(14)
        .fontColor(COLOR_TEXT_SECONDARY)
        .margin({ bottom: 16 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  // ========== 数字键盘（3×4） ==========
  @Builder
  NumericKeypad() {
    Column() {
      ForEach(this.keypadNumbers, (row: string[]) => {
        Row() {
          ForEach(row, (num: string) => {
            this.KeyBtn(num, () => { this.onNumberPress(num) })
          })
        }
        .margin({ bottom: 10 })
      })

      Row() {
        this.KeyBtn('⌫', () => { this.onDeletePress() }, '#F0F0F0', COLOR_TEXT_PRIMARY, 22)
        this.KeyBtn('0', () => { this.onNumberPress('0') })

        Button() {
          Text('取餐')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_WHITE)
        }
        .width(76)
        .height(76)
        .borderRadius(12)
        .backgroundColor(this.pickupCode.length === PICKUP_CODE_LENGTH ? COLOR_PRIMARY : COLOR_DISABLED)
        .enabled(this.pickupCode.length === PICKUP_CODE_LENGTH)
        .margin({ left: 8 })
        .onClick(() => { this.onPickupConfirm() })
      }
      .margin({ bottom: 20 })
    }
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  KeyBtn(label: string, onClick: () => void, bgColor?: string, textColor?: string, fontSize?: number) {
    Button(label)
      .width(76)
      .height(76)
      .borderRadius(12)
      .fontSize(fontSize ?? 28)
      .fontWeight(FontWeight.Medium)
      .fontColor(textColor ?? COLOR_TEXT_PRIMARY)
      .backgroundColor(bgColor ?? COLOR_BG_GRAY)
      .margin({ left: 8, right: 8 })
      .shadow({ radius: 4, color: '#00000010', offsetY: 2 })
      .onClick(onClick)
  }

  // ========== 底部客服电话 ==========
  @Builder
  BottomBar() {
    Row() {
      Image($r('app.media.ic_phone'))
        .width(18)
        .height(18)
        .fillColor(COLOR_TEXT_SECONDARY)
      Text(`客服电话：${CUSTOMER_SERVICE_PHONE}`)
        .fontSize(15)
        .fontColor(COLOR_TEXT_SECONDARY)
        .margin({ left: 6 })
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ top: 16, bottom: 28 })
  }

  // ========== 取餐成功弹窗 ==========
  @Builder
  SuccessDialog() {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor('#00000080')

    Column() {
      Image($r('app.media.ic_ok'))
        .width(64)
        .height(64)
        .fillColor('#67C23A')
        .margin({ top: 30, bottom: 16 })

      Text('取餐成功')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_PRIMARY)
        .margin({ bottom: 12 })

      Text(`${this.openedCompartmentId}号柜门已打开，请取走餐品`)
        .fontSize(18)
        .fontColor(COLOR_TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
        .width('80%')
        .margin({ bottom: 30 })

      Button('确认')
        .width('60%')
        .height(48)
        .fontSize(18)
        .fontColor(COLOR_WHITE)
        .backgroundColor(COLOR_PRIMARY)
        .borderRadius(24)
        .margin({ bottom: 24 })
        .onClick(() => {
          this.showSuccessDialog = false
          this.pickupCode = ''
          this.openedCompartmentId = ''
        })
    }
    .width('80%')
    .backgroundColor(COLOR_WHITE)
    .borderRadius(20)
    .shadow({ radius: 20, color: '#00000030' })
    .alignItems(HorizontalAlign.Center)
  }

  // ========== 取餐失败弹窗 ==========
  @Builder
  ErrorDialog() {
    Column()
      .width('100%')
      .height('100%')
      .backgroundColor('#00000080')

    Column() {
      Image($r('app.media.ic_warn'))
        .width(64)
        .height(64)
        .fillColor(COLOR_DANGER)
        .margin({ top: 30, bottom: 16 })

      Text('取餐失败')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_PRIMARY)
        .margin({ bottom: 12 })

      Text(this.errorMessage)
        .fontSize(18)
        .fontColor(COLOR_TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
        .width('80%')
        .margin({ bottom: 30 })

      Button('重新输入')
        .width('60%')
        .height(48)
        .fontSize(18)
        .fontColor(COLOR_WHITE)
        .backgroundColor(COLOR_PRIMARY)
        .borderRadius(24)
        .margin({ bottom: 24 })
        .onClick(() => {
          this.showErrorDialog = false
          this.pickupCode = ''
        })
    }
    .width('80%')
    .backgroundColor(COLOR_WHITE)
    .borderRadius(20)
    .alignItems(HorizontalAlign.Center)
  }

  // ========== 加载遮罩 ==========
  @Builder
  LoadingOverlay() {
    Column() {
      Image($r('app.media.ic_ok'))
        .width(48).height(48)
        .fillColor(COLOR_PRIMARY)
        .rotate({ angle: this.spinAngle })
      Text('处理中...').fontSize(16).fontColor(COLOR_WHITE).margin({ top: 12 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#00000060')
  }

  // ========== 事件处理 ==========

  onNumberPress(num: string): void {
    if (this.pickupCode.length < PICKUP_CODE_LENGTH) {
      this.pickupCode += num
    }
  }

  onDeletePress(): void {
    if (this.pickupCode.length > 0) {
      this.pickupCode = this.pickupCode.substring(0, this.pickupCode.length - 1)
    }
  }

  async onPickupConfirm(): Promise<void> {
    if (this.pickupCode.length !== PICKUP_CODE_LENGTH) {
      return
    }

    this.showKeyboard = false
    this.isLoading = true
    hilog.info(DOMAIN, TAG, `Confirming pickup, code: ${this.pickupCode}`)

    try {
      const deviceShadow = await apiService.getDeviceShadow()

      if (deviceShadow && deviceShadow.shadow.length > 0) {
        const props = deviceShadow.shadow[0].reported?.properties

        if (props) {
          // 同步更新状态栏温湿度
          this.temperature = `${props.temperature}°C`
          this.humidity = `${props.humidity}%`
          this.isOnline = true
        }
        hilog.info(DOMAIN, TAG, `Pickup check: occupied=${props?.occupied}, code=${props?.code}, input=${this.pickupCode}`)
        if (props && props.code && props.code.length > 0 && props.code !== '-1') {
          // 校验取餐码（parseInt 忽略前导零，与存餐时一致）
          if (parseInt(props.code) !== parseInt(this.pickupCode)) {
            this.errorMessage = '取餐码错误，请核对'
            this.showErrorDialog = true
            this.isLoading = false
            return
          }

          // 取餐码正确，打开柜门
          const result = await apiService.openDoor()

          if (result && result.response.result_code === 0) {
            // 取餐成功，将 code 设置为 -1 清空取餐码
            await apiService.setCode(-1)
            hilog.info(DOMAIN, TAG, 'Code cleared after successful pickup')

            this.openedCompartmentId = props.compartment_id
            this.showSuccessDialog = true
          } else {
            this.errorMessage = '柜门打开失败，请稍后重试或联系客服'
            this.showErrorDialog = true
          }
        } else {
          this.errorMessage = '取餐码不存在，请核对'
          this.showErrorDialog = true
        }
      } else {
        this.errorMessage = '设备连接失败，请检查网络后重试'
        this.showErrorDialog = true
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Pickup error: ${JSON.stringify(err)}`)
      this.errorMessage = '系统异常，请稍后重试'
      this.showErrorDialog = true
    } finally {
      this.isLoading = false
    }
  }
}
