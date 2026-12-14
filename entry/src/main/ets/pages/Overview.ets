import { getLatest, getHistory } from '../service/ApiClient';
import { Telemetry } from '../model/Telemetry';
import { Banner } from './Banner';
import { Bucket, hourly } from './Trend';

@Component
export struct Overview {
  @StorageLink('farmLimit') limit: number = 32;
  @State latest: Telemetry | undefined = undefined;
  @State bins: Bucket[] = [];
  @State low: number = 0;
  @State high: number = 1;
  @State selected: number = 23;
  @State loading: boolean = false;
  @State error: string = '';
  @State refreshing: boolean = false;
  private timer: number = -1;

  aboutToAppear(): void {
    this.load();
    this.timer = setInterval(() => this.load(), 30000);
  }

  aboutToDisappear(): void { clearInterval(this.timer); }

  async load(): Promise<void> {
    if (this.loading) return;
    this.loading = true;
    try {
      const sample = await getLatest('dev01');
      if (!sample || !Number.isFinite(sample.temp) || !Number.isFinite(sample.humi) ||
        !Number.isFinite(sample.lux)) throw new Error('无有效数据');
      this.latest = sample;
      const rows = await getHistory('dev01', 24);
      const bins = hourly(rows || [], Math.max(sample.ts, rows?.length ? Math.max(...rows.map((r: Telemetry) => r.ts)) : 0));
      if (bins.length) {
        const values = bins.filter((b: Bucket) => b.count > 0).map((b: Bucket) => b.mean);
        this.low = Math.floor(Math.min(...values)) - 1;
        this.high = Math.ceil(Math.max(...values)) + 1;
      }
      this.bins = bins;
      this.error = '';
    } catch (e) {
      this.error = '更新失败，已保留上次数据。请检查网络和服务。';
      if (!this.latest) this.error = '未获取到数据，请检查网络和模拟服务。';
    } finally {
      this.loading = false;
      this.refreshing = false;
    }
  }

  @Builder
  metric(name: string, index: number, unit: string, color: string) {
    Column({ space: 8 }) {
      Text(name).fontColor(color).fontSize(14).fontWeight(FontWeight.Medium)
      Text(!this.latest ? '—' : index === 0 ? this.latest.temp.toFixed(1) :
        index === 1 ? this.latest.humi.toFixed(1) : this.latest.lux.toFixed(0)).fontColor('#163F35').fontWeight(FontWeight.Bold).fontSize(25)
        .maxLines(1).minFontSize(15).maxFontSize(25)
      Text(unit).fontSize(12).fontColor('#63756B')
    }.alignItems(HorizontalAlign.Start).padding(14).layoutWeight(1)
    .backgroundColor(Color.White).borderRadius(17)
  }

  @Builder
  chart() {
    Column({ space: 14 }) {
      Row() {
        Text('24 小时温度趋势').fontSize(17).fontWeight(FontWeight.Bold).fontColor('#163F35')
        Blank()
        Text('小时均值 · ℃').fontSize(12).fontColor('#56746A')
      }.width('100%')
      if (this.bins.length === 24) {
        Row({ space: 1 }) {
          Column() {
            Text(this.high.toFixed(0)).fontSize(11).fontColor('#64786E')
            Blank()
            Text(this.low.toFixed(0)).fontSize(11).fontColor('#64786E')
          }.height(120)
          ForEach(this.bins, (b: Bucket, i: number) => {
            Column() {
              Row().width('76%').borderRadius(5)
                .height(b.count ? 120 * (b.mean - this.low) / (this.high - this.low) : 2)
                .backgroundColor(!b.count ? '#DCE6E0' : i === this.selected ? '#E78A39' : '#3A9874')
            }.height(120).layoutWeight(1).justifyContent(FlexAlign.End)
            .onClick(() => { this.selected = i; })
          }, (b: Bucket) => JSON.stringify(b))
        }.width('100%')
        Row() {
          ForEach(['24h前', '18h', '12h', '6h', '现在'], (label: string) => {
            Text(label).fontSize(11).fontColor('#61766D')
          })
        }.width('100%').justifyContent(FlexAlign.SpaceBetween)
        Text(new Date(this.bins[this.selected].start * 1000).toTimeString().slice(0, 5) +
          ' 起一小时  ·  ' + (this.bins[this.selected].count ?
          this.bins[this.selected].mean.toFixed(2) + ' ℃' : '暂无样本') + '   /   点柱查看')
          .fontSize(12).fontColor('#276B52')
      } else {
        Text(this.loading ? '正在读取趋势…' : '暂无历史数据').fontColor('#64786E').height(130)
      }
    }.width('100%').padding(18).backgroundColor(Color.White).borderRadius(20)
  }

  build() {
    Refresh({ refreshing: $$this.refreshing }) {
      Scroll() {
        Column({ space: 16 }) {
          Banner({ title: '环境总览', detail: this.latest ?
            '更新于 ' + new Date(this.latest.ts * 1000).toTimeString().slice(0, 8) :
            this.loading ? '正在连接…' : '等待数据' })
          if (this.error) {
            Text(this.error + '  点击重试').fontColor('#AC4326').fontSize(14).onClick(() => this.load())
          }
          Row({ space: 9 }) {
            this.metric('温度', 0, '℃', '#AA5329')
            this.metric('湿度', 1, '% RH', '#266E92')
            this.metric('光照', 2, 'lx', '#896318')
          }.width('100%')
          if (this.latest && this.latest.temp >= this.limit) {
            Text('高温提醒  ·  已达到本机阈值 ' + this.limit + ' ℃').fontColor('#AA4326').fontSize(14)
          }
          this.chart()
          Text('每 30 秒更新  ·  下拉手动刷新').fontSize(12).fontColor('#63776E')
        }.width('100%').padding(16)
      }.width('100%').height('100%').align(Alignment.Top)
    }.onRefreshing(() => { this.load(); }).width('100%').height('100%')
  }
}

