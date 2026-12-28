/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import common from '@ohos.app.ability.common';
import { Ui, isRight, leave, u } from '../common/Ui';
import { Calc } from '../logic/Calc';

const KEYS: string[] = ['C', '<', '%', '÷', '7', '8', '9', '×', '4', '5', '6', '−', '1', '2', '3', '+', '0', '.', '='];

@Entry
@Component
struct CalculatorPage {
  @State text: string = '';
  private calc: Calc = new Calc();

  private color(key: string): string {
    if (key === '=') {
      return Ui.BLUE;
    }
    return '÷×−+'.indexOf(key) >= 0 ? '#40FFB703' : 'C<%'.indexOf(key) >= 0 ? '#40FFFFFF' : Ui.TILE;
  }

  build() {
    Column({ space: u(4) }) {
      Text(this.text === '' ? '0' : this.text)
        .fontSize(u(this.text.length > 14 ? 15 : this.text.length > 9 ? 19 : 25))
        .fontColor(Ui.TEXT)
        .maxLines(1)
        // The end is what was typed last.
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .ellipsisMode(EllipsisMode.START)
        .textAlign(Ui.round ? TextAlign.Center : TextAlign.End)
        .width(u(Ui.round ? 110 : 144))
        .height(u(32))
      Grid() {
        ForEach(KEYS, (key: string) => {
          GridItem() {
            Text(key === '<' ? '⌫' : key)
              .fontSize(u(17))
              .fontColor(Ui.TEXT)
              .textAlign(TextAlign.Center)
              .width('100%')
              .height('100%')
              .borderRadius(u(12))
              .backgroundColor(this.color(key))
              .stateStyles({ pressed: { .opacity(0.5) }, normal: { .opacity(1) } })
              .onClick(() => {
                this.calc.press(key);
                this.text = this.calc.text;
              })
          }
          .columnStart(key === '=' ? 2 : -1)
          .columnEnd(key === '=' ? 3 : -1)
        }, (key: string) => key)
      }
      .columnsTemplate('1fr 1fr 1fr 1fr')
      .rowsTemplate('1fr 1fr 1fr 1fr 1fr')
      .columnsGap(u(3))
      .rowsGap(u(3))
      // The outer keys of the last row have to stay clear of a round edge.
      .width(u(Ui.round ? 140 : 152))
      .height(u(Ui.round ? 124 : 134))
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Ui.BLACK)
    .gesture(SwipeGesture({ direction: SwipeDirection.Horizontal }).onAction((e: GestureEvent) => {
      if (isRight(e)) {
        leave(getContext(this) as common.UIAbilityContext);
      }
    }))
  }
}
