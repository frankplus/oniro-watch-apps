import assert from 'node:assert/strict';
import { test } from 'node:test';
import * as T from '../entry/src/main/ets/logic/Time.ts';
import { Calc, evaluate, format } from '../entry/src/main/ets/logic/Calc.ts';

const calc = (keys: string): string => { const c = new Calc(); for (const k of keys) c.press(k); return c.text; };
test('calculator', () => {
  assert.equal(calc('2+3×4='), '14'); assert.equal(calc('0.1+0.2='), '0.3'); assert.equal(calc('5÷0='), 'Error');
  assert.equal(calc('5÷0=7'), '7'); assert.equal(calc('9−−'), '9−'); assert.equal(calc('9×−3='), '−27');
  assert.equal(calc('5−8=×2='), '−6'); assert.equal(calc('200×10%='), '20'); assert.equal(calc('1..5'), '1.5');
  assert.equal(calc('007'), '7'); assert.equal(calc('12<'), '1'); assert.equal(calc('5+×3'), '5×3');
  assert.equal(calc('5+='), '5'); assert.equal(calc('3=4'), '4'); assert.equal(calc('+5'), '5'); assert.equal(calc('9×−+2'), '9+2');
  assert.equal(calc('=')  , ''); assert.equal(calc('−='), 'Error'); assert.equal(format(1 / 3), '0.3333333333');
  assert.equal(calc('999999999999×999999999999='), '1e24'); assert.equal(calc('999999999999×999999999999=+1='), '1e24');
  assert.equal(calc('50%5='), '2.5'); assert.equal(evaluate('10−4−3'), 3); assert.equal(evaluate('100÷10÷2'), 5);
  assert.equal(calc('1÷3='), '0.3333333333'); assert.equal(calc('1÷30000000000='), '3.33333e-11'); assert.equal(calc('1÷30000000000=×3='), '9.99999e-11');
});
test('times', () => {
  assert.equal(T.clock(65), '1:05'); assert.equal(T.clock(3605), '1:00:05'); assert.equal(T.lapTime(61239), '1:01.23');
  assert.equal(T.daysText([1, 2, 3, 4, 5]), 'Weekdays'); assert.equal(T.daysText([0, 6]), 'Weekend'); assert.equal(T.daysText([0, 3]), 'Wed Sun');
  assert.equal(T.untilText(30 * 60000), 'in 30 min'); assert.equal(T.untilText(450 * 60000), 'in 7 h 30 min'); assert.equal(T.untilText(26 * 3600000), 'in 1 d 2 h');
});
test('next alarm', () => {
  const now = new Date(2026, 11, 27, 11, 0).getTime(); // a Sunday
  const n = (h: number, m: number, d: number[]) => T.dayKey(new Date(T.nextAlarm(now, h, m, d))) + ' ' + new Date(T.nextAlarm(now, h, m, d)).getHours();
  assert.equal(n(12, 0, []), '2026-12-27 12'); assert.equal(n(10, 0, []), '2026-12-28 10'); assert.equal(n(11, 0, []), '2026-12-28 11');
  assert.equal(n(10, 0, [0]), '2027-01-03 10'); assert.equal(n(12, 0, [0]), '2026-12-27 12'); assert.equal(n(7, 0, [5]), '2027-01-01 7');
  const dst = new Date(2026, 2, 28, 12, 0).getTime(); // Europe/Rome changes on 29 March
  assert.equal(new Date(T.nextAlarm(dst, 7, 30, [])).getHours(), 7);
});
test('month grid', () => {
  for (const first of [0, 1]) for (let y = 2024; y < 2030; y++) for (let m = 0; m < 12; m++) {
    const g = T.monthGrid(y, m, first); assert.equal(g.length % 7, 0);
    g.forEach((c, i) => { const d = T.fromKey(c.key); assert.equal(d.getDay(), (i + first) % 7); assert.equal(T.dayKey(d), c.key); });
    assert.equal(g.filter(c => c.inMonth).length, new Date(y, m + 1, 0).getDate());
  }
  const dec = T.monthGrid(2026, 11, 1); assert.equal(dec.findIndex(c => c.key === '2026-12-27') % 7, 6);
});
test('world clock', async () => {
  const Z = await import('../entry/src/main/ets/logic/Zones.ts'); const H = 3600000; const now = Date.UTC(2026, 11, 27, 22, 30);
  assert.equal(Z.ZONES.length, 36); Z.ZONES.forEach(z => assert.doesNotThrow(() => new Intl.DateTimeFormat('en', { timeZone: z.id })));
  assert.deepEqual(Z.zoneText(now, 9 * H, H), ['07:30', 'Tomorrow, +8 h']); assert.deepEqual(Z.zoneText(now, -5 * H, H), ['17:30', 'Today, −6 h']);
  assert.deepEqual(Z.zoneText(now, 5.5 * H, H), ['04:00', 'Tomorrow, +4:30 h']); assert.deepEqual(Z.zoneText(now, H, H), ['23:30', 'Today, same time']);
  assert.deepEqual(Z.zoneText(Date.UTC(2026, 11, 27, 2, 0), -10 * H, H), ['16:00', 'Yesterday, −11 h']);
});
test('body', async () => {
  const B = await import('../entry/src/main/ets/logic/Body.ts');
  const t = new Date(2026, 11, 27, 11, 0).getTime(); const day = 86400000;
  let l = B.addReading(B.emptyLog(), 5000, t); assert.equal(l.days['2026-12-27'], 0); // steps from before the app do not count
  l = B.addReading(l, 5300, t); l = B.addReading(l, 5300, t); assert.equal(l.days['2026-12-27'], 300);
  l = B.addReading(l, 40, t); assert.equal(l.days['2026-12-27'], 340); // the hub started again
  l = B.addReading(l, 140, t + day); assert.equal(l.days['2026-12-28'], 100); assert.equal(l.days['2026-12-27'], 340);
  const w = B.week(l, t + day); assert.equal(w.length, 7); assert.equal(w[6].steps, 100); assert.equal(w[5].steps, 340);
  assert.equal(w[6].letter, 'M'); assert.ok(Math.abs(w[5].part - 340 / B.GOAL) < 1e-9);
  for (let i = 0; i < 60; i++) l = B.addReading(l, 200 + i, t + (2 + i) * day); assert.ok(Object.keys(l.days).length <= 31);
  assert.equal(B.grouped(12345), '12\u2009345'); assert.equal(B.grouped(999), '999'); assert.equal(B.kmText(10000), '7.2 km'); assert.equal(B.kcalText(1000), '40 kcal');
  assert.equal(B.compassPoint(359), 'N'); assert.equal(B.compassPoint(23), 'NE'); assert.equal(B.compassPoint(-90), 'W'); assert.equal(B.heading(359.7), 0);
  assert.equal(B.turnTo(350, 10, 1), 370); assert.equal(B.turnTo(370, 350, 1), 350); assert.equal(B.turnTo(-5, 5, 0.5), 0); assert.equal(B.turnTo(725, 0, 1), 720);
  assert.equal(B.disturbed(20, 10, 40), false); assert.equal(B.disturbed(1965, -1215, -669), true);
  let p = B.emptyPulse(); for (const v of [0, 70, 90, 80, 300]) p = B.addPulse(p, v); assert.deepEqual([p.count, p.min, p.max, p.last, B.average(p)], [3, 70, 90, 80, 80]);
  let k = B.begin('Walk', t); k = B.workoutSteps(k, 1000); k = B.workoutSteps(k, 1100); k = B.pauseOrResume(k, t + 60000);
  k = B.workoutSteps(k, 1150); assert.equal(k.steps, 100); assert.equal(B.elapsed(k, t + 90000), 60000);
  k = B.pauseOrResume(k, t + 120000); k = B.workoutSteps(k, 1160); k = B.workoutPulse(k, 120);
  const f = B.finish(k, t + 180000); assert.deepEqual([f.ms, f.steps, f.average], [120000, 110, 120]); assert.equal(B.finishedText(f), '2:00 · 110 steps · 120 bpm');
});
