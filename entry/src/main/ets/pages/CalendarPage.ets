/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import common from '@ohos.app.ability.common';
import i18n from '@ohos.i18n';
import { Hint, PillButton, RoundButton, Title, Ui, isRight, leave, logError, u } from '../common/Ui';
import { CalEvent, EventBook } from '../common/Books';
import { TimeWheel } from '../common/TimeWheel';
import { DAYS, MONTHS, MonthCell, dayKey, fromKey, hhmm, monthGrid } from '../logic/Time';

type View = 'month' | 'day' | 'new';

@Entry
@Component
struct CalendarPage {
  @State view: View = 'month';
  @State year: number = 2026;
  @State month: number = 0;
  @State today: string = '';
  @State day: string = '';
  @State events: CalEvent[] = [];
  @State h: number = 9;
  @State m: number = 0;
  @State name: string = '';
  /** 0 Sunday, 1 Monday; follows the region of the watch. */
  private firstDay: number = 1;

  aboutToAppear(): void {
    try {
      this.firstDay = (i18n.getCalendar(i18n.System.getSystemLocale()).getFirstDayOfWeek() + 6) % 7;
    } catch (e) {
      logError('first day', e as Error);
    }
  }

  onPageShow(): void {
    this.events = EventBook.load();
    const key: string = dayKey(new Date());
    if (key !== this.today) {
      this.today = key;
      this.show(new Date());
    }
  }

  onBackPress(): boolean {
    if (this.view === 'month') {
      return false;
    }
    this.back();
    return true;
  }

  private back(): void {
    if (this.view === 'month') {
      leave(getContext(this) as common.UIAbilityContext);
    } else {
      this.view = this.view === 'new' ? 'day' : 'month';
    }
  }

  private show(d: Date): void {
    this.year = d.getFullYear();
    this.month = d.getMonth();
  }

  private turn(months: number): void {
    this.show(new Date(this.year, this.month + months, 1));
  }

  private weeks(): number {
    return monthGrid(this.year, this.month, this.firstDay).length / 7;
  }

  private has(key: string): boolean {
    return this.events.some((e: CalEvent) => e.day === key);
  }

  private dayTitle(): string {
    const d: Date = fromKey(this.day);
    return `${DAYS[d.getDay()].substring(0, 3)} ${d.getDate()} ${MONTHS[d.getMonth()].substring(0, 3)}`;
  }

  private add(): void {
    EventBook.add({
      id: Date.now(), day: this.day, h: this.h, m: this.m, title: this.name.trim() === '' ? 'Event' : this.name.trim()
    });
    this.events = EventBook.load();
    this.view = 'day';
  }

  @Builder
  cell(c: MonthCell) {
    Stack({ alignContent: Alignment.Bottom }) {
      Text(`${c.day}`)
        .fontSize(u(12))
        .fontColor(c.key === this.today ? '#FFFFFF' : !c.inMonth ? '#4DFFFFFF' : c.weekend ? Ui.DIM : Ui.TEXT)
        .textAlign(TextAlign.Center)
        .width(u(19))
        .height(u(19))
        .borderRadius(u(10))
        .backgroundColor(c.key === this.today ? Ui.RED : Color.Transparent)
      if (this.has(c.key)) {
        Circle().width(u(3)).height(u(3)).fill(Ui.ACCENT)
      }
    }
    .width('100%')
    .height('100%')
    .onClick(() => {
      this.day = c.key;
      this.view = 'day';
    })
  }

