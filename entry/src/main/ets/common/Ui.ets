/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import display from '@ohos.display';
import hilog from '@ohos.hilog';
import common from '@ohos.app.ability.common';
import window from '@ohos.window';

/** Colours and sizes shared by the watch apps. Lengths are written for a 160 vp wide screen, see u(). */
export class Ui {
  static readonly ACCENT: string = '#FFB703';
  static readonly TEXT: string = '#EDF2F4';
  static readonly DIM: string = '#A9B4C2';
  static readonly TILE: string = '#26FFFFFF';
  static readonly BLUE: string = '#1F6FEB';
  static readonly GREEN: string = '#2FA84F';
  static readonly RED: string = '#E84026';
  static readonly BLACK: string = '#000000';
  static unit: number = 1;
  static round: boolean = false;
  /** Room at both ends of a list, so that the first and the last row can reach the wide part of a round screen. */
  static listEnd: number = 8;

  static init(): void {
    const d: display.Display = display.getDefaultDisplaySync();
    Ui.round = d.screenShape === display.ScreenShape.ROUND;
    Ui.unit = Math.min(d.width, d.height) / d.densityPixels / 160 * (Ui.round ? 0.78 : 1);
    Ui.listEnd = Ui.round ? 40 : 8;
  }
}

/** A length in vp that fits the screen. */
export function u(n: number): number {
  return n * Ui.unit;
}

export function logError(what: string, e: Error): void {
  hilog.error(0x0A60, 'WatchApps', '%{public}s: %{public}s', what, e?.message ?? JSON.stringify(e));
}

/** Keeps the screen on while a page needs to be watched without touching it. */
export function keepOn(context: common.Context, on: boolean): void {
  window.getLastWindow(context).then((w: window.Window) => w.setWindowKeepScreenOn(on))
    .catch((e: Error) => logError('keep on', e));
}

/** Swiping right on the first page of an app goes back to the watch face. */
export function leave(context: common.UIAbilityContext): void {
  context.moveAbilityToBackground().catch((e: Error) => logError('leave', e));
}

/** SwipeGesture reports 0 degrees for a finger that moves to the right. */
export function isRight(e: GestureEvent): boolean {
  return Math.abs(e.angle) < 45;
}

@Component
export struct Title {
  @Prop text: string = '';

  build() {
    Text(this.text)
      .fontSize(u(14))
      .fontWeight(FontWeight.Medium)
      .fontColor(Ui.TEXT)
      .maxLines(1)
      .textOverflow({ overflow: TextOverflow.Ellipsis })
      .textAlign(TextAlign.Center)
      .width('80%')
      .height(u(26))
  }
}

/** A disc with a symbol, the main control of most pages. */
@Component
export struct RoundButton {
  @Prop icon: Resource = $r('sys.symbol.plus');
  @Prop color: ResourceColor = Ui.TILE;
  @Prop dia: number = 40;
  @Prop active: boolean = true;
  press: () => void = () => {};

  build() {
    Column() {
      SymbolGlyph(this.icon).fontSize(u(this.dia * 0.5)).fontColor([Ui.TEXT])
    }
    .width(u(this.dia))
    .height(u(this.dia))
    .borderRadius(u(this.dia / 2))
    .justifyContent(FlexAlign.Center)
    .backgroundColor(this.color)
    .opacity(this.active ? 1 : 0.35)
    .onClick(() => {
      if (this.active) {
        this.press();
      }
    })
  }
}

@Component
export struct PillButton {
  @Prop text: string = '';
  @Prop color: ResourceColor = Ui.TILE;
  @Prop wide: number = 130;
  press: () => void = () => {};

  build() {
    Text(this.text)
      .fontSize(u(13))
      .fontColor(Ui.TEXT)
      .textAlign(TextAlign.Center)
      .width(u(this.wide))
      .height(u(32))
      .borderRadius(u(16))
      .backgroundColor(this.color)
      .onClick(() => this.press())
  }
}

/** What to say when there is nothing to show yet. */
@Component
export struct Hint {
  @Prop text: string = '';

  build() {
    Text(this.text)
      .fontSize(u(12))
      .fontColor(Ui.DIM)
      .textAlign(TextAlign.Center)
      .width('84%')
      .padding({ top: u(10), bottom: u(10) })
  }
}
