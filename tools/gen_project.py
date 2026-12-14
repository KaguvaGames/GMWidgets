"""Writes the parts of the GMWidgets demo project that are tedious by hand (never run gm-cli resourcetool):
- the extension .yy (settings, options, injections; the function list comes from extgen and is kept),
- every demo object / room / script .yy listed below, and the .yyp resource list.

    python tools/gen_project.py          run it again after every extgen run (tools/extgen.sh does)
"""
import json, os, re, uuid

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PRJ = os.path.join(ROOT, 'source', 'GMWidgets_gml')
EXT = os.path.join(PRJ, 'extensions', 'GMWidgets', 'GMWidgets.yy')

CREATE, STEP, DRAW, DRAW_GUI = (0, 0), (3, 0), (8, 0), (8, 64)
OBJECTS = {
    'obj_wg_app': [CREATE, STEP, DRAW_GUI],
    'obj_wg_pet': [CREATE, STEP, DRAW],
    'obj_wg_match': [CREATE, STEP, DRAW],
    'obj_wg_gallery': [CREATE, STEP, DRAW],
    'obj_wg_tests': [CREATE, STEP, DRAW],
}
ROOMS = {  # room -> object placed in it
    'rm_wg_pet': ['obj_wg_app', 'obj_wg_pet'],
    'rm_wg_match': ['obj_wg_match'],
    'rm_wg_gallery': ['obj_wg_gallery'],
    'rm_wg_tests': ['obj_wg_tests'],
}
SCRIPTS = ['scr_wg_demo', 'scr_wg_templates']
SPRITES = ['spr_wg_pet', 'spr_wg_icons', 'spr_wg_teams', 'spr_wg_room']
FONTS = ['fnt_wg', 'fnt_wg_bold']
LIB_SCRIPTS = ['GMWidgets_API', 'GMWidgets_widgets', 'GMWidgets_layout', 'GMWidgets_preview']
EVENT_FILES = {CREATE: 'Create_0', STEP: 'Step_0', DRAW: 'Draw_0', DRAW_GUI: 'Draw_64'}


def write(path, text):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, 'w', encoding='utf-8', newline='\n') as f:
        f.write(text)


def loose_json(text):
    return json.loads(re.sub(r',(\s*[}\]])', r'\1', text))


def obj_yy(name):
    evs = ''.join('    {"$GMEvent":"v1","%%Name":"","collisionObjectId":null,"eventNum":%d,"eventType":%d,"isDnD":false,"name":"","resourceType":"GMEvent","resourceVersion":"2.0",},\n' % (n, t) for (t, n) in OBJECTS[name])
    return ('{\n  "$GMObject":"",\n  "%%Name":"%s",\n  "eventList":[\n%s  ],\n  "managed":true,\n  "name":"%s",\n  "overriddenProperties":[],\n'
            '  "parent":{"name":"Objects","path":"folders/Demo/Objects.yy",},\n  "parentObjectId":null,\n  "persistent":%s,\n  "physicsAngularDamping":0.1,\n'
            '  "physicsDensity":0.5,\n  "physicsFriction":0.2,\n  "physicsGroup":1,\n  "physicsKinematic":false,\n  "physicsLinearDamping":0.1,\n'
            '  "physicsObject":false,\n  "physicsRestitution":0.1,\n  "physicsSensor":false,\n  "physicsShape":1,\n  "physicsShapePoints":[],\n'
            '  "physicsStartAwake":true,\n  "properties":[],\n  "resourceType":"GMObject",\n  "resourceVersion":"2.0",\n  "solid":false,\n'
            '  "spriteId":null,\n  "spriteMaskId":null,\n  "visible":true,\n}') % (name, evs, name, 'true' if name == 'obj_wg_app' else 'false')


