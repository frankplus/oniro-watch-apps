#!/usr/bin/env python3
# Copyright (c) 2026 Eclipse Oniro for OpenHarmony contributors.
# SPDX-License-Identifier: Apache-2.0
"""genconf.py: writes module.json5, the page list and the strings from the list of apps."""
import json
R = 'entry/src/main/'
APPS = [('Alarm', 'Alarms'), ('Timer', 'Timer'), ('Stopwatch', 'Stopwatch'), ('Calendar', 'Calendar'),
        ('WorldClock', 'World clock'), ('Calculator', 'Calculator'), ('Breathe', 'Breathe'),
        ('Activity', 'Activity'), ('Compass', 'Compass'), ('Workout', 'Workout')]
PERMS = ['VIBRATE', 'START_ABILITIES_FROM_BACKGROUND', 'POWER_MANAGER']
# Those the user is asked for, with the reason and the apps that need them.
ASKED = [('ACTIVITY_MOTION', 'why_steps', ['ActivityAbility', 'WorkoutAbility']),
         ('READ_HEALTH_DATA', 'why_heart', ['WorkoutAbility'])]
WHY = {'why_steps': 'Counts your steps', 'why_heart': 'Measures your heart rate'}
def ability(name, icon, home):
    a = {'name': name + 'Ability', 'srcEntry': './ets/abilities/%s.ets' % ('WatchAbility' if home else 'RingAbility'),
         'label': '$string:' + name, 'icon': '$media:' + icon, 'startWindowIcon': '$media:' + icon,
         'startWindowBackground': '$color:black', 'launchType': 'singleton', 'exported': home}
    if home:
        a['skills'] = [{'entities': ['entity.system.home'], 'actions': ['action.system.home']}]
    else:
        a['excludeFromMissions'] = True
    return a
m = {'module': {'name': 'entry', 'type': 'entry', 'description': '$string:app_name', 'mainElement': 'ActivityAbility',
     'deviceTypes': ['wearable'], 'deliveryWithInstall': True, 'installationFree': False, 'pages': '$profile:main_pages',
     'abilities': [ability(n, 'ic_' + n.lower(), True) for n, _ in APPS] + [ability('Ring', 'ic_alarm', False)],
     'extensionAbilities': [{'name': 'RearmService', 'srcEntry': './ets/abilities/RearmService.ets',
                             'type': 'service', 'exported': True}],
     'requestPermissions': [{'name': 'ohos.permission.' + p} for p in PERMS] +
         [{'name': 'ohos.permission.' + p, 'reason': '$string:' + r, 'usedScene': {'abilities': a, 'when': 'inuse'}}
          for p, r, a in ASKED]}}
def put(path, obj):
    with open(path, 'w') as f:
        json.dump(obj, f, indent=2); f.write('\n')
put(R + 'module.json5', m)
put(R + 'resources/base/profile/main_pages.json', {'src': ['pages/%sPage' % n for n, _ in APPS] + ['pages/RingPage']})
put(R + 'resources/base/element/string.json', {'string': [{'name': 'app_name', 'value': 'Oniro Watch Apps'},
    {'name': 'Ring', 'value': 'Alarm'}] + [{'name': n, 'value': l} for n, l in list(APPS) + list(WHY.items())]})
put(R + 'resources/base/element/color.json', {'color': [{'name': 'black', 'value': '#000000'}]})
put('AppScope/resources/base/element/string.json', {'string': [{'name': 'app_name', 'value': 'Oniro Watch Apps'}]})
put('AppScope/app.json5', {'app': {'bundleName': 'org.oniroproject.watchapps', 'vendor': 'oniroproject',
    'versionCode': 1001000, 'versionName': '1.1.0', 'icon': '$media:app_icon', 'label': '$string:app_name'}})
