/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import common from '@ohos.app.ability.common';
import { PillButton, RoundButton, Title, Ui, isRight, leave, u } from '../common/Ui';
import { TimerBook, TimerState } from '../common/Books';
import { TimeWheel, numbers } from '../common/TimeWheel';
import { clock } from '../logic/Time';

const PRESETS: number[] = [1, 3, 5, 10, 15, 30];

@Entry
@Component
struct TimerPage {
  @State timer: TimerState = { total: 0, end: 0, left: 0 };
  /** What is left, in ms; 0 shows the choice of times. */
  @State left: number = 0;
  @State custom: boolean = false;
  @State min: number = 2;
  @State sec: number = 0;
  private beat: number = -1;

  onPageShow(): void {
    this.timer = TimerBook.load();
    this.tick();
    this.run();
  }

  onPageHide(): void {
    clearInterval(this.beat);
  }

  onBackPress(): boolean {
    const was: boolean = this.custom;
    this.custom = false;
    return was;
  }

  private run(): void {
    clearInterval(this.beat);
    if (this.timer.end > 0) {
      this.beat = setInterval(() => this.tick(), 250);
    }
  }

  private tick(): void {
    // The ring page stops the timer in the store when it is due.
    this.left = this.timer.end > 0 ? Math.max(0, this.timer.end - Date.now()) : this.timer.left;
    if (this.timer.end > 0 && this.left === 0) {
      clearInterval(this.beat);
      this.timer = { total: this.timer.total, end: 0, left: 0 };
    }
  }

  private set(t: TimerState): void {
    this.timer = t;
    TimerBook.save(t);
    this.custom = false;
    this.tick();
    this.run();
  }

  private start(seconds: number): void {
    if (seconds > 0) {
      this.set({ total: seconds, end: Date.now() + seconds * 1000, left: 0 });
    }
  }

  private toggle(): void {
    if (this.timer.end > 0) {
      this.set({ total: this.timer.total, end: 0, left: this.left });
    } else {
      this.set({ total: this.timer.total, end: Date.now() + this.left, left: 0 });
    }
  }

  @Builder
  choice() {
    Column({ space: u(7) }) {
      Title({ text: 'Timer' })
      Grid() {
        ForEach(PRESETS, (m: number) => {
          GridItem() {
            Column() {
              Text(`${m}`).fontSize(u(18)).fontColor(Ui.TEXT)
              Text('min').fontSize(u(9)).fontColor(Ui.DIM)
            }
            .width(u(46))
            .height(u(46))
            .borderRadius(u(23))
            .justifyContent(FlexAlign.Center)
            .backgroundColor(Ui.TILE)
            .onClick(() => this.start(m * 60))
          }
        }, (m: number) => `${m}`)
      }
      .columnsTemplate('1fr 1fr 1fr')
      .rowsTemplate('1fr 1fr')
      .width(u(150))
      .height(u(100))
      PillButton({ text: 'Other', wide: 110, color: Ui.BLUE, press: (): void => {
        this.custom = true;
      } })
    }
  }

  @Builder
  wheel() {
    Column({ space: u(6) }) {
      Text('min : s').fontSize(u(11)).fontColor(Ui.DIM)
      TimeWheel({ first: this.min, second: this.sec, ranges: [numbers(100), numbers(60)],
        changed: (min: number, sec: number): void => {
          this.min = min;
          this.sec = sec;
        } })
      PillButton({ text: 'Start', color: Ui.GREEN, press: (): void => this.start(this.min * 60 + this.sec) })
    }
  }

  @Builder
  running() {
    Column({ space: u(8) }) {
      Stack() {
        Progress({ value: this.left / 1000, total: Math.max(1, this.timer.total), type: ProgressType.Ring })
          .width(u(118))
          .height(u(118))
          .color(this.timer.end > 0 ? Ui.ACCENT : Ui.DIM)
          .backgroundColor(Ui.TILE)
          .style({ strokeWidth: u(7) })
        Text(clock(Math.ceil(this.left / 1000)))
          .fontSize(u(this.left >= 3600000 ? 22 : 28))
          .fontWeight(FontWeight.Medium)
          .fontColor(Ui.TEXT)
      }
      Row({ space: u(20) }) {
        RoundButton({ icon: $r('sys.symbol.xmark'), press: (): void =>
          this.set({ total: this.timer.total, end: 0, left: 0 }) })
        RoundButton({ icon: this.timer.end > 0 ? $r('sys.symbol.pause_fill') : $r('sys.symbol.play_fill'),
          color: this.timer.end > 0 ? Ui.TILE : Ui.GREEN, press: (): void => this.toggle() })
      }
    }
  }

  build() {
    Stack() {
      if (this.left > 0) {
        this.running()
      } else if (this.custom) {
        this.wheel()
      } else {
        this.choice()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Ui.BLACK)
    .gesture(SwipeGesture({ direction: SwipeDirection.Horizontal }).onAction((e: GestureEvent) => {
      if (isRight(e)) {
        if (this.custom) {
          this.custom = false;
        } else {
          leave(getContext(this) as common.UIAbilityContext);
        }
      }
    }))
  }
}
