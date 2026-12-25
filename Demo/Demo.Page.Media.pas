unit Demo.Page.Media;

interface

uses
  {System.}Classes,
  {System.}Generics.Collections,
  System.IOUtils,
  {System.}SysUtils,
  {System.}Types,
  System.UITypes,
  {Vcl.}Controls,
  {Vcl.}Graphics,
  {Vcl.}Menus,
  ACL.Classes.StringList,
  ACL.Graphics,
  ACL.Threading,
  ACL.Threading.Pool,
  ACL.UI.Controls.Buttons,
  ACL.UI.Controls.Labels,
  ACL.UI.Controls.Panel,
  ACL.UI.Controls.ProgressBox,
  ACL.UI.Controls.SearchBox,
  ACL.UI.Controls.TreeList,
  ACL.UI.Controls.TreeList.Types,
  ACL.UI.Dialogs,
  ACL.UI.DropTarget,
  ACL.UI.Menus,
  ACL.Utils.Common,
  Demo.Data,
  Demo.Pages;

type

  { TMediaPage }

  // The "Library" tab: a track list kept in SQLite.
  TMediaPage = class(TDemoPage)
  strict private const
    GeneratedCount = 10000;
  strict private
    FBusy: Boolean;
    FCanceled: Boolean;
    FClosing: Boolean;
    FCount: TACLLabel;
    FDialog: TACLFileDialog;
    FDropTarget: TACLDropTarget;
    FList: TACLTreeList;
    FMenu: TACLPopupMenu;
    FProgress: TACLProgressBox;
    FSearch: TACLSearchEdit;
    FStore: TTrackStore;
    FTask: TObjHandle;
    FTaskError: string;
    FTaskResult: string;
    FTracks: TTrackList;

    function AddButton(AParent: TWinControl; const ACaption: string; AOnClick: TNotifyEvent): TACLButton;
    function AddItem(AParent: TMenuItem; const ACaption: string;
      AOnClick: TNotifyEvent; ATag: NativeInt = 0): TMenuItem;
    procedure AddFiles(AFiles: TStrings);
    procedure BuildList;
    procedure BuildMenu;
    procedure BuildToolbar;
    procedure Generate;
    procedure Populate;
    procedure Reload;
    procedure ReportProgress(APosition, ATotal: Integer);
    procedure RunTask(const ATitle: string; const AProc: TProc);
    procedure TaskFinished;
    procedure UpdateCount;
    //# Handlers
    procedure HandlerCanDelete(Sender: TObject; var AAllow: Boolean);
    procedure HandlerCancel(Sender: TObject);
    procedure HandlerClear(Sender: TObject);
    procedure HandlerDelete(Sender: TObject);
    procedure HandlerDrawGroup(Sender: TObject; ACanvas: TCanvas;
      const R: TRect; AGroup: TACLTreeListGroup; var AHandled: Boolean);
    procedure HandlerDrop(Sender: TACLDropTarget; Shift: TShiftState; P: TPoint; Action: TACLDropAction);
    procedure HandlerDropOver(Sender: TACLDropTarget; Shift: TShiftState; P: TPoint;
      var Hint: string; var Allow: Boolean; var Action: TACLDropAction);
    procedure HandlerEdit(Sender: TObject);
    procedure HandlerEditing(Sender: TObject; AColumnIndex, ARowIndex: Integer; var AValue: string);
    procedure HandlerExport(Sender: TObject);
    procedure HandlerGenerate(Sender: TObject);
    procedure HandlerGroupBy(Sender: TObject);
    procedure HandlerImport(Sender: TObject);
    procedure HandlerSearch(Sender: TObject);
    procedure HandlerSelectAll(Sender: TObject);
  protected
    procedure Build; override;
  public
    destructor Destroy; override;
    class function Title: string; override;
  end;

implementation

type
  TControlAccess = class(TControl);

{ TMediaPage }

destructor TMediaPage.Destroy;
begin
  FClosing := True;
  FCanceled := True;
  if FBusy then
    TaskDispatcher.Cancel(FTask, True);
  TACLMainThread.Unsubscribe(Self);
  inherited;
  FreeAndNil(FTracks);
  FreeAndNil(FStore);
