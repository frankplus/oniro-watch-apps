/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import common from '@ohos.app.ability.common';
import sensor from '@ohos.sensor';
import { Ui, isRight, keepOn, leave, logError, u } from '../common/Ui';
import { compassPoint, disturbed, heading, turnTo } from '../logic/Body';

const TICKS: number[] = Array.from({ length: 24 }, (v: undefined, i: number) => i * 15);
const NAMES: string[] = ['N', 'E', 'S', 'W'];

@Entry
@Component
struct CompassPage {
  /** May leave 0 to 360, see turnTo(). */
  @State dial: number = 0;
  @State ready: boolean = false;
  @State noisy: boolean = false;
  @State missing: boolean = false;
  private onTurn = (d: sensor.OrientationResponse): void => {
    this.dial = this.ready ? turnTo(this.dial, d.alpha, 0.35) : d.alpha;
    this.ready = true;
  };
  private onField = (d: sensor.MagneticFieldResponse): void => {
    this.noisy = disturbed(d.x, d.y, d.z);
  };

  onPageShow(): void {
    try {
      sensor.on(sensor.SensorId.ORIENTATION, this.onTurn, { interval: 50000000 });
      sensor.on(sensor.SensorId.MAGNETIC_FIELD, this.onField, { interval: 200000000 });
      keepOn(getContext(this), true);
    } catch (e) {
      this.missing = true;
      logError('compass', e as Error);
    }
  }

  onPageHide(): void {
    try {
      sensor.off(sensor.SensorId.ORIENTATION, this.onTurn);
      sensor.off(sensor.SensorId.MAGNETIC_FIELD, this.onField);
      keepOn(getContext(this), false);
    } catch (e) {
      logError('compass off', e as Error);
    }
  }

  build() {
    Stack() {
      Stack() {
        ForEach(TICKS, (a: number) => {
          Column() {
            Column()
              .width(u(a % 90 === 0 ? 3 : 1.5))
              .height(u(a % 45 === 0 ? 9 : 5))
              .backgroundColor(a === 0 ? Ui.RED : Ui.DIM)
          }
          .width(u(3))
          .height('100%')
          .justifyContent(FlexAlign.Start)
          .rotate({ angle: a })
        }, (a: number) => `${a}`)
        ForEach(NAMES, (n: string, i: number) => {
          Text(n)
            .fontSize(u(17))
            .fontWeight(FontWeight.Medium)
            .fontColor(i === 0 ? Ui.RED : Ui.TEXT)
            .rotate({ angle: this.dial })
            .translate({ x: u(52) * Math.sin(i * Math.PI / 2), y: -u(52) * Math.cos(i * Math.PI / 2) })
        }, (n: string) => n)
      }
      .width(u(156))
      .height(u(156))
      .rotate({ angle: -this.dial })

      Polygon({ width: u(12), height: u(9) })
        .points([[0, 0], [u(12), 0], [u(6), u(9)]])
        .fill(Ui.ACCENT)
        .translate({ y: -u(82) })
      Column() {
        Text(this.ready ? `${heading(this.dial)}°` : '--')
          .fontSize(u(27))
          .fontWeight(FontWeight.Medium)
          .fontColor(Ui.TEXT)
          .fontFeature('"tnum" on')
        Text(this.ready ? compassPoint(this.dial) : (this.missing ? 'No compass' : ''))
          .fontSize(u(13)).fontColor(Ui.DIM)
        Text(this.noisy ? 'Magnet nearby' : '').fontSize(u(10)).fontColor(Ui.ACCENT).height(u(13))
      }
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
