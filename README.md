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
+ a shader view: an animated fragment shader behind other controls (`ACL.UI.Controls.ShaderView`, see below);
+ a header bar: controls in the title bar of the window, beside GTK's window buttons on GTK 4 (`ACL.UI.Controls.HeaderBar`, see the window frame below);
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
+ Windows: Vulkan with the system frame, with the custom caption and with the header bar; Cairo when GTK draws the frame itself (`Gtk4FrameLook := gflGtk`, see the window frame below). `GSK_RENDERER=cairo` (or `gl`), or `Gtk4WinGpuRenderer := False` before `Application.Initialize`, changes that. The widget set also sets `GDK_WIN32_FORCE_DCOMP=1`, without which the MSYS2 build of GTK 4.22.4 refuses OpenGL and Vulkan. A remote desktop session keeps Cairo.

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

+ `Shaders/luma/`: the two shaders of the Luma project that the Welcome page offers (see the shader view below), their licence in `licenses/luma-shaders/`. The demo's own shaders are strings in the program.

It then zips the folder: 128 files, 52.5 MB, 20.5 MB zipped. MSYS2 is read at `/mnt/c/dev/msys64/ucrt64` (`MSYS2_UCRT64`). The Adwaita icon theme, the gdk-pixbuf loader modules and libadwaita are left out: the demo draws its own controls and never loads them. `ACLGTK4_PACKAGE_ADWAITA=1` adds libadwaita and what it needs: 16 more DLLs (libadwaita, AppStream, libcurl, OpenSSL and their dependencies), 68.8 MB, 27.1 MB zipped. The window looks the same with and without it (see the window frame below). libepoxy, which the shader view calls, is among the DLLs GTK needs anyway.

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

## Shader view

`TACLShaderView` (`Visual/ACL.UI.Controls.ShaderView.pas`) fills its rectangle with an animated GLSL fragment shader; other ACL controls are put on it as on a panel.

```pascal
View := TACLShaderView.Create(Self);
View.Parent := Self;
View.Align := alClient;
View.Fragment := 'uniform vec2 uResolution; uniform float uTime; uniform float uEnergy;' +
  'void main() { vec2 uv = gl_FragCoord.xy / uResolution;' +
  ' fragColor = vec4(uv, 0.5 + 0.5 * sin(uTime * (1.0 + uEnergy)), 1.0); }';
View.Uniforms['uEnergy'] := 0.5;
View.UniformColors['uAccent'] := TAlphaColor($FF5B6CFA);
```

+ `Fragment` is the body of the shader, or `LoadFromFile`. The control puts the `#version` line (`150 core`, or `300 es` with the precision when GTK gives an OpenGL ES context) and `Prelude` before it; `Prelude` is `out vec4 fragColor;` unless the application sets another one, which is how shaders written for another host run unchanged. A source that starts with `#version` is taken as it is.
+ Given by the control when the source declares them: `uResolution` (or `u_resolution`) in pixels, `uTime` (or `u_time`) in seconds, `uColor1` and `uColor2` (the `Color1` and `Color2` properties, also the colours of the fallback gradient), and `in vec2 v_uv`, 0 to 1 from the bottom left. Named `float` and `vec4` uniforms are set with `Uniforms[]` and `UniformColors[]`.
+ `Active` runs or stops the time. `FrameRateLimit` (30) caps the frames. `RenderScale` (1) draws the shader at a fraction of the size and lets GTK stretch it, which a soft backdrop does not show; the demo uses 0.5.
+ `Backend` says what is drawn, `BackendInfo` the OpenGL renderer or why there is none, `CompileError` and `OnCompileError` the log of a shader that does not compile, `FramesPerSecond` what is reached. A shader that fails leaves the gradient, not a black area.
+ Without a GPU path the control paints a gradient from `Color1` to `Color2`, or what `OnFallbackPaint` paints; `FallbackAnimated` moves it slowly, at 15 frames a second at most.