end;

class function TMediaPage.Title: string;
begin
  Result := 'Library';
end;

function TMediaPage.AddButton(AParent: TWinControl;
  const ACaption: string; AOnClick: TNotifyEvent): TACLButton;
begin
  Result := TACLButton.Create(Self);
  Result.Left := AParent.ControlCount * 10000; // keeps the creation order for alLeft
  Result.Width := Scale(90);
  Result.Parent := AParent;
  Result.Align := alLeft;
  Result.AlignWithMargins := True;
  Result.Caption := ACaption;
  Result.OnClick := AOnClick;
end;

procedure TMediaPage.AddFiles(AFiles: TStrings);
var
  LFiles: TStringList;
begin
  // The task owns its own copy of the list.
  LFiles := TStringList.Create;
  LFiles.Assign(AFiles);
  RunTask('Adding files...',
    procedure
    var
      LFound: TStringDynArray;
      LName: string;
      LTracks: TTrackList;
      I, J: Integer;
    begin
      LTracks := TTrackList.Create;
      try
        // Folders are scanned here, in the worker thread.
        for I := 0 to LFiles.Count - 1 do
        begin
          if FCanceled then
            Break;
          if TDirectory.Exists(LFiles[I]) then
            LFound := TDirectory.GetFiles(LFiles[I], '*', TSearchOption.soAllDirectories)
          else
            LFound := [LFiles[I]];

          for J := 0 to Length(LFound) - 1 do
          begin
            LName := LFound[J];
            if SameText(ExtractFileExt(LName), '.csv') then
              TTrackFiles.ImportCsv(LName, LTracks)
            else
              LTracks.Add(TTrackFiles.FromFileName(LName));
          end;
          ReportProgress(I + 1, LFiles.Count);
        end;
        if not FCanceled then
        begin
          FStore.Add(LTracks);
          FTaskResult := Format('%d tracks added.', [LTracks.Count]);
        end;
      finally
        LTracks.Free;
        LFiles.Free;
      end;
    end);
end;

function TMediaPage.AddItem(AParent: TMenuItem; const ACaption: string;
  AOnClick: TNotifyEvent; ATag: NativeInt): TMenuItem;
begin
  Result := FMenu.CreateMenuItem;
  Result.Caption := ACaption;
  Result.OnClick := AOnClick;
  Result.Tag := ATag;
  AParent.Add(Result);
end;

procedure TMediaPage.Build;
begin
  FTracks := TTrackList.Create;
  FStore := TTrackStore.Create(ExtractFilePath(ParamStr(0)) + 'ACLDemo.db');

  FDialog := TACLFileDialog.Create(Self);
  FDialog.MRUId := 'demo.tracks';
  FDialog.Filter := 'CSV files (*.csv)|*.csv;';

  BuildToolbar;
  BuildMenu;
  BuildList;

  FProgress := TACLProgressBox.Create(Self);
  FProgress.Parent := Host;
  FProgress.OnCancel := HandlerCancel;

  Reload;
  // The first run fills the library. The progress box needs the window, hence the delay.
  if FTracks.Count = 0 then
    TACLMainThread.RunPostponed(Generate, Self);
end;

procedure TMediaPage.BuildList;
var
  LColumn: TACLTreeListColumn;
  LField: TTrackField;
