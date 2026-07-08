4/**
 * 柜机硬件端 - 扫码首页（扫码 + 数字键盘）
 * 外卖取餐柜平板触控屏主页面
 */
import { router } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { apiService } from '../services/ApiService'
import {
  CABINET_NAME,
  CUSTOMER_SERVICE_PHONE,
  PICKUP_CODE_LENGTH,
  COLOR_PRIMARY,
  COLOR_PRIMARY_DARK,
  COLOR_BLUE,
  COLOR_WHITE,
  COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY,
  COLOR_DISABLED,
  COLOR_DANGER,
  COLOR_BG_GRAY
} from '../common/AppConstants'

const DOMAIN = 0x0002
const TAG = 'LockerHomePage'

@Component
export struct LockerHomePage {
  // 取餐码输入
  @State pickupCode: string = ''
  // 当前是否在数字键盘输入模式
  @State showKeyboard: boolean = false
  // 弹窗控制
  @State showSuccessDialog: boolean = false
  @State showErrorDialog: boolean = false
  @State errorMessage: string = ''
  @State openedCompartmentId: string = ''
  // 加载状态
  @State isLoading: boolean = false
  // 当前时间
  @State currentTime: string = ''
  @State currentDate: string = ''
  // 设备在线状态
  @State isOnline: boolean = true

  // 数字键盘布局: 1-9, 最后一行: 删除 / 0 / 取餐
  private readonly keypadNumbers: string[][] = [
    ['1', '2', '3'],
    ['4', '5', '6'],
    ['7', '8', '9']
  ]

  aboutToAppear(): void {
    this.updateTime()
    this.checkTokenStatus()
    // 每分钟更新一次时间和网络状态
    setInterval(() => {
      this.updateTime()
      this.checkTokenStatus()
    }, 60000)
  }

  /**
   * 更新时间显示
   */
  updateTime(): void {
    const now = new Date()
    const hours = now.getHours().toString().padStart(2, '0')
    const minutes = now.getMinutes().toString().padStart(2, '0')
    this.currentTime = `${hours}:${minutes}`

    const year = now.getFullYear()
    const month = (now.getMonth() + 1).toString().padStart(2, '0')
    const day = now.getDate().toString().padStart(2, '0')
    this.currentDate = `${year}/${month}/${day}`
  }

  /**
   * 检查 Token 状态，更新信号图标
   */
  async checkTokenStatus(): Promise<void> {
    try {
      // 尝试获取 token，成功则 isOnline = true
      const token = await apiService.fetchToken()
      this.isOnline = token.length > 0
    } catch (err) {
      this.isOnline = false
    }
  }

  build() {
    Stack() {
      // 主内容区域
      Column() {
        // 1. 顶部状态栏
        this.buildStatusBar()

        // 2. 主内容区域（可滚动）
        Scroll() {
          Column() {
            // 标题区
            this.buildTitleSection()

            // 二维码展示区
            this.buildQRCodeSection()

            // 取餐码输入区 + 数字键盘
            this.buildPickupCodeSection()

            // 底部客服电话
            this.buildBottomBar()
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
        this.buildSuccessDialog()
      }

      // 取餐失败弹窗
      if (this.showErrorDialog) {
        this.buildErrorDialog()
      }

      // 加载遮罩
      if (this.isLoading) {
        this.buildLoadingOverlay()
      }
    }
    .width('100%')
    .height('100%')
  }

  /**
   * 顶部状态栏
   * 左侧：时间日期 | 中间：机柜名称 | 右侧：网络图标
   */
  @Builder
  buildStatusBar() {
    Row() {
      // 左侧：时间 + 日期
      Column() {
        Text(this.currentTime)
          .fontSize(28)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
        Text(this.currentDate)
          .fontSize(14)
          .fontColor(COLOR_TEXT_SECONDARY)
      }
      .alignItems(HorizontalAlign.Start)
      .margin({ left: 8 })

      Blank()

      // 中间：机柜名称
      Text(CABINET_NAME)
        .fontSize(22)
        .fontWeight(FontWeight.Medium)
        .fontColor(COLOR_TEXT_PRIMARY)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })

      Blank()

      // 右侧：网络状态图标
      Row() {
        Image($r('app.media.ic_signal'))
          .width(24)
          .height(24)
          .fillColor(this.isOnline ? '#67C23A' : COLOR_DANGER)
        Circle({ width: 8, height: 8 })
          .fill(this.isOnline ? '#67C23A' : COLOR_DANGER)
          .margin({ left: 6 })
      }
      .margin({ right: 8 })
    }
    .width('100%')
    .height(60)
    .padding({ left: 16, right: 16 })
    .backgroundColor(COLOR_BG_GRAY)
    .borderRadius({ bottomLeft: 12, bottomRight: 12 })
  }