def room_yy(name, objs):
    inst = []
    for i, o in enumerate(objs):
        iname = 'inst_%s_%d' % (name[3:], i)
        inst.append('{"$GMRInstance":"v4","%%Name":"%s","colour":4294967295,"frozen":false,"hasCreationCode":false,"ignore":false,"imageIndex":0,"imageSpeed":1.0,"inheritCode":false,"inheritedItemId":null,"inheritItemSettings":false,"isDnd":false,"name":"%s","objectId":{"name":"%s","path":"objects/%s/%s.yy",},"properties":[],"resourceType":"GMRInstance","resourceVersion":"2.0","rotation":0.0,"scaleX":1.0,"scaleY":1.0,"x":0.0,"y":0.0,}' % (iname, iname, o, o, o))
    order = ''.join('    {"name":"%s","path":"rooms/%s/%s.yy",},\n' % ('inst_%s_%d' % (name[3:], i), name, name) for i in range(len(objs)))
    views = ''.join('    {"hborder":32,"hport":768,"hspeed":-1,"hview":768,"inherit":false,"objectId":null,"vborder":32,"visible":false,"vspeed":-1,"wport":1366,"wview":1366,"xport":0,"xview":0,"yport":0,"yview":0,},\n' for _ in range(8))
    return ('{\n  "$GMRoom":"v1",\n  "%%Name":"%s",\n  "creationCodeFile":"",\n  "inheritCode":false,\n  "inheritCreationOrder":false,\n  "inheritLayers":false,\n'
            '  "instanceCreationOrder":[\n%s  ],\n  "isDnd":false,\n  "layers":[\n'
            '    {"$GMRInstanceLayer":"","%%Name":"Instances","depth":0,"effectEnabled":true,"effectType":null,"gridX":32,"gridY":32,"hierarchyFrozen":false,"inheritLayerDepth":false,"inheritLayerSettings":false,"inheritSubLayers":true,"inheritVisibility":true,"instances":[\n        %s\n      ],"layers":[],"name":"Instances","properties":[],"resourceType":"GMRInstanceLayer","resourceVersion":"2.0","userdefinedDepth":false,"visible":true,},\n'
            '    {"$GMRBackgroundLayer":"","%%Name":"Background","animationFPS":15.0,"animationSpeedType":0,"colour":4281019179,"depth":100,"effectEnabled":true,"effectType":null,"gridX":32,"gridY":32,"hierarchyFrozen":false,"hspeed":0.0,"htiled":false,"inheritLayerDepth":false,"inheritLayerSettings":false,"inheritSubLayers":true,"inheritVisibility":true,"layers":[],"name":"Background","properties":[],"resourceType":"GMRBackgroundLayer","resourceVersion":"2.0","spriteId":null,"stretch":false,"userdefinedAnimFPS":false,"userdefinedDepth":false,"visible":true,"vspeed":0.0,"vtiled":false,"x":0,"y":0,},\n'
            '  ],\n  "name":"%s",\n  "parent":{"name":"Rooms","path":"folders/Demo/Rooms.yy",},\n  "parentRoom":null,\n  "physicsSettings":{"inheritPhysicsSettings":false,"PhysicsWorld":false,"PhysicsWorldGravityX":0.0,"PhysicsWorldGravityY":10.0,"PhysicsWorldPixToMetres":0.1,},\n'
            '  "resourceType":"GMRoom",\n  "resourceVersion":"2.0",\n  "roomSettings":{"Height":1280,"inheritRoomSettings":false,"persistent":false,"Width":720,},\n  "sequenceId":null,\n'
            '  "views":[\n%s  ],\n  "viewSettings":{"clearDisplayBuffer":true,"clearViewBackground":false,"enableViews":false,"inheritViewSettings":false,},\n  "volume":1.0,\n}') % (
                name, order, ',\n        '.join(inst), name, views)


def script_yy(name, folder='folders/Demo/Scripts.yy', parent='Scripts'):
    return '{\n  "$GMScript":"v1",\n  "%%Name":"%s",\n  "isCompatibility":false,\n  "isDnD":false,\n  "name":"%s",\n  "parent":{"name":"%s","path":"%s",},\n  "resourceType":"GMScript",\n  "resourceVersion":"2.0",\n}' % (name, name, parent, folder)


def ext_option(name, display, default, desc, opt_type, items=()):
    return {"$GMExtensionOption": "", "%Name": name, "defaultValue": default, "description": desc, "displayName": display,
            "exportToINI": opt_type != 5, "extensionId": None, "guid": str(uuid.uuid5(uuid.NAMESPACE_URL, 'gmwidgets/' + name)),
            "hidden": False, "listItems": list(items), "name": name, "optType": opt_type, "resourceType": "GMExtensionOption", "resourceVersion": "2.0"}


