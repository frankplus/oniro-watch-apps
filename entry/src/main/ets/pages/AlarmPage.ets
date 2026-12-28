/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import common from '@ohos.app.ability.common';
import { Hint, PillButton, RoundButton, Title, Ui, isRight, leave, u } from '../common/Ui';
import { Alarm, AlarmBook } from '../common/Books';
import { TimeWheel } from '../common/TimeWheel';
import { DAYS, daysText, hhmm, nextAlarm, untilText } from '../logic/Time';

const WEEK: number[] = [1, 2, 3, 4, 5, 6, 0];

@Entry
@Component
struct AlarmPage {
  @State alarms: Alarm[] = [];
  @State editing: boolean = false;
  /** 0 for a new alarm */
  @State editId: number = 0;
  @State h: number = 7;
  @State m: number = 0;
  @State days: number[] = [];
  @State now: number = Date.now();

  onPageShow(): void {
    this.now = Date.now();
    this.alarms = AlarmBook.load();
  }

  onBackPress(): boolean {
    if (this.editing) {
      this.editing = false;
      return true;
    }
    return false;
  }

  private back(): void {
    if (this.editing) {
      this.editing = false;
    } else {
      leave(getContext(this) as common.UIAbilityContext);
    }
  }

  private edit(a?: Alarm): void {
    const d: Date = new Date();
    this.editId = a?.id ?? 0;
    this.h = a?.h ?? d.getHours();
    this.m = a?.m ?? d.getMinutes();
    this.days = a?.days.slice() ?? [];
    this.editing = true;
  }

  private keep(all: Alarm[]): void {
    AlarmBook.save(all);
    this.now = Date.now();
    this.alarms = AlarmBook.load();
  }

  private save(): void {
    const a: Alarm = { id: this.editId === 0 ? Date.now() : this.editId, h: this.h, m: this.m, days: this.days, on: true };
    this.keep(this.alarms.filter((x: Alarm) => x.id !== a.id).concat([a]));
    AlarmBook.schedule(a);
    this.editing = false;
  }

  private remove(): void {
    const a: Alarm | undefined = this.alarms.find((x: Alarm) => x.id === this.editId);
    if (a !== undefined) {
      a.on = false;
      AlarmBook.schedule(a);
    }
    this.keep(this.alarms.filter((x: Alarm) => x.id !== this.editId));
    this.editing = false;
  }

  private turn(a: Alarm, on: boolean): void {
    if (a.on !== on) {
      a.on = on;
      AlarmBook.schedule(a);
      this.keep(this.alarms);
    }
  }

  @Builder
  row(a: Alarm) {
    Row() {
      Column({ space: u(1) }) {
        Text(hhmm(a.h, a.m)).fontSize(u(22)).fontColor(a.on ? Ui.TEXT : Ui.DIM)
        Text(a.on ? `${daysText(a.days)}, ${untilText(nextAlarm(this.now, a.h, a.m, a.days) - this.now)}` :
          daysText(a.days))
          .fontSize(u(10)).fontColor(Ui.DIM).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)
      .onClick(() => this.edit(a))

      Toggle({ type: ToggleType.Switch, isOn: a.on })
        .width(u(34))
        .height(u(20))
        .selectedColor(Ui.GREEN)
        .onChange((on: boolean) => this.turn(a, on))
    }
    .width('94%')
    .height(u(50))
    .padding({ left: u(14), right: u(10) })
    .borderRadius(u(25))
    .backgroundColor(Ui.TILE)
  }

  @Builder
  list() {
    List({ space: u(5) }) {
      ListItem() {
        Title({ text: 'Alarms' })
      }
      ForEach(this.alarms, (a: Alarm) => {
        ListItem() {
          this.row(a)
        }
      }, (a: Alarm) => `${JSON.stringify(a)}${this.now}`)
      if (this.alarms.length === 0) {
        ListItem() {
          Hint({ text: 'No alarms yet. The watch vibrates when an alarm is due.' })
        }
      }
      ListItem() {
        RoundButton({ icon: $r('sys.symbol.plus'), color: Ui.BLUE, press: (): void => this.edit() })
      }
    }
    .alignListItem(ListItemAlign.Center)
    .contentStartOffset(u(Ui.round ? 14 : 2))
    .contentEndOffset(u(Ui.listEnd))
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
  }

  @Builder
  editor() {
    List({ space: u(6) }) {
      ListItem() {
        TimeWheel({ first: this.h, second: this.m, changed: (h: number, m: number): void => {
          this.h = h;
          this.m = m;
        } })
      }
      ListItem() {
        Row({ space: u(2) }) {
          ForEach(WEEK, (d: number) => {
            Text(DAYS[d].substring(0, 1))
              .fontSize(u(11))
              .fontColor(Ui.TEXT)
              .textAlign(TextAlign.Center)
              .width(u(19))
              .height(u(24))
              .borderRadius(u(9))
              .backgroundColor(this.days.indexOf(d) >= 0 ? Ui.BLUE : Ui.TILE)
              .onClick(() => {
                this.days = this.days.indexOf(d) >= 0 ? this.days.filter((x: number) => x !== d) :
                  this.days.concat([d]);
              })
          }, (d: number) => `${d}`)
        }
      }
      ListItem() {
        Text(daysText(this.days)).fontSize(u(11)).fontColor(Ui.DIM)
      }
      ListItem() {
        PillButton({ text: 'Save', color: Ui.BLUE, press: (): void => this.save() })
      }
      ListItem() {
        PillButton({ text: this.editId === 0 ? 'Cancel' : 'Delete', color: this.editId === 0 ? Ui.TILE : Ui.RED,
          press: (): void => {
            if (this.editId === 0) {
              this.editing = false;
            } else {
              this.remove();
            }
          } })
      }
    }
    .alignListItem(ListItemAlign.Center)
    .contentStartOffset(u(Ui.round ? 24 : 6))
    .contentEndOffset(u(Ui.listEnd))
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
  }

  build() {
    Stack() {
      if (this.editing) {
        this.editor()
      } else {
        this.list()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Ui.BLACK)
    .gesture(SwipeGesture({ direction: SwipeDirection.Horizontal }).onAction((e: GestureEvent) => {
      if (isRight(e)) {
        this.back();
      }
    }))
  }
}
