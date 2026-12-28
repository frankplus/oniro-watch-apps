/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import preferences from '@ohos.data.preferences';
import common from '@ohos.app.ability.common';
import { logError } from './Ui';

/** Small JSON values that survive a restart, shared by all apps of the bundle. */
export class Store {
  private static prefs: preferences.Preferences | undefined = undefined;

  static init(context: common.Context): void {
    if (Store.prefs === undefined) {
      Store.prefs = preferences.getPreferencesSync(context.getApplicationContext(), { name: 'watchapps' });
    }
  }

  static read(key: string): string {
    return Store.prefs?.getSync(key, '') as string ?? '';
  }

  static write(key: string, json: string): void {
    try {
      Store.prefs?.putSync(key, json);
      Store.prefs?.flush().catch((e: Error) => logError('flush', e));
    } catch (e) {
      logError('store', e as Error);
    }
  }

  static forget(keys: string[]): void {
    const known: string[] = keys.filter((k: string) => Store.prefs?.hasSync(k) ?? false);
    if (known.length === 0) {
      return;
    }
    known.forEach((k: string) => Store.prefs?.deleteSync(k));
    Store.prefs?.flush().catch((e: Error) => logError('flush', e));
  }
}
