---
name: acl-data-views
description: Showing data with the ACL views in Delphi or Lazarus code - TACLTreeList (columns, rows, tree, groups, sorting, inline editing, deleting, drag sorting, multi-select), TACLObjectInspector, TACLShellTreeView, TACLHexView, TACLBindingDiagram (boxes with pins and links) and TACLFlowDiagram (agent orchestration: cards with editable fields, animated gradient links, run states). Use when a window must list, edit, inspect or relate records or objects with a TACL* view. Read acl-basics first.
---

# ACL data views

Working code: `Demo/Demo.Page.Media.pas` (tree list over 10 000 SQLite rows), `Demo/Demo.Page.Routing.pas` (diagram), `Demo/Demo.Page.Orchestration.pas` (flow diagram), `Demo/Demo.Page.Tools.pas` (hex view), `Demo/Demo.Main.pas` (inspector, shell tree).

## TACLTreeList

Units: `ACL.UI.Controls.TreeList`, `ACL.UI.Controls.TreeList.Types`.

```pascal
FList := TACLTreeList.Create(Self);
FList.Parent := Host;
FList.Align := alClient;

LColumn := FList.Columns.Add('Year');
LColumn.Width := 64;                       // logical (96 dpi) pixels: the list scales it itself
LColumn.TextAlign := taRightJustify;
LColumn.CompareMode := tlcmInteger;        // sort as numbers, not as text

FList.OptionsView.Columns.AutoWidth := True;
FList.OptionsSelection.MultiSelect := True;
FList.OptionsBehavior.Editing := True;      // F2 or StartEditing
FList.OptionsBehavior.Deleting := True;     // Delete key or DeleteSelected
FList.OptionsBehavior.DragSorting := True;
FList.OptionsBehavior.Groups := True;
FList.OptionsCustomizing.ColumnOrder := True;
```

Widths and hints:

- `Column.Width` is in logical pixels; do not pass it through `dpiApply`, the list would scale it twice.
- With `OptionsView.Columns.AutoWidth` the list shares the free width between the columns again at each resize: set the widths as proportions, and do not expect a width you set to be kept.
- `OptionsBehavior.CellHints` (on by default) shows the whole text of a cut cell, but it measures with the control's font. With `OnCustomDrawNodeCellValue` and another font it does not fire: decide the hint yourself in `OnGetHint`, measuring with the font you draw with.

Filling it. Always inside `BeginUpdate` / `EndUpdate`; for many rows reserve first:

```pascal
FList.BeginUpdate;
try
  FList.Clear;
  FList.RootNode.EnsureChildrenCapacity(Count);
  for LRecord in Records do
  begin
    LNode := FList.RootNode.AddChild;
    LNode.Data := LRecord;                  // your object, not owned by the node
    LNode.AddValue(LRecord.Title);          // one AddValue per column, in order
    LNode.AddValue(IntToStr(LRecord.Year));
  end;
finally
  FList.EndUpdate;
end;
```

A child of a node is `LNode.AddChild`: the same call makes a tree. Cell values are strings.

Events and calls the demo uses:

- `OnEditing(Sender; AColumnIndex, ARowIndex: Integer; var AValue: string)`: the user finished typing. Validate, store it in your record, and set `AValue` to what the cell must show.
- `OnCanDeleteSelected(Sender; var AAllow: Boolean)`: the list removes the selected nodes itself after this; delete your records here. Walk `Selected[0..SelectedCount - 1]`.
- `GroupBy(Columns[I], True)` groups by a column. A click on a column header sorts.
- `FocusedNode`, `RootNode.ChildrenCount`.
- Filtering as the user types: a `TACLSearchEdit` with `ChangeDelay`, and refill the list from your own filtered records. The list has no filter of its own in the demo.
- A context menu goes through the `PopupMenu` accessor (acl-basics).

Do not count on the list to keep your data: it shows strings. Keep the records in your own list and hang each on `Node.Data`.

## TACLObjectInspector

`Inspector.InspectedObject := AnyComponent` shows its published properties and lets the user change them. Useful as a live "what are this control's options" panel while designing: the demo hooks `OnEnter` of each editor to it.

## TACLShellTreeView

