/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import common from '@ohos.app.ability.common';
import { RoundButton, Ui, isRight, leave, u } from '../common/Ui';
import { Store } from '../common/Store';
import { lapTime } from '../logic/Time';

interface Watch {
  /** When the current run began, epoch ms; 0 while stopped. */
  since: number;
  /** What earlier runs add up to. */
  before: number;
  /** Total time at each lap, the newest first. */
  laps: number[];
}

interface Lap {
  number: number;
  time: number;
  total: number;
}

const TICK_MS: number = 100;

@Entry
@Component
struct StopwatchPage {
  @State watch: Watch = { since: 0, before: 0, laps: [] };
  @State shown: number = 0;
  private beat: number = -1;

  onPageShow(): void {
    const json: string = Store.read('stopwatch');
    if (json !== '') {
      this.watch = JSON.parse(json) as Watch;
    }
    this.run();
  }

  onPageHide(): void {
    clearInterval(this.beat);
  }

  private elapsed(): number {
    return this.watch.before + (this.watch.since > 0 ? Date.now() - this.watch.since : 0);
  }

  /** A row keeps what it was built with, so everything it shows belongs to the lap and not to its place. */
  private laps(): Lap[] {
    const all: number[] = this.watch.laps;
    return all.map((t: number, i: number): Lap => ({
      number: all.length - i, time: t - (i + 1 < all.length ? all[i + 1] : 0), total: t
    }));
  }

  private run(): void {
    clearInterval(this.beat);
    this.shown = this.elapsed();
    if (this.watch.since > 0) {
      this.beat = setInterval(() => {
        this.shown = this.elapsed();
      }, TICK_MS);
    }
  }

  private set(w: Watch): void {
    this.watch = w;
    Store.write('stopwatch', JSON.stringify(w));
    this.run();
  }

  private toggle(): void {
    const on: boolean = this.watch.since > 0;
    this.set({ since: on ? 0 : Date.now(), before: this.elapsed(), laps: this.watch.laps });
  }

  private second(): void {
    if (this.watch.since > 0) {
      this.set({ since: this.watch.since, before: this.watch.before, laps: [this.elapsed()].concat(this.watch.laps) });
    } else {
      this.set({ since: 0, before: 0, laps: [] });
    }
  }

  build() {
    Column({ space: u(6) }) {
      Text(this.watch.since > 0 ? lapTime(this.shown).slice(0, -1) : lapTime(this.shown))
        .fontSize(u(this.shown >= 3600000 ? 24 : 31))
        .fontWeight(FontWeight.Medium)
        .fontColor(Ui.TEXT)
        .fontFeature('"tnum" on')
        .margin({ top: u(Ui.round ? 18 : 12) })
      Row({ space: u(22) }) {
        RoundButton({ dia: 46, icon: this.watch.since > 0 ? $r('sys.symbol.flag_fill') :
          $r('sys.symbol.arrow_counterclockwise'), active: this.watch.since > 0 || this.shown > 0,
          press: (): void => this.second() })
        RoundButton({ dia: 46, icon: this.watch.since > 0 ? $r('sys.symbol.pause_fill') : $r('sys.symbol.play_fill'),
          color: this.watch.since > 0 ? Ui.RED : Ui.GREEN, press: (): void => this.toggle() })
      }
      List({ space: u(3) }) {
        ForEach(this.laps(), (l: Lap) => {
          ListItem() {
            Row() {
              Text(`${l.number}`).fontSize(u(12)).fontColor(Ui.DIM).width(u(24))
              Text(`+${lapTime(l.time)}`).fontSize(u(12)).fontColor(Ui.ACCENT).layoutWeight(1)
              Text(lapTime(l.total)).fontSize(u(12)).fontColor(Ui.TEXT)
            }
            .width(u(134))
            .height(u(20))
          }
        }, (l: Lap) => `${l.number}/${l.total}`)
      }
      .alignListItem(ListItemAlign.Center)
      .contentEndOffset(u(Ui.listEnd))
      .scrollBar(BarState.Off)
      .width('100%')
      .layoutWeight(1)
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Ui.BLACK)
    .gesture(SwipeGesture({ direction: SwipeDirection.Horizontal }).onAction((e: GestureEvent) => {
      if (isRight(e)) {
        leave(getContext(this) as common.UIAbilityContext);
      }
    }))
  }
}
