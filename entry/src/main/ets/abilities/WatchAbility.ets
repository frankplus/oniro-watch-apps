/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import UIAbility from '@ohos.app.ability.UIAbility';
import AbilityConstant from '@ohos.app.ability.AbilityConstant';
import Want from '@ohos.app.ability.Want';
import window from '@ohos.window';
import { Store } from '../common/Store';
import { Ui, logError } from '../common/Ui';
import { rescheduleAll } from '../common/Books';

let restored: boolean = false;

/** What Weather and Heart rate saved, before MyMeteo and Heart Rate Monitor took their place. */
const RETIRED: string[] = ['city', 'forecast', 'pulse'];

/** Every app of the bundle is this ability under another name: AlarmAbility shows pages/AlarmPage. */
export default class WatchAbility extends UIAbility {
  onCreate(want: Want, param: AbilityConstant.LaunchParam): void {
    Store.init(this.context);
    if (!restored) {
      restored = true;
      Store.forget(RETIRED);
      rescheduleAll();
    }
  }

  onWindowStageCreate(stage: window.WindowStage): void {
    Ui.init();
    const page: string = `pages/${this.context.abilityInfo.name.replace('Ability', 'Page')}`;
    stage.loadContent(page).then(() => {
      stage.getMainWindowSync().setWindowBackgroundColor(Ui.BLACK);
    }).catch((e: Error) => logError(`load ${page}`, e));
  }
}