begin
  FList := TACLTreeList.Create(Self);
  FList.Parent := Host;
  FList.Align := alClient;
  FList.AlignWithMargins := True;
  TControlAccess(FList).PopupMenu := FMenu;

  for LField := Low(TTrackField) to High(TTrackField) do
  begin
    LColumn := FList.Columns.Add(TrackFieldNames[LField]);
    case LField of
      tfTitle:
        LColumn.Width := Scale(180);
      tfArtist, tfAlbum:
        LColumn.Width := Scale(130);
      tfGenre:
        LColumn.Width := Scale(90);
    else
      LColumn.Width := Scale(64);
      LColumn.MinWidth := Scale(64);
      LColumn.TextAlign := taRightJustify;
    end;
    if LField in [tfYear, tfRating] then
      LColumn.CompareMode := tlcmInteger;
  end;

  FList.OptionsBehavior.Deleting := True;
  FList.OptionsBehavior.DragSorting := True;
  FList.OptionsBehavior.Editing := True;
  FList.OptionsBehavior.Groups := True;
  FList.OptionsBehavior.GroupsAllowCollapse := True;
  FList.OptionsBehavior.HotTrack := True;
  FList.OptionsCustomizing.ColumnOrder := True;
  FList.OptionsCustomizing.ColumnVisibility := True;
  FList.OptionsSelection.MultiSelect := True;
  FList.OptionsView.Columns.AutoWidth := True;
  FList.OptionsView.GroupExpandButtonAlignment := taLeftJustify;
  FList.OnCustomDrawGroup := HandlerDrawGroup;
  FList.OnCanDeleteSelected := HandlerCanDelete;
  FList.OnEditing := HandlerEditing;

  FSearch.FocusControl := FList;
  FSearch.BorderRadius := 8;

  FDropTarget := TACLDropTarget.Create(Self);
  FDropTarget.Target := FList;
  FDropTarget.OnOver := HandlerDropOver;
  FDropTarget.OnDrop := HandlerDrop;
end;

procedure TMediaPage.BuildMenu;
const
  GroupFields: array[0..3] of TTrackField = (tfArtist, tfAlbum, tfGenre, tfYear);
var
  LGroup: TMenuItem;
  I: Integer;
begin
  FMenu := TACLPopupMenu.Create(Self);
  AddItem(FMenu.Items, 'Edit', HandlerEdit).ShortCut := ShortCut(vkF2, []);
  AddItem(FMenu.Items, 'Delete', HandlerDelete).ShortCut := ShortCut(vkDelete, []);
  AddItem(FMenu.Items, 'Select all', HandlerSelectAll).ShortCut := ShortCut(Ord('A'), [ssCtrl]);
  AddItem(FMenu.Items, '-', nil);

  LGroup := AddItem(FMenu.Items, 'Group by', nil);
  AddItem(LGroup, 'Nothing', HandlerGroupBy, -1);
  for I := Low(GroupFields) to High(GroupFields) do
    AddItem(LGroup, TrackFieldNames[GroupFields[I]], HandlerGroupBy, Ord(GroupFields[I]));

  AddItem(FMenu.Items, '-', nil);
  AddItem(FMenu.Items, 'Import...', HandlerImport);
  AddItem(FMenu.Items, 'Export...', HandlerExport);
  AddItem(FMenu.Items, '-', nil);
  AddItem(FMenu.Items, Format('Generate %d tracks', [GeneratedCount]), HandlerGenerate);
  AddItem(FMenu.Items, 'Clear the library', HandlerClear);
end;

procedure TMediaPage.BuildToolbar;
var
  LBar: TACLPanel;
begin
  LBar := TACLPanel.Create(Self);
  LBar.Parent := Host;
  LBar.Align := alTop;
  LBar.Height := Scale(34);
  LBar.Borders := [];

  FSearch := TACLSearchEdit.Create(Self);
  FSearch.Width := Scale(220);
  FSearch.Parent := LBar;
  FSearch.Align := alLeft;
  FSearch.AlignWithMargins := True;
  FSearch.TextHint := 'Search title, artist, album or genre';
  FSearch.ChangeDelay := 300;
  FSearch.OnChange := HandlerSearch;

  AddButton(LBar, 'Import...', HandlerImport);
  AddButton(LBar, 'Export...', HandlerExport);

  FCount := TACLLabel.Create(Self);
  FCount.Parent := LBar;
  FCount.Align := alClient;
  FCount.AlignWithMargins := True;
end;

procedure TMediaPage.Generate;
begin
  RunTask(Format('Generating %d tracks...', [GeneratedCount]),
    procedure
    var
      LAdded: Integer;
    begin
      LAdded := FStore.Generate(GeneratedCount, ReportProgress,
        function: Boolean
        begin
          Result := FCanceled;
        end);
      FTaskResult := Format('%d tracks generated.', [LAdded]);
    end);
