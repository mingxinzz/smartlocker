/**
 * Page 3: Records Page
 */
import { promptAction } from '@kit.ArkUI';
import { pasteboard } from '@kit.BasicServicesKit';
import { Constants } from '../common/Constants';
import { StorageService } from '../services/StorageService';
import { DepositRecord } from '../model/DataModels';

@Component
export struct RecordsPage {
  @Prop role: string = Constants.ROLE_RIDER;
  @Prop @Watch('onTabActive') currentTab: number = 0;
  @State searchText: string = '';
  @State activeTab: number = 0;
  @State allRecords: DepositRecord[] = [];
  @State isLoading: boolean = true;
  @State showDetail: boolean = false;
  @State detailRecord: DepositRecord = {
    id: '', type: 'deposit', phoneTail: '', code: '',
    timestamp: 0, status: 'pending', compartmentId: '', orderId: '', storeDuration: ''
  };

  async aboutToAppear(): Promise<void> { await this.loadRecords(); }
  onTabActive(): void { if (this.currentTab === 1) { this.loadRecords(); } }

  async loadRecords(): Promise<void> {
    this.isLoading = true;
    try { const loaded = await StorageService.getRecords(); this.allRecords = loaded || []; }
    catch (err) { this.allRecords = []; }
    finally { this.isLoading = false; }
  }

  get isRider(): boolean { return this.role === Constants.ROLE_RIDER; }

  private computeFiltered(): DepositRecord[] {
    const source = this.allRecords || [];
    let records = source;
    if (this.isRider) {
      records = records.filter((r: DepositRecord): boolean => r.type === 'deposit');
    } else {
      records = records.filter((r: DepositRecord): boolean => r.type === 'deposit');
      if (this.activeTab === 0) {
        records = records.filter((r: DepositRecord): boolean => r.status === 'pending');
      } else {
        records = records.filter((r: DepositRecord): boolean => r.status === 'completed');
      }
    }
    if (this.searchText && this.searchText.trim()) {
      const keyword = this.searchText.trim();
      records = records.filter((r: DepositRecord): boolean => {
        const mp: boolean = r.phoneTail ? r.phoneTail.includes(keyword) : false;
        const mc: boolean = r.code ? r.code.includes(keyword) : false;
        return mp || mc;
      });
    }
    return records;
  }

  private getLabel(record: DepositRecord): string {
    if (this.isRider) { return record.status === 'completed' ? '已完成' : '存餐完成'; }
    return record.status === 'completed' ? '已完成' : '待取餐';
  }

  private getBadge(record: DepositRecord): string {
    if (this.isRider) { return record.status === 'completed' ? '✓' : '存'; }
    return record.status === 'completed' ? '✓' : '待';
  }

  private getEmptyText(): string {
    if (this.isRider) { return '暂无存餐记录'; }
    return this.activeTab === 0 ? '暂无待取餐订单' : '暂无历史订单';
  }

  formatTime(ts: number): string {
    if (!ts) { return '--'; }
    const d = new Date(ts);
    const p = (n: number) => String(n).padStart(2, '0');
    return `${d.getFullYear()}-${p(d.getMonth()+1)}-${p(d.getDate())} ${p(d.getHours())}:${p(d.getMinutes())}`;
  }

  formatDuration(raw: string): string {
    if (!raw || raw === '0s') { return '0 分 0 秒'; }
    const mm = raw.match(/(\d+)m/);
    const sm = raw.match(/(\d+)s/);
    return `${mm ? mm[1] : '0'} 分 ${sm ? sm[1] : '0'} 秒`;
  }

  copyOrderId(): void {
    const oid = this.detailRecord.orderId || '';
    if (!oid) { return; }
    try {
      const pd = pasteboard.createData(pasteboard.MIMETYPE_TEXT_PLAIN, oid);
      pasteboard.getSystemPasteboard().setData(pd);
      promptAction.showToast({ message: '订单号已复制', duration: 1500 });
    } catch (e) { /* pasteboard not available */ }
  }

