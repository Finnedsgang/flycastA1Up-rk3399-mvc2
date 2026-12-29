# FlycastA1Up for RK3399 / Mali-T860 (Arcade1Up Marvel vs. Capcom 2)

A patch that brings [bremen79's FlycastA1Up](https://github.com/bremen79/flycastA1Up) to the Arcade1Up Marvel vs. Capcom 2 cabinet, so NAOMI 2 games become playable on it. The original fork targets the Yoga Flame cabinet, which has a Mali-G52 and a 32-bit Android build.

| | Yoga Flame (original target) | MvC2 cabinet (this patch) |
|---|---|---|
| Board | – | GT3399-MB-V1.1 |
| CPU | 32-bit ARM build | RK3399, 2× Cortex-A72 1.8 GHz + 4× Cortex-A53 1.4 GHz, 64-bit build |
| GPU | Mali-G52 | Mali-T860 (Midgard) |
| Android | 10 or later | 7.1.2, no root needed |
| Renderer | native Mali code | Vulkan |

Other RK3399 boards may work, but only this cabinet has been tested.

**No games, BIOS files or APKs are included.** Use your own.

## What the patch changes

- **64-bit port.** The fork's threaded NAOMI 2 geometry engine used 32-bit only instructions for the floating point control register.
- **Android 7 support.** Replaces the Java calls that need Android 8 or later. As a side effect, saves stay in the app's own folder, without the fork's SD card migration and cache trimming.
- **Automatic NAOMI 2 settings.** Vulkan, 480 lines, threaded rendering and per-strip sorting for every NAOMI 2 game without its own settings. Fast geometry is off, see below. See `core/emulator.cpp`.
- **Faster lighting for Virtua Striker 3.** Two dedicated vertex shaders for the light sets this game uses: three parallel lights, or six spot lights, diffuse only. The generic loop handled up to 120,000 vertices a frame and was the main GPU cost. See `computeColors` in `core/rend/vulkan/shaders.cpp` and `classify` in `core/rend/vulkan/drawer.cpp`.
- **No more flickering shadows.** With fast geometry on, opaque and translucent polygons compute depth in two different ways. Surfaces that lie on top of each other then fight for the same pixels: in Virtua Striker 3, about 8–9% of the frames in the attract mode had large shadows popping in or out on the pitch. With it off, four test runs had none.
- **Core placement.** `bigcore.c` keeps the two busiest threads on the Cortex-A72 cores.
- **Texture detail.** Removes the fork's extra −1 mip bias.
- **Cabinet buttons** in the emulator menu.

## Results

Virtua Striker 3, attract mode, same 60 seconds after launch, with a 120 mm fan on the board:

| | Average | Frames over 25 ms | Frames over 42 ms |
|---|---|---|---|
| Before the lighting change (2 runs) | 45.9 and 47.4 fps | 20.1% and 18.3% | 180 and 155 |
| With the lighting change, fast geometry on (3 runs) | 52.3 to 53.2 fps | 11.1% to 12.2% | 21 to 23 |
| Same, fast geometry off: the default (1 run) | 51.2 fps | 16.2% | 14 |

It is not a locked 60 fps. Heavy scenes still drop to about 45.

Cooling matters. Without a fan the chip reached 74–76 °C and the fast cores dropped to 1.0–1.4 GHz. With a fan it stays around 60 °C at full speed.

## Build

```
export JAVA_HOME=/path/to/jdk-21
export ANDROID_HOME=/path/to/android-sdk
bash build.sh
```

The script clones the fork at commit `60084ef`, applies the patch and builds a debug-signed APK. On Windows, run it from Git Bash.

### Package name and performance mode

The default package name is `com.flycast.emulator.rk3399`. On this cabinet the firmware gives its performance mode (fast cores at 1.8 GHz, GPU and RAM at 800 MHz) only to the packages listed in `/system/etc/package_performance.xml`, mostly benchmarks. To get it, build with one of those names:

```
APP_ID=com.antutu.ABenchMark VERSION_CODE=2942 bash build.sh
```

Do this for your own cabinet only. **Don't distribute an APK that carries another app's package name.** It also conflicts with the real app if that is installed.

## Buttons

Copy the files in `mappings/` to `Android/data/<package name>/files/mappings/`. They assume the cabinet's controller is called `Android_robot`.

- `Android_robot_arcade.cfg`: top row 1, 2, 3 and bottom row 4, 5, 6.
- `Android_robot_VIRTUA STRIKER 3_arcade.cfg`: long pass, shoot and short pass on both rows.

## Tuning without rebuilding

Set a value over ADB and restart the emulator. Values are lost on reboot.

| Property | Default | Meaning |
|---|---|---|
| `debug.fc.fl` | 1 | Dedicated lighting shaders. 0 uses the generic loop. |
| `debug.fc.fast` | 0 | Fast geometry. 1 is slightly faster but shadows flicker. |
| `debug.fc.strip` | 1 | Per-strip sorting. 0 is much slower. |
| `debug.fc.big` | 2 | Threads kept on the fast cores, 0 to 4. 3 made no measurable difference. |
| `debug.fc.mip` | 0 | Mip bias. −1 is the fork's value. 1 is blurrier and was not faster. |
| `debug.fc.nz` | 0 | Experimental hardware depth. Lowers GPU load slightly, no clear fps gain. |

`adb logcat -s FCPerf` prints the fork's own timings once a second.

## Where to look next

- **Render thread.** In normal play it needs about 17 ms a frame, just over the 16.7 ms budget. The profile is flat: `memcpy` 14%, `sortPolyParams` 4%, descriptor updates and draw recording below that. Fewer, larger draws would help most.
- **Geometry thread.** `StripClipper::clip` and the vertex copies after it take about a third of it.
- **More light sets.** Other NAOMI 2 games may fall back to the generic loop. Shapes 6 and 7 are a template.
- **Native renderer.** The fork's Mali code generates Bifrost programs, so it can't run on Midgard GPUs such as the T860.
- **Fast geometry without the flicker.** Its opaque path takes depth from a perspective-corrected `1/w` varying, the other path from a linear one. Making both agree would recover about 3% of the frames.

## Credits and license

- [FlycastA1Up](https://github.com/bremen79/flycastA1Up) by Francesco Orabona, which provides nearly all the NAOMI 2 speed-ups this patch relies on.
- [Flycast](https://github.com/flyinghead/flycast) by flyinghead and contributors, based on [reicast](https://github.com/skmp/reicast-emulator).

The changes here are available under GPL-2.0-or-later, see [LICENSE](LICENSE). The fork's `NOTICE.md` lists the terms for the rest, and states GPLv3 as the intended license for a combined Android build. If you share an APK, share its source too.

This is an unofficial project, not affiliated with Arcade1Up, SEGA or Capcom. No warranty.
