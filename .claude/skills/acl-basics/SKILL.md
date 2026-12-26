---
name: acl-basics
description: Start here for any work with the ACL library (Artem's Components Library for Delphi VCL and Lazarus, units named ACL.*, classes named TACL*). Covers building a window in code, the application theme and DPI, laying controls out, compiling from the command line, how to read a component's API quickly, and the pitfalls that cost a build each. Use it before writing or changing any code that uses a TACL* class, then open the skill for the kind of control involved.
---

# ACL basics

ACL is a set of skinnable controls and helper units. Sources are in `Base/` (non-visual) and `Visual/` (controls); `ACL.Config.inc` is at the repository root. `USAGE.md` lists every component with one line each. `Demo/` is a working program that uses all 54 registered components: copy from it rather than guessing.

| Need | Skill | Demo file |
|---|---|---|
| Editors, labels, buttons, containers, docking, menus | `acl-controls` | `Demo.Main.pas`, `Demo.Page.Editors.pas`, `Demo.Page.Settings.pas` |
| Tree list, inspector, hex view, diagram | `acl-data-views` | `Demo.Page.Media.pas`, `Demo.Page.Routing.pas` |
| 2D drawing, images, skin resources | `acl-graphics` | `Demo.Page.Graphics.pas` |
| Tasks, HTTP, SQLite, files, undo, IPC, languages | `acl-nonvisual` | `Demo.Page.Tools.pas`, `Demo.Data.pas` |
| Checking a window by driving it and taking pictures | `acl-ui-testing` | |

## Read the API before you write

Property and event names are not what the VCL habit suggests (see the pitfalls below). Before using a class, list its public members:

```powershell
.claude\skills\acl-basics\scripts\api-digest.ps1 -Classes TACLTreeList,TACLTreeListColumn -Out api.txt -Events
```

Then read `api.txt`. The script only finds classes declared as `TName = class(...)`; for records, interfaces and plain `class` declarations, read the interface part of the unit. `USAGE.md` is wrong on two points: `TACLFormattedLabel` markup is BBCode (`[b]..[/b]`), and `TACLEdit.PasswordChar` is a Boolean.

## A window built in code

```pascal
type
  TMainForm = class(TACLForm)
  public
    constructor Create(AOwner: TComponent); override;
  end;

constructor TMainForm.Create(AOwner: TComponent);
begin
  CreateNew(AOwner);          // no DFM: Create would look for one
  Caption := 'My tool';
  ClientWidth := dpiApply(900, PixelsPerInch);   // ACL.Utils.DPIAware
  ClientHeight := dpiApply(600, PixelsPerInch);
  // create the controls here, with Self as owner
end;
```

The program file is the usual `Application.Initialize; Application.CreateForm(TMainForm, MainForm); Application.Run;`. Add a manifest that declares PerMonitorV2 DPI awareness and common controls v6 (`Demo/ACLDemo.manifest`, `Demo/ACLDemo.rc`).

## Theme and scale

- `TACLApplicationController` (one per application, owned by the main form) or the class `TACLApplication` set them: `DarkMode` is a `TACLBoolean` (`Default` follows the system, `False`, `True`); `TargetDPI` is 0 for automatic or 96, 120, 144, 192.
- ACL keeps its own scale. Under `TargetDPI` the VCL property `CurrentPPI` still gives the monitor's value, so code that draws or sizes by itself must read `acGetCurrentDpi(AControl)` (`ACL.Utils.DPIAware`), never `CurrentPPI`; otherwise it stays at the screen's scale while the ACL controls follow `TargetDPI`.
- `TACLApplication.ConfigLoad(ini, 'Application')` before the form is created and `ConfigSave` on exit keep both between runs.
- A `TACLForm` overrides `ApplicationSettingsChanged(AChanges)` to react (`acDarkMode`, `acScalingMode` in the set). Call `inherited`.
- Your own painting must ask `TACLApplication.IsDarkMode`.

## Layout rules

- Sizes given in code are pixels: scale constants with `dpiApply(Value, Form.PixelsPerInch)`.
- Controls created before the form has a window are not aligned yet. Several `alTop` or `alLeft` controls in one parent need distinct, increasing `Top` or `Left` values, or their order is arbitrary. `Demo.Pages.pas` has `AlignTop`, which does this.
- A form row is a `TACLLabel` with the editor as `Label.SubControl.Control`: the editor sits at the label's right edge. The label does not grow, so give it the row height (`AutoSize := False`, `AlignmentVert := taVerticalCenter`). If the editor is wider than the space left, it covers the caption. See `TDemoPage.AddRow`.
- `AutoSize := True` on a `TACLCategory` or `TACLGroupBox` that holds `alTop` children inside a `TACLScrollBox` froze the program in an endless loop. Give them a fixed height.
- Setting `BoundsRect` in the form constructor is scaled a second time when the form shows. Restore saved bounds with `TACLMainThread.RunPostponed(Method, Self)` and call `TACLMainThread.Unsubscribe(Self)` in the destructor.

## Language pitfalls

- An overload that takes a `TProc` or a method pointer does not accept an inline anonymous method. Assign it to a typed local first:
  ```pascal
  var LProc: TProc;
  LProc := procedure begin ... end;
  TACLMainThread.RunPostponed(LProc, Self);
  ```
- `OnEnter`, `OnClick` and `PopupMenu` are not published on most ACL controls. Reach them through an accessor: `type TControlAccess = class(TControl);` then `TControlAccess(Ctl).PopupMenu := Menu;`.
- Some properties need a parent window. If a setter raises "has no parent window", set the property after `Parent`.
- Keep source files ASCII (write `'Fran'#$E7'ais'`, `'...'` instead of the ellipsis character): the command-line compiler reads a file without a BOM as ANSI.
- `library` is a reserved word: a unit cannot be named `Something.Library`.

## Compiling without the IDE

`Demo/build.ps1` is the model: `dcc32` or `dcc64` with `-U..;..\Base;..\Visual -I... -R...` and the namespaces `Winapi;System;System.Win;Vcl;Vcl.Imaging;Vcl.Touch;Vcl.Samples;Vcl.Shell;Xml;Xml.Win;Data;Data.Win`. Resources are compiled first with `brcc32 '-foName.res' Name.rc`; the directive `{$R 'x.res' 'x.rc'}` is not honoured by the command-line compiler. `ACL.SQLite3` needs `sqlite3.dll` beside the executable (Delphi ships it in its `bin` and `bin64`).

Under Free Pascal, ACL needs FPC 3.3.1 (trunk) and accepts only the Gtk2 and Gtk3 widget sets, so there is no Lazarus build for Windows.

## When something does not show

Most "empty" controls are one of: the control has no size (many have no default height), it is vertical by default (`TACLSlider`), its picture has a zero alpha channel, or it sits below the visible part of a scroll box. Take a picture of the window before changing code: see `acl-ui-testing`.
