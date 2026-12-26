unit Demo.Page.Tools;

{$IF NOT DEFINED(FPC) OR DEFINED(MSWINDOWS)}
  {$DEFINE DEMO_WEB}
{$IFEND}

interface

uses
{$IFDEF FPC}
  LCLIntf,
  LCLType,
{$ELSE}
  {Winapi.}Windows,
{$ENDIF}
  {System.}Classes,
  {System.}Generics.Collections,
  System.IOUtils,
  {System.}Math,
  {System.}SysUtils,
  {System.}Types,
  {System.}Variants,
  {Vcl.}Controls,
  {Vcl.}Forms,
  {Vcl.}Menus,
  {Vcl.}StdCtrls,
  ACL.Expressions,
  ACL.Expressions.Math,
  ACL.Hashes,
  ACL.MUI,
  ACL.SimpleIPC,
  ACL.Threading,
  ACL.Threading.Pool,
  ACL.UndoRedo,
  ACL.Utils.Common,
  ACL.Utils.FileSystem.Watcher,
  ACL.Web,
{$IFDEF DEMO_WEB}
  ACL.Web.Http,
{$ENDIF}
  ACL.UI.Controls.Base,
  ACL.UI.Controls.Buttons,
  ACL.UI.Controls.ComboBox,
  ACL.UI.Controls.HexView,
  ACL.UI.Controls.Labels,
  ACL.UI.Controls.Panel,
  ACL.UI.Controls.ScrollBar,
  ACL.UI.Controls.TabControl,
  ACL.UI.Controls.TextEdit,
  ACL.UI.Insight,
  ACL.UI.Menus,
  ACL.UI.TrayIcon,
  Demo.Pages;

type

  { TToolsPage }

  // The non-visual units of ACL, one section each. The sections share one
  // TACLTabControl: it only draws the tabs, the page shows the matching panel.
  TToolsPage = class(TDemoPage, IACLHistoryListener, IACLLocalizationListener)
  strict private
    FSections: TList<TACLPanel>;
    FTabs: TACLTabControl;
    // Bytes
    FHashes: array[0..3] of TACLLabel;
    FHex: TACLHexView;
    FHexData: TMemoryStream;
    // Calculator
    FExpression: TACLEdit;
    FResult: TACLValidationLabel;
    // Web
    FHttpBody: TMemoryStream;
    FHttpHex: TACLHexView;
    FHttpResponse: string;
    FHttpStatus: TACLLabel;
    FHttpTask: TObjHandle;
    FUrl: TACLEdit;
    // Files
    FWatchCount: Integer;
    FWatchFiles: Integer;
    FWatchFolder: string;
    FWatchStatus: TACLLabel;
    FWatchTask: IACLFileSystemWatcherTask;
    // History
    FHistory: TACLHistoryManager;
    FLevel: Integer;
    FLevelBar: TACLScrollBar;
    FLevelLabel: TACLLabel;
    FRedo: TACLButton;
    FUndo: TACLButton;
    // Shell
    FGreeting: TACLLabel;
    FIpcCommand: Cardinal;
    FLanguage: TACLComboBox;
    FTray: TACLTrayIcon;
    FTrayMenu: TACLPopupMenu;
    FTrayVisible: TACLCheckBox;

    function AddSection(const ACaption: string): TACLPanel;
    function NewBar(AParent: TWinControl): TACLPanel;
    function NewButton(const ACaption: string; AOnClick: TNotifyEvent): TACLButton;
    procedure BuildBytes(AParent: TACLPanel);
    procedure BuildCalculator(AParent: TACLPanel);
    procedure BuildFiles(AParent: TACLPanel);
    procedure BuildHistory(AParent: TACLPanel);
    procedure BuildShell(AParent: TACLPanel);
    procedure BuildWeb(AParent: TACLPanel);
    procedure UpdateHashes;
    procedure UpdateLevel(AValue: Integer);
    // IACLHistoryListener
    procedure Changed;
    // IACLLocalizationListener
    procedure LangChanged;
    //# Handlers
    procedure HandlerBalloon(Sender: TObject);
    procedure HandlerExpression(Sender: TObject);
    procedure HandlerFetch(Sender: TObject);
    procedure HandlerHexSelect(Sender: TObject);
    procedure HandlerIpc(ACmd: Cardinal; const AData: string);
    procedure HandlerIpcSend(Sender: TObject);
    procedure HandlerLanguage(Sender: TObject);
    procedure HandlerLevelScroll(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: Integer);
    procedure HandlerRedo(Sender: TObject);
    procedure HandlerTabChanged(Sender: TObject; AActiveIndex: Integer);
    procedure HandlerTrayClick(Sender: TObject);
    procedure HandlerTrayVisible(Sender: TObject);
    procedure HandlerUndo(Sender: TObject);
    procedure HandlerWatch(ATask: IACLFileSystemWatcherTask);
    procedure HandlerWatchClean(Sender: TObject);
    procedure HandlerWatchWrite(Sender: TObject);
  private
    // Sets the level without recording it: the history commands call this.
    procedure ApplyLevel(AValue: Integer);
  protected
    procedure Build; override;
  public
    destructor Destroy; override;
    class function Title: string; override;
  end;

