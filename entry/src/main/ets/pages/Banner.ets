@Component
export struct Banner {
  @Prop title: string;
  @Prop detail: string;

  build() {
    Stack({ alignContent: Alignment.Start }) {
      Image($rawfile('farm_hills.svg')).width('100%').height(140).objectFit(ImageFit.Fill)
      Column({ space: 9 }) {
        Text('青禾   /   1 号棚 · 东侧').fontSize(13).fontColor('#D6F7C5')
        Text(this.title).fontWeight(FontWeight.Bold).fontSize(28).fontColor(Color.White)
        Text(this.detail).fontSize(12).fontColor('#E2F3E9').maxLines(2)
      }.alignItems(HorizontalAlign.Start).padding({ left: 20 }).width('68%')
    }.width('100%').height(140).backgroundColor('#104D40').borderRadius(22).clip(true)
  }
}
