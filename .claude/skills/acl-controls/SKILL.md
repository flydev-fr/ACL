---
name: acl-controls
description: Choosing and configuring the everyday ACL controls in Delphi or Lazarus code - labels, buttons, check boxes, edits, combo boxes, spin, time and date editors, sliders, colour pickers, panels, group boxes, categories, scroll boxes, splitters, tab and page controls, docking panels, main and popup menus, file dialogs, progress box. Use when designing or changing a form, dialog, settings page or tool window made of TACL* controls. Read acl-basics first.
---

# ACL controls

Every example below compiles in `Demo/`. Units are named after the control: `ACL.UI.Controls.Buttons`, `.Labels`, `.TextEdit`, `.ComboBox`, `.SpinEdit`, `.Slider`, `.Panel`, `.GroupBox`, `.Category`, `.ScrollBox`, `.TabControl`, `.Docking`; menus are in `ACL.UI.Menus`, dialogs in `ACL.UI.Dialogs`. Enumerations such as `oHorizontal` are in `ACL.UI.Controls.Base`.

## Picking a control

| The user must... | Use | Notes |
|---|---|---|
| Read a caption or follow a link | `TACLLabel` | `URL` makes it a link |
| See whether an input is valid | `TACLValidationLabel` | `SetCaption(text, vliSuccess / vliWarning / vliError)` |
| Read mixed styles in one line | `TACLFormattedLabel` | BBCode: `[b]`, `[url=..]`, `[color=#RRGGBB]` |
| Type text | `TACLEdit` | `TextHint`; `PasswordChar := True` hides it |
| Type to filter a list | `TACLSearchEdit` | `ChangeDelay := 300`, `FocusControl := List` |
| Pick one of a fixed list | `TACLComboBox`, `Mode := cbmList` | `Items.Add`, `ItemIndex` |
| Pick or type | `TACLComboBox`, `Mode := cbmEdit` | read `Text` |
| Pick several | `TACLCheckComboBox` | `Items.Add(caption, checked)`, read `Text` |
| Pick one with an icon | `TACLImageComboBox` | `Items.Add(caption, imageIndex)` |
| Enter a bounded number | `TACLSpinEdit` | `OptionsValue.MinValue / MaxValue / ValueType := evtFloat / IncCount` |
| Enter a duration or a date | `TACLTimeEdit`, `TACLDateTimeEdit` | `Time`; `Mode := dtmDateAndTime`, `Value` |
| Drag a value | `TACLSlider` | vertical by default: `Orientation := oHorizontal` and a height; `OptionsValue.Min / Max / Page / Paginate`; `Position` |
| Pick a colour quickly | `TACLColorPalette` | `Color`, `OnColorChanged` |
| Pick a colour precisely | `TACLColorPicker` (embedded), `TACLColorButton` (dialog) | the button has no change event: it fires its click after the dialog |
| Open any control as a drop-down | `TACLDropDown` | `Control := Calendar`; close with `DroppedDown := False` |
| Choose a file | `TACLFileDialog` | `MRUId` remembers the folder per purpose; `Filter`; `Execute(False)` opens, `Execute(True)` saves |
| Wait for a long job, with Cancel | `TACLProgressBox` | `Parent`, `StartProgress(True)`, `Progress(pos, total)`, `StopProgress`, `OnCancel` |

## Grouping

- `TACLPanel`: plain container; `Borders := []` for an invisible toolbar strip.
- `TACLGroupBox`: titled box. `CheckBox.Visible := True` adds a check box that enables the content; event `OnCheckBoxStateChanged`.
- `TACLCategory`: section with a header bar, for settings pages.
- `TACLScrollBox`: `Align := alClient`, then stack groups with `alTop`. Give each group a fixed height (see acl-basics).
- `TACLSplitter`: `Align` like the pane it resizes, `Control := Pane`, `CanToggle := True` to collapse on double click. Give the splitter a `Left` between its neighbours so the order is right.
- `TACLCheckBox` and `TACLRadioButton`: `Checked`, `OnClick`; radio buttons with the same `GroupIndex` exclude each other.

## Tabs

- `TACLPageControl`: `PageControl.AddPage('Caption')` returns a `TACLPageControlPage` to use as parent; `ActiveIndex`.
- `TACLTabControl` only draws the tabs but has a client frame. `Tabs.Add('Caption')`, parent one panel per tab to the tab control with `alClient`, and show the right one in `OnTabChanged(Sender; AActiveIndex: Integer)`. See `Demo.Page.Tools.pas`.

## Menus

```pascal
FMenu := TACLPopupMenu.Create(Self);
LItem := FMenu.CreateMenuItem as TACLMenuItem;   // not TMenuItem.Create
LItem.Caption := '&File';
FMenu.Items.Add(LItem);
// sub-items: LItem.Add(Child); a caption of '-' is a separator
FMenuBar := TACLMainMenu.Create(Self);
FMenuBar.Parent := Self;
FMenuBar.Menu := FMenu;
```

`TACLMenuItem.OnShow` runs before the item is shown: set `Checked` there instead of keeping it in sync. `RadioItem := True` for exclusive choices. A context menu is the same `TACLPopupMenu` assigned through the `PopupMenu` accessor (acl-basics).

## Docking

A `TACLDockSite` fills the form and holds `TACLDockGroup`s and `TACLDockPanel`s; `Layout` of a site or group is `TACLDockGroupLayout.Horizontal` or `.Vertical`.

```pascal
FSite := TACLDockSite.Create(Self);
FSite.Name := 'dsMain';              // names are what a saved layout refers to
FSite.Parent := Self;
FSite.Align := alClient;

LPanel := TACLDockPanel.Create(Self);
LPanel.Name := 'dpOutput';
LPanel.Caption := 'Output';
LPanel.Align := alBottom;
LPanel.Parent := FSite;
```

- `CustomWidth` and `CustomHeight` do nothing until the panel is docked and aligned. To give an initial size in code, the demo writes the protected `FCustomSize` through an accessor (`Demo.Main.pas`, `AddPanel`).
- `ShowCaption := False` for the central work area. `Visible` shows or hides a panel.
- `Site.LayoutSave(FileName)` and `LayoutLoad(FileName)` keep the user's layout; both also take a `TACLXMLDocument`, which is how the demo keeps a "reset" layout in memory.

## Small things that need the right owner

- `TACLDropTarget`: `Target := Control`; `OnOver` sets `Allow`, `Action`, `Hint`; `OnDrop` reads `Sender.GetFiles(List)` (free the list).
- `TACLTrayIcon`: falls back to `Application.Icon`; if the program has no icon resource, give one (`Icon.Handle := LoadIcon(0, IDI_INFORMATION)`), then `IconVisible := True`; `BalloonHint(title, text, tbiInfo)`.
- `TACLUIInsightSearchBox`: finds a control of its form by caption and shows where it is. Set `Mode := isemEdit` after the box has a parent.
- `TACLScrollBar`: horizontal by default, thickness from the skin; `SetScrollParams(Min, Max, Position, Page)`, the position runs from `Min` to `Max - Page + 1`; `OnScroll` gets `scEndScroll` once per gesture.
