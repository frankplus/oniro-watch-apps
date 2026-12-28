/*
 * Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
 * SPDX-License-Identifier: Apache-2.0
 */

import common from '@ohos.app.ability.common';
import i18n from '@ohos.i18n';
import { Hint, RoundButton, Title, Ui, isRight, leave, u } from '../common/Ui';
import { Store } from '../common/Store';
import { ZONES, Zone, zoneText } from '../logic/Zones';

@Entry
@Component
struct WorldClockPage {
  @State ids: string[] = [];
  @State adding: boolean = false;
  @State now: number = Date.now();
  private beat: number = -1;

  onPageShow(): void {
    const json: string = Store.read('zones');
    this.ids = json === '' ? ['Europe/London', 'America/New_York', 'Asia/Tokyo'] : JSON.parse(json) as string[];
    this.now = Date.now();
    this.beat = setInterval(() => {
      // Only a new minute changes what is on screen.
      if (Math.floor(Date.now() / 60000) !== Math.floor(this.now / 60000)) {
        this.now = Date.now();
      }
    }, 1000);
  }

  onPageHide(): void {
    clearInterval(this.beat);
  }

  onBackPress(): boolean {
    const was: boolean = this.adding;
    this.adding = false;
    return was;
  }

  private text(id: string): string[] {
    return zoneText(this.now, i18n.getTimeZone(id).getOffset(this.now), -new Date(this.now).getTimezoneOffset() * 60000);
  }

  private keep(ids: string[]): void {
    this.ids = ids;
    Store.write('zones', JSON.stringify(ids));
    this.adding = false;
  }

  @Builder
  row(z: Zone) {
    Row() {
      Column({ space: u(1) }) {
        Text(z.city).fontSize(u(13)).fontColor(Ui.TEXT).maxLines(1).textOverflow({ overflow: TextOverflow.Ellipsis })
        Text(this.text(z.id)[1]).fontSize(u(9)).fontColor(Ui.DIM)
      }
      .alignItems(HorizontalAlign.Start)
      .layoutWeight(1)

      Text(this.text(z.id)[0]).fontSize(u(20)).fontColor(Ui.ACCENT)
    }
    .width('94%')
    .height(u(42))
    .padding({ left: u(14), right: u(14) })
    .borderRadius(u(21))
    .backgroundColor(Ui.TILE)
  }

  @Builder
  removeButton(id: string) {
    Column() {
      RoundButton({ icon: $r('sys.symbol.trash'), color: Ui.RED, dia: 34, press: (): void =>
        this.keep(this.ids.filter((x: string) => x !== id)) })
    }
    .width(u(44))
    .height(u(42))
    .justifyContent(FlexAlign.Center)
  }

  build() {
    Stack() {
      if (this.adding) {
        List({ space: u(4) }) {
          ListItem() {
            Title({ text: 'Add a city' })
          }
          ForEach(ZONES.filter((z: Zone) => this.ids.indexOf(z.id) < 0), (z: Zone) => {
            ListItem() {
              Text(z.city)
                .fontSize(u(14))
                .fontColor(Ui.TEXT)
                .width('94%')
                .height(u(34))
                .padding({ left: u(16) })
                .borderRadius(u(17))
                .backgroundColor(Ui.TILE)
                .onClick(() => this.keep(this.ids.concat([z.id])))
            }
          }, (z: Zone) => z.id)
        }
        .alignListItem(ListItemAlign.Center)
        .contentStartOffset(u(Ui.round ? 14 : 2))
        .contentEndOffset(u(Ui.listEnd))
        .scrollBar(BarState.Off)
        .width('100%')
        .height('100%')
      } else {
        List({ space: u(5) }) {
          ListItem() {
            Title({ text: 'World clock' })
          }
          ForEach(ZONES.filter((z: Zone) => this.ids.indexOf(z.id) >= 0), (z: Zone) => {
            ListItem() {
              this.row(z)
            }
            .swipeAction({ end: (): void => this.removeButton(z.id) })
          }, (z: Zone) => `${z.id}${this.now}`)
          ListItem() {
            RoundButton({ icon: $r('sys.symbol.plus'), color: Ui.BLUE, press: (): void => {
              this.adding = true;
            } })
          }
          ListItem() {
            Hint({ text: 'Swipe a city to the left to remove it.' })
          }
        }
        .alignListItem(ListItemAlign.Center)
        .contentStartOffset(u(Ui.round ? 14 : 2))
        .contentEndOffset(u(Ui.listEnd))
        .scrollBar(BarState.Off)
        .width('100%')
        .height('100%')
      }
    }
    .width('100%')
    .height('100%')
    .backgroundColor(Ui.BLACK)
    .gesture(SwipeGesture({ direction: SwipeDirection.Horizontal }).onAction((e: GestureEvent) => {
      if (isRight(e)) {
        if (this.adding) {
          this.adding = false;
        } else {
          leave(getContext(this) as common.UIAbilityContext);
        }
      }
    }))
  }
}
