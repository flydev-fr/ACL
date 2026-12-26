---
name: acl-ui-testing
description: Checking a Delphi VCL or ACL window for real on Windows - start the program, send keys and mouse clicks, save a picture of the window after each step, and look at the pictures. Use after building or changing any window made with TACL* controls, before saying it works, and whenever a control is said to be empty, misplaced, frozen or cut off. Also covers what this method cannot check and the clean-up to do afterwards.
---

# Checking an ACL window

A build that succeeds says nothing about the window: controls with no size, wrong order, text cut off, an endless layout loop and exceptions at start-up all compile. Look at the window before reporting.

## The script

```powershell
$shots = "$env:TEMP\acl-shots"; New-Item -ItemType Directory -Force $shots | Out-Null
.claude\skills\acl-ui-testing\scripts\drive-window.ps1 -Exe Demo\bin\Win64\ACLDemo.exe `
  -OutDir $shots -Prefix run1 -Steps 'click:590,95', 'click:398,137 {END} {+}1', '%f {DOWN} {ENTER}'
```

It starts the program, waits `-StartDelay` seconds (3), finds the window whose class is `-WindowClass` (default `TMainForm`: the class name of the main form), then for each step sends the tokens and saves two pictures:

- `<prefix>-<n>.png`: the window itself, even if something covers it;
- `<prefix>-<n>-screen.png`: the same area of the screen. Popups, menus and drop-downs are separate windows and only show here.

`<prefix>-0` is the window before any step. Then read the pictures.

A step is a string of tokens separated by spaces:

| Token | Effect |
|---|---|
| `click:x,y` `dclick:x,y` `rclick:x,y` | mouse click at pixels counted from the window's top-left corner |
| anything else | passed to SendKeys: `%f` is Alt+F, `{DOWN}`, `{ENTER}`, `{END}`, `{TAB}`, text |
| `{F13}` | a harmless key, used to wait about 0.7 s |

SendKeys rules: no token may contain a space; `+ ^ % ~ ( )` are special, so type a plus sign as `{+}`; `{SPACE}` is not valid.

The script prints one line per picture with the window size, and says so if the window is not in the foreground (keys were not sent), if the program stopped answering (an endless loop), or if no window of that class appeared (usually an exception box at start-up: read its text with a window enumeration, or run the program by hand).

## Working method

1. Take the first pictures with no step, read where things are, then write the clicks. Coordinates come from the picture: do not reuse coordinates from another run if the window size printed by the script changed (another monitor or scale changes it).
2. One behaviour per step, so each picture answers one question.
3. To open a menu with the keyboard: `%f` then `{DOWN}` selects the first item.
4. End with the program's own exit (for the demo, `'%f {DOWN} {ENTER}'`) when the exit path matters: the script kills the program otherwise, and destructors and "save on exit" code do not run.
5. Say in the report what was checked and what was not.

## What it cannot do

- Drag and drop, dragging a splitter, a slider thumb or a selection: there is no drag token.
- Dropping files from Explorer.
- Modal dialogs of the system (file dialogs can be driven by typing a path and `{ENTER}`, colour dialogs poorly).
- Anything outside the window: tray icons, balloon hints.

Report these as not tested rather than assuming them.

## Clean up

- Stop only the program the script started; it does so itself. Never close other windows by a title that merely looks similar: an Explorer window opened by a test click and the user's own Explorer window can share a title prefix.
- Do not click links or buttons that open other programs (a label with a `URL`, "open folder") unless that is what is being tested.
- Remove the files the run created beside the executable. For the demo: `ACLDemo.ini`, `ACLDemo.layout.xml`, `ACLDemo.db` in `Demo\bin\<platform>`.
- Pictures go to a temporary folder, not into the repository.

## The demo as a reference

`Demo\build.ps1` builds `Demo\bin\Win32` and `Win64`. `Demo\coverage.ps1` lists the registered components and tells which ones the demo creates. When a control misbehaves in your window, find it in the demo and compare what the demo sets.