Folder tree of the system; `Align := alClient` is enough to show it. `SelectedPath` reads or sets the folder.

## TACLHexView

`HexView.Data := Stream`. The view reads the stream and does not own it: free the stream yourself, after the view. `OnSelect` fires when the selection changes; `GetSelectedBytes`, `SelStart`, `SelLength`, `SetSelection`. With nothing selected the view still reports the byte under the caret, so test `SelLength <= 1` for "no selection".

## TACLBindingDiagram

Units: `ACL.UI.Controls.BindingDiagram`, `.BindingDiagram.Types`, `.BindingDiagram.SubClass` (options and event types). Boxes ("objects") have named pins; links join an output pin to an input pin; the user can drag new links, move boxes and delete things.

```pascal
FDiagram.Data.BeginUpdate;
try
  FDiagram.Data.Clear;
  LDeck := FDiagram.Data.AddObject('Deck A');
  LDeck.CanRemove := True;                       // off by default: nothing can delete the box otherwise
  LDeck.Position := Point(dpiApply(20, PPI), dpiApply(20, PPI));   // pixels
  LDeck.Add('Left', [opmOutput]);
  LMixer := FDiagram.Data.AddObject('Mixer');
  LMixer.Add('Channel 1', [opmInput]);
  FDiagram.Data.AddLink(LDeck.Find('Left'), LMixer.Find('Channel 1'), [laInput]);
finally
  FDiagram.Data.EndUpdate;
end;
```

- `[laInput]` draws the arrow head at the target pin, `[laOutput]` at the source.
- `OnLinkCreating(Sender; ASourcePin, ATargetPin; var AAccept)` refuses a link; `OnLinkCreated(Sender; ALink)`, `OnLinkRemoving(Sender; ALink; var AAccept)`, `OnObjectRemoving(Sender; AObject; var AAccept)`, `OnSelectionChanged`.
- `SelectedObjectAsObject`, `SelectedObjectAsLink`, `DeleteSelectedObject`.
- `OptionsBehavior.AllowCreateLinks / AllowDeleteLinks / AllowDeleteObjects / AllowEditLinks / AllowMoveObjects` make it read-only.
- A pin knows its box: `Pin.Owner.Caption`, `Pin.Caption`. Objects, pins and links have a `Tag` (and objects a `Data` pointer) to map back to your model.
- The diagram scrolls when boxes do not fit. In a narrow panel, place boxes within about 400 pixels (at 96 dpi) of width.

## TACLFlowDiagram

Units: `ACL.UI.Controls.FlowDiagram` (the control, its style, events) and `ACL.UI.Controls.FlowDiagram.Types` (the model: cards, fields, ports, links, link style). A canvas for agent orchestration: cards (trigger, agent, tool, data source, router, approval, group, output) with typed rows the user edits in place, links with a gradient and an animation, a run state on each card, zoom, pan, minimap, undo, copy and paste, XML save and load. It is created in code: it is not on the palette.

Use it when the boxes carry settings and a run must be shown on them. For plain boxes with pins, `TACLBindingDiagram` is lighter.

```pascal
FFlow := TACLFlowDiagram.Create(Self);
FFlow.Parent := Self;
FFlow.Align := alClient;
FFlow.BeginUpdate;
try
  LAgent := FFlow.Data.AddNode(fnkAgent, 'Planner', 'planner');   // the id is kept in files
  LAgent.Subtitle := 'model name';
  LAgent.AddInput('in');
  LAgent.AddOutput('out');
  LAgent.Fields.AddChoice('model', 'Model', 'small', ['small', 'large']);
  LAgent.Fields.AddMemo('prompt', 'System prompt', 'You read a ticket...', 3);
  LAgent.Fields.AddNumber('steps', 'Max steps', 12, 1, 50, 1);     // more arguments: unit, slider, decimals
  LAgent.Fields.AddToggle('ask', 'Ask before writing', True);
  LAgent.Fields.AddTags('tools', 'Tools', ['search_docs']).AddPort(fpkOutput).DataType := 'tool';
  LTool := FFlow.Data.AddNode(fnkTool, 'Search docs', 'search');
  LTool.AddInput('in');
  FFlow.Data.AddLink(LAgent.FindPort('tools'), LTool.FindPort('in'), 'calls');
finally
  FFlow.EndUpdate;
end;
FFlow.AutoLayout;      // layers from left to right
FFlow.ZoomToFit;
```

