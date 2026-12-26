program acltest;

{$mode delphi}{$H+}

uses
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces,
  Classes,
  SysUtils,
  Types,
  Forms,
  Controls,
  Graphics,
  ACL.UI.Application,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.Buttons,
  ACL.UI.Controls.ComboBox,
  ACL.UI.Controls.Labels,
  ACL.UI.Controls.Panel,
  ACL.UI.Controls.ProgressBar,
  ACL.UI.Controls.Slider,
  ACL.UI.Controls.TextEdit,
  ACL.UI.Controls.TreeList,
  ACL.UI.Controls.TreeList.Types,
  ACL.UI.DropSource,
  ACL.UI.DropTarget,
  ACL.Classes.StringList,
  ACL.UI.Forms,
  ACL.UI.Menus,
  ACL.Utils.Common,
  ACL.Utils.FileSystem,
  ACL.Utils.DPIAware;

type
  TControlAccess = class(TControl);

function TestDpi: Integer; forward;

type
  TTestUI = class(TComponent)
  private
    FButton: TACLButton;
    FCheckBox: TACLCheckBox;
    FClicks: Integer;
    FCombo: TACLComboBox;
    FController: TACLApplicationController;
    FEdit: TACLEdit;
    FHost: TCustomForm;
    FLabel: TACLLabel;
    FMenu: TACLPopupMenu;
    FPanel: TACLPanel;
    FProgress: TACLProgressBar;
    FRadio1: TACLRadioButton;
    FRadio2: TACLRadioButton;
    FSlider: TACLSlider;
    FStatus: TACLLabel;
    FTree: TACLTreeList;
    FDropTarget: TACLDropTarget;
    procedure ButtonClick(Sender: TObject);
    procedure DragData(Sender: TObject; ASource: TACLDropSource);
    procedure DragFinish(Sender: TObject; Canceled: Boolean; const ShiftState: TShiftState);
    procedure DropDone(Sender: TACLDropTarget; Shift: TShiftState; P: TPoint; Action: TACLDropAction);
    procedure DropOver(Sender: TACLDropTarget; Shift: TShiftState; P: TPoint;
      var Hint: string; var Allow: Boolean; var Action: TACLDropAction);
    procedure ComboChange(Sender: TObject);
    procedure MenuClick(Sender: TObject);
    function S(AValue: Integer): Integer;
  public
    constructor CreateUI(AHost: TCustomForm);
  end;

  TPlainForm = class(TForm)
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TStyledForm = class(TACLForm)
  public
    constructor Create(AOwner: TComponent); override;
  end;

var
  MainForm: TCustomForm;

constructor TTestUI.CreateUI(AHost: TCustomForm);
var
  I: Integer;
  LItem: TACLMenuItem;
  LNode: TACLTreeListNode;
