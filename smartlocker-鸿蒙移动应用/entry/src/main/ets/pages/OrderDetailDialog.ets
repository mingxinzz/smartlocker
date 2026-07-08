/**
 * Custom dialog for order detail
 */
import { promptAction } from '@kit.ArkUI';
import { pasteboard } from '@kit.BasicServicesKit';
import { Constants } from '../common/Constants';
import { DepositRecord } from '../model/DataModels';

@CustomDialog
export struct OrderDetailDialog {
  controller!: CustomDialogController;
  record!: DepositRecord;

  formatTime(timestamp: number): string {
    if (!timestamp) { return '--'; }
    const date = new Date(timestamp);
    const y = date.getFullYear();
    const m = String(date.getMonth() + 1).padStart(2, '0');
    const d = String(date.getDate()).padStart(2, '0');
    const h = String(date.getHours()).padStart(2, '0');
    const min = String(date.getMinutes()).padStart(2, '0');
    return `${y}-${m}-${d} ${h}:${min}`;
  }

  formatDuration(raw: string): string {
    if (!raw || raw === '0s') { return '0 分 0 秒'; }
    const minMatch = raw.match(/(\d+)m/);
    const secMatch = raw.match(/(\d+)s/);
    const minutes = minMatch ? minMatch[1] : '0';
    const seconds = secMatch ? secMatch[1] : '0';
    return `${minutes} 分 ${seconds} 秒`;
  }

  copyOrderId(): void {
    const orderId = this.record.orderId || '';
    if (!orderId) { return; }
    const pasteData = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, orderId);
    pasteboard.getSystemPasteboard().setData(pasteData);
    promptAction.showToast({ message: '订单号已复制', duration: 1500 });
  }

  build() {
    Column() {
      // Header
      Row() {
        Text('订单详情')
          .fontSize(18).fontWeight(FontWeight.Bold)
          .fontColor(Constants.COLOR_TEXT_PRIMARY)
        Blank()
        Text('✕').fontSize(22).fontColor(Constants.COLOR_TEXT_SECONDARY)
          .onClick(() => { this.controller.close(); })
      }.width('100%').padding({ left: 20, right: 16, top: 20, bottom: 12 })

      Divider().height(1).color(Constants.COLOR_BORDER)

      // Status + code banner
      Row() {
        Column() {
          Text(this.record.status === 'completed' ? '✓' : '○').fontSize(28)
            .fontColor(this.record.status === 'completed' ? Constants.COLOR_SUCCESS : Constants.COLOR_PRIMARY)
        }.width(48).height(48).borderRadius(24)
        .backgroundColor(this.record.status === 'completed' ? '#E8F8EE' : Constants.COLOR_PRIMARY_LIGHT)
        .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)

        Column() {
          Text(this.record.status === 'completed' ? '已完成' : '待取餐')
            .fontSize(18).fontWeight(FontWeight.Bold)
            .fontColor(this.record.status === 'completed' ? Constants.COLOR_SUCCESS : Constants.COLOR_PRIMARY)
          Text(`取餐码 ${this.record.code}`).fontSize(14)
            .fontColor(Constants.COLOR_TEXT_SECONDARY).margin({ top: 4 })
        }.alignItems(HorizontalAlign.Start).margin({ left: 14 }).layoutWeight(1)
      }.width('100%').padding({ left: 20, right: 20, top: 16, bottom: 16 })

      Divider().height(1).color(Constants.COLOR_BORDER)

      // Detail rows
      Column() {
        this.DetailRow('格口编号', this.record.compartmentId || '--')
        this.DetailRow('订单编号', this.record.orderId || '--', true)
        this.DetailRow('存放时间', this.formatDuration(this.record.storeDuration))
        this.DetailRow('下单时间', this.formatTime(this.record.timestamp))
      }.width('100%').padding({ left: 20, right: 20, top: 12, bottom: 8 })

      Divider().height(6).color(Constants.COLOR_BG)

      // Bottom buttons
      Row() {
        Button() { Text('复制订单号').fontSize(15).fontColor(Constants.COLOR_PRIMARY) }
          .layoutWeight(1).height(44).backgroundColor(Constants.COLOR_WHITE)
          .border({ width: 1, color: Constants.COLOR_PRIMARY, style: BorderStyle.Solid })
          .borderRadius(22).onClick(() => { this.copyOrderId(); })

        Blank().width(14)

        Button() { Text('关闭').fontSize(15).fontColor(Constants.COLOR_WHITE) }
          .layoutWeight(1).height(44).backgroundColor(Constants.COLOR_PRIMARY)
          .borderRadius(22).onClick(() => { this.controller.close(); })
      }.width('100%').padding({ left: 20, right: 20, top: 16, bottom: 20 })
    }
    .width('100%').borderRadius(16).backgroundColor(Constants.COLOR_WHITE)
  }

  @Builder
  DetailRow(label: string, value: string, showCopy?: boolean) {
    Row() {
      Text(label).fontSize(14).fontColor(Constants.COLOR_TEXT_SECONDARY).width(72)
      Text(value).fontSize(14).fontWeight(FontWeight.Medium)
        .fontColor(Constants.COLOR_TEXT_PRIMARY).layoutWeight(1)
      if (showCopy) {
        Text('复制').fontSize(12).fontColor(Constants.COLOR_PRIMARY)
          .padding({ left: 10, right: 10, top: 3, bottom: 3 })
          .border({ width: 1, color: Constants.COLOR_PRIMARY, style: BorderStyle.Solid })
          .borderRadius(10).onClick(() => { this.copyOrderId(); })
      }
    }.width('100%').padding({ top: 10, bottom: 10 })
  }
}
