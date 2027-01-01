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
      .scale({ x: this.selected ? 1 : 0.96, y: this.selected ? 1 : 0.96 })
      .animation({ duration: 220, curve: Curve.FastOutSlowIn })
      .id(this.chipId)
      .onClick(() => this.onTap())
  }
}
