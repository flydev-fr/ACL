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

Units: `ACL.UI.Controls.FlowDiagram` (the control, its style, events) and `ACL.UI.Controls.FlowDiagram.Types` (the model: cards, fields, ports, links, link style). A canvas for agent orchestration: cards (trigger, agent, tool, data source, router, approval, group, output) with typed rows the user edits in place, links with a gradient and an animation, a run state on each card, zoom, pan, minimap, undo, copy and paste, XML save and load. It is created in code: it is not on the palette. `TACLFlowPalette` (below) lists the kinds of cards beside it.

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
- Links: `DefaultLinkStyle` for all, `Link.Style` for one (a value not set falls back to the default): `Gradient`, `GradientFrom`, `GradientTo`, `Color`, `Width`, `Glow`, `Arrow` (`flhTriangle`, `flhOpen`, `flhDot`, `flhNone`), `SetGradientStops([c1, c2, c3])` (two colours or more along the link), `Routing` (`flrCurved`, `flrOrthogonal`), `Animation` (`flaNone`, `flaDashes`, `flaGradient`, `flaParticles`), `AnimationSpeed` (units a second). `AnimateLinks(False)` stops them all; `AnimationMode` is `famSystem` (follows the Windows setting), `famAlways` or `famNever`: with no motion a `flaDashes` link stays dashed and still. `RevealLink(link)` draws a new link on (`LinkRevealDuration`, 450 ms), a deleted link fades (`LinkFadeDuration`, 280 ms). Both routings go round the cards; a curved link that would still cross a card (one that goes backwards, for example) takes a wide way around them and stays a curve. `Link.IntersectsRect(rect)` tells whether the path passes through a rectangle of the model. `ZoomToFit` shows the cards and the links that run outside of them.
- View: `Zoom`, `SetZoom(value, anchor)`, `ZoomToFit`, `MakeVisible(node)`, `ShowGrid`, `SnapToGrid`, `ShowMinimap`, `CompactZoom` (below it cards show header and ports only, and fields cannot be edited), `ReadOnly`.
- Mouse: the middle button or Space+drag pans; a left drag on the empty canvas selects by rectangle. `BackgroundDrag := fbdPan` makes that left drag pan and Shift+drag select (for a mouse without a usable middle button); with `fbdSelect`, Shift+drag pans.
- Editing: `Undo`, `Redo`, `CopyToClipboard`, `CutToClipboard`, `PasteFromClipboard`, `DeleteSelection`, `SelectAll`, `EditField(field)`, `EditTitle(node)`. Keys: Ctrl+Z, Ctrl+Y, Ctrl+C, Ctrl+X, Ctrl+V, Del.
- Adding a card as the user does, in one undo step, selected: `InsertNode(kind, title, clientPoint, init)` puts it under a point of the control, snapped to the grid at any zoom; `InsertNodeAtCenter(kind, title, init)` puts it at the centre of the visible area, on the nearest spot free of cards and of links; when the visible area has no such spot, on the nearest spot free of cards. `init` is a `procedure(Sender: TObject; ANode: TACLFlowNode) of object` that adds ports and fields. `ShowDropGhost(clientPoint, kind, title, width, height)` and `HideDropGhost` draw the outline of a card being dragged in. `ClientToWorld`, `WorldToClient` and `NodeClientRect(node)` convert between pixels and the model.
- Render: `RenderMode` is `frmDefault` (Direct2D when the system has it, GDI+ otherwise), `frmGdip` or `frmDirect2D` (asks for Direct2D, falls back the same way). `ActiveRenderMode` tells which one paints.
- Files: `SaveToStream` / `LoadFromStream` (XML). Run states, `Tag` and `Data` are not saved.
- Events: `OnCanLink(Sender; ASource, ATarget; var AAllow)`, `OnLinkCreated`, `OnLinkDeleted`, `OnSelectionChanged`, `OnChanged`, `OnNodeDblClick`, `OnNodeRename`, `OnFieldEdit(Sender; AField; var AAllow)`, `OnFieldChanged(Sender; AField)`, `OnGetFieldChoices(Sender; AField; AChoices)`, `OnContextMenu` (it gives the hit test: card, "..." button, link or canvas), `OnGetNodeHint`. Without a mouse: `HintAt(clientPoint)` returns the hint text the control would show there, `ContextMenuAt(clientPoint)` raises `OnContextMenu` for that point (`Point(-1, -1)` is the menu key) and returns True when a handler took it.

Pitfalls:

