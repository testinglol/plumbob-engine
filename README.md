# Plumbob Engine

![Plumbob Engine — Summer, Autumn, and Winter](.github/assets/seasons-banner.jpg)

**Play *The Sims 1* natively on modern Macs, Windows, and Linux — with seasons, real lighting, taller houses, and safer saves.**

Plumbob Engine is a new engine for *The Sims 1*. It reads the game you already own and runs it as a normal app on Mac, Windows, and Linux. It keeps the original art, sounds, interface, and Sim behavior, and adds new features on top. Every addition can be switched off if you want the classic experience.

> **Disclaimer**: Plumbob Engine is an independent engine reimplementation and is not affiliated with, endorsed by, or sponsored by Electronic Arts Inc. or Maxis. All trademarks belong to their respective owners.

## Get Started

You need your own copy of *The Sims 1* (for example *Complete Collection* or *Legacy Collection*). Plumbob Engine includes no game files, and it never changes the files in your game folder.

1. Download the latest version for your computer from the [Releases page](https://github.com/testinglol/plumbob-engine/releases/latest):

   | Computer | Download | How to open |
   | --- | --- | --- |
   | Mac (Apple Silicon, macOS 14 or later) | `Plumbob-Engine-macOS-arm64.zip` | Unzip, then open **Plumbob Engine.app**. The first time, Control-click the app and choose **Open**. |
   | Windows (64-bit) | `Plumbob-Engine-Windows-x64.zip` | Unzip, then run **SimsSDL.exe**. |
   | Linux (64-bit) | `Plumbob-Engine-Linux-x64.zip` | Unzip, then run `./SimsSDL`. |

2. On first launch, choose the folder where *The Sims 1* is installed (the folder that has `GameData` and `UIGraphics` in it).
3. Play. Your neighborhoods from the installed game are copied into Plumbob Engine's own save folder, so your original saves stay as they were.

Nothing else to install. Updates are built in: the game tells you when a new version is out and can update itself.

## What's New

### Made for today's computers

- Native app for Apple Silicon Macs, 64-bit Windows, and Linux.
- Any window size. Resize freely, or press **Alt+Enter** for borderless fullscreen.
- Made for high-resolution screens: automatic **UI Scale** (adjust with **Ctrl/Cmd +** and **Ctrl/Cmd −**), sharp high-resolution text in menus, tooltips, and pie menus, and crisp redrawn buttons and icons.
- Neighborhood backdrops fill wide and 4K screens.

### Better-looking lots (Enhanced Graphics, on by default)

- Real sunlight and moonlight that move across the sky through the day, with warm sunrises and sunsets and dark, starry nights.
- Real-time shadows from walls, roofs, trees, furniture, Sims, and even cars that pull up to the house.
- Soft shading in room corners and under furniture.
- Each part can be switched on or off in **Options → Graphics**. Turn it all off for the original look.

### Seasons (on by default)

- Spring, Summer, Autumn, and Winter, each lasting 3, 7, or 14 Sim days — your choice.
- Weather: clouds, rain and puddles, and snow that builds up on the ground and roofs, with footprints left behind by Sims.
- Leaves change color and fall in autumn; trees and bushes go bare in winter.
- A weather forecast in the Live Mode panel.
- Pick a **Mild**, **Temperate**, or **Harsh** climate for each neighborhood.

### Build bigger

- Houses up to **16 floors** tall. New floors unlock as you build, and stairs work between all of them.
- A story picker in the control panel that still shows the classic 2-story buttons when you only have 2 floors.

### A world around your lot

- Streets, sidewalks, hills, and trees continue past the edge of the lot, matched to your neighborhood.
- Cars, the school bus, carpools, and people pass by on the street.

### Neighborhoods and saving

- **Choose Neighborhood**: a new button on the neighborhood screen lets you switch between all 8 built-in neighborhoods and your own towns, with previews of each one and its families.
- Rename, copy, reset (with or without Sims), or delete a neighborhood in one click.
- Automatic backups before any reset, plus rolling save backups.
- Crash-safe saving: a crash or power cut during a save will not damage your neighborhood.
- Fast saves, under a second on most lots.
- Leaving without saving undoes everything that happened, including trips Downtown, on Vacation, or to Studio Town.
- Neighborhoods and houses with damaged data still open, keeping everything that can be read.
- Lot pictures on the neighborhood map are drawn fresh from the actual houses.

### Mods and custom content

- A **Mods** menu in the game to turn add-on packs on and off.
- Custom content in `Downloads` loads faster, and skins, wallpapers, and floors inside subfolders are found automatically.
- Optional **CC Folder Browser** pack: a Buy Mode tab that groups your custom content by the folder it came from.

## Controls

The original controls all work. In addition:

| Action | Keys |
| --- | --- |
| Move the camera | Right-click and drag |
| Zoom | Mouse wheel, or `+` / `-` |
| Rotate the view | `[` / `]` or `,` / `.` |
| Pause / game speed | `Space` or `P` / `1`, `2`, `3` |
| Next Sim | `Tab` |
| Change floor | `Page Up` / `Page Down` |
| Walls up, cutaway, down | `W`, or `Home` / `End` for walls and roofs |
| Live / Buy / Build / Camera / Options | `F1` – `F5` |
| Save / Load | `S` / `L` |
| Rotate a held object | `R` |
| Sell a held object | `Delete` or `Backspace` |
| Fill a room / draw a box of walls | Hold `Shift` in Build mode |
| Fullscreen | `Alt+Enter` |
| UI Scale | `Ctrl/Cmd +`, `Ctrl/Cmd −`, `Ctrl/Cmd 0` to reset |
| Open the log folder | `Ctrl+Shift+L` (`Cmd+Shift+L` on Mac) |

The classic cheats (such as `rosebud`, `klapaucius`, and `motherlode`) are available too.

## Where Your Saves Are

Plumbob Engine keeps its saves, settings, and logs in its own folder, separate from the game:

- **Mac:** `~/Library/Application Support/PlumbobEngine`
- **Windows:** `%LOCALAPPDATA%\PlumbobEngine`
- **Linux:** `~/.local/share/PlumbobEngine`

Your families and houses are in `runtime/profiles`, and backups are in `Saves/backups` inside each profile.

## If Something Goes Wrong

1. Press **Ctrl+Shift+L** (**Cmd+Shift+L** on Mac). This works at any time, even on the loading screen, and opens the folder with `latest.log`.
2. Attach `latest.log` when you [report a problem](https://github.com/testinglol/plumbob-engine/issues).

On Windows, these can help if the game will not start:

- `SimsSDL.exe --gpu-driver vulkan` or `SimsSDL.exe --gpu-driver direct3d12` tries a different graphics mode.
- `SimsSDL.exe --no-audio` starts without sound, to rule out audio problems.

---

## For Developers

Plumbob Engine is written in C# (.NET 9) on SDL3 (`SDL_GPU`): Metal on macOS, Direct3D 12 or Vulkan on Windows, and Vulkan on Linux.

Requirements: the .NET 9 SDK and SDL3 (`brew install sdl3` on macOS; `SDL3_DIR` / `-SdlDir` on Windows; `SDL3_DIR` or `SDL3_LIB` on Linux).

```sh
# Build the macOS app (Plumbob Engine.app) and run it
./tools/build_native_app.command
SIMS_GAME_DIR="/path/to/The Sims 1" ./tools/play_sdl.command

# Package release archives into dist/
./tools/package_release.command <version>
pwsh -File tools/package_windows.ps1 -Version <version> -SdlDir C:\path\to\SDL3
./tools/package_linux.sh <version>

# Run tests (tests that need game files are skipped when none are found)
dotnet test native/SimsEngine.Tests/SimsEngine.Tests.csproj -c Release -p:EnableWindowsTargeting=true --nologo
```

| Folder | Contents |
| --- | --- |
| `native/SimsEngine` | SimAntics VM, routing, file formats, lot state |
| `native/SimsSimulation` | Lot host, scene exporter, catalog and neighborhood services |
| `native/SimsSDL` | SDL3 client, GPU renderer, interface, audio, shaders |
| `native/SimsPluginApi` | Plugin SDK for packs |
| `native/Plugins` | Bundled plugin packs |
| `native/SimsEngine.Tests` | xUnit tests |
| `tools/` | Build, shader, and packaging scripts |