  // ---- Detail overlay ----
  @Builder
  DetailOverlay() {
    Column() {
      // Mask
      Column()
        .width('100%').layoutWeight(1)
        .backgroundColor('rgba(0,0,0,0.5)')
        .onClick(() => { this.showDetail = false; })

      // Dialog card
      Column() {
        // Header
        Row() {
          Text('订单详情').fontSize(18).fontWeight(FontWeight.Bold)
            .fontColor(Constants.COLOR_TEXT_PRIMARY)
          Blank()
          Text('✕').fontSize(22).fontColor(Constants.COLOR_TEXT_SECONDARY)
            .onClick(() => { this.showDetail = false; })
        }.width('100%').padding({ left: 20, right: 16, top: 20, bottom: 12 })

        Divider().height(1).color(Constants.COLOR_BORDER)

        // Status badge + code
        Row() {
          Column() {
            Text(this.detailRecord.status === 'completed' ? '✓' : '○').fontSize(28)
              .fontColor(this.detailRecord.status === 'completed' ? Constants.COLOR_SUCCESS : Constants.COLOR_PRIMARY)
          }.width(48).height(48).borderRadius(24)
          .backgroundColor(this.detailRecord.status === 'completed' ? '#E8F8EE' : Constants.COLOR_PRIMARY_LIGHT)
          .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)

          Column() {
            Text(this.detailRecord.status === 'completed' ? '已完成' : '待取餐').fontSize(18).fontWeight(FontWeight.Bold)
              .fontColor(this.detailRecord.status === 'completed' ? Constants.COLOR_SUCCESS : Constants.COLOR_PRIMARY)
            Text(`取餐码 ${this.detailRecord.code}`).fontSize(14)
              .fontColor(Constants.COLOR_TEXT_SECONDARY).margin({ top: 4 })
          }.alignItems(HorizontalAlign.Start).margin({ left: 14 }).layoutWeight(1)
        }.width('100%').padding({ left: 20, right: 20, top: 16, bottom: 16 })

        Divider().height(1).color(Constants.COLOR_BORDER)

        // Detail rows
        Column() {
          this.DetailRow('格口编号', this.detailRecord.compartmentId || '--')
          this.DetailRow('订单编号', this.detailRecord.orderId || '--', true)
          this.DetailRow('存放时间', this.formatDuration(this.detailRecord.storeDuration))
          this.DetailRow('下单时间', this.formatTime(this.detailRecord.timestamp))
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
            .borderRadius(22).onClick(() => { this.showDetail = false; })
        }.width('100%').padding({ left: 20, right: 20, top: 16, bottom: 20 })
      }
      .width('100%').borderRadius({ topLeft: 16, topRight: 16 })
      .backgroundColor(Constants.COLOR_WHITE)
    }.width('100%').height('100%')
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