On GTK 4 the widget set gives a control a `GtkGLArea` as an underlay (`Gtk4/lcl/Gtk4GLArea.pas`, `TGtk4Widget.SetUnderlay`): GTK draws it first, then what the control paints itself, then the child controls. OpenGL is called through libepoxy, loaded when first needed and declared by hand in that unit (26 functions); the generated bindings have no OpenGL. The area has its own context, OpenGL 3.2 core or OpenGL ES 3 as GTK decides (`gtk_gl_area_get_api`), draws one triangle that covers it, and is drawn again from a tick callback of the frame clock. The callback is removed while the area is not mapped (a hidden page) and does nothing while the window is minimised.

Controls over the shader: every control placed on a shader view, directly or inside transparent containers, leaves its background transparent instead of asking its parent to paint it (`IACLCompositedBackground`, checked in `acDrawTransparentControlBackground`), and GTK blends its tiles over the shader. The controls are not painted again when the shader moves. Seen working under Vulkan, OpenGL and Cairo on Windows and under Cairo on WSLg: `TACLLabel` (on the view itself and in a panel), `TACLPanel` with `Transparent` and with a semi-transparent `Style.ColorContent`, a panel painting a rounded translucent card in `OnPaint`, `TACLEdit`, `TACLButton`, `TACLComboBox` with its drop-down, `TACLSlider` and `TACLCheckBox` with `Transparent`. Every control that goes through `TACLCustomControl.PaintWindow` takes the same path; the others were not tried one by one (scroll boxes, tree list, group box, page control). A plain LCL control that is not from ACL still asks for an opaque background.

Figures for the Welcome page of the demo, 30 frames a second, `RenderScale` 0.5, Radeon RX 9060 XT, processor seconds of the whole process over 10 s:

| | Window of 1375x943 | Maximised, 3440x1380 |
|---|---|---|
| Vulkan, frame of the system | 1.2 s | 1.4 s |
| OpenGL (`GSK_RENDERER=gl`) | 2.0 s | 5.2 s |
| Cairo, GTK frame (`gflGtk`) | 2.2 s | 4.9 s |
| Gradient at 14 frames a second (`LCLGTK4_GL=0`), Vulkan | 0.6 s | 1.8 s |
| Window minimised, or another page shown | 0.0 to 0.1 s | |

The cost follows the number of pixels of the shader, least under Vulkan; `RenderScale` is what keeps it low. Why GTK's own OpenGL renderer is not the cheapest here was not looked into. Under WSLg OpenGL is software (llvmpipe, an OpenGL ES 3.2 context): the page reaches its 30 frames a second in a 1100x720 window for 1.8 s of processor time over 10 s; `AllowSoftwareGL := False` takes the gradient there instead. `LCLGTK4_GL=0` (or `Gtk4GLDisabled`) switches OpenGL off everywhere.

Under Delphi and on Gtk2 there is no GPU path: the control compiles and paints the gradient, and transparent ACL controls over it work as over any ACL parent (they ask it to paint behind them; with `FallbackAnimated` they are painted again on each step). A GPU path under Delphi would be a child window with a Direct3D 11 swap chain and the shader in HLSL (or GLSL translated, or an OpenGL context made with WGL on that window), which is the easy part; the controls over it are the hard part, since a VCL child window is not blended over another one: they would need layered child windows, or the whole form drawn through DirectComposition. It is not built.

The demo's first page shows it: a shader of our own behind a title, a text, a translucent card with an edit box and a button, a selector of shaders and a slider bound to a uniform. The selector also offers two shaders of the [Luma](https://github.com/frida/luma) project, MIT licence, Copyright (c) 2025-2026 Ole André Vadla Ravnås, kept unchanged in `Demo/Shaders/luma/` with their licence; they are there to show that shaders written for another host (`u_resolution`, `u_time`, `u_scheme`, `u_activity`, `u_pulse`, `v_uv`, `frag_color`, declared in the page's `Prelude`) run as they are. They are read from `Shaders/luma/` beside the program, or one or two folders above it. The last entry does not compile on purpose.

## Window frame on GTK 4

A window can keep the frame of the system, or take the GTK 4 look: rounded corners, shadow, thin border and a title bar that belongs to the application. The mode is chosen once, before the first form is created:

```pascal
uses Gtk4Frame;
  Gtk4FrameMode := gfmCustom;   // gfmNative (default), gfmHeaderBar, gfmCustom
```

