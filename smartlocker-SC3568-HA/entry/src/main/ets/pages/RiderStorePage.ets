/**
 * 柜机存餐专用页面
 * 扫码 + 输入存餐码（顾客手机后4位），分配空闲柜门并生成取餐码
 */
import { router } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { apiService } from '../services/ApiService'
import {
  CABINET_NAME,
  CUSTOMER_SERVICE_PHONE,
  PICKUP_CODE_LENGTH,
  COLOR_PRIMARY,
  COLOR_BLUE,
  COLOR_WHITE,
  COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY,
  COLOR_DISABLED,
  COLOR_DANGER,
  COLOR_BG_GRAY
} from '../common/AppConstants'

const DOMAIN = 0x0004
const TAG = 'RiderStorePage'

@Entry
@Component
struct RiderStorePage {
  @State storeCode: string = ''
  @State showKeyboard: boolean = false
  @State showSuccessDialog: boolean = false
  @State showErrorDialog: boolean = false
  @State errorMessage: string = ''
  @State generatedPickupCode: string = ''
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
        // 顶部状态栏
        this.StatusBar()

        // 主内容区
        Scroll() {
          Column() {
            // 标题
            Text('骑手存餐')
              .fontSize(32)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_PRIMARY)
              .textAlign(TextAlign.Center)
              .margin({ top: 30, bottom: 8 })

            Text('使用鸿蒙 App 扫码或手动输入存餐')
              .fontSize(16)
              .fontColor(COLOR_TEXT_SECONDARY)
              .margin({ bottom: 24 })

            // 二维码区域
            this.QRCodeArea()

            // 存餐码输入 + 数字键盘
            this.StoreCodeSection()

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

      // 存餐成功弹窗
      if (this.showSuccessDialog) {
        this.SuccessDialog()
      }

      // 存餐失败弹窗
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
          Image($r('app.media.rider'))
            .width(200)
            .height(200)
            .objectFit(ImageFit.Contain)

          Text('骑手存餐码')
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

  // ========== 存餐码输入 + 数字键盘 ==========
  @Builder
  StoreCodeSection() {
    Column() {
      Divider()
        .strokeWidth(1)
        .color('#EEEEEE')
        .margin({ top: 10, bottom: 16 })

      // 输入存餐码标题行
      Row() {
        Image($r('app.media.ic_back'))
          .width(22)
          .height(22)
          .fillColor(COLOR_PRIMARY)

        Text('输入存餐码')
          .fontSize(20)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_TEXT_PRIMARY)
          .margin({ left: 6 })
      }
      .width('90%')
      .margin({ bottom: 6 })
      .onClick(() => { this.showKeyboard = !this.showKeyboard })

      // 提示文字
      Text('请输入顾客手机号后 4 位作为存餐码')
        .fontSize(13)
        .fontColor(COLOR_TEXT_SECONDARY)
        .width('90%')
        .margin({ bottom: 12 })

      // 4 位存餐码显示框（点击呼出数字键盘）
      Row() {
        ForEach([0, 1, 2, 3], (index: number) => {
          Column() {
            Text(index < this.storeCode.length ? this.storeCode[index] : '')
              .fontSize(32)
              .fontWeight(FontWeight.Bold)
              .fontColor(COLOR_TEXT_PRIMARY)
          }
          .width(56)
          .height(56)
          .justifyContent(FlexAlign.Center)
          .alignItems(HorizontalAlign.Center)
          .border({
            width: 2,
            color: index < this.storeCode.length ? COLOR_BLUE : '#DDDDDD',
            style: BorderStyle.Solid
          })
          .borderRadius(8)
          .backgroundColor(index < this.storeCode.length ? '#EBF3FF' : COLOR_WHITE)
          .margin({ left: index > 0 ? 10 : 0 })
        })
      }
      .margin({ bottom: 16 })
      .onClick(() => { this.showKeyboard = true })

      Text('点击上方「输入存餐码」展开数字键盘')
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
          Text('存餐')
            .fontSize(22)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_WHITE)
        }
        .width(76)
        .height(76)
        .borderRadius(12)
        .backgroundColor(this.storeCode.length === PICKUP_CODE_LENGTH ? COLOR_BLUE : COLOR_DISABLED)
        .enabled(this.storeCode.length === PICKUP_CODE_LENGTH)
        .margin({ left: 8 })
        .onClick(() => { this.onStoreConfirm() })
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