implementation

const
  HexPreviewSize = 64 * 1024;
  LangSection = 'Demo';

type

  { TLevelCommand }

  // One change of the level, with what it takes to undo it.
  TLevelCommand = class(TACLHistoryCommand)
  strict private
    FNewValue: Integer;
    FOldValue: Integer;
    FPage: TToolsPage;
  protected
    procedure DoIt(AAction: TACLHistoryCommandAction); override;
  public
    constructor Create(APage: TToolsPage; AOldValue, ANewValue: Integer);
  end;

constructor TLevelCommand.Create(APage: TToolsPage; AOldValue, ANewValue: Integer);
begin
  inherited Create;
  FPage := APage;
  FOldValue := AOldValue;
  FNewValue := ANewValue;
  FName := Format('Level %d -> %d', [AOldValue, ANewValue]);
end;

procedure TLevelCommand.DoIt(AAction: TACLHistoryCommandAction);
begin
  if AAction = hcaUndo then
    FPage.ApplyLevel(FOldValue)
  else
    FPage.ApplyLevel(FNewValue);
end;

{ TToolsPage }

destructor TToolsPage.Destroy;
begin
  if FHttpTask <> 0 then
    TaskDispatcher.Cancel(FHttpTask, True);
  if FWatchTask <> nil then
    TACLFileSystemWatcher.Remove(FWatchTask);
  TACLIPCHub.Unregister(HandlerIpc);
  TACLLocalization.ListenerRemove(Self);
  inherited;
  FreeAndNil(FHistory);
  FreeAndNil(FHexData);
  FreeAndNil(FHttpBody);
  FreeAndNil(FSections);
  if (FWatchFolder <> '') and TDirectory.Exists(FWatchFolder) then
    TDirectory.Delete(FWatchFolder, True);
end;

class function TToolsPage.Title: string;
begin
  Result := 'Tools';
end;

function TToolsPage.AddSection(const ACaption: string): TACLPanel;
begin
  FTabs.Tabs.Add(ACaption);
  Result := TACLPanel.Create(Self);
  Result.Borders := [];
  Result.Visible := FSections.Count = 0;
  Result.Parent := FTabs;
  Result.Align := alClient;
  FSections.Add(Result);
end;

procedure TToolsPage.Build;
begin
  FSections := TList<TACLPanel>.Create;
  FTabs := TACLTabControl.Create(Self);
  FTabs.Parent := Host;
  FTabs.Align := alClient;

  BuildBytes(AddSection('Bytes'));
  BuildCalculator(AddSection('Calculator'));
{$IFDEF DEMO_WEB}
  BuildWeb(AddSection('Web'));
{$ENDIF}
  BuildFiles(AddSection('Files'));
  BuildHistory(AddSection('History'));
  BuildShell(AddSection('Shell'));

  FTabs.ActiveIndex := 0;
  FTabs.OnTabChanged := HandlerTabChanged;
end;

procedure TToolsPage.BuildBytes(AParent: TACLPanel);
var
  LFile: TFileStream;
  I: Integer;
