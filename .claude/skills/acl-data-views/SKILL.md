---
name: acl-data-views
description: Showing data with the ACL views in Delphi or Lazarus code - TACLTreeList (columns, rows, tree, groups, sorting, inline editing, deleting, drag sorting, multi-select), TACLObjectInspector, TACLShellTreeView, TACLHexView and TACLBindingDiagram (boxes with pins and links). Use when a window must list, edit, inspect or relate records or objects with a TACL* view. Read acl-basics first.
---

# ACL data views

Working code: `Demo/Demo.Page.Media.pas` (tree list over 10 000 SQLite rows), `Demo/Demo.Page.Routing.pas` (diagram), `Demo/Demo.Page.Tools.pas` (hex view), `Demo/Demo.Main.pas` (inspector, shell tree).

## TACLTreeList

Units: `ACL.UI.Controls.TreeList`, `ACL.UI.Controls.TreeList.Types`.

```pascal
FList := TACLTreeList.Create(Self);
FList.Parent := Host;
FList.Align := alClient;

LColumn := FList.Columns.Add('Year');
LColumn.Width := dpiApply(64, PixelsPerInch);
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
