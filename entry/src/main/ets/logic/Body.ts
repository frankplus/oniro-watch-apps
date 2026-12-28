/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import { clock, dayKey, fromKey } from './Time';

/** What the step counter adds up to. The hub counts from its own start, so only differences mean anything. */
export interface StepLog {
  /** The hub's count when it was last read; -1 before the first time. */
  seen: number;
  /** Steps per day, the key is yyyy-mm-dd. */
  days: Record<string, number>;
}

export const GOAL: number = 8000;
const KEEP_DAYS: number = 30;
/** Averages for walking; good enough for a rough figure without asking for height and weight. */
const METRES_PER_STEP: number = 0.72;
const KCAL_PER_STEP: number = 0.04;

export function emptyLog(): StepLog {
  return { seen: -1, days: {} };
}

/** Steps since the previous reading. A smaller count means that the hub started again. */
export function stepsBetween(before: number, now: number): number {
  if (before < 0) {
    return 0;
  }
  return now >= before ? now - before : now;
}

export function addReading(log: StepLog, count: number, now: number): StepLog {
  const days: Record<string, number> = {};
  Object.keys(log.days).sort().slice(-KEEP_DAYS).forEach((k: string) => {
    days[k] = log.days[k];
  });
  const today: string = dayKey(new Date(now));
  days[today] = (days[today] ?? 0) + stepsBetween(log.seen, count);
  return { seen: count, days: days };
}

export interface DayBar {
  key: string;
  /** M T W T F S S */
  letter: string;
  steps: number;
  /** 0 to 1, of the best day or the goal, whichever is higher. */
  part: number;
}

/** The last seven days, today last. */
export function week(log: StepLog, now: number): DayBar[] {
  const out: DayBar[] = [];
  const base: Date = fromKey(dayKey(new Date(now)));
  let top: number = GOAL;
  for (let i = 6; i >= 0; i--) {
    const d: Date = new Date(base.getFullYear(), base.getMonth(), base.getDate() - i);
    const n: number = log.days[dayKey(d)] ?? 0;
    top = Math.max(top, n);
    out.push({ key: dayKey(d), letter: 'SMTWTFS'.charAt(d.getDay()), steps: n, part: 0 });
  }
  out.forEach((b: DayBar) => {
    b.part = b.steps / top;
  });
  return out;
}

export function kmText(steps: number): string {
  return `${(steps * METRES_PER_STEP / 1000).toFixed(steps * METRES_PER_STEP >= 100000 ? 0 : 1)} km`;
}

export function kcalText(steps: number): string {
  return `${Math.round(steps * KCAL_PER_STEP)} kcal`;
}

/** 12345 -> 12 345 */
export function grouped(n: number): string {
  return `${Math.round(n)}`.replace(/\B(?=(\d{3})+(?!\d))/g, '\u2009');
}

const POINTS: string[] = ['N', 'NE', 'E', 'SE', 'S', 'SW', 'W', 'NW'];

export function heading(degrees: number): number {
  return ((Math.round(degrees) % 360) + 360) % 360;
}

export function compassPoint(degrees: number): string {
  return POINTS[Math.round(heading(degrees) / 45) % 8];
}

/** Moves `shown` towards `target` the short way round, so that a dial never spins through 360. The result may leave 0..360. */
export function turnTo(shown: number, target: number, share: number): number {
  const diff: number = ((target - shown) % 360 + 540) % 360 - 180;
  return shown + diff * share;
}

/** The earth's field is 25 to 65 microtesla; much more means a magnet or a charger. */
export function disturbed(x: number, y: number, z: number): boolean {
  const f: number = Math.sqrt(x * x + y * y + z * z);
  return f > 100 || f < 15;
}

/** Heart rate values of one session. */
export interface Pulse {
  count: number;
  sum: number;
  min: number;
  max: number;
  last: number;
}

export function emptyPulse(): Pulse {
  return { count: 0, sum: 0, min: 0, max: 0, last: 0 };
}

export function believable(bpm: number): boolean {
  return bpm >= 30 && bpm <= 230;
}

export function addPulse(p: Pulse, bpm: number): Pulse {
  if (!believable(bpm)) {
    return p;
  }
  return {
    count: p.count + 1, sum: p.sum + bpm, last: Math.round(bpm),
    min: p.count === 0 ? Math.round(bpm) : Math.min(p.min, Math.round(bpm)), max: Math.max(p.max, Math.round(bpm))
  };
}

export function average(p: Pulse): number {
  return p.count === 0 ? 0 : Math.round(p.sum / p.count);
}

export interface Workout {
  kind: string;
  /** Epoch ms of the start. */
  start: number;
  /** When the current stretch began; 0 while paused. */
  since: number;
  /** Milliseconds of the earlier stretches. */
  before: number;
  steps: number;
  /** The hub's count at the last reading that counted; -1 right after a start or a pause. */
  seen: number;
  pulse: Pulse;
}

export interface Finished {
  kind: string;
  start: number;
  ms: number;
  steps: number;
  average: number;
  max: number;
}

export function begin(kind: string, now: number): Workout {
  return { kind: kind, start: now, since: now, before: 0, steps: 0, seen: -1, pulse: emptyPulse() };
}

export function elapsed(w: Workout, now: number): number {
  return w.before + (w.since > 0 ? Math.max(0, now - w.since) : 0);
}

/** Steps while paused do not count. */
export function workoutSteps(w: Workout, count: number): Workout {
  const n: Workout = copy(w);
  if (w.since > 0) {
    n.steps = w.steps + stepsBetween(w.seen, count);
  }
  n.seen = count;
  return n;
}

export function workoutPulse(w: Workout, bpm: number): Workout {
  const n: Workout = copy(w);
  n.pulse = addPulse(w.pulse, bpm);
  return n;
}

export function pauseOrResume(w: Workout, now: number): Workout {
  const n: Workout = copy(w);
  n.before = elapsed(w, now);
  n.since = w.since > 0 ? 0 : now;
  return n;
}

export function finish(w: Workout, now: number): Finished {
  return {
    kind: w.kind, start: w.start, ms: elapsed(w, now), steps: w.steps, average: average(w.pulse), max: w.pulse.max
  };
}

function copy(w: Workout): Workout {
  return {
    kind: w.kind, start: w.start, since: w.since, before: w.before, steps: w.steps, seen: w.seen, pulse: w.pulse
  };
}

/** "32:10 · 4 120 steps · 121 bpm" */
export function finishedText(f: Finished): string {
  const parts: string[] = [clock(f.ms / 1000)];
  if (f.steps > 0) {
    parts.push(`${grouped(f.steps)} steps`);
  }
  if (f.average > 0) {
    parts.push(`${f.average} bpm`);
  }
  return parts.join(' · ');
}