begin
  inherited Create(AHost);
  FHost := AHost;

  FController := TACLApplicationController.Create(Self);
  if GetEnvironmentVariable('ACLTEST_DARK') = '1' then
    FController.DarkMode := TACLBoolean.True
  else
    FController.DarkMode := TACLBoolean.False;
  FController.TargetDPI := TestDpi;

  FPanel := TACLPanel.Create(Self);
  FPanel.Parent := AHost;
  FPanel.Align := alClient;

  FLabel := TACLLabel.Create(Self);
  FLabel.Parent := FPanel;
  FLabel.SetBounds(S(12), S(12), S(260), S(20));
  FLabel.Caption := 'ACL on the GTK4 widgetset';

  FButton := TACLButton.Create(Self);
  FButton.Parent := FPanel;
  FButton.SetBounds(S(12), S(40), S(120), S(28));
  FButton.Caption := 'Click me';
  FButton.OnClick := ButtonClick;

  FCheckBox := TACLCheckBox.Create(Self);
  FCheckBox.Parent := FPanel;
  FCheckBox.SetBounds(S(150), S(44), S(140), S(20));
  FCheckBox.Caption := 'Check box';

  FRadio1 := TACLRadioButton.Create(Self);
  FRadio1.Parent := FPanel;
  FRadio1.SetBounds(S(300), S(44), S(90), S(20));
  FRadio1.Caption := 'Radio A';
  FRadio1.GroupIndex := 1;
  FRadio1.Checked := True;

  FRadio2 := TACLRadioButton.Create(Self);
  FRadio2.Parent := FPanel;
  FRadio2.SetBounds(S(400), S(44), S(90), S(20));
  FRadio2.Caption := 'Radio B';
  FRadio2.GroupIndex := 1;

  FProgress := TACLProgressBar.Create(Self);
  FProgress.Parent := FPanel;
  FProgress.SetBounds(S(12), S(80), S(280), S(18));
  FProgress.Max := 100;
  FProgress.Progress := 40;

  FSlider := TACLSlider.Create(Self);
  FSlider.Parent := FPanel;
  FSlider.Orientation := oHorizontal;
  FSlider.SetBounds(S(300), S(74), S(190), S(30));
  FSlider.OptionsValue.Min := 0;
  FSlider.OptionsValue.Max := 100;
  FSlider.Position := 30;

  FEdit := TACLEdit.Create(Self);
  FEdit.Parent := FPanel;
  FEdit.SetBounds(S(12), S(112), S(220), S(24));
  FEdit.TextHint := 'Type here';

  FCombo := TACLComboBox.Create(Self);
  FCombo.Parent := FPanel;
  FCombo.SetBounds(S(244), S(112), S(140), S(24));
  FCombo.Mode := cbmList;
  for I := 1 to 6 do
    FCombo.Items.Add('Item ' + IntToStr(I));
  FCombo.ItemIndex := 0;
  FCombo.OnChange := ComboChange;

  FStatus := TACLLabel.Create(Self);
  FStatus.Parent := FPanel;
  FStatus.SetBounds(S(396), S(114), S(200), S(20));
  FStatus.Caption := 'ready';

  FTree := TACLTreeList.Create(Self);
  FTree.Parent := FPanel;
  FTree.SetBounds(S(12), S(148), S(580), S(230));
  FTree.Columns.Add('Name').Width := S(220);
  FTree.Columns.Add('Kind').Width := S(160);
  FTree.Columns.Add('Size').Width := S(120);
  FTree.BeginUpdate;
  try
    for I := 1 to 20 do
    begin
      LNode := FTree.RootNode.AddChild;
      LNode.Caption := Format('Row %.2d', [I]);
      LNode.Values[1] := 'Kind ' + Chr(Ord('A') + I mod 5);
      LNode.Values[2] := IntToStr(I * 1024) + ' B';
    end;
  finally
    FTree.EndUpdate;
  end;
  if GetEnvironmentVariable('ACLTEST_STAT') <> '' then
    with TACLFileStat.Create(GetEnvironmentVariable('ACLTEST_STAT')) do
      WriteLn(StdErr, 'acltest stat created=', FormatDateTime('yyyy-mm-dd hh:nn:ss', CreationTime),
        ' written=', FormatDateTime('yyyy-mm-dd hh:nn:ss', LastWriteTime), ' size=', Size);
  if GetEnvironmentVariable('ACLTEST_DRAG') <> '' then
  begin
    FTree.OptionsBehavior.DropSource := True;
    FTree.OnDropSourceData := DragData;
    FTree.OnDropSourceFinish := DragFinish;
    FDropTarget := TACLDropTarget.Create(Self);
    FDropTarget.Target := FTree;
    FDropTarget.OnOver := DropOver;
    FDropTarget.OnDrop := DropDone;
  end;

  FMenu := TACLPopupMenu.Create(Self);
  for I := 1 to 4 do
  begin
    LItem := FMenu.CreateMenuItem as TACLMenuItem;
    LItem.Caption := 'Menu item ' + IntToStr(I);
    LItem.Tag := I;
    LItem.OnClick := MenuClick;
    FMenu.Items.Add(LItem);
  end;
  TControlAccess(FPanel).PopupMenu := FMenu;
  TControlAccess(FLabel).PopupMenu := FMenu;