or with the environment variable `LCLGTK4_FRAME=native|headerbar|headerbar-gtk|custom|custom-gtk`, which wins over the program. `LCLGTK4_FRAME_LOOK=system|gtk` sets the look alone.

+ `gfmHeaderBar`: a `GtkHeaderBar` with the buttons of GTK. The form keeps the client size the LCL asked for; the bar is added above it. For any LCL program. LCL controls can be put in the bar, see the header bar below.
+ `gfmCustom`: no GTK title bar. The caption, its three buttons and their hover and pressed states are painted by ACL's styled form (`TACLForm`), so they follow the ACL skin, dark mode and scale. On Linux GTK draws the shadow and resizes the window from the shadow around it, as GNOME applications do; the top edge of the caption also resizes.
+ On Windows `gfmCustom` has two looks, chosen with `Gtk4FrameLook` before `Application.Initialize`. `gflSystem` (default) is for speed and uses no GTK decoration at all: the window is opaque and undecorated, Windows 11 rounds its corners and draws its shadow and thin border (`DWMWA_WINDOW_CORNER_PREFERENCE`; on Windows 10 the window stays square), and the window resizes from the inner 4 pixels of every edge, the corners over the caption buttons included. The border is the one Windows draws by default. `Gtk4FrameBorderColor` (or `LCLGTK4_FRAME_BORDER=system|window|RRGGBB`) changes it: a colour for every window, or `Gtk4FrameBorderWindow` to let each window ask for its own, which for an ACL form is the skin (`ColorBorder1` when active, `ColorBorder2` when not). Maximised, the window fills the work area with square corners and no border. Floating dock panels and popups are rounded the same way. This works with Vulkan.
+ `Gtk4FrameLook := gflGtk` (or `LCLGTK4_FRAME=custom-gtk`) is for the look of a GNOME window: GTK draws the frame itself on a transparent window, as an `AdwApplicationWindow` does, with the values of libadwaita 1.x: corners of 15 px, a soft shadow of 14 px with no offset, a lighter one when the window is not active, a thin light line inside the edge, the same in light and dark. The caption is still painted by ACL. GTK on Windows cannot show a transparent window with OpenGL or Vulkan, so this look runs on Cairo. What it costs on the demo, window maximised on 3440x1440 at 125 %, same scripted input (time GTK spends on one frame, then processor seconds for the step):

| Step | `gflSystem`, Vulkan | `gflGtk`, Cairo |
|---|---|---|
| Pointer over the rows of the list, 9 s | 2.0 ms, 1.0 s | 6.2 ms, 3.3 s |
| Wheel through the 10 000 rows, 10 s | 7.5 ms, 1.6 s | 14.1 ms, 4.1 s |
| Run on the Orchestration page, 6.5 s | 2.9 ms, 0.6 s | 7.9 ms, 2.0 s |
| Shader view at 30 frames a second, 10 s, in the 1375x943 window | 1.2 s | 2.2 s |
| The same, maximised | 1.4 s | 4.9 s |
| Memory of the process | 350 to 370 MB | 240 to 280 MB |

  Both stay smooth on this machine (30 frames a second and more in every step); the GTK look takes about three times the processor time.
