# Updating a Live Activity from a server

**Not built into version 1.0.0, and not tested.** This page says what is there and what is missing, for a game that needs it.

A game can't update its card once iOS has paused it. A server can, through Apple's push service (APNs). It needs:

1. **A push token for each Live Activity.** The library starts activities without one. In `GMWidgetsSwift.swift`, `Activity.request` would
   need `pushType: .token`, and a new callback that gives the game each value of `activity.pushTokenUpdates`. The app also needs the
   Push Notifications capability.
2. **The game sends that token to your server**, with the activity's name.
3. **The server sends a push** to `https://api.push.apple.com/3/device/<token>`:

```
apns-push-type: liveactivity
apns-topic: com.you.game.push-type.liveactivity
apns-priority: 10
```
```json
{ "aps": { "timestamp": 1765500000, "event": "update", "content-state": { "scene": "..." },
           "alert": { "title": "Goal!", "body": "2 - 1" } } }
```

`event: "end"` ends it, with `"dismissal-date"`. Priority 5 doesn't count towards Apple's limit, 10 does. The whole push may be 4 KB.

## The scene

`widgets_live_export(template, data)` gives the `scene` string for a look. A scene holds finished positions and texts, so a server has two
choices: keep one exported scene for each situation and replace the texts in it, or run the same GML on a GameMaker server.

A long scene must be compressed: `"z:"` + base64 of raw DEFLATE.

```python
import base64, zlib
def pack(scene):
    if len(scene.encode()) <= 1200: return scene
    z = zlib.compressobj(9, zlib.DEFLATED, -15)
    return "z:" + base64.b64encode(z.compress(scene.encode()) + z.flush()).decode()
```

Pictures can't be sent: the push can only name pictures that the game stored with `widgets_image_set_sprite`.