- Build the flow between `BeginUpdate` and `EndUpdate`, then call `ClearUndo`: otherwise each call is a step the user can undo.
- Undo keeps whole copies of the flow as XML. After an undo, a paste or a load the card objects are new ones: keep ids, not `TACLFlowNode` references, and look cards up again with `Data.FindNode(id)`. `Tag`, `Data` and run states are carried over by id on undo.
- Tags need choices: give `Items` to the field or answer `OnGetFieldChoices`, or the "+" opens a plain edit box.
- A link goes from an output port to an input port, never between two cards directly. Refuse wrong pairs in `OnCanLink`: the port turns red while the user drags.
- Direct2D is the default render and paints into the device context of `WM_PAINT`, so the scroll bars and the in-place editor stay visible and `RenderMode` can change at run time. Measured with 30 animated links in a 785 x 720 canvas (debug build): Direct2D about 5.5 ms a frame and 10 to 16 % of one core, GDI+ about 14 to 16 ms a frame and 41 to 53 %, both held at about 32 frames a second. GDI+ draws a gradient or dashed link as many short strokes, and the control lowers its frame rate so that painting takes half the time at most.
- The in-place editor is a real ACL control: the diagram scales it to the zoom when editing starts (its font follows the card), within 48 to 480 dpi, and gives it the fill and text colours of the field boxes, in the dark and the light theme.
- Do not look for an easing called spring: `TACLFlowEasing` is `feLinear`, `feInOut`, `feOutCubic`.
- Animation needs the window to be painted: a window off the screen gets no frames.

### TACLFlowPalette

Unit `ACL.UI.Controls.FlowPalette`. A list of card kinds (glyph, name, one line of description) beside a `TACLFlowDiagram`, drawn with the same style keys and per-kind colours, dark and light, at any scale. It is created in code: it is not on the component palette of the IDE. Alone (`Diagram = nil`) it lists and selects, and adds nothing.

```pascal
FPalette := TACLFlowPalette.Create(Self);
FPalette.Parent := Self;
FPalette.Align := alLeft;
FPalette.Width := MulDiv(204, FCurrentPPI, 96);
FPalette.Diagram := FFlow;
FPalette.Kinds.Add(fnkAgent, 'agent', 'Agent', 'A model with its tools');
FPalette.Kinds.Add(fnkTool, 'tool', 'Tool', 'A function to call');
FPalette.OnCreateNode := HandlerCreateNode;   // (Sender; AKind: TACLFlowPaletteKind; ANode: TACLFlowNode)

procedure TForm1.HandlerCreateNode(Sender: TObject; AKind: TACLFlowPaletteKind; ANode: TACLFlowNode);
begin
  ANode.AddInput('in');
  ANode.AddOutput('out');
  if AKind.Name = 'agent' then
    ANode.Fields.AddMemo('prompt', 'System prompt', '', 3);
end;
```

- The user drags a kind onto the canvas (a chip follows the pointer, the outline of the card shows on the canvas, the card lands under the pointer snapped to the grid, the canvas takes the focus; Esc cancels) or double-clicks it, or presses Enter or Space on it (the card goes to the centre of the visible area, on a free spot). Each is one undo step.
- `Kinds` is a collection: `Add(kind, name, caption, description)`, `Find(name)`; an item has `Kind`, `Name`, `Caption`, `Description`, `Enabled`, `Tag`. `OnCreateNode` fills the card (it is also called on a scratch card to measure the drag outline, so do nothing else in it); `OnNodeAdded` comes once the card is on the canvas; `OnSelectionChanged`, `ItemIndex`, `SelectedKind`.
- `Compact := True` shows the glyphs only (the name goes to the hint); `CompactWidth` is the width to give the control then. To collapse it, hide it.
- From code: `AddToDiagram(kind)` and `AddToDiagramAt(kind, screenPoint)` return the new card or nil; `KindAt(point)`, `KindRect(kind)`, `MakeVisible(kind)`, `IsDragging`, `CancelDrag`.

### Checking a flow without the mouse

The Orchestration page of the demo runs commands from the command line, one every 100 ms, and logs to the Output panel: `ACLDemo.exe -orchestration "-flow:zoom=71;show=planner;edit=planner.steps"`. With `-flow:` the context menu is logged and not shown (`popup=on` shows it).

- View: `zoom=N`, `fit`, `scroll=dx,dy`, `show=id`, `focus=flow|palette`, `wait=ms`, `log=text`, `where=target` (logs the place of a target in the window), `pos` (logs every card), `frame` (logs the render, frames a second and milliseconds a frame).
- Look: `render=auto|gdip|d2d`, `motion=system|always|never`, `links=none|dashes|gradient|particles`, `routing=curved|orthogonal`, `arrow=triangle|open|dot|none`, `width=N`, `glow=on`, `gradient=on`, `stops=all` or `stops=a>b`, `reveal=ms`, `fade=ms`.
- Flow: `sample`, `stress` (16 cards, 30 links), `run`, `check` (counts the links that pass under a card, in both routings), `select=id`, `selectalso=id`, `selectlink=a>b`, `state=id:Name`, `badge=id:text`, `title=id:text` (`_` is a space), `collapse=id`, `move=id:x,y`, `link=a.port>b.port`, `unlink=a>b`, `delete`, `undo`, `redo`, `copy`, `cut`, `paste` (these three use the real clipboard).
- Editing: `edit=id.field`, `rename=id`, `endedit`.
- Hints and menus: `hint=target` (logs `HintAt` and what `CM_HINTSHOW` answers), `menu=target` or `menu=key` (calls `ContextMenuAt`; `OnContextMenu` logs the hit), `rclick=target` (posts a right click to the canvas: the same line must follow).
- Palette: `palette=wide|icons|hidden`, `pick=name`, `add=name` (logs where the card landed and how many links ran through that place before), `drop=name@x,y` (client pixels of the canvas), `detach`.
- A target is `canvas`, a card id, `id.port` or `a>b` for a link.
