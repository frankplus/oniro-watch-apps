# Oniro Watch Apps

Ten everyday apps for OpenHarmony watches, in one package. They work on round
and square screens, need no account and send nothing over the network.

| App | What it does |
|---|---|
| Alarms | Alarms, once or on chosen weekdays, with snooze |
| Timer | Countdown with presets or your own time |
| Stopwatch | Laps; keeps running in the background |
| Calendar | Month view and events with a reminder |
| World clock | Time in other cities |
| Calculator | The four operations, with precedence |
| Breathe | Guided breathing |
| Activity | Steps today and in the last 7 days |
| Compass | Direction |
| Workout | Time, steps and heart rate of a walk, run or other exercise |

Activity, Compass and Workout need the matching sensors. Distance and calories
are estimates from the number of steps. For the weather and heart rate, see
[MyMeteo](https://github.com/eclipse-oniro4openharmony/app-MyMeteo) and
[Heart Rate Monitor](https://github.com/eclipse-oniro4openharmony/app-HeartRateMonitor).

## Alarms after a restart

A restart clears system timers. The apps set theirs again when one of them is
opened, or when the watch interface starts the `RearmService` extension of
`org.oniroproject.watchapps` after it has started.

## Build

The apps use system APIs (`@ohos.systemTimer`, `ServiceExtensionAbility`), so
they need the full OpenHarmony SDK, API 23, and a system app signature:

```sh
oniro-app sign --product default --apl system_basic \
  --acls ohos.permission.POWER_MANAGER \
  --app-privilege-capabilities AllowAppUsePrivilegeExtension .
ohpm install --all
hvigorw assembleApp --mode project -p product=default -p buildMode=release
```

`genconf.py` writes `module.json5`, the page list, the strings and
`AppScope/app.json5`: change the list of apps or the version there, then run
it. `test/run.sh` runs the logic tests (Node 23 or later).

## Release

Raise the version in `genconf.py`, run it, commit, and push a tag such as
`v1.1.0`. The workflow builds that commit and submits it to the
[Oniro App Store](https://store.iparo.app), where an admin approves it.

## License

[Apache License 2.0](LICENSE)
