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

## A conversation with an agent

Two units, not on the IDE palette: create the controls in code. `Demo.Page.Assistant.pas` uses all of it with a fake agent.

- `ACL.UI.Controls.ChatView`: `TACLChatView`, the scrolling conversation. Messages, the thinking block, tool calls, the task list and formatted text are objects inside it, not controls.
- `ACL.UI.Controls.ChatControls`: `TACLPromptInput` (composer), `TACLModelPicker`, `TACLTypingIndicator`, `TACLThinkingState` (status line with a moving highlight).

```pascal
FChat.BeginUpdate;                       // several changes, one layout
try
  FChat.AddMessage(crUser, AQuestion);   // user text is never read as markup
  FAnswer := FChat.AddMessage(crAssistant, '', 'Claude Code');
  FAnswer.Busy := True;                  // dots, Status with a highlight, seconds after 3 s
  FAnswer.Thinking.Active := True;       // "Thinking..." then "Thought for 4 s", collapsed
finally
  FChat.EndUpdate;
end;
FAnswer.Thinking.AppendText(AChunk);
LCall := FChat.AddToolCall(FAnswer, 'read_parkings', 'site=Nord');   // running
LCall.Input := '{ "site": "Nord" }';
FChat.SetToolCallState(LCall, ctsDone, AResult);                     // or ctsFailed
FAnswer.Todo.Add('Find the parking', tdsInProgress);
FAnswer.Todo[0].State := tdsDone;
FChat.AppendText(FAnswer, AChunk);       // streaming: only this message is laid out again
FAnswer.Busy := False;                   // the tool calls fold to "2 tool calls, 1 failed"
```

- Roles: `crUser` (bubble on the right), `crAssistant` (full width, `Caption` above), `crNotice` (small, centred), `crError` (alert colours; `CanRetry := True` adds the button, `OnRetry` gets the message).
- The view follows the end of the conversation until the user scrolls up; then it stays and shows a button to go back down. Do not call `ScrollToBottom` after each chunk.
- Assistant text is light markdown: paragraphs, `**bold**`, `*italic*`, `` `code` ``, `-` and `1.` lists, `>` quotes, `#` headings, `---`, fenced code, `[text](url)`. No tables. To use another parser, give `MarkdownProvider` an `IACLChatMarkdownProvider`: its `Parse` calls `BeginBlock`, `AddText`, `AddLineBreak`, `EndBlock` on the builder it receives (`TDemoMarkdownProvider` in the demo). `nil` gives the built-in parser back.
- A link calls `OnLinkClick`; left unhandled, an http, https or mailto link is opened by the system. `OnCopy` can change the text before it reaches the clipboard.
- Empty state: `EmptyTitle`, `EmptyHint`, `Suggestions` (chips) and `OnSuggestionClick`.
- The texts the view shows itself ("Copy", "Thought for %d s", "%d tool calls") are in `Captions[]`: set them to translate. The view adds the total duration to the folded line itself ("9 tool calls", a middle dot, "38 s"; nothing under one second), so the captions hold no duration.
- More than three calls in a row with the same `Name` show as one line, "ping_gate x 7" (drawn with a multiplication sign), with the summed duration and the worst state (failed, else running, else done); a click opens the calls of the run, each with its own `Expanded`. `GroupSimilarToolCalls := False` gives one line per call again; `SimilarToolCallsThreshold` (3) is the longest run left alone. From code: `ToolCalls.GetRun(AIndex, AFirst, ACount)`, `ToolCalls.RunExpanded[AIndex]`, `ToolCalls.TotalDuration`; a click on the line of a run is the hit `chkToolRunToggle`, with the first call of the run as `Index`.
- `TACLPromptInput` sets its own height from its text, up to `MaxRows`: use `Align := alBottom` and create it before the `alClient` chat view. Enter calls `OnSend` with the text and clears it, Shift+Enter breaks the line. While `Busy` the button reads Stop and calls `OnStop`. `Enabled := False` shows `DisabledReason` in place of `HintText`. `Accessory := Picker` puts a control at the left of the bottom line.
- `TACLModelPicker`: `AddItem(Caption, SubCaption, Hint)`; `Available := False` lists the item greyed, with its hint as the reason; `ItemIndex`, `Selected`, `OnChange`.
- `TACLTypingIndicator` and `TACLThinkingState` draw nothing moving until `Active := True`. With the animations of Windows turned off, both stay still and the text is plain.

Pitfalls:

- `Busy` runs a timer inside the view. Set it back to `False` on every way out (end, failure, Stop), or the row keeps counting seconds.
- A message, a tool call or a task belongs to the view: after `DeleteMessage` or `Clear`, drop your references to them. Stop your own timer before the page is destroyed.
- Inline code keeps the text font, with a background: `TACLTextLayout` has one font per layout. Only fenced blocks are monospace.
- There is no selection of text with the mouse: copying is per message (button, context menu, Ctrl+C on the focused message) or per code block.
- `TACLMemo` has no placeholder text, so `TACLPromptInput` has none: say what to type in `HintText`.
