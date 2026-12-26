# ACL

Artem's Classes/Components/Controls library (ACL).


Library contains number of classes, components and visual controls for Delphi that used in [AIMP](https://www.aimp.ru).
I have published the library because it was used in plugins that no longer supported by me.


If anyone will be interested the library I will add more information and create an index of all features and capabilities of the library.

Target platforms:
+ Delphi: Windows 32/64-bit
+ FPC: Linux  x86_64 via Gtk2

Tested on:
+ Delphi: 12.3 and 13
+ FPC: v3.3.1

The library may also work with other versions of Delphi/FPC.

---

# This fork, branches `gtk4` and `gtk4-win`

This branch is an experiment: ACL running on GTK 4 with Free Pascal. Lazarus has no GTK 4 widget set, so the branch brings its own, written from scratch and limited to what self-drawn controls need. LCL message boxes use GTK's alert dialog. It is not part of the upstream library.

It sits on top of branch `integration`, which adds to the upstream library:

+ a chat view, a prompt input and a model picker (`ACL.UI.Controls.ChatView`, `ACL.UI.Controls.ChatControls`);
+ a flow diagram with a node palette, for agent orchestration (`ACL.UI.Controls.FlowDiagram`, `ACL.UI.Controls.FlowPalette`);
+ a demo application that uses every registered component (`Demo/`);
+ usage notes for people and coding agents (`USAGE.md`, `.claude/skills/`).

Builds and a short video of the demo: https://github.com/flydev-fr/ACL/releases/tag/demo-2026-12

## Platforms

| Compiler | Target | State |
|---|---|---|
| Delphi 13 | Windows 32/64-bit | builds, demo checked |
| FPC 3.3.1, Lazarus trunk | Linux x86_64, Gtk2 | builds, demo checked on three pages |
| FPC 3.3.1 | Linux x86_64, GTK 4 (X11) | experimental, demo checked on all pages under WSLg |
| FPC 3.3.1, cross-compiled | Windows x86_64, GTK 4 (MSYS2) | experimental, demo checked on all pages on Windows 11 |

FPC 3.2.x cannot compile ACL. GTK 3 is supported upstream and was not tried here. ACL with FPC on Windows works on GTK 4 only. Branch `gtk4-win` holds everything described here; branch `gtk4` is the same without the Windows target and the window frame modes.

## What is in `Gtk4/`

| Folder | Content |
|---|---|
| `bindings/` | `gtk4.pas`: one generated unit for GTK 4 (with GDK and GSK), GLib, GObject, GIO, Cairo, Pango, GdkPixbuf, Graphene and HarfBuzz, about 11 000 imports. `gen.ps1` produces it on Windows with ChetCLI, a command-line build of [Chet](https://github.com/neslib/Chet), from the MSYS2 headers of GTK 4.22, then `fixup.py` puts each function in the library that exports it, reorders the type declarations and drops what Pascal cannot express. |
| `lcl/` | The GTK 4 widget set for the LCL: application loop, forms, nested custom controls, painting on Cairo and Pango, mouse, keyboard, focus, timers, popups, file dialogs, text clipboard. No native buttons, lists or menus. `test/lcltest.lpr` is a plain LCL program that exercises it. |
| `acl-test/` | A small window with a few ACL controls. |
| `spike/` | The first proof: a GTK 4 window with Cairo drawing from Free Pascal, without the LCL. It also runs on Windows with the MSYS2 GTK 4. |

The ACL side is in `Visual/ACL.UI.Core.Impl.Gtk4.pas` and in `LCLGtk4` branches next to the existing Gtk2 and Gtk3 ones.

## Building for GTK 4

`lazbuild --ws=gtk4` does not exist, so the scripts call the compiler directly. They expect FPC 3.3.1 and the Lazarus trunk sources in `~/fpc331`, with the LCL base units already compiled, and `libgtk-4-dev` (4.14 or later).

```sh
bash Gtk4/lcl/build.sh        # the widget set and lcltest
bash Gtk4/acl-build.sh        # the ACL units and acltest
bash Gtk4/acl-build.sh demo   # the demo application
```

Output goes to `~/lcl-gtk4-build` and `~/acl-gtk4-build`. Run the programs with `GDK_BACKEND=x11`.

The Gtk2 and Delphi builds are unchanged: `lazbuild --ws=gtk2 ACLPackage.lpk` then `Demo/ACLDemo.lpi`, and `Demo/build.ps1`.

## Drawing and speed

Each LCL control with a handle is one GTK widget that paints itself with Cairo and Pango. What it hands to GTK depends on the renderer:

+ Under GTK's Cairo renderer, a full repaint is recorded and replayed by GTK. When only a rectangle is invalidated, the control is kept as a grid of 256x128 tiles and only the damaged rectangles are painted again, with a paint clip in the device context.
+ Under OpenGL or Vulkan, a control is always painted into an image and given to GTK as textures. A recording must not reach a GPU renderer: GTK replays it later, when bitmaps the program drew from are gone, and the program crashes.
+ After a full repaint the new image is compared with the tiles the control had. When at most a third of the tiles changed, only those get a new texture. When more changed (a scroll, a pan), the whole image becomes one texture, which GTK uploads faster than many small ones; a later small change is drawn as tiles over it. On the 10 000 row list at 3440x1380 under Vulkan on Windows, a wheel step went from 10.3 to 7.4 ms per frame: 3.4 ms is ACL painting the rows, the rest is GTK uploading and presenting about 11 MB. The Cairo renderer is unchanged (15.7 ms there, 5.1 ms on Linux at 2400x1300).
+ A scroll still repaints and uploads the whole control. Moving the old image and painting only the uncovered strip would need the list itself to scroll its rows that way; this is not done.
+ A tile of one colour keeps no pixels and becomes a colour node; a transparent tile is skipped. Nested panels cost almost nothing this way.
+ A widget that is unmapped (a hidden page) frees its images under a GPU renderer.

Which renderer is used:

+ Linux: Cairo, unless `GSK_RENDERER` is set. Under WSLg OpenGL is software (llvmpipe) and 10 to 25 times dearer than Cairo. The widget set does not detect a real GPU: set `GSK_RENDERER=gl` or `vulkan` to try one.
+ Windows: Vulkan with the system frame and with the custom caption, Cairo with the header bar (and with `custom-gtk`, see the window frame below). `GSK_RENDERER=cairo` (or `gl`), or `Gtk4WinGpuRenderer := False` before `Application.Initialize`, changes that. The widget set also sets `GDK_WIN32_FORCE_DCOMP=1`, without which the MSYS2 build of GTK 4.22.4 refuses OpenGL and Vulkan. A remote desktop session keeps Cairo.

`LCLGTK4_STATS=1` prints counters and times on the error output every second, and totals at the end. A Windows program without a console (the demo) writes them only when its error output is a file or a pipe.

Figures for the demo on Windows 11, Radeon RX 9060 XT, window maximised on 3440x1440 at 125 %, same scripted input for each renderer (time GTK spends on one frame, then processor seconds for the whole step):

| Step | Cairo | OpenGL | Vulkan |
|---|---|---|---|
| Pointer over the rows of the list, 9 s | 6.5 ms, 1.6 s | 3.6 ms, 1.5 s | 2.0 ms, 0.5 s |
| Wheel through the 10 000 rows, 10 s | 15.6 ms, 4.7 s | 10.4 ms, 4.9 s | 10.4 ms, 1.8 s |
| Run on the Orchestration page, 6.5 s | 8.0 ms, 1.6 s | 3.4 ms, 1.1 s | 3.1 ms, 0.6 s |
| Graphics page, 6 s | 6.7 ms, 1.9 s | 3.7 ms, 1.8 s | 2.9 ms, 0.7 s |
| Memory of the process at the end | 183 MB | 461 MB | 291 MB |
| First frame after start | 1.4 s | 1.6 s | 1.5 s |

The Graphics page shows 48 to 50 frames a second with all three: its timer sets the pace. In a 1393x947 window the three are closer (pointer over rows: 2.4, 1.4 and 0.9 ms a frame). Vulkan was then run for ten minutes over the eight pages, maximising and restoring each round, without a fault; memory stayed between 300 and 330 MB.

## Known limits of the GTK 4 target

+ Tested under WSLg only, with input injected by a script. Not tried on a Linux desktop with a real mouse and keyboard.
+ Window positions are real on X11 only; on Wayland a window cannot read or set its position.
+ The magnifier can only read the application's own windows, not the screen.
+ No pointer grab: a popup closes when the application loses focus, not on a click in another application.
+ Drag and drop with other programs: `TACLDropTarget` takes files and text (`GtkDropTargetAsync`), and ACL's drop source gives files and text (`gdk_drag_begin`). On Linux both go through `text/uri-list` and UTF-8 text. On Windows GTK hands over the formats of Windows as they are, so dropped files are read from `CF_HDROP` and text from `CF_UNICODETEXT`, and dragged files are offered as a shell item list (`Shell IDList Array`), which is what Explorer takes.
+ The folder tree shows the icons of the system: `SHGetFileInfo` on Windows, the icon theme (`GFileInfo` icon, `GtkIconTheme`) on Linux. They are asked once, when a folder is listed, and only for the folders directly under a top node such as the home folder; every other folder takes the plain folder icon without a call. Painting, scrolling and hovering ask nothing.
+ A form the LCL disables (every other form while a modal one is shown, or while the folder tree lists a folder) stays sensitive for GTK; the widget set drops its mouse and keyboard events itself. GTK forgets the pointer of an insensitive window, and a cursor set meanwhile, such as the wait cursor of the folder tree, stayed until the pointer moved.
+ Tray icon: on Windows, through `Shell_NotifyIcon` with the popup menu and the balloon hint of `TACLTrayIcon`. On Linux it is not implemented (GTK 4 has no status icon; it would need StatusNotifierItem over D-Bus).
+ Not implemented: stay-on-top, native menus.
+ System colours are a fixed light palette.
+ The bindings come from GTK 4.22 headers: a function newer than the installed GTK fails at link time if it is called.

## Windows x86_64 on GTK 4 (branch `gtk4-win`)

The same widget set and ACL also build for Windows, cross-compiled from Linux, against the GTK 4.22 of MSYS2 (`ucrt64`). The demo was checked on all eight pages on Windows 11 at 125 %.

The scripts expect a win64 cross compiler built from the same FPC sources in `~/fpc331/cross-win64` (`make crossall` and `make crossinstall` with `OS_TARGET=win64 CPU_TARGET=x86_64`). They compile the LCL base units for win64 themselves, into `~/lcl-win64-units`.

```sh
bash Gtk4/lcl/build-win64.sh        # the widget set and lcltest.exe
bash Gtk4/acl-build-win64.sh        # the ACL units and acltest.exe
bash Gtk4/acl-build-win64.sh demo   # ACLDemo.exe
```

Output goes to `~/lcl-gtk4-win64-build` and `~/acl-gtk4-win64-build`. To run a program, put the MSYS2 `ucrt64\bin` folder on `PATH`; the demo also needs `sqlite3.dll` beside it. The demo is a GUI program (`{$APPTYPE GUI}` in `Demo/ACLDemo.dpr`) and opens no console; `lcltest.exe` and `acltest.exe` stay console programs, they print what they check.

A folder that runs without MSYS2:

```sh
bash Gtk4/package-win64.sh [output folder]   # default ~/acl-gtk4-win64-package
```

The script builds the demo with `-O2` and without debug information (`ACLGTK4_LEVEL` and `ACLGTK4_DEBUG` change that, for `acl-build-win64.sh` too), then puts beside `ACLDemo.exe`:

+ every DLL of MSYS2 that the program imports, followed from one import table to the next with `objdump` (60 files: GTK, GLib, Cairo, Pango, HarfBuzz, GStreamer, the image libraries, the Vulkan loader), and `sqlite3.dll`, a copy of MSYS2's `libsqlite3-0.dll`;
+ `share/glib-2.0/schemas/gschemas.compiled` and the index of the `hicolor` icon theme;
+ `licenses/`: the licence folders of the MSYS2 packages the files come from, and `PACKAGES.txt` with package, version and licence.

It then zips the folder. MSYS2 is read at `/mnt/c/dev/msys64/ucrt64` (`MSYS2_UCRT64`). The Adwaita icon theme, the gdk-pixbuf loader modules and libadwaita are left out: the demo draws its own controls and never loads them. `ACLGTK4_PACKAGE_ADWAITA=1` adds libadwaita and what it needs.

How it is done:

+ Windows code of the widget set is in `Gtk4/lcl/Gtk4Platform.pas`: window positions and the work area through the window handle, monitor DPI, popups that do not take activation. Windows get the native frame (`GTK_CSD=0` unless the variable is set).
+ For ACL, `ACL.Config.inc` defines `ACL_FPC_WINDOWS` and removes `MSWINDOWS` when FPC targets Windows, so the library takes its LCL, Cairo and GLib code everywhere, as on Linux. `ACL_OS_WINDOWS` is set for both Delphi and FPC on Windows, for path rules, calling conventions and file extensions.
+ ACL scales itself from the monitor DPI; the LCL stays at 96.
+ ACL reads the light or dark setting of Windows from the registry when the program starts. On Linux it asks the desktop portal over D-Bus; on Windows there is no session bus, and without MSYS2 on `PATH` the call logged GLib errors. A change of the Windows setting while the program runs is followed (`WM_SETTINGCHANGE`).

Limits on Windows, besides those above:

+ Under OpenGL or Vulkan, GTK on Windows draws black where a window should be transparent. So no window relies on GTK's transparency there: the custom caption sits on an opaque window that Windows rounds and shadows, popups get their small rounded corners and shadow from Windows too, and a form with `AlphaBlend` (the rectangle shown while a panel is dragged to a dock zone) becomes a layered window, which Windows blends as a whole. The header bar mode keeps Cairo.
+ The MSYS2 build of GTK 4.22.4 leaves Direct Composition off on this machine unless `GDK_WIN32_FORCE_DCOMP` is set; why is not known. The widget set forces it, which GTK does not do by itself.
+ `GDK_SCALE` is ignored by GTK on Windows, so only scale 1 was tried (monitor at 125 %).
+ Stubbed: messages between running copies (`ACL.SimpleIPC`), shortcuts, running a program elevated, shutdown, drive change notification (the drive list is read once).
+ `ACL.Web.Http` uses WinInet, as under Delphi: nothing to ship, and the proxy and certificates of Windows apply.
+ GDK resizes a shown window only when it presents it, so a size the program sets later (the demo's Scale menu) is also applied to the window handle at once.

## Window frame on GTK 4

A window can keep the frame of the system, or take the GTK 4 look: rounded corners, shadow, thin border and a title bar that belongs to the application. The mode is chosen once, before the first form is created:

```pascal
uses Gtk4Frame;
  Gtk4FrameMode := gfmCustom;   // gfmNative (default), gfmHeaderBar, gfmCustom
```

or with the environment variable `LCLGTK4_FRAME=native|headerbar|custom|custom-gtk`, which wins over the program.

+ `gfmHeaderBar`: a `GtkHeaderBar` with the buttons of GTK. The form keeps the client size the LCL asked for; the bar is added above it. For any LCL program.
+ `gfmCustom`: no GTK title bar. The caption, its three buttons and their hover and pressed states are painted by ACL's styled form (`TACLForm`), so they follow the ACL skin, dark mode and scale. On Linux GTK draws the shadow and resizes the window from the shadow around it, as GNOME applications do; the top edge of the caption also resizes.
+ On Windows `gfmCustom` uses no GTK decoration at all: the window is opaque and undecorated, Windows 11 rounds its corners and draws its shadow and thin border (`DWMWA_WINDOW_CORNER_PREFERENCE`; on Windows 10 the window stays square), and the window resizes from the inner 4 pixels of every edge, the corners over the caption buttons included. The border is the one Windows draws by default. `Gtk4FrameBorderColor` (or `LCLGTK4_FRAME_BORDER=system|window|RRGGBB`) changes it: a colour for every window, or `Gtk4FrameBorderWindow` to let each window ask for its own, which for an ACL form is the skin (`ColorBorder1` when active, `ColorBorder2` when not). Maximised, the window fills the work area with square corners and no border. Floating dock panels and popups are rounded the same way. This works with Vulkan. `Gtk4FrameGtkShadow := True` (or `custom-gtk`) brings back GTK's own shadow and 12 px corners, with Cairo.
+ The caption is moved by GTK, not by Windows: dragging it to a screen edge does not snap the window and there is no snap layout over the maximise button. Windows only snaps windows that carry its resize frame style, and GDK takes that style away from an undecorated window and sizes it wrongly when it is put back.
+ The icon of the form, or else of the application (`Icon` properties, or a `MAINICON` resource, which the LCL loads into `Application.Icon`), is shown in the caption, the taskbar and Alt+Tab, also when it is assigned while the program runs. The demo has one (`Demo/ACLDemo.ico`, linked as `MAINICON`); without an icon GTK shows its own.
+ For the GTK-drawn frames, the radius and the shadow come from a style sheet of the widget set: `Gtk4FrameRadius` before the first form, `Gtk4FrameSetCss` to load rules over it. The content is clipped to the corners.
+ libadwaita is loaded when it is installed (`adw_init`, colour scheme from ACL's dark mode) and skipped when it is not. `LCLGTK4_ADWAITA=0` skips it.

On Windows choose the mode before `Application.Initialize` (or with the variable): the renderer is chosen there.

The demo chooses `gfmCustom` itself when built for Windows with GTK 4. For other programs the default stays the system frame: in the custom mode a plain LCL form has no caption at all, the mode relies on ACL's styled form, which upstream marks as experimental, and under WSLg on X11 GTK reports no compositing, so the frame is square and has no shadow there.