  /**
   * 标题区域 - 橙色大字提示扫码
   */
  @Builder
  buildTitleSection() {
    Column() {
      Text('请用微信扫描二维码存取餐')
        .fontSize(32)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_PRIMARY)
        .textAlign(TextAlign.Center)
        .margin({ top: 30, bottom: 10 })

      Text('扫码自动跳转存取餐页面')
        .fontSize(16)
        .fontColor(COLOR_TEXT_SECONDARY)
        .margin({ bottom: 20 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  /**
   * 二维码展示区域
   */
  @Builder
  buildQRCodeSection() {
    Column() {
      // 二维码占位区域（实际项目中需集成二维码生成库）
      Stack() {
        // 二维码外框
        Rect({ width: 260, height: 260 })
          .fill(COLOR_WHITE)
          .stroke(COLOR_PRIMARY)
          .strokeWidth(3)
          .radius(16)

        // 二维码图标占位
        Column() {
          Image($r('app.media.ic_qrcode'))
            .width(120)
            .height(120)
            .fillColor(COLOR_PRIMARY)
            .opacity(0.6)

          Text('二维码区域')
            .fontSize(16)
            .fontColor(COLOR_PRIMARY)
            .opacity(0.6)
            .margin({ top: 8 })
        }
        .alignItems(HorizontalAlign.Center)
      }
      .width(280)
      .height(280)
      .margin({ bottom: 20 })
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  /**
   * 取餐码输入区域 + 数字键盘
   */
  @Builder
  buildPickupCodeSection() {
    Column() {
      // 分割线
      Divider()
        .strokeWidth(1)
        .color('#EEEEEE')
        .margin({ top: 10, bottom: 16 })

      // 取餐码输入标题行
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
      .onClick(() => {
        this.showKeyboard = !this.showKeyboard
      })

      // 取餐码显示框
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

      // 数字键盘
      if (this.showKeyboard) {
        this.buildNumericKeypad()
      } else {
        // 折叠状态提示
        Text('点击上方「输入取餐码」展开数字键盘')
          .fontSize(14)
          .fontColor(COLOR_TEXT_SECONDARY)
          .margin({ bottom: 16 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  /**
   * 数字键盘 - 3×4 宫格布局
   * 1 2 3
   * 4 5 6
   * 7 8 9
   * ⌫ 0 取餐
   */
  @Builder
  buildNumericKeypad() {
    Column() {
      // 1-9 行
      ForEach(this.keypadNumbers, (row: string[]) => {
        Row() {
          ForEach(row, (num: string) => {
            this.buildKeyButton(num, () => {
              this.onNumberPress(num)
            })
          })
        }
        .margin({ bottom: 12 })
      })

      // 最后一行：删除 / 0 / 取餐
      Row() {
        // 删除键
        this.buildKeyButton('⌫', () => {
          this.onDeletePress()
        }, '#F0F0F0', COLOR_TEXT_PRIMARY, 20)

        // 0 键
        this.buildKeyButton('0', () => {
          this.onNumberPress('0')
        })

        // 取餐按钮（橙色大按钮）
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
        .margin({ left: 10 })
        .onClick(() => {
          this.onPickupConfirm()
        })
      }
      .margin({ bottom: 20 })
    }
    .alignItems(HorizontalAlign.Center)
  }

  /**
   * 单个数字键盘按钮
   */
  @Builder
  buildKeyButton(label: string, onClick: () => void, bgColor?: string, textColor?: string, fontSize?: number) {
    Button(label)
      .width(76)
      .height(76)
      .borderRadius(12)
      .fontSize(fontSize ?? 28)
      .fontWeight(FontWeight.Medium)
      .fontColor(textColor ?? COLOR_TEXT_PRIMARY)
      .backgroundColor(bgColor ?? COLOR_BG_GRAY)
      .margin({ left: 10, right: 10 })
      .shadow({ radius: 4, color: '#00000010', offsetY: 2 })
      .onClick(onClick)
  }

  /**
   * 底部客服电话栏
   */
  @Builder
  buildBottomBar() {
    Row() {
      Image($r('app.media.ic_phone'))
        .width(20)
        .height(20)
        .fillColor(COLOR_TEXT_SECONDARY)

      Text(`客服电话：${CUSTOMER_SERVICE_PHONE}`)
        .fontSize(16)
        .fontColor(COLOR_TEXT_SECONDARY)
        .margin({ left: 6 })
    }
    .width('100%')
    .justifyContent(FlexAlign.Center)
    .padding({ top: 16, bottom: 24 })
    .onClick(() => {
      // 拨打客服电话
      this.makePhoneCall(CUSTOMER_SERVICE_PHONE)
    })
  }

  /**
   * 取餐成功弹窗
   */
  @Builder
  buildSuccessDialog() {
    Column() {
      // 半透明遮罩
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#00000080')
    .onClick(() => {
      // 点击遮罩不关闭，必须点击确认按钮
    })

    // 弹窗卡片
    Column() {
      // 成功图标
      Image($r('app.media.ic_ok'))
        .width(64)
        .height(64)
        .fillColor('#67C23A')
        .margin({ top: 30, bottom: 16 })

      // 标题
      Text('取餐成功')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_PRIMARY)
        .margin({ bottom: 12 })

      // 详情
      Text(`${this.openedCompartmentId}号柜门已打开，请取走餐品`)
        .fontSize(18)
        .fontColor(COLOR_TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
        .width('80%')
        .margin({ bottom: 30 })

      // 确认按钮
      Button('确认关闭')
        .width('60%')
        .height(50)
        .fontSize(18)
        .fontColor(COLOR_WHITE)
        .backgroundColor(COLOR_PRIMARY)
        .borderRadius(25)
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
  }

  /**
   * 取餐失败弹窗
   */
  @Builder
  buildErrorDialog() {
    Column() {
      // 半透明遮罩
    }
    .width('100%')
    .height('100%')
    .backgroundColor('#00000080')
    .onClick(() => {
      this.showErrorDialog = false
    })

    Column() {
      // 错误图标
      Image($r('app.media.ic_warn'))
        .width(64)
        .height(64)
        .fillColor(COLOR_DANGER)
        .margin({ top: 30, bottom: 16 })

      // 标题
      Text('取餐失败')
        .fontSize(28)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_PRIMARY)
        .margin({ bottom: 12 })

      // 错误详情
      Text(this.errorMessage)
        .fontSize(18)
        .fontColor(COLOR_TEXT_SECONDARY)
        .textAlign(TextAlign.Center)
        .width('80%')
        .margin({ bottom: 30 })

      // 确认按钮
      Button('重新输入')
        .width('60%')
        .height(50)
        .fontSize(18)
        .fontColor(COLOR_WHITE)
        .backgroundColor(COLOR_PRIMARY)
        .borderRadius(25)
        .margin({ bottom: 24 })
        .onClick(() => {
          this.showErrorDialog = false
          this.pickupCode = ''
        })
    }
    .width('80%')
    .backgroundColor(COLOR_WHITE)
    .borderRadius(20)
    .shadow({ radius: 20, color: '#00000030' })
  }

  /**
   * 加载中遮罩
   */
  @Builder
  buildLoadingOverlay() {
    Column() {
      LoadingProgress()
        .width(48)
        .height(48)
        .color(COLOR_PRIMARY)
      Text('处理中...')
        .fontSize(16)
        .fontColor(COLOR_WHITE)
        .margin({ top: 12 })
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor('#00000060')
  }

  // ========== 事件处理 ==========

  /**
   * 数字按键处理
   */
  onNumberPress(num: string): void {
    if (this.pickupCode.length < PICKUP_CODE_LENGTH) {
      this.pickupCode += num
      hilog.info(DOMAIN, TAG, `Pickup code: ${this.pickupCode}`)
    }
  }

  /**
   * 删除键处理
   */
  onDeletePress(): void {
    if (this.pickupCode.length > 0) {
      this.pickupCode = this.pickupCode.substring(0, this.pickupCode.length - 1)
    }
  }

  /**
   * 取餐确认 - 验证取餐码并开柜
   */
  async onPickupConfirm(): Promise<void> {
    if (this.pickupCode.length !== PICKUP_CODE_LENGTH) {
      return
    }

    this.showKeyboard = false
    this.isLoading = true
    hilog.info(DOMAIN, TAG, `Confirming pickup with code: ${this.pickupCode}`)

    try {
      // 1. 获取设备状态验证取餐码
      const deviceShadow = await apiService.getDeviceShadow()
      if (deviceShadow && deviceShadow.shadow.length > 0) {
        const reported = deviceShadow.shadow[0].reported
        if (reported && reported.properties) {
          const props = reported.properties

          // 检查是否有有效取餐码（非空且非 -1）
          if (props.code && props.code.length > 0 && props.code !== '-1') {
            // 校验取餐码（parseInt 忽略前导零，与存餐时一致）
            if (parseInt(props.code) !== parseInt(this.pickupCode)) {
              this.showError('取餐码错误，请核对')
              this.isLoading = false
              return
            }

            // 取餐码正确，下发打开柜门命令
            const result = await apiService.openDoor()

            if (result && result.response.result_code === 0) {
              // 取餐成功，将 code 设置为 -1 清空取餐码
              await apiService.setCode(-1)
              hilog.info(DOMAIN, TAG, 'Code cleared after successful pickup')

              // 成功 - 显示取餐成功弹窗
              this.openedCompartmentId = props.compartment_id
              this.showSuccessDialog = true
              hilog.info(DOMAIN, TAG, `Door opened: ${props.compartment_id}`)
            } else {
              // 命令执行失败
              this.showError('柜门打开失败，请稍后重试或联系客服')
            }
          } else {
            // 无匹配订单
            this.showError('取餐码不存在，请核对')
          }
        } else {
          this.showError('取餐码不存在，请核对')
        }
      } else {
        this.showError('设备连接失败，请检查网络后重试')
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Pickup error: ${JSON.stringify(err)}`)
      this.showError('系统异常，请稍后重试')
    } finally {
      this.isLoading = false
    }
  }

  /**
   * 显示错误提示
   */
  showError(message: string): void {
    this.errorMessage = message
    this.showErrorDialog = true
  }

  /**
   * 拨打电话（平板端可能不支持，做降级处理）
   */
  makePhoneCall(phoneNumber: string): void {
    hilog.info(DOMAIN, TAG, `Calling: ${phoneNumber}`)
    // 在平板设备上尝试拨号
    try {
      // 使用系统电话能力
      const callKit = requireNapi('telephony.call')
      if (callKit) {
        // 实际拨号逻辑
        hilog.info(DOMAIN, TAG, 'Initiating phone call...')
      }
    } catch (err) {
      hilog.warn(DOMAIN, TAG, `Phone call not supported on this device: ${JSON.stringify(err)}`)
    }
  }

  /**
   * 长按进入故障报修页（隐藏入口）
   */
  onLongPressFaultReport(): void {
    router.pushUrl({
      url: 'pages/FaultReportPage'
    }).catch((err: Error) => {
      hilog.error(DOMAIN, TAG, `Navigate to FaultReportPage failed: ${JSON.stringify(err)}`)
    })
  }
}