BOOL, TEXT, LABEL, LIST = 0, 2, 5, 6
DEFAULTS = {  # the demo's three widgets; slot 4 is free
    1: ('True', 'pet', 'Mochi', 'How is your pet doing?', 'small,medium,large,lock_rect,lock_circle', 'small'),
    2: ('True', 'match', 'Next match', 'The countdown to your next match', 'small,medium', 'medium'),
    3: ('True', 'care', 'Pet care', 'What your pet needs', 'medium', 'medium'),   # drawn by the demo's own native code
    4: ('False', 'widget4', 'Widget 4', 'A widget of this game', 'small,medium', 'small'),
}


def options():
    out = []
    for i, (on, wid, title, desc, sizes, first) in DEFAULTS.items():
        p = 'widget%d' % i
        out += [
            ext_option('__label_w%d' % i, '', 'WIDGET %d' % i, '', LABEL),
            ext_option(p + 'Enabled', 'Offer this widget', on, 'On: the player finds this widget in the phone\'s widget list.', BOOL),
            ext_option(p + 'Id', 'Id', wid, 'The name your code uses: widgets_update("%s", ..). Letters, numbers and _. Don\'t change it after release: players would lose the widget.' % wid, TEXT),
            ext_option(p + 'Title', 'Title', title, 'The name in the phone\'s widget list.', TEXT),
            ext_option(p + 'Description', 'Description', desc, 'One line under the title in the widget list. Write an apostrophe as \\\' (Android needs it).', TEXT),
            ext_option(p + 'Sizes', 'Sizes', sizes, 'iOS: the sizes on offer, separated by commas: small, medium, large, lock_rect, lock_circle, lock_inline. Android widgets can always be resized.', TEXT),
            ext_option(p + 'AndroidSize', 'First size (Android)', first, 'The size of a new widget on an Android home screen.', LIST, ['small', 'medium', 'large']),
        ]
    out += [
        ext_option('__label_ios', '', 'IOS', '', LABEL),
        ext_option('iosAppGroup', 'App group', 'group.$(PRODUCT_BUNDLE_IDENTIFIER)', 'The shared storage of the game and its widgets. The default is "group." + your bundle id. It must exist in your Apple developer account (Xcode makes it with automatic signing). See docs/IOS_SETUP.md.', TEXT),
        ext_option('iosBundleSuffix', 'Widget bundle id ending', 'widgets', 'The widget program\'s own id is your bundle id + "." + this.', TEXT),
        ext_option('iosAddTarget', 'Add the widget target by itself', 'True', 'On: the build adds the widget program to the Xcode project (during pod install). Off: run gmwidgets_xcode.rb yourself.', BOOL),
    ]
    return out


O = '${YYEXTOPT_GMWidgets_%s}'


