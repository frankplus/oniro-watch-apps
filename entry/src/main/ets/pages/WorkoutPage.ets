/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import common from '@ohos.app.ability.common';
import { Hint, RoundButton, Title, Ui, isRight, leave, u } from '../common/Ui';
import { Body, HEART, STEPS, StepBook, allowed } from '../common/Body';
import { buzz } from '../common/Buzz';
import { Store } from '../common/Store';
import {
  Finished, Workout, begin, elapsed, finish, finishedText, grouped, kmText, pauseOrResume, workoutPulse, workoutSteps
} from '../logic/Body';
import { clock } from '../logic/Time';

interface Kind {
  name: string;
  icon: Resource;
}

const KINDS: Kind[] = [
  { name: 'Walk', icon: $r('sys.symbol.figure_walk') },
  { name: 'Run', icon: $r('sys.symbol.figure_run') },
  { name: 'Cycle', icon: $r('sys.symbol.bicycle') },
  { name: 'Training', icon: $r('sys.symbol.dumbbell') }
];
const KEEP: number = 20;

@Entry
@Component
struct WorkoutPage {
  @State now: Workout | null = null;
  @State time: number = 0;
  @State history: Finished[] = [];
  @State summary: Finished | null = null;
  private body: Body = new Body();
  private beat: number = -1;
  private listening: boolean = false;

  /** A workout that was running when the app ended goes on: the store has its start, the hub kept counting. */
  aboutToAppear(): void {
    const json: string = Store.read('workout');
    if (json !== '') {
      this.now = JSON.parse(json) as Workout;
      this.listen();
    }
    const past: string = Store.read('workouts');
    if (past !== '') {
      this.history = JSON.parse(past) as Finished[];
    }
  }

  onPageShow(): void {
    this.tick();
    this.beat = setInterval(() => this.tick(), 1000);
  }

  onPageHide(): void {
    clearInterval(this.beat);
    this.save();
  }

  private tick(): void {
    if (this.now !== null) {
      this.time = elapsed(this.now, Date.now());
    }
  }

  private save(): void {
    Store.write('workout', this.now === null ? '' : JSON.stringify(this.now));
  }

  private listen(): void {
    if (this.listening) {
      return;
    }
    this.listening = true;
    allowed(getContext(this) as common.UIAbilityContext, [STEPS, HEART]).then((r: boolean[]) => {
      if (this.now === null) {
        return;
      }
      if (r[0]) {
        this.body.watchSteps((n: number) => {
          StepBook.add(n);
          if (this.now !== null) {
            this.now = workoutSteps(this.now, n);
          }
        });
      }
      if (r[1]) {
        this.body.watchHeart((bpm: number) => {
          if (this.now !== null && this.now.since > 0) {
            this.now = workoutPulse(this.now, bpm);
          }
        });
      }
    });
  }

  private start(kind: string): void {
    this.now = begin(kind, Date.now());
    this.tick();
    this.save();
    buzz(200, 'physicalFeedback');
    this.listen();
  }

  private toggle(): void {
    if (this.now !== null) {
      this.now = pauseOrResume(this.now, Date.now());
      this.tick();
      this.save();
      buzz(100, 'physicalFeedback');
    }
  }

  private end(): void {
    if (this.now === null) {
      return;
    }
    const f: Finished = finish(this.now, Date.now());
    this.body.stop();
    this.listening = false;
    this.now = null;
    this.save();
    this.summary = f;
    this.history = [f].concat(this.history).slice(0, KEEP);
    Store.write('workouts', JSON.stringify(this.history));
    buzz(400, 'physicalFeedback');
  }

  @Builder
  fact(value: string, label: string) {
    Column() {
      Text(value).fontSize(u(18)).fontWeight(FontWeight.Medium).fontColor(Ui.TEXT).fontFeature('"tnum" on')
      Text(label).fontSize(u(10)).fontColor(Ui.DIM)
    }
    .width(u(70))
  }

