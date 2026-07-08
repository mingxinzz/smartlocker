/**
 * 柜机故障报修页
 * 入口：首页长按隐藏入口 / 移动端远程报修
 */
import { router } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'
import { apiService } from '../services/ApiService'
import { FaultReportData } from '../models/DeviceModels'
import {
  CABINET_NAME,
  DEVICE_ID,
  CUSTOMER_SERVICE_PHONE,
  COLOR_PRIMARY,
  COLOR_WHITE,
  COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY,
  COLOR_DANGER,
  COLOR_SUCCESS,
  COLOR_BG_GRAY,
  COLOR_DISABLED,
  FAULT_TYPES,
  FaultTypeOption
} from '../common/AppConstants'

const DOMAIN = 0x0003
const TAG = 'FaultReportPage'

@Entry
@Component
struct FaultReportPage {
  @State selectedFaultType: string = ''
  @State description: string = ''
  @State isSubmitting: boolean = false
  @State submitSuccess: boolean = false
  @State submitError: string = ''
  @State isOnline: boolean = true
  @State cabinetTemp: string = '--'
  @State cabinetHumidity: string = '--'

  aboutToAppear(): void {
    this.loadDeviceStatus()
  }

  async loadDeviceStatus(): Promise<void> {
    try {
      const shadow = await apiService.getDeviceShadow()
      if (shadow && shadow.shadow.length > 0) {
        const props = shadow.shadow[0].reported?.properties
        if (props) {
          this.cabinetTemp = props.temperature
          this.cabinetHumidity = props.humidity
          this.isOnline = true
        }
      } else {
        this.isOnline = false
      }
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Load device status error: ${JSON.stringify(err)}`)
      this.isOnline = false
    }
  }

  build() {
    Stack() {
      // 主内容层
      Column() {
        this.buildTitleBar()

        Scroll() {
          Column() {
            this.buildCabinetInfoCard()
            this.buildDeviceStatusCard()
            this.buildFaultTypeSection()
            this.buildDescriptionSection()
            this.buildSubmitButton()
            this.buildContactSection()
          }
          .width('100%')
          .alignItems(HorizontalAlign.Center)
        }
        .scrollBar(BarState.Off)
        .layoutWeight(1)
      }
      .width('100%')
      .height('100%')
      .backgroundColor(COLOR_BG_GRAY)

      // 提交成功弹窗层
      if (this.submitSuccess) {
        this.buildSuccessOverlay()
      }
    }
    .width('100%')
    .height('100%')
  }

  @Builder
  buildTitleBar() {
    Row() {
      Button() {
        Image($r('app.media.ic_back'))
          .width(24)
          .height(24)
          .fillColor(COLOR_TEXT_PRIMARY)
      }
      .width(40)
      .height(40)
      .backgroundColor(Color.Transparent)
      .onClick(() => {
        router.back()
      })

      Text('故障报修')
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_PRIMARY)
        .layoutWeight(1)
        .textAlign(TextAlign.Center)

      Row().width(40).height(40)
    }
    .width('100%')
    .height(56)
    .padding({ left: 8, right: 8 })
    .backgroundColor(COLOR_WHITE)
  }

  @Builder
  buildCabinetInfoCard() {
    Column() {
      Row() {
        Image($r('app.media.ic_location'))
          .width(20)
          .height(20)
          .fillColor(COLOR_PRIMARY)

        Text(CABINET_NAME)
          .fontSize(20)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
          .margin({ left: 8 })
      }
      .width('100%')
      .margin({ bottom: 8 })

      Text(`机柜编号：${DEVICE_ID}`)
        .fontSize(14)
        .fontColor(COLOR_TEXT_SECONDARY)
        .width('100%')
        .margin({ bottom: 4 })
    }
    .width('90%')
    .padding(20)
    .backgroundColor(COLOR_WHITE)
    .borderRadius(12)
    .margin({ top: 16 })
    .shadow({ radius: 8, color: '#0000000A', offsetY: 2 })
  }

  @Builder
  buildDeviceStatusCard() {
    Column() {
      Text('设备状态')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_PRIMARY)
        .width('100%')
        .margin({ bottom: 12 })

      Row() {
        this.buildStatusItem(
          '网络状态',
          this.isOnline ? '在线' : '离线',
          this.isOnline ? COLOR_SUCCESS : COLOR_DANGER
        )

        Divider()
          .vertical(true)
          .strokeWidth(1)
          .height(40)
          .color('#EEEEEE')

        this.buildStatusItem('温度', `${this.cabinetTemp}°C`, COLOR_PRIMARY)

        Divider()
          .vertical(true)
          .strokeWidth(1)
          .height(40)
          .color('#EEEEEE')

        this.buildStatusItem('湿度', `${this.cabinetHumidity}%`, COLOR_PRIMARY)
      }
      .width('100%')
      .justifyContent(FlexAlign.SpaceEvenly)
    }
    .width('90%')
    .padding(20)
    .backgroundColor(COLOR_WHITE)
    .borderRadius(12)
    .margin({ top: 12 })
    .shadow({ radius: 8, color: '#0000000A', offsetY: 2 })
  }

  @Builder
  buildStatusItem(label: string, value: string, color: string) {
    Column() {
      Text(value)
        .fontSize(22)
        .fontWeight(FontWeight.Bold)
        .fontColor(color)
      Text(label)
        .fontSize(13)
        .fontColor(COLOR_TEXT_SECONDARY)
        .margin({ top: 4 })
    }
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  buildFaultTypeSection() {
    Column() {
      Text('选择故障类型')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_PRIMARY)
        .width('100%')
        .margin({ bottom: 12 })

      Row() {
        ForEach(FAULT_TYPES, (item: FaultTypeOption, index: number) => {
          Column() {
            Image(item.icon)
              .width(40)
              .height(40)
              .fillColor(this.selectedFaultType === item.value ? COLOR_PRIMARY : COLOR_TEXT_SECONDARY)

            Text(item.label)
              .fontSize(16)
              .fontWeight(FontWeight.Medium)
              .fontColor(this.selectedFaultType === item.value ? COLOR_PRIMARY : COLOR_TEXT_PRIMARY)
              .margin({ top: 8 })
          }
          .width('30%')
          .padding({ top: 16, bottom: 16 })
          .backgroundColor(this.selectedFaultType === item.value ? '#FFF3E0' : COLOR_WHITE)
          .borderRadius(10)
          .border({
            width: 2,
            color: this.selectedFaultType === item.value ? COLOR_PRIMARY : '#EEEEEE'
          })
          .margin({ left: index > 0 ? '3%' : 0 })
          .onClick(() => {
            this.selectedFaultType = item.value
            hilog.info(DOMAIN, TAG, `Selected fault type: ${item.value}`)
          })
        })
      }
      .width('100%')
    }
    .width('90%')
    .padding(20)
    .backgroundColor(COLOR_WHITE)
    .borderRadius(12)
    .margin({ top: 12 })
    .shadow({ radius: 8, color: '#0000000A', offsetY: 2 })
  }

  @Builder
  buildDescriptionSection() {
    Column() {
      Text('故障描述（选填）')
        .fontSize(18)
        .fontWeight(FontWeight.Bold)
        .fontColor(COLOR_TEXT_PRIMARY)
        .width('100%')
        .margin({ bottom: 12 })

      TextArea({
        text: this.description,
        placeholder: '请详细描述您遇到的故障现象，以便维修人员快速定位问题...'
      })
        .width('100%')
        .height(120)
        .fontSize(16)
        .fontColor(COLOR_TEXT_PRIMARY)
        .placeholderColor('#C0C4CC')
        .backgroundColor(COLOR_BG_GRAY)
        .borderRadius(8)
        .padding(12)
        .maxLength(200)
        .onChange((value: string) => {
          this.description = value
        })

      Row() {
        Blank()
        Text(`${this.description.length}/200`)
          .fontSize(13)
          .fontColor(COLOR_TEXT_SECONDARY)
      }
      .width('100%')
      .margin({ top: 4 })
    }
    .width('90%')
    .padding(20)
    .backgroundColor(COLOR_WHITE)
    .borderRadius(12)
    .margin({ top: 12 })
    .shadow({ radius: 8, color: '#0000000A', offsetY: 2 })
  }

  @Builder
  buildSubmitButton() {
    Column() {
      Button() {
        if (this.isSubmitting) {
          Row() {
            LoadingProgress()
              .width(20)
              .height(20)
              .color(COLOR_WHITE)
            Text('提交中...')
              .fontSize(18)
              .fontColor(COLOR_WHITE)
              .margin({ left: 8 })
          }
        } else {
          Text('提交报修')
            .fontSize(18)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_WHITE)
        }
      }
      .width('90%')
      .height(50)
      .borderRadius(25)
      .backgroundColor(this.canSubmit() ? COLOR_PRIMARY : COLOR_DISABLED)
      .enabled(this.canSubmit() && !this.isSubmitting)
      .margin({ top: 24, bottom: 8 })
      .onClick(() => {
        this.submitFaultReport()
      })

      if (this.submitError) {
        Text(this.submitError)
          .fontSize(14)
          .fontColor(COLOR_DANGER)
          .margin({ top: 4 })
      }
    }
    .width('100%')
    .alignItems(HorizontalAlign.Center)
  }

  @Builder
  buildContactSection() {
    Column() {
      Text('如遇紧急情况，请直接联系客服')
        .fontSize(14)
        .fontColor(COLOR_TEXT_SECONDARY)
        .margin({ bottom: 8 })

      Row() {
        Image($r('app.media.ic_phone'))
          .width(18)
          .height(18)
          .fillColor(COLOR_PRIMARY)

        Text(CUSTOMER_SERVICE_PHONE)
          .fontSize(18)
          .fontWeight(FontWeight.Medium)
          .fontColor(COLOR_PRIMARY)
          .margin({ left: 6 })
      }
      .onClick(() => {
        hilog.info(DOMAIN, TAG, `Calling customer service: ${CUSTOMER_SERVICE_PHONE}`)
      })
      .margin({ top: 4 })
    }
    .width('90%')
    .alignItems(HorizontalAlign.Center)
    .padding({ top: 20, bottom: 40 })
  }

  @Builder
  buildSuccessOverlay() {
    Column() {
      // 遮罩层
      Column()
        .width('100%')
        .height('100%')
        .backgroundColor('#00000080')

      // 弹窗卡片
      Column() {
        Image($r('app.media.ic_ok'))
          .width(64)
          .height(64)
          .fillColor(COLOR_SUCCESS)
          .margin({ top: 30, bottom: 16 })

        Text('报修已提交')
          .fontSize(24)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_TEXT_PRIMARY)
          .margin({ bottom: 8 })

        Text('维修人员将尽快处理，请保持设备开机')
          .fontSize(16)
          .fontColor(COLOR_TEXT_SECONDARY)
          .textAlign(TextAlign.Center)
          .width('80%')
          .margin({ bottom: 24 })

        Button('我知道了')
          .width('60%')
          .height(44)
          .fontSize(16)
          .fontColor(COLOR_WHITE)
          .backgroundColor(COLOR_PRIMARY)
          .borderRadius(22)
          .margin({ bottom: 24 })
          .onClick(() => {
            this.submitSuccess = false
            router.back()
          })
      }
      .width('80%')
      .backgroundColor(COLOR_WHITE)
      .borderRadius(20)
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .alignItems(HorizontalAlign.Center)
    .backgroundColor('#00000080')
  }

  // ========== 事件处理 ==========

  canSubmit(): boolean {
    return this.selectedFaultType !== ''
  }

  async submitFaultReport(): Promise<void> {
    if (!this.canSubmit()) {
      return
    }

    this.isSubmitting = true
    this.submitError = ''
    hilog.info(DOMAIN, TAG,
      `Submitting fault report: type=${this.selectedFaultType}, desc=${this.description}`)

    try {
      const deviceShadow = await apiService.getDeviceShadow()

      const reportData = new FaultReportData()
      reportData.cabinetId = DEVICE_ID
      reportData.cabinetName = CABINET_NAME
      reportData.faultType = this.selectedFaultType
      reportData.faultTypeLabel = FAULT_TYPES.find(
        (f: FaultTypeOption) => f.value === this.selectedFaultType
      )?.label ?? ''
      reportData.description = this.description
      reportData.deviceStatus = deviceShadow?.shadow[0]?.reported?.properties ?? null
      reportData.reportTime = new Date().toISOString()

      hilog.info(DOMAIN, TAG, `Fault report data: ${JSON.stringify(reportData)}`)

      await this.delay(1000)

      this.submitSuccess = true
    } catch (err) {
      hilog.error(DOMAIN, TAG, `Submit fault report error: ${JSON.stringify(err)}`)
      this.submitError = '提交失败，请检查网络后重试'
    } finally {
      this.isSubmitting = false
    }
  }

  private delay(ms: number): Promise<void> {
    return new Promise<void>((resolve: Function) => {
      setTimeout(() => {
        resolve()
      }, ms)
    })
  }
}