begin
  // The first bytes of this program.
  FHexData := TMemoryStream.Create;
  LFile := TFileStream.Create(ParamStr(0), fmOpenRead or fmShareDenyNone);
  try
    FHexData.CopyFrom(LFile, Min(LFile.Size, HexPreviewSize));
  finally
    LFile.Free;
  end;

  for I := Low(FHashes) to High(FHashes) do
  begin
    FHashes[I] := TACLLabel.Create(Self);
    AlignTop(FHashes[I], AParent);
  end;

  FHex := TACLHexView.Create(Self);
  FHex.Parent := AParent;
  FHex.Align := alClient;
  FHex.Data := FHexData; // the view reads the stream, it does not own it
  FHex.OnSelect := HandlerHexSelect;
  UpdateHashes;
end;

procedure TToolsPage.BuildCalculator(AParent: TACLPanel);
var
  LNote: TACLLabel;
begin
  FExpression := TACLEdit.Create(Self);
  FExpression.Text := '2 + 2 * Power(3, 2)';
  FExpression.OnChange := HandlerExpression;
  AddRow(AParent, 'Expression', FExpression);

  FResult := TACLValidationLabel.Create(Self);
  AlignTop(FResult, AParent);

  LNote := TACLLabel.Create(Self);
  LNote.Caption := 'Operators: + - * / ^ div mod, comparisons, and or xor not.';
  AlignTop(LNote, AParent);
  LNote := TACLLabel.Create(Self);
  LNote.Caption := 'Functions: Abs Cos Exp If Ln Log10 LogN Max Min Power Random Round Sin Trunc.';
  AlignTop(LNote, AParent);
  HandlerExpression(nil);
end;

procedure TToolsPage.BuildFiles(AParent: TACLPanel);
var
  LBar: TACLPanel;
  LButton: TACLButton;
  LNote: TACLLabel;
begin
  FWatchFolder := TPath.Combine(TPath.GetTempPath, 'ACLDemoWatch');
  ForceDirectories(FWatchFolder);

  LNote := TACLLabel.Create(Self);
  LNote.Caption := 'Watching ' + FWatchFolder;
  AlignTop(LNote, AParent);

  LBar := NewBar(AParent);
  LButton := NewButton('Write a file', HandlerWatchWrite);
  LButton.Left := 0;
  LButton.Parent := LBar;
  LButton.Align := alLeft;
  LButton := NewButton('Delete the files', HandlerWatchClean);
  LButton.Left := 10000;
  LButton.Parent := LBar;
  LButton.Align := alLeft;

  FWatchStatus := TACLLabel.Create(Self);
  FWatchStatus.Caption := 'No change seen yet.';
  AlignTop(FWatchStatus, AParent);

  // The event comes back in the main thread.
  FWatchTask := TACLFileSystemWatcher.Add(FWatchFolder, HandlerWatch, False);
end;

procedure TToolsPage.BuildHistory(AParent: TACLPanel);
var
  LBar: TACLPanel;
begin
  FHistory := TACLHistoryManager.Create(100);
  FHistory.Listeners.Add(Self);

  FLevelLabel := TACLLabel.Create(Self);
  AlignTop(FLevelLabel, AParent);

  FLevelBar := TACLScrollBar.Create(Self);
  AlignTop(FLevelBar, AParent); // horizontal by default; the skin sets its thickness
  // The thumb covers one page: the position goes from 0 to Max - Page + 1.
  FLevelBar.SetScrollParams(0, 109, 50, 10);
  FLevelBar.OnScroll := HandlerLevelScroll;
  FLevel := 50;

  LBar := NewBar(AParent);
  FUndo := NewButton('Undo', HandlerUndo);
  FUndo.Left := 0;
  FUndo.Parent := LBar;
  FUndo.Align := alLeft;
  FRedo := NewButton('Redo', HandlerRedo);
  FRedo.Left := 10000;
  FRedo.Parent := LBar;
  FRedo.Align := alLeft;
  Changed;
end;

procedure TToolsPage.BuildShell(AParent: TACLPanel);
var
  LInsight: TACLUIInsightSearchBox;
  LItem: TMenuItem;
