/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import ServiceExtensionAbility from '@ohos.app.ability.ServiceExtensionAbility';
import Want from '@ohos.app.ability.Want';
import { Store } from '../common/Store';
import { logError } from '../common/Ui';
import { rescheduleAll } from '../common/Books';

/**
 * Sets every alarm, timer and event again; the watch interface starts it once per boot. A timer that the time service
 * restores by itself runs in the name of that service, which may not open our ring page.
 */
export default class RearmService extends ServiceExtensionAbility {
  onRequest(want: Want, startId: number): void {
    Store.init(this.context);
    rescheduleAll().catch((e: Error) => logError('rearm', e))
      .finally(() => this.context.terminateSelf().catch((e: Error) => logError('end rearm', e)));
  }
}
