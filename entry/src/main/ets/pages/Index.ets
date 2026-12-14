import { Overview } from './Overview';
import { Control } from './Control';
import { Alarm } from './Alarm';

PersistentStorage.persistProp('farmLimit', 32);

@Entry
@Component
struct Index {
  @State current: number = 0;

  @Builder
  tab(title: string, position: number) {
    Column({ space: 5 }) {
      Row().width(22).height(3).borderRadius(2)
        .backgroundColor(this.current === position ? '#07825D' : Color.Transparent)
      Text(title).fontSize(16).fontWeight(this.current === position ? FontWeight.Bold : FontWeight.Normal)
        .fontColor(this.current === position ? '#06684E' : '#60766E')
    }.width('100%').height(56)
  }

  build() {
    Tabs({ barPosition: BarPosition.End, index: this.current }) {
      TabContent() { Overview() }.tabBar(this.tab('总览', 0))
      TabContent() { Control({ active: this.current === 1 }) }.tabBar(this.tab('控制', 1))
      TabContent() { Alarm({ active: this.current === 2 }) }.tabBar(this.tab('告警', 2))
    }
    .barHeight(60).barBackgroundColor(Color.White)
    .backgroundColor('#F2F6F1').width('100%').height('100%')
    .onChange((index: number) => { this.current = index; })
  }
}