end;

procedure TMediaPage.Populate;
var
  LField: TTrackField;
  LFilter: string;
  LNode: TACLTreeListNode;
  LTrack: TTrack;
begin
  LFilter := AnsiUpperCase(Trim(FSearch.Text));
  FList.BeginUpdate;
  try
    FList.Clear;
    FList.RootNode.EnsureChildrenCapacity(FTracks.Count);
    for LTrack in FTracks do
    begin
      if LTrack.Matches(LFilter) then
      begin
        LNode := FList.RootNode.AddChild;
        LNode.Data := LTrack;
        for LField := Low(TTrackField) to High(TTrackField) do
          LNode.AddValue(LTrack.GetText(LField));
      end;
    end;
  finally
    FList.EndUpdate;
  end;
  UpdateCount;
end;

procedure TMediaPage.Reload;
begin
  FStore.Load(FTracks);
  Populate;
end;

procedure TMediaPage.ReportProgress(APosition, ATotal: Integer);
var
  LProc: TProc;
begin
  // Called from the worker thread.
  LProc :=
    procedure
    begin
      if FBusy then
        FProgress.Progress(APosition, ATotal);
    end;
  TACLMainThread.RunPostponed(LProc, Self);
end;

procedure TMediaPage.RunTask(const ATitle: string; const AProc: TProc);
var
  LProc: TProc;
  LTask: TACLTaskProc;
begin
  if FBusy or FClosing then
    Exit;
  LProc := AProc;
  FBusy := True;
  FCanceled := False;
  FTaskError := '';
  FTaskResult := '';
  Log(ATitle);
  FProgress.ProgressMessage := ATitle;
  FProgress.StartProgress(True);
  LTask :=
    procedure (CheckCanceled: TACLTaskCancelCallback)
    begin
      try
        LProc();
      except
        on E: Exception do
          FTaskError := E.Message;
      end;
    end;
  FTask := TaskDispatcher.Run(LTask, TaskFinished, tmcmSync);
end;

procedure TMediaPage.TaskFinished;
begin
  FBusy := False;
  if FClosing then
    Exit;
  FProgress.StopProgress;
  if FTaskError <> '' then
    Log('Failed: ' + FTaskError)
  else if FCanceled then
    Log('Canceled.')
  else
    Log(FTaskResult);
  Reload;
end;

procedure TMediaPage.UpdateCount;
begin
  FCount.Caption := Format('%d of %d tracks', [FList.RootNode.ChildrenCount, FTracks.Count]);
end;

procedure TMediaPage.HandlerCanDelete(Sender: TObject; var AAllow: Boolean);
var
  LIds: TArray<Int64>;
  LTrack: TTrack;
  I: Integer;
begin
  // The list removes the selected nodes itself; this removes their tracks.
  SetLength(LIds, FList.SelectedCount);
  for I := 0 to FList.SelectedCount - 1 do
    LIds[I] := TTrack(FList.Selected[I].Data).Id;
  FStore.Delete(LIds);
  for I := 0 to FList.SelectedCount - 1 do
  begin
    LTrack := FList.Selected[I].Data;
    FList.Selected[I].Data := nil;
    FTracks.Remove(LTrack);
  end;
  Log(Format('%d tracks deleted.', [Length(LIds)]));
  TACLMainThread.RunPostponed(UpdateCount, Self);
  AAllow := True;
end;

procedure TMediaPage.HandlerCancel(Sender: TObject);
begin
  FCanceled := True;
end;

procedure TMediaPage.HandlerClear(Sender: TObject);
begin
  if FBusy then
    Exit;
  FStore.Clear;
  Log('Library cleared.');
  Reload;
end;

procedure TMediaPage.HandlerDelete(Sender: TObject);
begin
  FList.DeleteSelected;
end;

procedure TMediaPage.HandlerDrawGroup(Sender: TObject; ACanvas: TCanvas;
  const R: TRect; AGroup: TACLTreeListGroup; var AHandled: Boolean);
var
  LSize: TSize;
  LTop: Integer;
