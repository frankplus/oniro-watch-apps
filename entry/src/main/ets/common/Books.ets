/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import { Store } from './Store';
import { Scheduler } from './Scheduler';
import { fromKey, nextAlarm } from '../logic/Time';

export interface Alarm {
  id: number;
  h: number;
  m: number;
  days: number[];
  on: boolean;
}

export interface CalEvent {
  id: number;
  day: string;
  h: number;
  m: number;
  title: string;
}

export interface TimerState {
  /** What was set, in seconds. */
  total: number;
  /** When it rings, epoch ms; 0 while it does not run. */
  end: number;
  /** What was left when it was paused, in ms. */
  left: number;
}

export class AlarmBook {
  static load(): Alarm[] {
    const json: string = Store.read('alarms');
    return json === '' ? [] : JSON.parse(json) as Alarm[];
  }

  static save(alarms: Alarm[]): void {
    alarms.sort((a: Alarm, b: Alarm) => a.h * 60 + a.m - b.h * 60 - b.m);
    Store.write('alarms', JSON.stringify(alarms));
  }

  static schedule(a: Alarm): void {
    const key: string = `alarm${a.id}`;
    if (a.on) {
      Scheduler.set({ key: key, kind: 'alarm', title: 'Alarm' }, nextAlarm(Date.now(), a.h, a.m, a.days));
    } else {
      Scheduler.clear(key);
    }
  }

  /** A repeating alarm waits for its next day, any other one is done. */
  static rang(key: string): void {
    const all: Alarm[] = AlarmBook.load();
    const a: Alarm | undefined = all.find((x: Alarm) => `alarm${x.id}` === key);
    if (a !== undefined) {
      a.on = a.days.length > 0;
      AlarmBook.save(all);
      AlarmBook.schedule(a);
    }
  }
}

export class EventBook {
  static load(): CalEvent[] {
    const json: string = Store.read('events');
    return json === '' ? [] : JSON.parse(json) as CalEvent[];
  }

  static save(events: CalEvent[]): void {
    events.sort((a: CalEvent, b: CalEvent) => EventBook.at(a) - EventBook.at(b));
    Store.write('events', JSON.stringify(events));
  }

  static at(e: CalEvent): number {
    const d: Date = fromKey(e.day);
    d.setHours(e.h, e.m, 0, 0);
    return d.getTime();
  }

  static add(e: CalEvent): void {
    const all: CalEvent[] = EventBook.load();
    all.push(e);
    EventBook.save(all);
    if (EventBook.at(e) > Date.now()) {
      Scheduler.set({ key: `event${e.id}`, kind: 'event', title: e.title }, EventBook.at(e));
    }
  }

  static remove(id: number): void {
    EventBook.save(EventBook.load().filter((e: CalEvent) => e.id !== id));
    Scheduler.clear(`event${id}`);
  }
}

export class TimerBook {
  static load(): TimerState {
    const json: string = Store.read('timer');
    return json === '' ? { total: 0, end: 0, left: 0 } : JSON.parse(json) as TimerState;
  }

  static save(t: TimerState): void {
    Store.write('timer', JSON.stringify(t));
    if (t.end > 0) {
      Scheduler.set({ key: 'timer', kind: 'timer', title: 'Timer' }, t.end);
    } else {
      Scheduler.clear('timer');
    }
  }
}

/** After a restart of the watch; it also repairs a changed clock or zone. */
export function rescheduleAll(): Promise<void> {
  AlarmBook.load().filter((a: Alarm) => a.on).forEach((a: Alarm) => AlarmBook.schedule(a));
  EventBook.load().filter((e: CalEvent) => EventBook.at(e) > Date.now()).forEach((e: CalEvent) =>
    Scheduler.set({ key: `event${e.id}`, kind: 'event', title: e.title }, EventBook.at(e)));
  const t: TimerState = TimerBook.load();
  if (t.end > 0) {
    // One that ended while the watch was off rings now.
    TimerBook.save(t);
  }
  return Scheduler.settled();
}
