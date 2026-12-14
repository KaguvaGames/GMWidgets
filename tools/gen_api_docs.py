"""Writes docs/API.md from the comments above the public functions: python tools/gen_api_docs.py"""
import os, re
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
S = os.path.join(ROOT, 'source', 'GMWidgets_gml', 'scripts')
out = ['# Functions', '', '<!-- made by tools/gen_api_docs.py from the comments in the scripts -->', '']
for script, title in (('GMWidgets_widgets', 'Widgets and Live Activities'), ('GMWidgets_preview', 'In-game preview')):
    out += ['## ' + title, '']
    text = open(os.path.join(S, script, script + '.gml'), encoding='utf-8').read().replace('\r\n', '\n')
    for block in re.findall(r'((?:^///[^\n]*\n)+)function (widgets_\w+)', text, re.M):
        lines = [l[4:] for l in block[0].strip('\n').split('\n')]
        sig = next((l[6:] for l in lines if l.startswith('@func ')), block[1])
        desc, params, ret, on = [], [], '', False
        for l in lines:
            if l.startswith('@desc '): desc.append(l[6:]); on = True
            elif l.startswith('@param'):
                on = False
                m = re.match(r'@param \{(.+?)\} (\S+) ?(.*)', l)
                params.append('- `%s` %s%s' % (m[2].strip('[]').lstrip('_'), m[1].replace('Enum.', ''), ': ' + m[3] if m[3] else ''))
            elif l.startswith('@returns'):
                on = False
                m = re.match(r'@returns \{(.+?)\} ?(.*)', l); ret = '%s%s' % (m[1].replace('Enum.', ''), '. ' + m[2] if m[2] else '')
            elif on: desc.append(l)
        out += ['### ' + sig, ''] + desc + [''] + params + ([''] if params else []) + ['Returns ' + ret, '']
out += ['## Enums', '', '| WidgetsError | |', '|---|---|',
        '| `Ok` 0 | |', '| `NotSupported` -1 | this device or platform can\'t do it |', '| `InvalidArgument` -2 | a mistake in the template or the call: `widgets_get_last_error()` |',
        '| `NotFound` -3 | no such widget id, template, picture or Live Activity |', '| `StorageUnavailable` -4 | iOS: the app group is missing ([IOS_SETUP.md](IOS_SETUP.md)) |',
        '| `TooLarge` -5 | a picture over 1024 pixels, or a Live Activity over 3.7 KB |', '| `NotAllowed` -6 | the player or the system said no |', '| `IoError` -7, `Failed` -8 | |', '',
        '`WidgetsFeature`: `HomeScreen`, `LockScreen`, `BackgroundButtons`, `RequestAdd`, `LiveActivity`, `DynamicIsland`.', '',
        '`WidgetsLiveState`: `Active`, `Stale`, `Ended`, `Dismissed`.', '']
open(os.path.join(ROOT, 'docs', 'API.md'), 'w', encoding='utf-8', newline='\n').write('\n'.join(out))
print('functions:', sum(l.startswith('### ') for l in out))