  build() {
    Stack() {
      // Main content
      Column() {
        Row() {
          Text(this.isRider ? '存餐记录' : '订单记录').fontSize(18).fontWeight(FontWeight.Bold)
            .fontColor(Constants.COLOR_TEXT_PRIMARY)
        }.width('100%').padding({ left: 20, top: 16, bottom: 4 }).backgroundColor(Constants.COLOR_WHITE)

        Row() {
          Text('⌕').fontSize(20).fontColor(Constants.COLOR_TEXT_SECONDARY).margin({ left: 14 })
          TextInput({ placeholder: '搜索手机号后四位或取餐码' }).height(36).fontSize(14)
            .backgroundColor('transparent').layoutWeight(1).border({ width: 0 })
            .onChange((value: string) => { this.searchText = value; })
          if (this.searchText.length > 0) {
            Text('✕').fontSize(16).fontColor(Constants.COLOR_TEXT_SECONDARY).margin({ right: 14 })
              .onClick(() => { this.searchText = ''; })
          }
        }.width('92%').height(40).backgroundColor(Constants.COLOR_WHITE).borderRadius(20)
          .border({ width: 1, color: Constants.COLOR_BORDER }).margin({ top: 8, bottom: 8 })

        if (!this.isRider) {
          Row() {
            ForEach(['待取餐', '历史订单'], (title: string, index: number) => {
              Column() {
                Text(title).fontSize(15)
                  .fontWeight(this.activeTab === index ? FontWeight.Bold : FontWeight.Normal)
                  .fontColor(this.activeTab === index ? Constants.COLOR_PRIMARY : Constants.COLOR_TEXT_SECONDARY)
                  .padding({ bottom: 8 })
                Divider().height(this.activeTab === index ? 3 : 0).width(40)
                  .color(Constants.COLOR_PRIMARY).borderRadius(1.5)
              }.width('50%').alignItems(HorizontalAlign.Center).onClick(() => { this.activeTab = index; })
            })
          }.width('100%').backgroundColor(Constants.COLOR_WHITE).padding({ top: 8 })
        }

        if (this.isLoading) {
          Column() {
            LoadingProgress().width(40).height(40).color(Constants.COLOR_PRIMARY)
            Text('加载中...').fontSize(14).fontColor(Constants.COLOR_TEXT_SECONDARY).margin({ top: 12 })
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else if (this.computeFiltered().length === 0) {
          Column() {
            Text('○').fontSize(56).fontColor(Constants.COLOR_BORDER).fontWeight(FontWeight.Lighter)
            Text(this.getEmptyText()).fontSize(15).fontColor(Constants.COLOR_TEXT_SECONDARY).margin({ top: 16 })
          }.width('100%').layoutWeight(1).justifyContent(FlexAlign.Center)
        } else {
          List() {
            ForEach(this.computeFiltered(), (record: DepositRecord) => {
              ListItem() {
                Row() {
                  Column() {
                    Text(this.getBadge(record)).fontSize(13).fontWeight(FontWeight.Bold)
                      .fontColor(Constants.COLOR_WHITE)
                  }.width(36).height(36).borderRadius(18).backgroundColor(Constants.COLOR_PRIMARY)
                    .justifyContent(FlexAlign.Center).alignItems(HorizontalAlign.Center)
                  Column() {
                    Text(this.getLabel(record)).fontSize(15).fontWeight(FontWeight.Medium)
                      .fontColor(Constants.COLOR_TEXT_PRIMARY)
                    Text(`取餐码: ${record.code}`).fontSize(13).fontColor(Constants.COLOR_TEXT_SECONDARY)
                      .margin({ top: 2 })
                  }.alignItems(HorizontalAlign.Start).margin({ left: 12 }).layoutWeight(1)
                  Column() {
                    Text(this.formatTime(record.timestamp)).fontSize(12)
                      .fontColor(Constants.COLOR_TEXT_SECONDARY)
                    Text(record.status === 'completed' ? '已完成' : '待取餐').fontSize(11)
                      .fontColor(record.status === 'completed' ? Constants.COLOR_SUCCESS : Constants.COLOR_PRIMARY)
                      .margin({ top: 4 })
                  }.alignItems(HorizontalAlign.End)
                }.width('100%').padding({ left: 16, right: 16, top: 14, bottom: 14 })
                  .backgroundColor(Constants.COLOR_WHITE).borderRadius(10)
              }.margin({ top: 6, bottom: 6 })
              .onClick(() => {
                this.detailRecord = record;
                this.showDetail = true;
              })
            })
          }.width('100%').layoutWeight(1).padding({ left: 16, right: 16 }).backgroundColor(Constants.COLOR_BG)
        }
      }.width('100%').height('100%').backgroundColor(Constants.COLOR_BG)

      // Detail overlay
      if (this.showDetail) {
        this.DetailOverlay()
      }
    }.width('100%').height('100%')
  }
}
