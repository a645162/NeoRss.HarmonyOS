@Component
export struct Chip {
  label: string = '';
  selected: boolean = false;
  chipId: string = '';
  onTap: () => void = () => {};

  build() {
    Text(this.label)
      .fontSize(14)
      .fontWeight(this.selected ? FontWeight.Medium : FontWeight.Normal)
      .fontColor(this.selected ? Color.White : $r('app.color.text_secondary'))
      .backgroundColor(this.selected ? $r('app.color.brand') : $r('app.color.chip_bg'))
      .padding({ left: 14, right: 14, top: 8, bottom: 8 })
      .borderRadius(18)
      .id(this.chipId)
      .onClick(() => this.onTap())
  }
}