def ios_injection():
    kinds = ''.join(
        '    <dict>\r\n'
        '      <key>enabled</key><string>%s</string>\r\n      <key>id</key><string>%s</string>\r\n      <key>title</key><string>%s</string>\r\n'
        '      <key>description</key><string>%s</string>\r\n      <key>sizes</key><string>%s</string>\r\n    </dict>\r\n'
        % tuple(O % ('widget%d%s' % (i, k)) for k in ('Enabled', 'Id', 'Title', 'Description', 'Sizes')) for i in range(1, 5))
    return ('\r\n<YYIosPlist>\r\n'
            '  <key>NSSupportsLiveActivities</key><true/>\r\n'
            '  <key>GMWidgetsAppGroup</key><string>' + O % 'iosAppGroup' + '</string>\r\n'
            '  <key>GMWidgetsScheme</key><string>gmwidgets.$(PRODUCT_BUNDLE_IDENTIFIER)</string>\r\n'
            '  <key>GMWidgetsBundleSuffix</key><string>' + O % 'iosBundleSuffix' + '</string>\r\n'
            '  <key>GMWidgetsKinds</key>\r\n  <array>\r\n' + kinds + '  </array>\r\n'
            '</YYIosPlist>\r\n'
            '<YYIosEntitlements>\r\n  <key>com.apple.security.application-groups</key>\r\n'
            '  <array><string>' + O % 'iosAppGroup' + '</string></array>\r\n</YYIosEntitlements>\r\n'
            '<YYIosCFBundleURLSchemesArray>\r\n  <string>gmwidgets.$(PRODUCT_BUNDLE_IDENTIFIER)</string>\r\n</YYIosCFBundleURLSchemesArray>\r\n'
            # GameMaker writes this into the Podfile and runs "pod install" on the Mac before it builds. No pod is added:
            # once pod install is done, the script adds the widget target to the Xcode project.
            '<YYIosCocoaPods>\r\n'
            "  if '" + O % 'iosAddTarget' + "' =~ /\\A(true|1)\\z/i\r\n"
            "    gmwidgets_folder = Dir.pwd\r\n"
            "    at_exit do\r\n"
            "      if $!.nil? or ($!.is_a?(SystemExit) and $!.success?)\r\n"
            "        gmwidgets_script = Dir.glob(File.join(gmwidgets_folder, 'Fw', '**', 'gmwidgets_xcode.rb')).first\r\n"
            "        if gmwidgets_script.nil? then puts 'GMWidgets: gmwidgets_xcode.rb is missing from the Fw folder, no widget target was added'\r\n"
            "        else load gmwidgets_script; GMWidgetsXcode.run(gmwidgets_folder) end\r\n"
            "      end\r\n"
            "    end\r\n"
            "  end\r\n"
            '</YYIosCocoaPods>\r\n')


def android_injection():
    recv = ''
    for i in range(1, 5):
        recv += ("<toExpand condition='" + O % ('widget%dEnabled' % i) + "'>\r\n"
                 '<receiver android:name=".GMWidgetsProvider$Slot%d" android:exported="true" android:label="%s">\r\n'
                 '  <intent-filter><action android:name="android.appwidget.action.APPWIDGET_UPDATE" /></intent-filter>\r\n'
                 '  <meta-data android:name="android.appwidget.provider" android:resource="@xml/gmwidgets_info%d_%s" />\r\n'
                 '  <meta-data android:name="gmwidgets.kind" android:value="%s" />\r\n'
                 '</receiver>\r\n</toExpand>\r\n') % (i, O % ('widget%dTitle' % i), i, O % ('widget%dAndroidSize' % i), O % ('widget%dId' % i))
    return ('\r\n<YYAndroidStringValuesInjection>\r\n'
            + ''.join('<string name="gmwidgets_description%d">%s</string>\r\n' % (i, O % ('widget%dDescription' % i)) for i in range(1, 5))
            + '</YYAndroidStringValuesInjection>\r\n'
            '<YYAndroidManifestApplicationInject>\r\n' + recv +
            '<receiver android:name=".GMWidgetsActions" android:exported="false" />\r\n'
            '</YYAndroidManifestApplicationInject>\r\n')