begin
  // The group's name in the header font, then the number of tracks in another color.
  LSize := acTextSize(ACanvas, AGroup.Caption);
  LTop := R.Top + (R.Height - LSize.cy) div 2;
  acTextOut(ACanvas, R.Left, LTop, AGroup.Caption);
  ACanvas.Font.Style := [];
  ACanvas.Font.Color := TColor($FF9B3C);
  acTextOut(ACanvas, R.Left + LSize.cx + Scale(12), LTop,
    Format('%d tracks', [AGroup.Links.Count]));
  AHandled := True;
end;

procedure TMediaPage.HandlerDrop(Sender: TACLDropTarget;
  Shift: TShiftState; P: TPoint; Action: TACLDropAction);
var
  LFiles: TACLStringList;
  LList: TStringList;
  I: Integer;
begin
  if Sender.GetFiles(LFiles) then
  try
    LList := TStringList.Create;
    try
      for I := 0 to LFiles.Count - 1 do
        LList.Add(LFiles[I]);
      AddFiles(LList);
    finally
      LList.Free;
    end;
  finally
    LFiles.Free;
  end;
end;

procedure TMediaPage.HandlerDropOver(Sender: TACLDropTarget; Shift: TShiftState;
  P: TPoint; var Hint: string; var Allow: Boolean; var Action: TACLDropAction);
begin
  Allow := Sender.HasFiles and not FBusy;
  Action := daCopy;
  Hint := 'Add to the library';
end;

procedure TMediaPage.HandlerEdit(Sender: TObject);
begin
  FList.StartEditing;
end;

procedure TMediaPage.HandlerEditing(Sender: TObject;
  AColumnIndex, ARowIndex: Integer; var AValue: string);
var
  LField: TTrackField;
  LTrack: TTrack;
begin
  if FList.FocusedNode = nil then
    Exit;
  LField := TTrackField(AColumnIndex);
  LTrack := FList.FocusedNode.Data;
  if LTrack.SetText(LField, AValue) then
  begin
    FStore.Update(LTrack);
    Log(Format('%s of "%s" set to %s.', [TrackFieldNames[LField], LTrack.Title, LTrack.GetText(LField)]));
  end
  else
    Log(Format('"%s" is not a valid %s.', [AValue, LowerCase(TrackFieldNames[LField])]));
  // An invalid entry falls back to the stored value.
  AValue := LTrack.GetText(LField);
end;

procedure TMediaPage.HandlerExport(Sender: TObject);
var
  LTracks: TList<TTrack>;
  I: Integer;
begin
  FDialog.Title := 'Export the tracks shown';
  FDialog.FileName := 'tracks.csv';
  if FDialog.Execute(True) then
  begin
    LTracks := TList<TTrack>.Create;
    try
      for I := 0 to FList.RootNode.ChildrenCount - 1 do
        LTracks.Add(FList.RootNode.Children[I].Data);
      TTrackFiles.ExportCsv(FDialog.FileName, LTracks);
      Log(Format('%d tracks exported to %s', [LTracks.Count, FDialog.FileName]));
    finally
      LTracks.Free;
    end;
  end;
end;

procedure TMediaPage.HandlerGenerate(Sender: TObject);
begin
  Generate;
end;

procedure TMediaPage.HandlerGroupBy(Sender: TObject);
begin
  if TComponent(Sender).Tag < 0 then
    FList.ResetGrouppingParams
  else
    FList.GroupBy(FList.Columns[TComponent(Sender).Tag], True);
end;

procedure TMediaPage.HandlerImport(Sender: TObject);
var
  LList: TStringList;
begin
  FDialog.Title := 'Import tracks';
  FDialog.FileName := '';
  if FDialog.Execute(False) then
  begin
    LList := TStringList.Create;
    try
      LList.Add(FDialog.FileName);
      AddFiles(LList);
    finally
      LList.Free;
    end;
  end;
end;

procedure TMediaPage.HandlerSearch(Sender: TObject);
begin
  Populate;
end;

procedure TMediaPage.HandlerSelectAll(Sender: TObject);
begin
  FList.SelectAll;
end;

initialization
  TDemoPages.Register(TMediaPage);
end.
