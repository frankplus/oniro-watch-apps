/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import { Ui, u } from './Ui';
import { two } from '../logic/Time';

export function numbers(count: number): string[] {
  return Array.from<number, string>({ length: count }, (_: number, i: number) => two(i));
}

/** Two wheels: hours and minutes, or any other pair of ranges. */
@Component
export struct TimeWheel {
  @Prop first: number = 0;
  @Prop second: number = 0;
  ranges: string[][] = [numbers(24), numbers(60)];
  changed: (first: number, second: number) => void = () => {};

  build() {
    TextPicker({ range: this.ranges, selected: [this.first, this.second] })
      .defaultPickerItemHeight(u(30))
      .canLoop(true)
      .selectedTextStyle({ color: Ui.ACCENT, font: { size: u(24), weight: FontWeight.Medium } })
      .textStyle({ color: Ui.TEXT, font: { size: u(17) } })
      .disappearTextStyle({ color: Ui.DIM, font: { size: u(13) } })
      .divider(null)
      .width(u(120))
      .height(u(88))
      .onChange((_: string | string[], index: number | number[]) => {
        const i: number[] = index as number[];
        this.changed(i[0], i[1]);
      })
  }
}