The calls that matter:

- Model: `Data.AddNode(kind, title, id)`, `Node.AddInput / AddOutput(id)`, `Node.Fields.AddText / AddEdit / AddMemo / AddChoice / AddNumber / AddToggle / AddTags / AddKeyValue / AddSection / AddSeparator`, `Field.AddPort(kind)` (the port sits on that row; its id is the field's id), `Data.AddLink(source, target, caption)`, `Data.FindNode(id)`, `Node.FindPort(id)`, `Node.Fields.Find(id)`.
- Card: `Node.Collapsed`, `Node.Badge`, `Node.FooterText`, `Node.Enabled`, `Node.Width`, `Node.MoveTo(X, Y)`. Positions and sizes are at 96 dpi and zoom 100 %: never multiply them by the scale.
- Run: `SetNodeState(node, fnsRunning, 'Thinking...')` (then `fnsDone`, `fnsFailed`, `fnsWaiting`, `fnsQueued`, `fnsSkipped`), `PulseLink(link, 700)`, `ResetRun`. `Node.Elapsed` gives the time of the run in milliseconds.
- Links: `DefaultLinkStyle` for all, `Link.Style` for one (a value not set falls back to the default): `Gradient`, `GradientFrom`, `GradientTo`, `Color`, `Width`, `Glow`, `Arrow`, `Routing` (`flrCurved`, `flrOrthogonal`), `Animation` (`flaNone`, `flaDashes`, `flaGradient`, `flaParticles`), `AnimationSpeed` (units a second). `AnimateLinks(False)` stops them all; `AnimationMode` is `famSystem` (follows the Windows setting), `famAlways` or `famNever`.
- View: `Zoom`, `SetZoom(value, anchor)`, `ZoomToFit`, `MakeVisible(node)`, `ShowGrid`, `SnapToGrid`, `ShowMinimap`, `CompactZoom` (below it cards show header and ports only, and fields cannot be edited), `ReadOnly`.
- Editing: `Undo`, `Redo`, `CopyToClipboard`, `PasteFromClipboard`, `DeleteSelection`, `SelectAll`, `EditField(field)`, `EditTitle(node)`.
- Files: `SaveToStream` / `LoadFromStream` (XML). Run states, `Tag` and `Data` are not saved.
- Events: `OnCanLink(Sender; ASource, ATarget; var AAllow)`, `OnLinkCreated`, `OnLinkDeleted`, `OnSelectionChanged`, `OnChanged`, `OnNodeDblClick`, `OnNodeRename`, `OnFieldEdit(Sender; AField; var AAllow)`, `OnFieldChanged(Sender; AField)`, `OnGetFieldChoices(Sender; AField; AChoices)`, `OnContextMenu` (it gives the hit test: card, "..." button, link or canvas), `OnGetNodeHint`.

Pitfalls:

- Build the flow between `BeginUpdate` and `EndUpdate`, then call `ClearUndo`: otherwise each call is a step the user can undo.
- Undo keeps whole copies of the flow as XML. After an undo, a paste or a load the card objects are new ones: keep ids, not `TACLFlowNode` references, and look cards up again with `Data.FindNode(id)`. `Tag`, `Data` and run states are carried over by id on undo.
- Tags need choices: give `Items` to the field or answer `OnGetFieldChoices`, or the "+" opens a plain edit box.
- A link goes from an output port to an input port, never between two cards directly. Refuse wrong pairs in `OnCanLink`: the port turns red while the user drags.
- The default render is GDI+. It draws a gradient or dashed link as many short strokes: 30 animated links cost about 15 ms a frame, and the control then lowers its frame rate so that painting takes half the time at most. For many animated links set `RenderMode := frmDirect2D` (about 3 to 5 ms a frame for the same scene).
- The in-place editor is a real ACL control at its normal font size: it does not shrink with the zoom.
- Animation needs the window to be painted: a window off the screen gets no frames.
