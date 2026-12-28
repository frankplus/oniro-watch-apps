/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import abilityAccessCtrl, { Permissions } from '@ohos.abilityAccessCtrl';
import common from '@ohos.app.ability.common';
import sensor from '@ohos.sensor';
import { Store } from './Store';
import { logError } from './Ui';
import { StepLog, addReading, emptyLog } from '../logic/Body';

export const STEPS: Permissions = 'ohos.permission.ACTIVITY_MOTION';
export const HEART: Permissions = 'ohos.permission.READ_HEALTH_DATA';

/** The stock permission dialog does not open on watches and then never answers. */
const NO_ANSWER_MS: number = 30000;

/** Asks the first time; later it only tells what the user chose. */
export async function allowed(context: common.UIAbilityContext, names: Permissions[]): Promise<boolean[]> {
  const manager = abilityAccessCtrl.createAtManager();
  const now = (): boolean[] => names.map((n: Permissions) =>
    manager.checkAccessTokenSync(context.applicationInfo.accessTokenId, n) ===
      abilityAccessCtrl.GrantStatus.PERMISSION_GRANTED);
  try {
    if (now().every((ok: boolean) => ok)) {
      return now();
    }
    let timer: number = -1;
    await Promise.race([manager.requestPermissionsFromUser(context, names), new Promise<void>((done) => {
      timer = setTimeout(done, NO_ANSWER_MS);
    })]);
    clearTimeout(timer);
  } catch (e) {
    logError('permission', e as Error);
  }
  return now();
}

/** The day totals that the Activity app shows; every reading of the counter goes through here. */
export class StepBook {
  static load(): StepLog {
    const json: string = Store.read('steps');
    return json === '' ? emptyLog() : JSON.parse(json) as StepLog;
  }

  static add(count: number): StepLog {
    const log: StepLog = addReading(StepBook.load(), count, Date.now());
    Store.write('steps', JSON.stringify(log));
    return log;
  }
}

/**
 * One listener per sensor and page. The driver repeats the last value of the step counter to a new listener.
 * Each function returns whether the watch has the sensor and lets us use it.
 */
export class Body {
  private onSteps = (d: sensor.PedometerResponse): void => this.steps(d.steps);
  private onHeart = (d: sensor.HeartRateResponse): void => this.heart(d.heartRate);
  private steps: (count: number) => void = () => {};
  private heart: (bpm: number) => void = () => {};

  watchSteps(f: (count: number) => void): boolean {
    this.steps = f;
    try {
      sensor.on(sensor.SensorId.PEDOMETER, this.onSteps);
      return true;
    } catch (e) {
      logError('steps', e as Error);
      return false;
    }
  }

  watchHeart(f: (bpm: number) => void): boolean {
    this.heart = f;
    try {
      sensor.on(sensor.SensorId.HEART_RATE, this.onHeart, { interval: 1000000000 });
      return true;
    } catch (e) {
      logError('heart', e as Error);
      return false;
    }
  }

  stop(): void {
    try {
      sensor.off(sensor.SensorId.PEDOMETER, this.onSteps);
    } catch (e) {
      logError('steps off', e as Error);
    }
    try {
      sensor.off(sensor.SensorId.HEART_RATE, this.onHeart);
    } catch (e) {
      logError('heart off', e as Error);
    }
  }
}