  @Builder
  running(w: Workout) {
    Column({ space: u(4) }) {
      Text(w.since > 0 ? w.kind : 'Paused').fontSize(u(13)).fontColor(w.since > 0 ? Ui.GREEN : Ui.ACCENT)
        .margin({ top: u(Ui.round ? 14 : 6) })
      Text(clock(this.time / 1000)).fontSize(u(34)).fontWeight(FontWeight.Medium).fontColor(Ui.TEXT)
        .fontFeature('"tnum" on')
      Row() {
        this.fact(w.pulse.last > 0 ? `${w.pulse.last}` : '--', 'bpm')
        this.fact(grouped(w.steps), 'steps')
      }
      Text(w.kind === 'Walk' || w.kind === 'Run' ? `≈ ${kmText(w.steps)}` : '').fontSize(u(12)).fontColor(Ui.DIM)
        .height(u(16))
      Row({ space: u(22) }) {
        RoundButton({ dia: 42, icon: $r('sys.symbol.xmark'), color: Ui.RED, press: (): void => this.end() })
        RoundButton({ dia: 42, icon: w.since > 0 ? $r('sys.symbol.pause_fill') : $r('sys.symbol.play_fill'),
          color: w.since > 0 ? Ui.TILE : Ui.GREEN, press: (): void => this.toggle() })
      }
    }
    .width('100%')
  }

  @Builder
  choose() {
    List({ space: u(5) }) {
      ListItem() {
        Title({ text: 'Workout' })
      }
      ForEach(KINDS, (k: Kind) => {
        ListItem() {
          Row({ space: u(10) }) {
            SymbolGlyph(k.icon).fontSize(u(20)).fontColor([Ui.GREEN])
            Text(k.name).fontSize(u(14)).fontColor(Ui.TEXT)
          }
          .width(u(140))
          .height(u(36))
          .padding({ left: u(14) })
          .borderRadius(u(18))
          .backgroundColor(Ui.TILE)
          .onClick(() => this.start(k.name))
        }
      }, (k: Kind) => k.name)
      if (this.history.length > 0) {
        ListItem() {
          Text('Earlier').fontSize(u(12)).fontColor(Ui.DIM).margin({ top: u(6) })
        }
      }
      ForEach(this.history, (f: Finished) => {
        ListItem() {
          Column() {
            Text(`${f.kind}, ${new Date(f.start).getDate()}/${new Date(f.start).getMonth() + 1}`)
              .fontSize(u(13)).fontColor(Ui.TEXT)
            Text(finishedText(f)).fontSize(u(10.5)).fontColor(Ui.DIM).textAlign(TextAlign.Center)
          }
          .width(u(146))
          .padding({ top: u(3), bottom: u(3) })
        }
      }, (f: Finished) => `${f.start}`)
    }
    .alignListItem(ListItemAlign.Center)
    .contentStartOffset(u(Ui.round ? 10 : 2))
    .contentEndOffset(u(Ui.listEnd))
    .scrollBar(BarState.Off)
    .width('100%')
    .height('100%')
  }

  @Builder
  done(f: Finished) {
    Column({ space: u(8) }) {
      Title({ text: 'Well done' }).margin({ top: u(Ui.round ? 14 : 8) })
      Text(clock(f.ms / 1000)).fontSize(u(30)).fontWeight(FontWeight.Medium).fontColor(Ui.TEXT)
      Row() {
        this.fact(grouped(f.steps), 'steps')
        this.fact(f.average > 0 ? `${f.average}` : '--', 'average bpm')
      }
      if (f.max > 0) {
        Hint({ text: `Highest ${f.max} bpm` })
      }
      RoundButton({ dia: 42, icon: $r('sys.symbol.checkmark'), color: Ui.GREEN, press: (): void => {
        this.summary = null;
      } })
    }
    .width('100%')
  }

  build() {
    Stack({ alignContent: Alignment.Top }) {
      if (this.now !== null) {
        this.running(this.now)
      } else if (this.summary !== null) {
        this.done(this.summary)
      } else {
        this.choose()
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Ui.BLACK)
    .gesture(SwipeGesture({ direction: SwipeDirection.Horizontal }).onAction((e: GestureEvent) => {
      if (isRight(e)) {
        leave(getContext(this) as common.UIAbilityContext);
      }
    }))
  }
}
