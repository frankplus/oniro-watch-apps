/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import common from '@ohos.app.ability.common';
import { PillButton, Ui, u } from '../common/Ui';
import { buzz, stopBuzz } from '../common/Buzz';
import { Ring, Scheduler } from '../common/Scheduler';
import { hhmm } from '../logic/Time';

const BUZZ_MS: number = 700;
const PERIOD_MS: number = 1500;
/** Nobody there: the watch gives up, and an alarm tries again later. */
const GIVE_UP_MS: number = 60000;
const SNOOZE_MIN: number = 5;

@Entry
@Component
struct RingPage {
  @StorageLink('ring') json: string = '';
  @StorageLink('ringCount') @Watch('start') count: number = 0;
  @State now: string = '';
  @State big: boolean = false;
  private beat: number = -1;
  private since: number = 0;

  aboutToAppear(): void {
    this.start();
  }

  aboutToDisappear(): void {
    this.quiet();
  }

  onBackPress(): boolean {
    this.stop();
    return true;
  }

  private ring(): Ring {
    return this.json === '' ? { key: '', kind: 'alarm', title: 'Alarm' } : JSON.parse(this.json) as Ring;
  }

  private start(): void {
    this.quiet();
    this.since = Date.now();
    this.pulse();
    this.beat = setInterval(() => this.pulse(), PERIOD_MS);
  }

  private pulse(): void {
    if (Date.now() - this.since > GIVE_UP_MS) {
      if (this.ring().kind === 'alarm') {
        this.snooze();
      } else {
        this.stop();
      }
      return;
    }
    const d: Date = new Date();
    this.now = hhmm(d.getHours(), d.getMinutes());
    this.big = !this.big;
    buzz(BUZZ_MS);
  }

  private quiet(): void {
    if (this.beat >= 0) {
      clearInterval(this.beat);
      this.beat = -1;
      stopBuzz();
    }
  }

  private stop(): void {
    this.quiet();
    (getContext(this) as common.UIAbilityContext).terminateSelf();
  }

  private snooze(): void {
    Scheduler.set({ key: 'snooze', kind: 'event', title: this.ring().title }, Date.now() + SNOOZE_MIN * 60000);
    this.stop();
  }

  private symbol(): Resource {
    const kind: string = this.ring().kind;
    return kind === 'alarm' ? $r('sys.symbol.alarm_fill') : kind === 'timer' ? $r('sys.symbol.stopwatch_fill') :
      $r('sys.symbol.bell_fill');
  }

  build() {
    Column({ space: u(6) }) {
      SymbolGlyph(this.symbol())
        .fontSize(u(30))
        .fontColor([Ui.ACCENT])
        .scale(this.big ? { x: 1.15, y: 1.15 } : { x: 0.95, y: 0.95 })
        .animation({ duration: 400 })
      Text(this.now).fontSize(u(34)).fontWeight(FontWeight.Medium).fontColor(Ui.TEXT)
      Text(this.ring().title)
        .fontSize(u(14))
        .fontColor(Ui.DIM)
        .maxLines(1)
        .textOverflow({ overflow: TextOverflow.Ellipsis })
        .padding({ left: u(10), right: u(10), bottom: u(4) })
      PillButton({ text: 'Stop', color: Ui.RED, press: (): void => this.stop() })
      if (this.ring().kind === 'alarm' || this.ring().key === 'snooze') {
        PillButton({ text: `Snooze ${SNOOZE_MIN} min`, press: (): void => this.snooze() })
      }
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    .backgroundColor(Ui.BLACK)
  }
}
