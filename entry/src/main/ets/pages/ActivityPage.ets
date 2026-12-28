/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import common from '@ohos.app.ability.common';
import { Hint, Ui, isRight, leave, u } from '../common/Ui';
import { Body, STEPS, StepBook, allowed } from '../common/Body';
import { DayBar, GOAL, StepLog, emptyLog, grouped, kcalText, kmText, week } from '../logic/Body';
import { dayKey } from '../logic/Time';

@Entry
@Component
struct ActivityPage {
  @State log: StepLog = emptyLog();
  /** Why no steps come, or nothing. */
  @State hint: string = '';
  private body: Body = new Body();

  onPageShow(): void {
    this.log = StepBook.load();
    allowed(getContext(this) as common.UIAbilityContext, [STEPS]).then((r: boolean[]) => {
      if (!r[0]) {
        this.hint = 'Steps need your permission. Open the app again to allow it.';
      } else {
        this.hint = this.body.watchSteps((n: number) => {
          this.log = StepBook.add(n);
        }) ? '' : 'This watch has no step counter.';
      }
    });
  }

  onPageHide(): void {
    this.body.stop();
  }

  private today(): number {
    return this.log.days[dayKey(new Date())] ?? 0;
  }

  build() {
    Scroll() {
      Column({ space: u(8) }) {
        Stack() {
          Progress({ value: Math.min(this.today(), GOAL), total: GOAL, type: ProgressType.Ring })
            .width(u(124))
            .height(u(124))
            .color(Ui.GREEN)
            .backgroundColor('#1F2FA84F')
            .style({ strokeWidth: u(10) })
          Column() {
            SymbolGlyph($r('sys.symbol.figure_walk')).fontSize(u(20)).fontColor([Ui.GREEN])
            Text(grouped(this.today()))
              .fontSize(u(this.today() >= 10000 ? 23 : 27))
              .fontWeight(FontWeight.Medium)
              .fontColor(Ui.TEXT)
            Text(`of ${grouped(GOAL)}`).fontSize(u(11)).fontColor(Ui.DIM)
          }
        }
        .margin({ top: u(Ui.round ? 14 : 10) })

        if (this.hint !== '') {
          Column() {
            Hint({ text: this.hint })
          }
          .width(Ui.round ? '76%' : '100%')
        } else {
          Row({ space: u(14) }) {
            Text(`≈ ${kmText(this.today())}`).fontSize(u(13)).fontColor(Ui.TEXT)
            Text(`≈ ${kcalText(this.today())}`).fontSize(u(13)).fontColor(Ui.TEXT)
          }
        }

        Row({ space: u(6) }) {
          ForEach(week(this.log, Date.now()), (b: DayBar, i: number) => {
            Column({ space: u(3) }) {
              Column() {
                Column()
                  .width(u(12))
                  .height(u(Math.max(2, 44 * b.part)))
                  .borderRadius(u(4))
                  .backgroundColor(b.steps >= GOAL ? Ui.GREEN : Ui.ACCENT)
              }
              .height(u(46))
              .justifyContent(FlexAlign.End)
              Text(b.letter).fontSize(u(10)).fontColor(i === 6 ? Ui.TEXT : Ui.DIM)
            }
          }, (b: DayBar) => `${b.key}/${b.steps}/${b.part}`)
        }
        .margin({ top: u(8) })
        Text('Last 7 days').fontSize(u(11)).fontColor(Ui.DIM)
      }
      .width('100%')
      .padding({ bottom: u(Math.max(24, Ui.listEnd)) })
    }
    .scrollBar(BarState.Off)
    .edgeEffect(EdgeEffect.Spring)
    .width('100%')
    .height('100%')
    .align(Alignment.Top)
    .backgroundColor(Ui.BLACK)
    .gesture(SwipeGesture({ direction: SwipeDirection.Horizontal }).onAction((e: GestureEvent) => {
      if (isRight(e)) {
        leave(getContext(this) as common.UIAbilityContext);
      }
    }))
  }
}