def make_extension():
    old = loose_json(open(EXT, encoding='utf-8').read()) if os.path.exists(EXT) else None
    fw = lambda n, weak: {"$GMExtensionFrameworkEntry": "", "%Name": n, "embed": 0, "name": n, "resourceType": "GMExtensionFrameworkEntry", "resourceVersion": "2.0", "weakReference": weak}
    ext = {
        "$GMExtension": "", "%Name": "GMWidgets", "androidactivityinject": None, "androidclassname": "GMWidgets",
        "androidcodeinjection": android_injection(), "androidinject": "", "androidmanifestinject": None, "androidPermissions": [],
        "androidProps": True, "androidsourcedir": "", "author": "", "classname": "GMWidgets", "copyToTargets": -1,   # everywhere, so that extension_get_option_value works on a PC
        "description": "Home screen widgets (Android, iOS), iOS Live Activities and an in-game preview",
        "exportToGame": True, "extensionVersion": "1.0.0",
        "files": [
            {"$GMExtensionFile": "v1", "%Name": "", "constants": [], "copyToTargets": 12, "filename": "GMWidgets.ext",
             "final": "", "functions": old["files"][0]["functions"] if old else [], "init": "", "kind": 4, "name": "", "origname": "", "ProxyFiles": [],
             "resourceType": "GMExtensionFile", "resourceVersion": "2.0", "uncompress": False, "usesRunnerInterface": False},
        ],
        "gradleinject": None, "hasConvertedCodeInjection": True, "helpfile": "", "HTML5CodeInjection": "", "html5Props": False,
        "IncludedResources": [], "installdir": "", "iosCocoaPodDependencies": "", "iosCocoaPods": "",
        "ioscodeinjection": ios_injection(), "iosdelegatename": "", "iosplistinject": "", "iosProps": True,
        "iosSystemFrameworkEntries": [fw("UIKit.framework", False), fw("WidgetKit.framework", True), fw("ActivityKit.framework", True)],
        "iosThirdPartyFrameworkEntries": [fw("GMWidgets.xcframework", False)],
        "license": "MIT", "maccompilerflags": "",
        "maclinkerflags": "\"-ObjC\", \"-L$(TOOLCHAIN_DIR)/usr/lib/swift/$(PLATFORM_NAME)\", \"-L$(SDKROOT)/usr/lib/swift\"",
        "macsourcedir": "", "name": "GMWidgets", "options": options(),
        "optionsFile": "options.json", "packageId": "", "parent": {"name": "GMWidgets", "path": "folders/GMWidgets.yy"},
        "productId": "", "resourceType": "GMExtension", "resourceVersion": "2.0", "sourcedir": "", "supportedTargets": -1,
        "tvosclassname": None, "tvosCocoaPodDependencies": "", "tvosCocoaPods": "", "tvoscodeinjection": "", "tvosdelegatename": None,
        "tvosmaccompilerflags": "", "tvosmaclinkerflags": "", "tvosplistinject": None, "tvosProps": False,
        "tvosSystemFrameworkEntries": [], "tvosThirdPartyFrameworkEntries": [],
    }
    write(EXT, json.dumps(ext, indent=2))
    return len(ext["files"][0]["functions"])


def make_android_resources():
    """One appwidget-provider file for each slot and first size"""
    cells = {'small': (2, 2, 110, 110), 'medium': (4, 2, 250, 110), 'large': (4, 4, 250, 250)}
    for i in range(1, 5):
        for size, (cw, ch, w, h) in cells.items():
            write(os.path.join(os.path.dirname(EXT), 'AndroidSource', 'res', 'xml', 'gmwidgets_info%d_%s.xml' % (i, size)),
                  '<?xml version="1.0" encoding="utf-8"?>\n<appwidget-provider xmlns:android="http://schemas.android.com/apk/res/android"\n'
                  '    android:minWidth="%ddp" android:minHeight="%ddp" android:minResizeWidth="110dp" android:minResizeHeight="50dp"\n'
                  '    android:targetCellWidth="%d" android:targetCellHeight="%d" android:resizeMode="horizontal|vertical"\n'
                  '    android:updatePeriodMillis="0" android:widgetCategory="home_screen" android:initialLayout="@layout/gmwidgets_empty"\n'
                  '    android:previewImage="@drawable/gmwidgets_preview" android:description="@string/gmwidgets_description%d" />\n' % (w, h, cw, ch, i))


