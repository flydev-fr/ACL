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

# This fork, branch `gtk4`

This branch is an experiment: ACL running on GTK 4 with Free Pascal. Lazarus has no GTK 4 widget set, so the branch brings its own, written from scratch and limited to what self-drawn controls need. It is not part of the upstream library.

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

FPC 3.2.x cannot compile ACL. GTK 3 is supported upstream and was not tried here. ACL with FPC on Windows works on GTK 4 only, on branch `gtk4-win` (see the end of this page).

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

## Known limits of the GTK 4 target

+ Tested under WSLg only, with input injected by a script. Not tried on a Linux desktop with a real mouse and keyboard.
+ Window positions are real on X11 only; on Wayland a window cannot read or set its position.
+ Every invalidation repaints the whole control.
+ The magnifier can only read the application's own windows, not the screen.
+ No pointer grab: a popup closes when the application loses focus, not on a click in another application.
+ Not implemented: tray icon, drag and drop with other applications, shell icons, stay-on-top, native menus.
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

Output goes to `~/lcl-gtk4-win64-build` and `~/acl-gtk4-win64-build`. To run a program, put the MSYS2 `ucrt64\bin` folder on `PATH`; the demo also needs `sqlite3.dll` beside it.

How it is done:

+ Windows code of the widget set is in `Gtk4/lcl/Gtk4Platform.pas`: window positions and the work area through the window handle, monitor DPI, popups that do not take activation. Windows get the native frame (`GTK_CSD=0` unless the variable is set).
+ For ACL, `ACL.Config.inc` defines `ACL_FPC_WINDOWS` and removes `MSWINDOWS` when FPC targets Windows, so the library takes its LCL, Cairo and GLib code everywhere, as on Linux. `ACL_OS_WINDOWS` is set for both Delphi and FPC on Windows, for path rules, calling conventions and file extensions.
+ ACL scales itself from the monitor DPI; the LCL stays at 96.

Limits on Windows, besides those above:

+ GTK draws with its Cairo renderer; on the test machine GTK 4.22.4 refused OpenGL and Vulkan for every program, its own demos included.
+ `GDK_SCALE` is ignored by GTK on Windows, so only scale 1 was tried (monitor at 125 %).
+ Stubbed: messages between running copies (`ACL.SimpleIPC`), shortcuts, running a program elevated, shutdown, drive change notification (the drive list is read once).
+ `ACL.Web.Http` does not compile: its cURL code is Unix-only.
+ The title bar stays light in dark mode. The shell tree has no icons.