+ The caption is moved by GTK, not by Windows: dragging it to a screen edge does not snap the window and there is no snap layout over the maximise button. Windows only snaps windows that carry its resize frame style, and GDK takes that style away from an undecorated window and sizes it wrongly when it is put back.
+ The icon of the form, or else of the application (`Icon` properties, or a `MAINICON` resource, which the LCL loads into `Application.Icon`), is shown in the caption, the taskbar and Alt+Tab, also when it is assigned while the program runs. The demo has one (`Demo/ACLDemo.ico`, linked as `MAINICON`); without an icon GTK shows its own.
+ For the GTK-drawn frames, the radius and the shadow come from a style sheet of the widget set: `Gtk4FrameRadius` (15) before the first form, `Gtk4FrameSetCss` to load rules over it. The content is clipped to the corners.
+ libadwaita is loaded when it is found (`adw_init`, which brings its style sheet, and its colour scheme set from ACL's dark mode) and skipped when it is not. `LCLGTK4_ADWAITA=0` skips it. The frame is the same either way, since the widget set gives the same values itself; libadwaita matters only to GTK's own widgets (the header bar, the alert dialog).

On Windows choose the mode before `Application.Initialize` (or with the variable): the renderer is chosen there.

### Header bar with controls

With `gfmHeaderBar` the title bar is a real `GtkHeaderBar`, and LCL controls sit in it beside GTK's window buttons: a search box at the start, the page switcher in the centre, a badge and buttons at the end, and the content of the form right under it, with no caption row and no menu row. An ACL program writes one line per control:

```pascal
uses ACL.UI.Controls.HeaderBar;

  Bar := TACLHeaderBar.Create(Self);
  Bar.Parent := Self;                  // the form
  Bar.Add(SearchEdit, hbpStart);
  Bar.Add(Switcher, hbpCenter);        // a TACLTabControl, sized with MeasureTabs
  Bar.Add(LiveBadge, hbpEnd);          // a TACLBadge: a label on a rounded colour
  Bar.Add(MenuButton, hbpEnd);         // a TACLButton with Kind sbkDropDown and a DropDownMenu
```

+ `Add` puts the control after the ones already at that place. A control keeps the width and height the program gave it; `Bar.Changed` lays the bar out again after the program changed them. `Spacing` is the gap between two controls.
+ Where there is no GTK header bar (Delphi, GTK 2, the other frame modes of GTK 4) the same code gives a row at the top of the form, under the caption of the window: start at the left, end at the right, the centre in the middle. `InTitleBar` tells which of the two it is.
+ When the window is too narrow for the centre, its last control is made narrower (a tab control then shows its "more" button); start and end keep their size and set the smallest width of the window.
+ The bar takes the colour of the form, so it follows the skin and dark mode, and the scale: the controls are scaled with the form and the bar grows with them. GTK's window buttons keep the size GTK gives them.
+ An empty part of the bar moves the window, a double click maximises and restores it, a right click opens the window menu: GTK does all three. Hints, popup menus and drop-downs of a control in the bar open at the control.
+ Two looks on Windows, as for `gfmCustom`. `gflSystem` (default): the bar is an ordinary widget at the top of an undecorated opaque window, Windows 11 rounds the corners and draws the shadow, the window resizes from the inner 6 pixels of its edges, and the renderer is Vulkan. `gflGtk` (`LCLGTK4_FRAME=headerbar-gtk`): the bar is GTK's title bar and GTK draws the corners and the shadow, on Cairo. On Linux it is GTK's title bar. Time GTK spends on one frame while the pointer runs over the tabs, then over the rows of the list, 1375x953 window at 125 %: default layout 0.9 and 0.8 ms, header bar with the system look 0.4 and 0.9 ms, header bar with the GTK look 3.1 and 2.6 ms.
+ libadwaita changes only the look of GTK's window buttons and the height of the bar (53 px with it, 40 px without at 125 %). `AdwHeaderBar` is not used: the bar is flat and merged with the content because it has the colour of the form.
+ In this mode every form with a border has the header bar, with its caption as the title when nothing is put in the centre.

For a program without ACL the widget set has the same three places: `Gtk4HandleOf(Control).HostInFrame(gfpStart | gfpTitle | gfpEnd)` once the handle of a control whose parent is the form exists (`Gtk4Widgets`, `Gtk4WSControls`), and `Unhost`. A hosted control is a child of the GTK header bar and still a child of the form for the LCL. GTK asks it for its size (the one the LCL last set) and gives it its place; the widget set writes that place back to the LCL as bounds relative to the client area, so `Top` is negative, and everything placed from the origin of a control (mouse coordinates, hints, popups) is right. `Gtk4FrameSetCss` styles the bar (`window.lcl-frame-bar headerbar { ... }`).

The demo has this layout: View > Header bar layout (kept in `ACLDemo.ini`, used at the next start), or `ACLDEMO_HEADERBAR=1` (`0` forces the default layout).

The demo chooses `gfmCustom` itself when built for Windows with GTK 4. For other programs the default stays the system frame: in the custom mode a plain LCL form has no caption at all, the mode relies on ACL's styled form, which upstream marks as experimental, and under WSLg on X11 GTK reports no compositing, so the frame is square and has no shadow there.
