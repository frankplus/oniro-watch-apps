/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

export const DAY_MS: number = 86400000;

export const DAYS: string[] = ['Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'];
export const MONTHS: string[] = ['January', 'February', 'March', 'April', 'May', 'June', 'July', 'August',
  'September', 'October', 'November', 'December'];

export function two(n: number): string {
  return n < 10 ? `0${n}` : `${n}`;
}

export function hhmm(h: number, m: number): string {
  return `${two(h)}:${two(m)}`;
}

/** 65 s -> 1:05, 3605 s -> 1:00:05 */
export function clock(totalSeconds: number): string {
  const s: number = Math.max(0, Math.floor(totalSeconds));
  const h: number = Math.floor(s / 3600);
  const m: number = Math.floor(s / 60) % 60;
  return h > 0 ? `${h}:${two(m)}:${two(s % 60)}` : `${m}:${two(s % 60)}`;
}

/** The stopwatch: minutes, seconds and hundredths. */
export function lapTime(ms: number): string {
  const t: number = Math.max(0, Math.floor(ms));
  return `${clock(t / 1000)}.${two(Math.floor(t / 10) % 100)}`;
}

/** A time zone that is ahead shows a larger wall clock; built from parts so that DST shifts stay right. */
function at(base: Date, addDays: number, h: number, m: number): number {
  return new Date(base.getFullYear(), base.getMonth(), base.getDate() + addDays, h, m, 0, 0).getTime();
}

/** When an alarm rings next. `days` holds 0 (Sunday) to 6; empty means once, today or tomorrow. */
export function nextAlarm(now: number, h: number, m: number, days: number[]): number {
  const base: Date = new Date(now);
  for (let i = 0; i <= 7; i++) {
    const t: number = at(base, i, h, m);
    if (t > now && (days.length === 0 || days.indexOf(new Date(t).getDay()) >= 0)) {
      return t;
    }
  }
  return at(base, 1, h, m);
}

export function daysText(days: number[]): string {
  if (days.length === 0) {
    return 'Once';
  }
  if (days.length === 7) {
    return 'Every day';
  }
  const has = (d: number): boolean => days.indexOf(d) >= 0;
  if (days.length === 5 && !has(0) && !has(6)) {
    return 'Weekdays';
  }
  if (days.length === 2 && has(0) && has(6)) {
    return 'Weekend';
  }
  return [1, 2, 3, 4, 5, 6, 0].filter((d: number) => has(d)).map((d: number) => DAYS[d].substring(0, 3)).join(' ');
}

/** "in 7 h 30 min" */
export function untilText(ms: number): string {
  const min: number = Math.max(1, Math.ceil(ms / 60000));
  const d: number = Math.floor(min / 1440);
  const h: number = Math.floor(min / 60) % 24;
  if (d > 0) {
    return `in ${d} d ${h} h`;
  }
  return h > 0 ? `in ${h} h ${min % 60} min` : `in ${min} min`;
}

export interface MonthCell {
  day: number;
  /** yyyy-mm-dd */
  key: string;
  inMonth: boolean;
  weekend: boolean;
}

export function dayKey(d: Date): string {
  return `${d.getFullYear()}-${two(d.getMonth() + 1)}-${two(d.getDate())}`;
}

export function fromKey(key: string): Date {
  const p: string[] = key.split('-');
  return new Date(Number(p[0]), Number(p[1]) - 1, Number(p[2]));
}

/** Whole weeks that cover a month; the first column is `firstDay` (0 Sunday, 1 Monday). */
export function monthGrid(year: number, month: number, firstDay: number): MonthCell[] {
  const lead: number = (new Date(year, month, 1).getDay() - firstDay + 7) % 7;
  const length: number = new Date(year, month + 1, 0).getDate();
  const cells: MonthCell[] = [];
  const total: number = Math.ceil((lead + length) / 7) * 7;
  for (let i = 0; i < total; i++) {
    const d: Date = new Date(year, month, 1 - lead + i);
    cells.push({
      day: d.getDate(), key: dayKey(d), inMonth: d.getMonth() === ((month % 12) + 12) % 12,
      weekend: d.getDay() === 0 || d.getDay() === 6
    });
  }
  return cells;
}
