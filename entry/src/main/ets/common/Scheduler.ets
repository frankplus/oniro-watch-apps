/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import systemTimer from '@ohos.systemTimer';
import wantAgent from '@ohos.app.ability.wantAgent';
import { Store } from './Store';
import { logError } from './Ui';

export type RingKind = 'alarm' | 'timer' | 'event';

export interface Ring {
  /** Names the timer; scheduling the same key again replaces it. */
  key: string;
  kind: RingKind;
  title: string;
}

const BUNDLE: string = 'org.oniroproject.watchapps';
const TIMERS: string = 'timers';

/**
 * Opens the ring page at a given moment. The time service keeps the timer, so this works while the watch sleeps and
 * after our process is gone. A restart of the watch drops the timers; RearmService sets them again.
 */
export class Scheduler {
  /** One change after the other: each reads and writes the table of timers. */
  private static last: Promise<void> = Promise.resolve();

  static set(ring: Ring, at: number): Promise<void> {
    return Scheduler.next(async () => {
      await Scheduler.drop(ring.key);
      const agent = await wantAgent.getWantAgent({
        wants: [{
          bundleName: BUNDLE, abilityName: 'RingAbility',
          parameters: { 'ringKey': ring.key, 'ringKind': ring.kind, 'ringTitle': ring.title, 'ringAt': at }
        }],
        actionType: wantAgent.OperationType.START_ABILITY,
        requestCode: Scheduler.hash(ring.key),
        actionFlags: [wantAgent.WantAgentFlags.UPDATE_PRESENT_FLAG]
      });
      const id: number = await systemTimer.createTimer({
        type: systemTimer.TIMER_TYPE_WAKEUP | systemTimer.TIMER_TYPE_EXACT, repeat: false, wantAgent: agent,
        autoRestore: false, name: ring.key
      });
      await systemTimer.startTimer(id, at);
      const table: Record<string, number> = Scheduler.table();
      table[ring.key] = id;
      Store.write(TIMERS, JSON.stringify(table));
    });
  }

  static clear(key: string): Promise<void> {
    return Scheduler.next(() => Scheduler.drop(key));
  }

  /** Resolves when all changes so far are done. */
  static settled(): Promise<void> {
    return Scheduler.last;
  }

  private static next(job: () => Promise<void>): Promise<void> {
    Scheduler.last = Scheduler.last.then(job).catch((e: Error) => logError('schedule', e));
    return Scheduler.last;
  }

  private static async drop(key: string): Promise<void> {
    const old: Record<string, number> = Scheduler.table();
    const id: number | undefined = old[key];
    if (id === undefined) {
      return;
    }
    const rest: Record<string, number> = {};
    Object.keys(old).forEach((k: string) => {
      if (k !== key) {
        rest[k] = old[k];
      }
    });
    Store.write(TIMERS, JSON.stringify(rest));
    try {
      await systemTimer.stopTimer(id);
      await systemTimer.destroyTimer(id);
    } catch (e) {
      // A timer that already rang, or that a restart removed, is gone.
      logError(`drop ${key}`, e as Error);
    }
  }

  private static table(): Record<string, number> {
    const json: string = Store.read(TIMERS);
    return json === '' ? {} : JSON.parse(json) as Record<string, number>;
  }

  private static hash(s: string): number {
    let h: number = 7;
    for (let i = 0; i < s.length; i++) {
      h = (h * 31 + s.charCodeAt(i)) % 1000000007;
    }
    return h;
  }
}