end;

procedure TTestUI.ButtonClick(Sender: TObject);
begin
  Inc(FClicks);
  FButton.Caption := 'Clicked ' + IntToStr(FClicks);
  FProgress.Progress := (Round(FProgress.Progress) + 15) mod 101;
  if GetEnvironmentVariable('ACLTEST_ICON') <> '' then
    FHost.Icon.LoadFromFile(GetEnvironmentVariable('ACLTEST_ICON'));
end;

procedure TTestUI.DragData(Sender: TObject; ASource: TACLDropSource);
var
  LFiles: TACLStringList;
begin
  LFiles := TACLStringList.Create;
  try
    LFiles.Text := StringReplace(GetEnvironmentVariable('ACLTEST_DRAG'), '|', LineEnding, [rfReplaceAll]);
    ASource.DataProviders.Add(TACLDragDropDataProviderFiles.Create(TACLDropSourceDataFiles.Create(LFiles)));
  finally
    LFiles.Free;
  end;
  ASource.DataProviders.Add(TACLDragDropDataProviderText.Create('text from acltest'));
end;

procedure TTestUI.DragFinish(Sender: TObject; Canceled: Boolean; const ShiftState: TShiftState);
begin
  WriteLn(StdErr, 'acltest drag finished canceled=', Canceled);
end;

procedure TTestUI.DropDone(Sender: TACLDropTarget; Shift: TShiftState; P: TPoint; Action: TACLDropAction);
var
  LFiles: TACLStringList;
  LText: string;
begin
  if Sender.GetFiles(LFiles) then
  try
    WriteLn(StdErr, 'acltest drop files=', LFiles.Count, ' first=', LFiles[0]);
    FStatus.Caption := 'dropped files: ' + IntToStr(LFiles.Count);
  finally
    LFiles.Free;
  end
  else if Sender.GetText(LText) then
  begin
    WriteLn(StdErr, 'acltest drop text=', LText);
    FStatus.Caption := 'dropped text: ' + LText;
  end;
end;

procedure TTestUI.DropOver(Sender: TACLDropTarget; Shift: TShiftState; P: TPoint;
  var Hint: string; var Allow: Boolean; var Action: TACLDropAction);
begin
  Allow := Sender.HasFiles or Sender.HasText;
  Hint := 'Drop here';
end;

procedure TTestUI.ComboChange(Sender: TObject);
begin
  FStatus.Caption := 'combo: ' + FCombo.Text;
end;

procedure TTestUI.MenuClick(Sender: TObject);
begin
  FStatus.Caption := 'menu: ' + IntToStr(TComponent(Sender).Tag);
end;

function TTestUI.S(AValue: Integer): Integer;
begin
  Result := dpiApply(AValue, acGetCurrentDpi(FHost));
end;

function TestDpi: Integer;
begin
  Result := StrToIntDef(GetEnvironmentVariable('ACLTEST_DPI'), {$IFDEF MSWINDOWS}0{$ELSE}96{$ENDIF});
end;

constructor TPlainForm.Create(AOwner: TComponent);
begin
  CreateNew(AOwner);
  Caption := 'ACL Gtk4 test';
  SetBounds(60, 60, 604, 390);
  TTestUI.CreateUI(Self);
end;

constructor TStyledForm.Create(AOwner: TComponent);
begin
  CreateNew(AOwner);
  Caption := 'ACL Gtk4 test';
  TACLApplication.TargetDPI := TestDpi;
  SetBounds(60, 60, dpiApply(604, PixelsPerInch), dpiApply(390, PixelsPerInch));
  ClientWidth := dpiApply(604, PixelsPerInch);
  ClientHeight := dpiApply(390, PixelsPerInch);
  TTestUI.CreateUI(Self);
end;

begin
  Application.Initialize;
  if GetEnvironmentVariable('ACLTEST_ACLFORM') = '1' then
    Application.CreateForm(TStyledForm, MainForm)
  else
    Application.CreateForm(TPlainForm, MainForm);
  Application.Run;
end.