def make_android_layouts():
    """Text views: RemoteViews can't set the place of a text inside its view before Android 12, so there is a file for each"""
    head = '<?xml version="1.0" encoding="utf-8"?>\n<!-- made by tools/gen_project.py -->\n'
    box = '<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android" android:id="@+id/gmw_box"\n    android:layout_width="match_parent" android:layout_height="match_parent">\n%s</FrameLayout>\n'
    view = '    <%s android:id="@+id/gmw_view" android:layout_width="match_parent" android:layout_height="match_parent"%s />\n'
    root = os.path.join(os.path.dirname(EXT), 'AndroidSource', 'res')
    out = lambda n, t: write(os.path.join(root, 'layout', n + '.xml'), head + t)
    h = {'l': 'left', 'c': 'center_horizontal', 'r': 'right'}
    v = {'t': 'top', 'm': 'center_vertical', 'b': 'bottom'}
    for hk, hv in h.items():
        for vk, vv in v.items():
            out('gmwidgets_text_' + hk + vk, box % (view % ('TextView', ' android:gravity="%s|%s" android:includeFontPadding="false" android:ellipsize="end"' % (hv, vv))))
        for bk, bv in {'n': 'normal', 'b': 'bold'}.items():
            for fk, fv in {'n': 'sans-serif', 's': 'serif', 'm': 'monospace'}.items():
                out('gmwidgets_clock_' + hk + bk + fk, box % (view % ('Chronometer', ' android:gravity="%s|center_vertical" android:includeFontPadding="false" android:maxLines="1" android:textStyle="%s" android:fontFamily="%s"' % (hv, bv, fv))))
    out('gmwidgets_image', box % (view % ('ImageView', ' android:scaleType="fitXY" android:importantForAccessibility="no"')))
    out('gmwidgets_tap', box % (view % ('ImageView', ' android:background="@drawable/gmwidgets_press" android:importantForAccessibility="yes"')))
    out('gmwidgets_custom', box % (view % ('FrameLayout', '')))
    out('gmwidgets_root', '<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android" android:id="@android:id/background"\n    android:layout_width="match_parent" android:layout_height="match_parent" android:theme="@android:style/Theme.DeviceDefault" />\n')
    out('gmwidgets_empty', '<FrameLayout xmlns:android="http://schemas.android.com/apk/res/android" android:id="@android:id/background"\n    android:layout_width="match_parent" android:layout_height="match_parent" android:background="@drawable/gmwidgets_panel">\n'
        '    <ImageView android:id="@+id/gmw_icon" android:layout_width="56dp" android:layout_height="56dp" android:layout_gravity="center" android:importantForAccessibility="no" />\n</FrameLayout>\n')
    # the demo's own layout for { type: "custom", name: "wg_care" }: a view's id is the name of a value (docs/CUSTOM.md)
    rows = ''.join(
        '    <LinearLayout android:layout_width="match_parent" android:layout_height="0dp" android:layout_weight="1" android:gravity="center_vertical">\n'
        '        <TextView android:id="@+id/text_%s" android:layout_width="64dp" android:layout_height="wrap_content" android:textColor="#FFFFFFFF" android:textSize="14sp" />\n'
        '        <ProgressBar android:id="@+id/progress_%s" style="@android:style/Widget.DeviceDefault.ProgressBar.Horizontal" android:layout_width="0dp" android:layout_height="wrap_content" android:layout_weight="1" />\n'
        '    </LinearLayout>\n' % (k, k) for k in ('food', 'sleep', 'fun'))
    out('wg_care', '<LinearLayout xmlns:android="http://schemas.android.com/apk/res/android" android:orientation="vertical"\n    android:layout_width="match_parent" android:layout_height="match_parent">\n' + rows + '</LinearLayout>\n')
    shape = '<shape xmlns:android="http://schemas.android.com/apk/res/android">\n    <solid android:color="%s" />\n    <corners android:radius="%s" />\n</shape>\n'
    write(os.path.join(root, 'drawable', 'gmwidgets_panel.xml'), head + shape % ('#FF2B3A67', '16dp'))
    write(os.path.join(root, 'drawable', 'gmwidgets_preview.xml'), head + shape % ('#FF2B3A67', '16dp'))
    write(os.path.join(root, 'drawable', 'gmwidgets_press.xml'), head + '<selector xmlns:android="http://schemas.android.com/apk/res/android">\n    <item android:state_pressed="true">\n        <shape><solid android:color="#30000000" /><corners android:radius="16dp" /></shape>\n    </item>\n    <item><shape><solid android:color="#00000000" /></shape></item>\n</selector>\n')


def make_demo():
    for o, evs in OBJECTS.items():
        d = os.path.join(PRJ, 'objects', o)
        write(os.path.join(d, o + '.yy'), obj_yy(o))
        for ev in evs:
            p = os.path.join(d, EVENT_FILES[ev] + '.gml')
            if not os.path.exists(p):
                write(p, '')
    for r, objs in ROOMS.items():
        write(os.path.join(PRJ, 'rooms', r, r + '.yy'), room_yy(r, objs))
    for s in SCRIPTS:
        write(os.path.join(PRJ, 'scripts', s, s + '.yy'), script_yy(s))
        p = os.path.join(PRJ, 'scripts', s, s + '.gml')
        if not os.path.exists(p):
            write(p, '')
    for s in LIB_SCRIPTS:
        write(os.path.join(PRJ, 'scripts', s, s + '.yy'), script_yy(s, 'folders/GMWidgets.yy', 'GMWidgets'))


