/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import vibrator from '@ohos.vibrator';
import { logError } from './Ui';

export function buzz(ms: number, usage: vibrator.Usage = 'alarm'): void {
  try {
    vibrator.startVibration({ type: 'time', duration: ms }, { id: 0, usage: usage })
      .catch((e: Error) => logError('buzz', e));
  } catch (e) {
    logError('buzz', e as Error);
  }
}

export function stopBuzz(): void {
  vibrator.stopVibration().catch((e: Error) => logError('stop buzz', e));
}