begin
  // Finds a control of this window by its caption and shows where it is.
  LInsight := TACLUIInsightSearchBox.Create(Self);
  AddRow(AParent, 'Search this window', LInsight);
  LInsight.Mode := isemEdit; // needs a parent: set it once the box is placed

  FTrayMenu := TACLPopupMenu.Create(Self);
  LItem := FTrayMenu.CreateMenuItem;
  LItem.Caption := 'Show a balloon hint';
  LItem.OnClick := HandlerBalloon;
  FTrayMenu.Items.Add(LItem);

  FTray := TACLTrayIcon.Create(Self);
  FTray.ID := 'ACLDemo';
  FTray.Hint := 'ACL Demo';
  FTray.Enabled := True;
{$IFNDEF FPC}
  FTray.Icon.Handle := LoadIcon(0, IDI_INFORMATION);
{$ENDIF}
  FTray.PopupMenu := FTrayMenu;
  FTray.OnClick := HandlerTrayClick;

  FTrayVisible := TACLCheckBox.Create(Self);
  FTrayVisible.Caption := 'Show an icon in the notification area';
  FTrayVisible.OnClick := HandlerTrayVisible;
  AlignTop(FTrayVisible, AParent);

  AddRow(AParent, 'Notification', NewButton('Balloon hint', HandlerBalloon), 140);

  // Every running copy of the demo joins the same hub.
  TACLIPCHub.Initialize('ACLDemo', []);
  FIpcCommand := TACLIPCHub.RegisterCmd('ACLDemo.Hello');
  TACLIPCHub.Register(HandlerIpc);
  AddRow(AParent, 'Message to every running demo', NewButton('Send', HandlerIpcSend), 140);

  FLanguage := TACLComboBox.Create(Self);
  FLanguage.Mode := cbmList;
  FLanguage.Items.Add('English');
  FLanguage.Items.Add('Fran'#$00E7'ais');
  FLanguage.OnChange := HandlerLanguage;
  AddRow(AParent, 'Language', FLanguage);

  FGreeting := TACLLabel.Create(Self);
  FGreeting.Caption := 'Choose a language.';
  AlignTop(FGreeting, AParent);
  TACLLocalization.ListenerAdd(Self);
end;

procedure TToolsPage.BuildWeb(AParent: TACLPanel);
var
  LBar: TACLPanel;
  LFetch: TACLButton;
begin
  FHttpBody := TMemoryStream.Create;

  LBar := NewBar(AParent);
  LFetch := NewButton('Fetch', HandlerFetch);
  LFetch.Parent := LBar;
  LFetch.Align := alRight;
  FUrl := TACLEdit.Create(Self);
  FUrl.Text := 'https://example.com/';
  FUrl.Parent := LBar;
  FUrl.Align := alClient;
  FUrl.AlignWithMargins := True;

  FHttpStatus := TACLLabel.Create(Self);
  FHttpStatus.Caption := 'The request runs in a worker thread; the answer is shown below.';
  AlignTop(FHttpStatus, AParent);

  FHttpHex := TACLHexView.Create(Self);
  FHttpHex.Parent := AParent;
  FHttpHex.Align := alClient;
end;

function TToolsPage.NewBar(AParent: TWinControl): TACLPanel;
begin
  Result := TACLPanel.Create(Self);
  Result.Height := Scale(34);
  Result.Borders := [];
  AlignTop(Result, AParent);
end;

function TToolsPage.NewButton(const ACaption: string; AOnClick: TNotifyEvent): TACLButton;
begin
  Result := TACLButton.Create(Self);
  Result.Width := Scale(120);
  Result.AlignWithMargins := True;
  Result.Caption := ACaption;
  Result.OnClick := AOnClick;
end;

procedure TToolsPage.ApplyLevel(AValue: Integer);
begin
  FLevel := AValue;
  FLevelBar.Position := AValue;
end;

procedure TToolsPage.Changed;
begin
  if FUndo = nil then
    Exit; // still building
  FUndo.Enabled := FHistory.CanUndo;
  FRedo.Enabled := FHistory.CanRedo;
  UpdateLevel(FLevel);
end;

procedure TToolsPage.LangChanged;
begin
  FGreeting.Caption := LangGet(LangSection, 'Greeting', 'This language has no greeting.');
end;

procedure TToolsPage.UpdateHashes;
var
  LBytes: TBytes;
  LCrc: Int64;
  LScope: string;
begin
  LBytes := FHex.GetSelectedBytes;
  LScope := 'selected';
  // With no selection the view still reports the byte under the caret.
  if FHex.SelLength <= 1 then
  begin
    LScope := 'shown, select some to hash a part';
    SetLength(LBytes, FHexData.Size);
    Move(FHexData.Memory^, LBytes[0], Length(LBytes));
  end;
  // A hash comes back as a Variant: a number for CRC32, hexadecimal text for the others.
  LCrc := TACLHashCRC32.Calculate(LBytes);
  FHashes[0].Caption := Format('%d bytes (%s). CRC32: %.8x',
    [Length(LBytes), LScope, LCrc and $FFFFFFFF]);
  FHashes[1].Caption := 'MD5: ' + VarToStr(TACLHashMD5.Calculate(LBytes));
  FHashes[2].Caption := 'SHA-1: ' + VarToStr(TACLHashSHA1.Calculate(LBytes));
  FHashes[3].Caption := 'SHA-256: ' + VarToStr(TACLHashSHA256.Calculate(LBytes));
end;

procedure TToolsPage.UpdateLevel(AValue: Integer);
begin
  FLevelLabel.Caption := Format('Level %d. Drag the bar, then undo: %d steps back, %d forward.',
    [AValue, FHistory.UndoActionCount, FHistory.RedoActionCount]);
end;

procedure TToolsPage.HandlerBalloon(Sender: TObject);
begin
  if not FTrayVisible.Checked then
    FTrayVisible.Checked := True;
  FTray.IconVisible := True;
  FTray.BalloonHint('ACL Demo', 'Hello from the notification area.', tbiInfo);
end;

procedure TToolsPage.HandlerExpression(Sender: TObject);
var
  LText: string;
begin
  LText := Trim(FExpression.Text);
  if LText = '' then
  begin
    FResult.SetCaption('Type a formula.', vliWarning);
    Exit;
  end;
  try
    FResult.SetCaption('= ' +
      VarToStr(TACLMathExpressionFactory.Instance.Evaluate(LText, nil)), vliSuccess);
  except
    on E: Exception do
      FResult.SetCaption(E.Message, vliError);
  end;
end;

procedure TToolsPage.HandlerFetch(Sender: TObject);
{$IFDEF DEMO_WEB}
var
  LAccept: THttpAcceptProc;
  LComplete: TProc<TACLWebErrorInfo>;
{$ENDIF}
begin
{$IFDEF DEMO_WEB}
  if FHttpTask <> 0 then
    Exit; // one request at a time
  FHttpHex.Data := nil;
  FHttpBody.Clear;
  FHttpResponse := '';
  FHttpStatus.Caption := 'Requesting...';

  LAccept :=
    function (const AResponse: THttpResponse): Boolean
    begin
      FHttpResponse := Format('%d %s, %s',
        [AResponse.StatusCode, AResponse.StatusText, AResponse.ContentType]);
      Result := True;
    end;
  LComplete :=
    procedure (AInfo: TACLWebErrorInfo)
    begin
      FHttpTask := 0;
      if AInfo.Succeeded then
      begin
        FHttpStatus.Caption := Format('%s, %d bytes', [FHttpResponse, FHttpBody.Size]);
        FHttpHex.Data := FHttpBody;
      end
      else
        FHttpStatus.Caption := 'Failed: ' + AInfo.ToString;
      Log('Web: ' + FHttpStatus.Caption);
    end;
  // Both callbacks are asked to run in the main thread.
  FHttpTask := TACLHttp.Get(Trim(FUrl.Text)).
    OnAccept(LAccept, True).
    OnData(FHttpBody).
    OnComplete(LComplete, True).
    Run;
{$ENDIF}
end;

procedure TToolsPage.HandlerHexSelect(Sender: TObject);
begin
  UpdateHashes;
end;

procedure TToolsPage.HandlerIpc(ACmd: Cardinal; const AData: string);
begin
  if ACmd = FIpcCommand then
    Log('IPC: received "' + AData + '"');
end;

procedure TToolsPage.HandlerIpcSend(Sender: TObject);
begin
  // Send reaches this process too.
  TACLIPCHub.Send(FIpcCommand, Format('Hello from process %d',
    [{$IFDEF FPC}GetProcessID{$ELSE}GetCurrentProcessId{$ENDIF}]));
end;

procedure TToolsPage.HandlerLanguage(Sender: TObject);
const
  Files: array[0..1] of string = (
    '[File]'#13#10'Name=English'#13#10'LangId=1033'#13#10 +
    '[Demo]'#13#10'Greeting=Good morning. This line comes from the English file.'#13#10,
    '[File]'#13#10'Name=Fran'#$00E7'ais'#13#10'LangId=1036'#13#10 +
    '[Demo]'#13#10'Greeting=Bonjour. Cette ligne vient du fichier fran'#$00E7'ais.'#13#10);
var
  LBytes: TBytes;
  LStream: TMemoryStream;
begin
  if not InRange(FLanguage.ItemIndex, 0, High(Files)) then
    Exit;
  // A language file is an INI file; here it is built in memory.
  LStream := TMemoryStream.Create;
  try
    LBytes := TEncoding.Unicode.GetPreamble;
    LStream.WriteBuffer(LBytes[0], Length(LBytes));
    LBytes := TEncoding.Unicode.GetBytes(Files[FLanguage.ItemIndex]);
    LStream.WriteBuffer(LBytes[0], Length(LBytes));
    LStream.Position := 0;
    LangFile.LoadFromStream(LStream); // calls LangChanged of every listener
  finally
    LStream.Free;
  end;
end;

procedure TToolsPage.HandlerLevelScroll(Sender: TObject;
  ScrollCode: TScrollCode; var ScrollPos: Integer);
begin
  UpdateLevel(ScrollPos);
  // One history step per gesture, when the mouse or the key is released.
  if (ScrollCode = scEndScroll) and (ScrollPos <> FLevel) then
    FHistory.Run(TLevelCommand.Create(Self, FLevel, ScrollPos));
end;

procedure TToolsPage.HandlerRedo(Sender: TObject);
begin
  FHistory.Redo;
end;

procedure TToolsPage.HandlerTabChanged(Sender: TObject; AActiveIndex: Integer);
var
  I: Integer;
begin
  for I := 0 to FSections.Count - 1 do
    FSections[I].Visible := I = AActiveIndex;
end;

procedure TToolsPage.HandlerTrayClick(Sender: TObject);
begin
  Log('Tray: the icon was clicked.');
end;

procedure TToolsPage.HandlerTrayVisible(Sender: TObject);
begin
  FTray.IconVisible := FTrayVisible.Checked;
end;

procedure TToolsPage.HandlerUndo(Sender: TObject);
begin
  FHistory.Undo;
end;

procedure TToolsPage.HandlerWatch(ATask: IACLFileSystemWatcherTask);
var
  LChanges: TACLFileSystemChanges;
  LText: string;
begin
  LChanges := ATask.GetChanges;
  LText := '';
  if fscContent in LChanges then
    LText := LText + ' content';
  if fscAttributes in LChanges then
    LText := LText + ' attributes';
  if fscSubElements in LChanges then
    LText := LText + ' files';
  Inc(FWatchCount);
  FWatchStatus.Caption := Format('%d notifications, the last one for:%s', [FWatchCount, LText]);
  Log('Files: the watched folder changed:' + LText);
end;

procedure TToolsPage.HandlerWatchClean(Sender: TObject);
var
  LName: string;
begin
  for LName in TDirectory.GetFiles(FWatchFolder) do
    TFile.Delete(LName);
end;

procedure TToolsPage.HandlerWatchWrite(Sender: TObject);
begin
  Inc(FWatchFiles);
  TFile.WriteAllText(TPath.Combine(FWatchFolder, Format('note-%d.txt', [FWatchFiles])),
    DateTimeToStr(Now));
end;

initialization
  TDemoPages.Register(TToolsPage);
end.