def make_yyp():
    res = [('ExtensionCore', 'extensions/ExtensionCore/ExtensionCore.yy'), ('GMWidgets', 'extensions/GMWidgets/GMWidgets.yy'),
           ('ExtensionCore_api', 'scripts/ExtensionCore_api/ExtensionCore_api.yy'),
           ('ExtensionCore_exports', 'scripts/ExtensionCore_exports/ExtensionCore_exports.yy')]
    for kind, names in (('scripts', LIB_SCRIPTS + SCRIPTS), ('objects', OBJECTS), ('rooms', ROOMS), ('sprites', SPRITES), ('fonts', FONTS)):
        res += [(n, '%s/%s/%s.yy' % (kind, n, n)) for n in names]
    lines = ''.join('    {"id":{"name":"%s","path":"%s",},},\n' % r for r in res)
    rooms = ''.join('    {"roomId":{"name":"%s","path":"rooms/%s/%s.yy",},},\n' % (r, r, r) for r in ROOMS)
    folders = [('ExtensionCore', 'folders/ExtensionCore.yy'), ('GMWidgets', 'folders/GMWidgets.yy'), ('Demo', 'folders/Demo.yy')]
    folders += [(n, 'folders/Demo/%s.yy' % n) for n in ('Objects', 'Rooms', 'Scripts', 'Sprites', 'Fonts')]
    fl = ''.join('    {"$GMFolder":"","%%Name":"%s","folderPath":"%s","name":"%s","resourceType":"GMFolder","resourceVersion":"2.0",},\n' % (n, p, n) for n, p in folders)
    data = os.path.join(PRJ, 'datafiles')
    inc = ''.join('    {"$GMIncludedFile":"","%%Name":"%s","CopyToMask":%d,"filePath":"datafiles","name":"%s","resourceType":"GMIncludedFile","resourceVersion":"2.0",},\n' % (n, 4 if n.endswith('.swift') else -1, n)
                  for n in sorted(os.listdir(data)) if not n.startswith('.')) if os.path.isdir(data) else ''
    yyp = ('{\n  "$GMProject":"v1",\n  "%%Name":"GMWidgets",\n  "AudioGroups":[\n'
           '    {"$GMAudioGroup":"v1","%%Name":"audiogroup_default","exportDir":"","name":"audiogroup_default","resourceType":"GMAudioGroup","resourceVersion":"2.0","targets":-1,},\n'
           '  ],\n  "configs":{"children":[{"children":[],"name":"Autotest",},],"name":"Default",},\n  "defaultScriptType":0,\n  "Folders":[\n%s  ],\n  "ForcedPrefabProjectReferences":[],\n'
           '  "IncludedFiles":[\n%s  ],\n  "isEcma":false,\n  "LibraryEmitters":[],\n  "MetaData":{\n    "IDEVersion":"2024.14.4.222",\n  },\n'
           '  "name":"GMWidgets",\n  "resources":[\n%s  ],\n  "resourceType":"GMProject",\n  "resourceVersion":"2.0",\n  "RoomOrderNodes":[\n%s  ],\n'
           '  "templateType":"game",\n  "TextureGroups":[\n'
           '    {"$GMTextureGroup":"","%%Name":"Default","autocrop":false,"border":2,"compressFormat":"bz2","customOptions":"","directory":"","groupParent":null,"isScaled":true,"loadType":"default","mipsToGenerate":0,"name":"Default","resourceType":"GMTextureGroup","resourceVersion":"2.0","targets":-1,},\n'
           '  ],\n}') % (fl, inc, lines, rooms)
    write(os.path.join(PRJ, 'GMWidgets.yyp'), yyp)


if __name__ == '__main__':
    n = make_extension()
    make_android_resources()
    make_android_layouts()
    make_demo()
    make_yyp()
    print('ok: %d native functions' % n)
