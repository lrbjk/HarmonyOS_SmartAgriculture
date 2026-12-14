import { getAlarms, markRead } from '../service/ApiClient';
import { AlarmItem } from '../model/Telemetry';
import { Banner } from './Banner';

@Component
export struct Alarm {
  @Prop @Watch('schedule') active: boolean = false;
  @StorageLink('farmLimit') threshold: number = 32;
  @State alarms: AlarmItem[] = [];
  @State unread: number = 0;
  @State ready: boolean = false;
  @State error: string = '';
  @State writing: number = -1;
  private timer: number = -1;
  private version: number = 0;
  private loading: boolean = false;

  aboutToAppear(): void { this.schedule(); }
  aboutToDisappear(): void { clearInterval(this.timer); }

  schedule(): void {
    clearInterval(this.timer);
    if (this.active) {
      this.load();
      this.timer = setInterval(() => this.load(), 3000);
    }
  }

  async load(): Promise<void> {
    if (this.loading || this.writing >= 0) return;
    this.loading = true;
    const token = ++this.version;
    try {
      const list = await getAlarms('dev01');
      if (token !== this.version) return;
      this.alarms = list.sort((a: AlarmItem, b: AlarmItem) => b.ts - a.ts);
      this.unread = list.filter((a: AlarmItem) => !a.read).length;
      this.ready = true;
      this.error = '';
    } catch (e) {
      if (token === this.version) this.error = '告警更新失败，点击重试';
    } finally {
      if (token === this.version) this.loading = false;
    }
  }

  async read(item: AlarmItem): Promise<void> {
    if (item.read || this.writing >= 0) return;
    this.writing = item.id;
    this.version++;
    this.loading = false;
    try {
      if (!await markRead(item.id)) throw new Error('未保存');
      this.writing = -1;
      await this.load();
    } catch (e) {
      this.error = '标记失败，请重新点击告警';
    } finally {
      this.writing = -1;
    }
  }

  @Builder
  record(item: AlarmItem) {
    Column({ space: 10 }) {
      Row({ space: 7 }) {
        Row().borderRadius(20).width(8).height(8).backgroundColor(item.read ? '#A0B3A7' : '#DE663D')
        Text(item.type === 'highTemp' ? '高温告警' : item.type === 'lowLight' ? '光照不足' : item.type)
          .fontSize(17).fontWeight(FontWeight.Bold).fontColor('#163F35').layoutWeight(1)
        Text(item.read ? '已读' : this.writing === item.id ? '保存中…' : '标记已读')
          .fontSize(13).fontColor(item.read ? '#667970' : '#B24522')
      }.width('100%')
      Text('实测 ' + item.value + '  /  阈值 ' + item.threshold +
        (item.type === 'lowLight' ? ' lx' : item.type === 'highTemp' ? ' ℃' : ''))
        .fontSize(15).fontColor('#304E42')
      Text((item.level === 'warning' ? '警告' : item.level === 'info' ? '提示' : item.level) +
        '   ·   ' + new Date(item.ts * 1000).toLocaleString()).fontColor('#5E7168').fontSize(12)
    }.alignItems(HorizontalAlign.Start).width('100%').padding(16)
    .backgroundColor(item.read ? Color.White : '#FFF2E5').borderRadius(17).onClick(() => this.read(item))
  }

  build() {
    List({ space: 14 }) {
      ListItem() {
        Banner({ title: '告警中心', detail: this.ready ?
          this.unread + ' 条未读   /   共 ' + this.alarms.length + ' 条' : '等待告警数据' })
      }
      ListItem() {
        Column({ space: 10 }) {
          Row() {
            Text('本机高温提醒').fontSize(17).fontWeight(FontWeight.Bold).fontColor('#163F35')
            Blank()
            Text(this.threshold + ' ℃').fontColor('#087356').fontWeight(FontWeight.Bold).fontSize(21)
          }.width('100%')
          Row() {
            Text('25').fontColor('#61776B').fontSize(13)
            Slider({ value: this.threshold, min: 25, max: 40, step: 1 })
              .layoutWeight(1).selectedColor('#087356').blockColor('#087356')
              .onChange((v: number) => { this.threshold = Math.round(v); })
            Text('40').fontColor('#61776B').fontSize(13)
          }.width('100%')
          Text('仅用于总览提醒，不改变平台告警规则。').fontSize(12).fontColor('#596F64')
        }.width('100%').padding(17).backgroundColor(Color.White).borderRadius(18)
      }
      if (this.error) {
        ListItem() { Text(this.error).fontColor('#AD4023').onClick(() => this.load()) }
      } else if (!this.alarms.length) {
        ListItem() { Text(this.ready ? '暂无告警' : '读取中…').fontColor('#61776B').padding(15) }
      }
      ForEach(this.alarms, (item: AlarmItem) => {
        ListItem() { this.record(item) }
      }, (item: AlarmItem) => JSON.stringify(item))
    }.padding(16).width('100%').height('100%')
  }
}

