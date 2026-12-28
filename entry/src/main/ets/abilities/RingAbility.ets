/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import UIAbility from '@ohos.app.ability.UIAbility';
import AbilityConstant from '@ohos.app.ability.AbilityConstant';
import Want from '@ohos.app.ability.Want';
import window from '@ohos.window';
import power from '@ohos.power';
import { Store } from '../common/Store';
import { Ui, logError } from '../common/Ui';
import { AlarmBook, TimerBook } from '../common/Books';
import { Ring, RingKind } from '../common/Scheduler';

/** The time service starts this when an alarm, a timer or an event is due. */
export default class RingAbility extends UIAbility {
  onCreate(want: Want, param: AbilityConstant.LaunchParam): void {
    Store.init(this.context);
    this.ring(want);
  }

  onNewWant(want: Want, param: AbilityConstant.LaunchParam): void {
    this.ring(want);
  }

  onWindowStageCreate(stage: window.WindowStage): void {
    Ui.init();
    stage.loadContent('pages/RingPage').then(() => {
      const w: window.Window = stage.getMainWindowSync();
      w.setWindowBackgroundColor(Ui.BLACK);
      return w.setWindowKeepScreenOn(true);
    }).catch((e: Error) => logError('load ring', e));
  }

  private ring(want: Want): void {
    const p: Record<string, Object> = want.parameters ?? {};
    const ring: Ring = {
      key: p['ringKey'] as string ?? '', kind: p['ringKind'] as RingKind ?? 'alarm',
      title: p['ringTitle'] as string ?? 'Alarm'
    };
    if (ring.kind === 'alarm') {
      AlarmBook.rang(ring.key);
    } else if (ring.kind === 'timer') {
      const total: number = TimerBook.load().total;
      TimerBook.save({ total: total, end: 0, left: 0 });
    }
    // The number makes a second ring of the same kind a change that the page sees.
    AppStorage.setOrCreate<string>('ring', JSON.stringify(ring));
    AppStorage.setOrCreate<number>('ringCount', (AppStorage.get<number>('ringCount') ?? 0) + 1);
    try {
      power.wakeup('watch_ring');
    } catch (e) {
      logError('wake up', e as Error);
    }
  }
}
