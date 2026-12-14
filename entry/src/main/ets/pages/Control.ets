import { control, getLatest } from '../service/ApiClient';
import { Telemetry } from '../model/Telemetry';
import { Banner } from './Banner';

interface DeviceState extends Telemetry {
  pump?: number;
}

@Component
export struct Control {
  @Prop @Watch('sync') active: boolean = false;
  @State values: number[] = [-1, -1, -1];
  @State pending: number = -1;
  @State syncing: boolean = false;
  @State message: string = '';
  @State failed: boolean = false;
  @State confirming: boolean = false;
  private names: string[] = ['通风风扇', '补光灯', '灌溉水泵'];
  private actions: string[] = ['fan', 'light', 'pump'];
  private watchdog: number = -1;

  aboutToAppear(): void { this.sync(); }
  aboutToDisappear(): void { clearTimeout(this.watchdog); }

  async sync(): Promise<void> {
    if (!this.active || this.syncing || this.pending >= 0 || this.confirming) return;
    this.syncing = true;
    try {
      const d = await getLatest('dev01') as DeviceState;
      this.values = [d.fan, d.light, d.pump ?? this.values[2]];
      this.failed = false;
      this.message = d.pump === undefined ? '水泵无状态回传，仅记录本次指令。' : '设备状态已同步';
    } catch (e) {
      this.failed = true;
      this.message = '未能同步，请检查连接后重试。';
    } finally {
      this.syncing = false;
    }
  }

  confirm(i: number, target: number): void {
    if (this.pending >= 0 || this.confirming || this.syncing) return;
    this.confirming = true;
    this.getUIContext().showAlertDialog({
      title: '确认操作',
      message: '确定' + (target ? '开启' : '关闭') + this.names[i] + '吗？',
      cancel: () => { this.confirming = false; },
      primaryButton: { value: '取消', action: () => { this.confirming = false; } },
      secondaryButton: { value: '确认', action: () => {
        this.confirming = false;
        this.send(i, target);
      } }
    });
  }

  async send(i: number, target: number): Promise<void> {
    if (this.pending >= 0) return;
    this.pending = i;
    const before = this.values[i];
    const name = this.names[i];
    this.values[i] = target;
    this.failed = false;
    this.message = name + ' · 指令下发中…';
    let expired = false;
    let accepted = false;
    this.watchdog = setTimeout(() => {
      expired = true;
      this.values[i] = before;
      this.failed = true;
      this.message = '确认超时，已恢复显示。请同步设备状态。';
    }, 2800);
    try {
      accepted = await control('dev01', this.actions[i], target);
      if (expired) return;
      if (!accepted) throw new Error('未接受');
      this.message = name + ' · 下发成功，等待回传…';
      const d = await getLatest('dev01') as DeviceState;
      if (expired) return;
      const actual = i === 0 ? d.fan : i === 1 ? d.light : d.pump;
      if (actual === undefined) {
        this.message = name + ' · 指令已发送，暂无状态回传';
      } else {
        this.values[i] = actual;
        this.failed = actual !== target;
        this.message = name + (this.failed ? ' · 状态未改变，请重试' : target ? ' · 已开启' : ' · 已关闭');
      }
    } catch (e) {
      if (!expired) {
        this.values[i] = before;
        this.failed = true;
        this.message = accepted ? '已发送但未取得回执，请同步状态。' : '下发失败，已恢复原状态。';
      }
    } finally {
      clearTimeout(this.watchdog);
      this.pending = -1;
    }
  }

  @Builder
  device(i: number, hint: string) {
    Column({ space: 12 }) {
      Row({ space: 10 }) {
        Column({ space: 6 }) {
          Text(this.names[i]).fontWeight(FontWeight.Bold).fontSize(18).fontColor('#163F35')
          Text(this.pending === i && !this.failed ? '下发中…' : this.values[i] < 0 ? '状态未知' :
            (i === 2 ? '最近指令：' : '') + (this.values[i] ? '开启' : '关闭'))
            .fontSize(13).fontColor(this.values[i] === 1 ? '#087356' : '#60746D')
        }.alignItems(HorizontalAlign.Start).layoutWeight(1)
        if (this.values[i] === -1) {
          Button('关').fontSize(14).fontColor('#225644').backgroundColor('#E8F0EB').onClick(() => this.confirm(i, 0))
          Button('开').fontSize(14).backgroundColor('#087356').onClick(() => this.confirm(i, 1))
        } else {
          Row() {
            Row().borderRadius(20).width(24).height(24).backgroundColor(Color.White)
          }.width(54).height(32).padding(4).borderRadius(18)
          .justifyContent(this.values[i] ? FlexAlign.End : FlexAlign.Start)
          .backgroundColor(this.values[i] ? '#07835F' : '#899D94')
          .accessibilityText(this.names[i] + (this.values[i] ? '，关闭' : '，开启'))
          .onClick(() => this.confirm(i, 1 - this.values[i]))
        }
      }.width('100%')
      Text(hint).fontColor('#60746D').fontSize(13)
    }.width('100%').padding(18).alignItems(HorizontalAlign.Start).backgroundColor(Color.White)
    .borderRadius(18).enabled(this.pending < 0 && !this.syncing && !this.confirming)
  }

  build() {
    Scroll() {
      Column({ space: 14 }) {
        Banner({ title: '远程控制', detail: '3 台设备  /  操作前请确认' })
        Row({ space: 8 }) {
          Text(this.syncing ? '正在同步…' : this.message).fontSize(13)
            .fontColor(this.failed ? '#AE4328' : '#205E49').layoutWeight(1)
          Button('同步').fontSize(14).backgroundColor('#10674F')
            .enabled(!this.syncing && this.pending < 0).onClick(() => this.sync())
        }.width('100%')
        this.device(0, '温度高于 30 ℃ 时建议通风')
        this.device(1, '光照低于 100 lx 时建议补光')
        this.device(2, '灌溉前请确认管路已连接')
      }.width('100%').padding(16)
    }.height('100%').width('100%').align(Alignment.Top)
  }
}


