/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

export interface Zone {
  city: string;
  id: string;
}

const LIST: string = 'Amsterdam Europe/Amsterdam|Athens Europe/Athens|Auckland Pacific/Auckland|' +
  'Bangkok Asia/Bangkok|Beijing Asia/Shanghai|Berlin Europe/Berlin|Buenos_Aires America/Argentina/Buenos_Aires|' +
  'Cairo Africa/Cairo|Chicago America/Chicago|Delhi Asia/Kolkata|Denver America/Denver|Dubai Asia/Dubai|' +
  'Hong_Kong Asia/Hong_Kong|Honolulu Pacific/Honolulu|Istanbul Europe/Istanbul|Johannesburg Africa/Johannesburg|' +
  'Lagos Africa/Lagos|Lisbon Europe/Lisbon|London Europe/London|Los_Angeles America/Los_Angeles|' +
  'Madrid Europe/Madrid|Mexico_City America/Mexico_City|Moscow Europe/Moscow|Nairobi Africa/Nairobi|' +
  'New_York America/New_York|Paris Europe/Paris|Reykjavik Atlantic/Reykjavik|Rome Europe/Rome|' +
  'Sao_Paulo America/Sao_Paulo|Seoul Asia/Seoul|Singapore Asia/Singapore|Stockholm Europe/Stockholm|' +
  'Sydney Australia/Sydney|Tokyo Asia/Tokyo|Toronto America/Toronto|Warsaw Europe/Warsaw';

export const ZONES: Zone[] = LIST.split('|').map((s: string): Zone => {
  const p: string[] = s.split(' ');
  return { city: p[0].replace('_', ' '), id: p[1] };
});

/** Wall clock and distance of a place; both offsets in ms ahead of UTC. */
export function zoneText(now: number, offset: number, here: number): string[] {
  const there: Date = new Date(now + offset);
  const local: Date = new Date(now + here);
  const t: string = `${there.getUTCHours()}`.padStart(2, '0') + ':' + `${there.getUTCMinutes()}`.padStart(2, '0');
  const days: number = Math.floor(there.getTime() / 86400000) - Math.floor(local.getTime() / 86400000);
  const min: number = Math.round((offset - here) / 60000);
  const h: string = `${Math.floor(Math.abs(min) / 60)}` + (min % 60 !== 0 ? `:${`${Math.abs(min) % 60}`.padStart(2, '0')}` : '');
  const day: string = days === 0 ? 'Today' : days > 0 ? 'Tomorrow' : 'Yesterday';
  return [t, min === 0 ? `${day}, same time` : `${day}, ${min > 0 ? '+' : '−'}${h} h`];
}