  // ========== 存餐成功弹窗 ==========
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

      Text('存餐成功')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_PRIMARY)
        .margin({ bottom: 8 })

      Text(`${this.openedCompartmentId}号柜门已打开，请放入餐品`)
        .fontSize(17)
        .fontColor(COLOR_TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
        .margin({ bottom: 16 })

      // 取餐码展示
      Column() {
        Text('取餐码')
          .fontSize(14)
          .fontColor(COLOR_TEXT_SECONDARY)
        Text(this.generatedPickupCode)
          .fontSize(36)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_PRIMARY)
          .letterSpacing(8)
          .margin({ top: 4 })
        Text('请将此取餐码告知顾客')
          .fontSize(13)
          .fontColor(COLOR_TEXT_SECONDARY)
          .margin({ top: 4 })
      }
      .width('80%')
      .padding(16)
      .backgroundColor('#FFF3E0')
      .borderRadius(10)
      .margin({ bottom: 20 })

      Button('确认关闭')
        .width('60%')
        .height(48)
        .fontSize(17)
        .fontColor(COLOR_WHITE)
        .backgroundColor(COLOR_PRIMARY)
        .borderRadius(24)
        .margin({ bottom: 24 })
        .onClick(() => {
          this.showSuccessDialog = false
          this.storeCode = ''
          router.back()
        })
    }
    .width('84%')
    .backgroundColor(COLOR_WHITE)
    .borderRadius(20)
    .shadow({ radius: 20, color: '#00000030' })
    .alignItems(HorizontalAlign.Center)
  }

  // ========== 存餐失败弹窗 ==========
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

      Text('存餐失败')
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
          this.storeCode = ''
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
      Text('正在分配柜门...').fontSize(16).fontColor(COLOR_WHITE).margin({ top: 12 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#00000060')
  }

  // ========== 事件处理 ==========

  onNumberPress(num: string): void {
    if (this.storeCode.length < PICKUP_CODE_LENGTH) {
      this.storeCode += num
    }
  }

  onDeletePress(): void {
    if (this.storeCode.length > 0) {
      this.storeCode = this.storeCode.substring(0, this.storeCode.length - 1)
    }
  }

  async onStoreConfirm(): Promise<void> {
    if (this.storeCode.length !== PICKUP_CODE_LENGTH) {
      return
    }

    this.showKeyboard = false
    this.isLoading = true
    hilog.info(DOMAIN, TAG, `Store meal, code: ${this.storeCode}`)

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
        // 判断 order_status：idle 才能存餐
        if (props && (props.order_status === 'deposited' || props.order_status === 'expired')) {
          this.errorMessage = '当前外卖柜被占用'
          this.showErrorDialog = true
          this.isLoading = false
          return
        }
        if (props && props.order_status === 'idle') {
          // 先打开柜门，激活柜格
          const result = await apiService.openDoor()

          if (!result || result.response.result_code !== 0) {
            this.errorMessage = '柜门打开失败，请稍后重试或联系客服'
            this.showErrorDialog = true
            this.isLoading = false
            return
          }

          hilog.info(DOMAIN, TAG, `Door opened: ${props.compartment_id}`)

          // 柜门打开后，将输入的存餐码设置为取餐码
          const storeCodeNum: number = parseInt(this.storeCode)
          const codeResult = await apiService.setCode(storeCodeNum)

          if (!codeResult || codeResult.response.result_code !== 0) {
            // set_code 失败，尝试关闭柜门回滚
            await apiService.forceLock()
            this.errorMessage = '取餐码设置失败，请稍后重试'
            this.showErrorDialog = true
            this.isLoading = false
            return
          }

          hilog.info(DOMAIN, TAG, `setCode success: ${this.storeCode}`)

          // 存餐码即为顾客取餐码
          this.generatedPickupCode = this.storeCode
          this.openedCompartmentId = props.compartment_id
          this.showSuccessDialog = true
          hilog.info(DOMAIN, TAG, `Store success, pickup code: ${this.generatedPickupCode}`)
        } else {
          this.errorMessage = '当前无空闲柜门，请联系客服'
          this.showErrorDialog = true
        }
      } else {
        this.errorMessage = '设备连接失败，请检查网络后重试'
        this.showErrorDialog = true
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Store error: ${JSON.stringify(err)}`)
      this.errorMessage = '系统异常，请稍后重试'
      this.showErrorDialog = true
    } finally {
      this.isLoading = false
    }
  }
}
