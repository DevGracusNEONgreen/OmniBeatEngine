# OmniBeat Engine build instructions

These are the versions that compiled this tree on Linux, and the versions CI installs.

| Tool | Version |
| --- | --- |
| Haxe | 4.3.4 |
| Neko | 2.3.0 (Ubuntu package `neko`). The official Haxe 4.3.4 Linux `haxelib` binary links `libneko.so.2`. |
| lime | 8.1.2 |
| openfl | 9.3.3 |
| flixel | 5.6.1 |
| flixel-addons | 3.2.2 |
| flixel-tools | 1.5.1 |
| hscript-iris | 1.1.3 |
| tjson | 1.4.0 |
| hxdiscord_rpc | 1.2.4 (desktop builds only) |
| hxvlc | 2.0.1 (only linked for `-D officialBuild` video cutscenes) |
| hxcpp | 4.3.2, pulled in by lime 8.1.2. Do not upgrade hxcpp by itself. |
| flxanimate | git `768740a56b26aa0c072720e0d1236b94afe68e3e` |
| linc_luajit | git `1906c4a96f6bb6df66562b3f24c62f4c5bba14a7` |
| funkin.vis | git `22b1ce089dd924f15cdc4632397ef3504d464e90` (official builds) |
| grig.audio | git `cbf91e2180fd2e374924fe74844086aab7891666` (official builds; also installs tink_core 1.26.0) |

`setup/unix.sh` and `setup/windows.bat` install this list. Haxe itself is not installed by those scripts.

## Dependencies

- git
- Haxe 4.3.4 (4.3.x is what this repo was tested with)
- A C++ compiler: g++ on Linux, Visual Studio 2022 Build Tools on Windows
- Neko, on Linux, when you use the official Haxe 4.3.4 tarball

Video cutscenes (`-D officialBuild`) also need VLC's development libraries (`libvlc-dev` and `libvlccore-dev` on Debian/Ubuntu).

### Linux

```bash
# Ubuntu / Debian. The Haxe PPA, or the 4.3.4 tarball from https://haxe.org/download/
sudo apt update
sudo apt install -y g++ git neko
```

If `haxelib` says it cannot find `libneko.so.2`, install the `neko` package. The Haxe installer on Windows and macOS already includes it.

### Windows

Install [git](https://git-scm.com/downloads) and [Haxe 4.3.4](https://haxe.org/download/). For the C++ compiler, install Visual Studio 2022 with the Desktop development with C++ workload, or run `setup/windows-msvc.bat`.

### macOS

Install git and Haxe 4.3.4, then use `setup/unix.sh`.

## Install libraries

From the repository root:

```bash
mkdir -p ~/haxelib
haxelib setup ~/haxelib
sh setup/unix.sh          # macOS and Linux
```

On Windows, run `setup\windows.bat` from a command prompt. The script pauses at the end unless the `CI` environment variable is set.

You are done when it prints `Finished!`.

## Compile

```bash
haxelib run lime build linux      # desktop, the target CI runs
haxelib run lime build html5      # browser
haxelib run lime test linux       # compile and launch
```

Windows and macOS use `lime build windows` and `lime build mac`.

The first C++ compile takes several minutes. `HXCPP_COMPILE_THREADS` limits how many files g++ builds at once if the machine runs out of memory.

HTML5 has no `sys.FileSystem`. `source/backend/shims/SysFile.hx` and `SysFileSystem.hx` read embedded OpenFL assets instead, and song preloading stays on the main thread. A browser build will not see a `mods/` folder on disk, and the chart editor cannot save files to disk.

### Official build

```bash
haxelib run lime build linux -D officialBuild
```

This defines `BASE_GAME_FILES` and `VIDEOS_ALLOWED`, so the export contains the base weeks and can play video cutscenes. Install libvlc first. CI does not pass this flag.

### Tests

```bash
haxe -cp source -cp tests -D omnibeat_unit_test --run ChartNavigationTest
haxe -cp source -cp tests -D omnibeat_unit_test --run ReplayTimingTest
haxe -cp source -cp tests -D omnibeat_unit_test --run AiToolsTest
```

That checks the chart editor's section lookup, the replay timing rules, and the AI tool registry and MIDI export. None of them need lime. The `omnibeat_unit_test` flag skips the engine's global imports so the tests can run without OpenFL.

## Problems

**g++ was not found.** Install `g++` (`gcc-c++` on Fedora).

**`ApplicationMain.exe : fatal error LNK1120`.** Run `lime test cpp -clean`, or delete `export/` and compile again.

**HTML5 fails inside `hxdiscord_rpc`.** Discord RPC is desktop-only. `Project.xml` sets `DISCORD_ALLOWED` only for desktop, and `source/backend/Discord.hx` provides a no-op client otherwise. Do not force the native library into an HTML5 build.

**Second run of `setup/unix.sh` fails on `mkdir`.** That was the old script. It now uses `mkdir -p`.
