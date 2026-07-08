/**
 * 柜机硬件端 - 初始选择首页（开机默认页）
 * 存餐 / 取餐双入口，无输入框，仅提供两个跳转卡片
 */
import { router } from '@kit.ArkUI'
import { hilog } from '@kit.PerformanceAnalysisKit'
import {
  CABINET_NAME,
  CUSTOMER_SERVICE_PHONE,
  COLOR_PRIMARY,
  COLOR_BLUE,
  COLOR_WHITE,
  COLOR_TEXT_PRIMARY,
  COLOR_TEXT_SECONDARY,
  COLOR_BG_GRAY
} from '../common/AppConstants'

const DOMAIN = 0x0002
const TAG = 'Index'

@Entry
@Component
struct Index {
  @State isOnline: boolean = true

  build() {
    Column() {
      // 主内容区
      Column() {
        // 主标题
        Text('请选择存/取餐')
          .fontSize(34)
          .fontWeight(FontWeight.Bold)
          .fontColor(COLOR_PRIMARY)
          .textAlign(TextAlign.Center)
          .margin({ top: 60, bottom: 48 })

        // 卡片 A：存餐业务（浅蓝底色）
        Column() {
          Image($r('app.media.ic_user'))
            .width(60)
            .height(60)
            .fillColor(COLOR_BLUE)

          Text('骑手存餐')
            .fontSize(30)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT_PRIMARY)
            .margin({ top: 16 })

          Text('扫码或输入顾客手机号后 4 位取餐码存餐')
            .fontSize(16)
            .fontColor(COLOR_TEXT_SECONDARY)
            .margin({ top: 8, bottom: 24 })
        }
        .width('84%')
        .padding({ top: 36, bottom: 36 })
        .backgroundColor('#E8F4FD')
        .borderRadius(20)
        .alignItems(HorizontalAlign.Center)
        .margin({ bottom: 24 })
        .shadow({ radius: 12, color: '#00000010', offsetY: 4 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/RiderStorePage' }).catch((err: Error) => {
            hilog.error(DOMAIN, TAG, `Navigate to RiderStorePage failed: ${JSON.stringify(err)}`)
          })
        })

        // 卡片 B：取餐业务（浅橙底色）
        Column() {
          Image($r('app.media.ic_ok'))
            .width(60)
            .height(60)
            .fillColor(COLOR_PRIMARY)

          Text('顾客取餐')
            .fontSize(30)
            .fontWeight(FontWeight.Bold)
            .fontColor(COLOR_TEXT_PRIMARY)
            .margin({ top: 16 })

          Text('扫码或输入 4 位取餐码取餐')
            .fontSize(16)
            .fontColor(COLOR_TEXT_SECONDARY)
            .margin({ top: 8, bottom: 24 })
        }
        .width('84%')
        .padding({ top: 36, bottom: 36 })
        .backgroundColor('#FFF3E0')
        .borderRadius(20)
        .alignItems(HorizontalAlign.Center)
        .margin({ bottom: 24 })
        .shadow({ radius: 12, color: '#00000010', offsetY: 4 })
        .onClick(() => {
          router.pushUrl({ url: 'pages/CustomerPickupPage' }).catch((err: Error) => {
            hilog.error(DOMAIN, TAG, `Navigate to CustomerPickupPage failed: ${JSON.stringify(err)}`)
          })
        })

        Blank()

        // 底部客服电话
        Row() {
          Image($r('app.media.ic_phone'))
            .width(18)
            .height(18)
            .fillColor(COLOR_TEXT_SECONDARY)

          Text(`客服电话：${CUSTOMER_SERVICE_PHONE}`)
            .fontSize(16)
            .fontColor(COLOR_TEXT_SECONDARY)
            .margin({ left: 6 })
        }
        .padding({ bottom: 32 })
      }
      .width('100%')
      .height('100%')
      .alignItems(HorizontalAlign.Center)
      .justifyContent(FlexAlign.Start)
      .backgroundColor(COLOR_WHITE)
      .gesture(
        LongPressGesture({ repeat: false, duration: 3000 })
          .onAction(() => {
            hilog.info(DOMAIN, TAG, 'Long press detected, navigating to fault report')
            router.pushUrl({ url: 'pages/FaultReportPage' }).catch((err: Error) => {
              hilog.error(DOMAIN, TAG, `Navigate to FaultReportPage failed: ${JSON.stringify(err)}`)
            })
          })
      )
    }
    .width('100%')
    .height('100%')
    .backgroundColor(COLOR_WHITE)
  }
}