  @Builder
  monthView() {
    Column() {
      Row() {
        SymbolGlyph($r('sys.symbol.chevron_left')).fontSize(u(15)).fontColor([Ui.DIM]).padding(u(6))
          .onClick(() => this.turn(-1))
        Text(`${MONTHS[this.month].substring(0, 3)} ${this.year}`)
          .fontSize(u(14))
          .fontWeight(FontWeight.Medium)
          .fontColor(Ui.ACCENT)
          .textAlign(TextAlign.Center)
          .width(u(76))
          .onClick(() => this.show(new Date()))
        SymbolGlyph($r('sys.symbol.chevron_right')).fontSize(u(15)).fontColor([Ui.DIM]).padding(u(6))
          .onClick(() => this.turn(1))
      }
      .height(u(27))

      Row() {
        ForEach([0, 1, 2, 3, 4, 5, 6], (i: number) => {
          Text(DAYS[(i + this.firstDay) % 7].substring(0, 1))
            .fontSize(u(10))
            .fontColor(Ui.DIM)
            .textAlign(TextAlign.Center)
            .layoutWeight(1)
        }, (i: number) => `${i}`)
      }
      .width(u(152))
      .height(u(14))

      Grid() {
        ForEach(monthGrid(this.year, this.month, this.firstDay), (c: MonthCell) => {
          GridItem() {
            this.cell(c)
          }
        }, (c: MonthCell) => `${c.key}${c.inMonth}${this.today}${this.has(c.key)}`)
      }
      .columnsTemplate('1fr 1fr 1fr 1fr 1fr 1fr 1fr')
      .rowsTemplate(Array.from<number, string>({ length: this.weeks() }, () => '1fr').join(' '))
      .width(u(152))
      .height(u(this.weeks() * 22))
    }
    .width('100%')
    .height('100%')
    .justifyContent(FlexAlign.Center)
    // A swipe up brings the next month, like a page that scrolls.
    .gesture(SwipeGesture({ direction: SwipeDirection.Vertical }).onAction((e: GestureEvent) =>
      this.turn(e.angle < 0 ? 1 : -1)))
  }

  @Builder
  dayView() {
    List({ space: u(5) }) {
      ListItem() {
        Title({ text: this.dayTitle() })
      }
      ForEach(this.events.filter((e: CalEvent) => e.day === this.day), (e: CalEvent) => {
        ListItem() {
          Row({ space: u(6) }) {
            Text(hhmm(e.h, e.m)).fontSize(u(13)).fontColor(Ui.ACCENT)
            Text(e.title).fontSize(u(13)).fontColor(Ui.TEXT).maxLines(2)
              .textOverflow({ overflow: TextOverflow.Ellipsis }).layoutWeight(1)
            SymbolGlyph($r('sys.symbol.trash')).fontSize(u(16)).fontColor([Ui.DIM]).padding(u(4))
              .onClick(() => {
                EventBook.remove(e.id);
                this.events = EventBook.load();
              })
          }
          .width('94%')
          .constraintSize({ minHeight: u(38) })
          .padding({ left: u(12), right: u(8) })
          .borderRadius(u(19))
          .backgroundColor(Ui.TILE)
        }
      }, (e: CalEvent) => `${e.id}`)
      if (!this.has(this.day)) {
        ListItem() {
          Hint({ text: 'No events' })
        }
      }
      ListItem() {
        RoundButton({ icon: $r('sys.symbol.plus'), color: Ui.BLUE, press: (): void => {
          this.name = '';
          this.view = 'new';
        } })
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
  newView() {
    List({ space: u(6) }) {
      ListItem() {
        TextInput({ placeholder: 'Event name', text: this.name })
          .fontSize(u(13))
          .fontColor(Ui.TEXT)
          .placeholderColor(Ui.DIM)
          .caretColor(Ui.ACCENT)
          .backgroundColor(Ui.TILE)
          .width(u(136))
          .height(u(32))
          .padding({ left: u(12), right: u(12), top: 0, bottom: 0 })
          .maxLength(40)
          .onChange((s: string) => {
            this.name = s;
          })
      }
      ListItem() {
        TimeWheel({ first: this.h, second: this.m, changed: (h: number, m: number): void => {
          this.h = h;
          this.m = m;
        } })
      }
      ListItem() {
        PillButton({ text: 'Add', color: Ui.BLUE, press: (): void => this.add() })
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
      if (this.view === 'month') {
        this.monthView()
      } else if (this.view === 'day') {
        this.dayView()
      } else {
        this.newView()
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
