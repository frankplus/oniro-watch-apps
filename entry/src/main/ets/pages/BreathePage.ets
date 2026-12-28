/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import common from '@ohos.app.ability.common';
import { PillButton, Title, Ui, isRight, keepOn, leave, u } from '../common/Ui';
import { buzz } from '../common/Buzz';
import { clock } from '../logic/Time';

const IN_MS: number = 4000;
const OUT_MS: number = 6000;
const PETALS: number[] = [0, 60, 120, 180, 240, 300];

@Entry
@Component
struct BreathePage {
  @State running: boolean = false;
  @State done: boolean = false;
  @State inhale: boolean = false;
  @State left: number = 0;
  private end: number = 0;
  private phase: number = -1;
  private beat: number = -1;

  onPageHide(): void {
    this.stop();
  }

  private start(minutes: number): void {
    this.end = Date.now() + minutes * 60000;
    this.left = minutes * 60;
    this.running = true;
    this.done = false;
    keepOn(getContext(this), true);
    this.beat = setInterval(() => {
      this.left = Math.max(0, Math.round((this.end - Date.now()) / 1000));
    }, 1000);
    // The first frame shows the small flower, so that the first breath grows from it.
    this.phase = setTimeout(() => this.breathe(true), 100);
  }

  private breathe(inhale: boolean): void {
    if (Date.now() >= this.end) {
      this.stop();
      this.done = true;
      buzz(400, 'physicalFeedback');
      return;
    }
    buzz(inhale ? 120 : 60, 'physicalFeedback');
    const ms: number = inhale ? IN_MS : OUT_MS;
    this.getUIContext().animateTo({ duration: ms, curve: Curve.EaseInOut }, () => {
      this.inhale = inhale;
    });
    this.phase = setTimeout(() => this.breathe(!inhale), ms);
  }

  private stop(): void {
    clearTimeout(this.phase);
    clearInterval(this.beat);
    if (this.running) {
      keepOn(getContext(this), false);
    }
    this.running = false;
    this.inhale = false;
  }

  build() {
    Stack() {
      if (this.running) {
        Stack() {
          ForEach(PETALS, (a: number) => {
            Circle()
              .width(u(52))
              .height(u(52))
              .fill('#5A3FD0D0')
              .translate({
                x: u(26) * Math.sin(a * Math.PI / 180), y: -u(26) * Math.cos(a * Math.PI / 180)
              })
          }, (a: number) => `${a}`)
        }
        .scale(this.inhale ? { x: 1.35, y: 1.35 } : { x: 0.6, y: 0.6 })
        .rotate({ angle: this.inhale ? 60 : 0 })

        Column() {
          Text(this.inhale ? 'Breathe in' : 'Breathe out').fontSize(u(15)).fontColor(Ui.TEXT)
          Text(clock(this.left)).fontSize(u(12)).fontColor(Ui.DIM)
        }
      } else {
        Column({ space: u(7) }) {
          Title({ text: this.done ? 'Well done' : 'Breathe' })
          PillButton({ text: '1 minute', press: (): void => this.start(1) })
          PillButton({ text: '3 minutes', press: (): void => this.start(3) })
          PillButton({ text: '5 minutes', press: (): void => this.start(5) })
        }
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Ui.BLACK)
    .gesture(SwipeGesture({ direction: SwipeDirection.Horizontal }).onAction((e: GestureEvent) => {
      if (isRight(e)) {
        if (this.running) {
          this.stop();
        } else {
          leave(getContext(this) as common.UIAbilityContext);
        }
      }
    }))
  }
}
