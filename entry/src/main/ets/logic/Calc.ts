/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

/** A pocket calculator: one line of input, the usual precedence. */
export class Calc {
  text: string = '';
  /** The result stays on screen; a digit starts over, an operator goes on with it. */
  private done: boolean = false;

  press(key: string): void {
    if (key === 'C') {
      this.text = '';
      this.done = false;
    } else if (key === '<') {
      this.text = this.done || this.text === ERROR ? '' : this.text.slice(0, -1);
      this.done = false;
    } else if (key === '=') {
      this.equals();
    } else if (OPERATORS.indexOf(key) >= 0) {
      this.operator(key);
    } else {
      this.digit(key);
    }
  }

  private equals(): void {
    if (this.text === '' || this.text === ERROR) {
      return;
    }
    this.text = format(evaluate(this.text));
    this.done = true;
  }

  private operator(key: string): void {
    if (this.text === ERROR) {
      this.text = '';
    }
    this.done = false;
    const last: string = this.text.slice(-1);
    if (key === '%') {
      if (this.text !== '' && (isDigit(last) || last === '%')) {
        this.text += key;
      }
      return;
    }
    if (this.text === '' || (key === '−' && (last === '×' || last === '÷'))) {
      // a leading minus, or a negative second number
      if (key === '−') {
        this.text += key;
      }
      return;
    }
    while (this.text !== '' && '+−×÷'.indexOf(this.text.slice(-1)) >= 0) {
      this.text = this.text.slice(0, -1);
    }
    if (this.text !== '') {
      this.text += key;
    } else if (key === '−') {
      this.text = key;
    }
  }

  private digit(key: string): void {
    if (this.done || this.text === ERROR) {
      this.text = '';
      this.done = false;
    }
    if (this.text.slice(-1) === '%') {
      this.text += '×';
    }
    const number: string = this.text.split(/[+−×÷%]/).pop() ?? '';
    if (key === '.') {
      if (number.indexOf('.') >= 0) {
        return;
      }
      this.text += number === '' ? '0.' : '.';
      return;
    }
    if (number === '0') {
      this.text = this.text.slice(0, -1);
    }
    if (number.length < MAX_DIGITS) {
      this.text += key;
    }
  }
}

export const ERROR: string = 'Error';
const OPERATORS: string = '+−×÷%';
const MAX_DIGITS: number = 12;

function isDigit(c: string): boolean {
  return c >= '0' && c <= '9' || c === '.';
}

/** Digits, a dot and + − × ÷ %; an operator at the end is ignored. */
export function evaluate(text: string): number {
  const s: string = text.replace(/[+−×÷]+$/, '');
  let i: number = 0;
  const factor = (): number => {
    let sign: number = 1;
    while (s[i] === '−' || s[i] === '+') {
      sign = s[i] === '−' ? -sign : sign;
      i++;
    }
    const start: number = i;
    while (i < s.length && (isDigit(s[i]) || s[i] === 'e' || (s[i] === '-' && s[i - 1] === 'e'))) {
      i++;
    }
    let v: number = i > start ? Number(s.substring(start, i)) : NaN;
    while (s[i] === '%') {
      v /= 100;
      i++;
    }
    return sign * v;
  };
  const term = (): number => {
    let v: number = factor();
    while (s[i] === '×' || s[i] === '÷') {
      const times: boolean = s[i++] === '×';
      const w: number = factor();
      v = times ? v * w : v / w;
    }
    return v;
  };
  let sum: number = term();
  while (s[i] === '+' || s[i] === '−') {
    const plus: boolean = s[i++] === '+';
    const w: number = term();
    sum = plus ? sum + w : sum - w;
  }
  return i < s.length ? NaN : sum;
}

export function format(v: number): string {
  if (!isFinite(v)) {
    return ERROR;
  }
  const r: number = Number(v.toPrecision(10));
  let s: string = Math.abs(r) >= 1e12 || (r !== 0 && Math.abs(r) < 1e-7) ? r.toExponential(5).replace('e+', 'e') :
    `${r}`;
  s = s.replace(/\.?0+e/, 'e');
  return s.startsWith('-') ? `−${s.substring(1)}` : s;
}
