unit Demo.Main;

interface

uses
  {System.}Classes,
  {System.}SysUtils,
  {System.}Types,
  {Vcl.}Controls,
  {Vcl.}Forms,
  {Vcl.}Menus,
  ACL.FileFormats.INI,
  ACL.FileFormats.XML,
  ACL.Threading,
  ACL.UI.Application,
  ACL.UI.Controls.Docking,
  ACL.UI.Controls.Memo,
  ACL.UI.Controls.ObjectInspector,
  ACL.UI.Controls.ShellTreeView,
  ACL.UI.Controls.TabControl,
  ACL.UI.Forms,
  ACL.UI.Menus,
  ACL.Utils.Common,
  ACL.Utils.DPIAware,
  Demo.Page.Settings,
  Demo.Pages;

type

  { TMainForm }

  TMainForm = class(TACLForm, IDemoShell)
  strict private
    FConfig: TACLIniFile;
    FController: TACLApplicationController;
    FDefaultLayout: TACLXMLDocument;
    FExplorer: TACLDockPanel;
    FFolders: TACLShellTreeView;
    FInspector: TACLDockPanel;
    FLog: TACLMemo;
    FMenu: TACLPopupMenu;
    FMenuBar: TACLMainMenu;
    FOutput: TACLDockPanel;
    FPages: TACLPageControl;
    FProperties: TACLObjectInspector;
    FSite: TACLDockSite;

    function AddItem(AParent: TMenuItem; const ACaption: string;
      AOnClick: TNotifyEvent; AOnShow: TNotifyEvent = nil; ATag: NativeInt = 0): TACLMenuItem;
    function AddPanel(AParent: TACLDockGroup; const AName, ACaption: string;
      AAlign: TAlign; ASize: Integer): TACLDockPanel;
    procedure BuildDocking;
    procedure BuildMenu;
    procedure ConfigRestore;
    procedure ConfigSave;
    //# Handlers
    procedure HandlerExit(Sender: TObject);
    procedure HandlerPanelClick(Sender: TObject);
    procedure HandlerPanelShow(Sender: TObject);
    procedure HandlerResetLayout(Sender: TObject);
    procedure HandlerScaleClick(Sender: TObject);
    procedure HandlerScaleShow(Sender: TObject);
    procedure HandlerThemeClick(Sender: TObject);
    procedure HandlerThemeShow(Sender: TObject);
  protected
    procedure ApplicationSettingsChanged(AChanges: TACLApplicationChanges); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    // IDemoShell
    function Config: TACLIniFile;
    procedure Inspect(AObject: TComponent);
    function LayoutFileName: string;
    procedure LayoutLoad;
    procedure LayoutReset;
    procedure LayoutSave;
    procedure Log(const AText: string);
  end;

var
  MainForm: TMainForm;

implementation

const
  ThemeNames: array[TACLBoolean] of string = ('system', 'light', 'dark');
  ThemeCaptions: array[TACLBoolean] of string = ('&System', '&Light', '&Dark');

type
  TDockControlAccess = class(TACLDockControl);

{ TMainForm }

constructor TMainForm.Create(AOwner: TComponent);
begin
  // The saved theme and scale must be known before the form is created.
  FConfig := TACLIniFile.Create(ChangeFileExt(ParamStr(0), '.ini'));
  TACLApplication.ConfigLoad(FConfig, 'Application');

  // The UI is built in code: there is no DFM to load.
  CreateNew(AOwner);
  Caption := 'ACL Demo';
  Position := poScreenCenter;
  ClientWidth := dpiApply(1100, PixelsPerInch);
  ClientHeight := dpiApply(720, PixelsPerInch);

  FController := TACLApplicationController.Create(Self);
  BuildMenu;
  BuildDocking;
  DemoShell := Self;
  TDemoPages.Populate(FPages);

  FDefaultLayout := TACLXMLDocument.Create;
  FSite.LayoutSave(FDefaultLayout);
  Log('Ready. Drag a panel caption to dock, float or pin it.');
  // Bounds set here would be scaled once more when the form is shown.
  TACLMainThread.RunPostponed(ConfigRestore, Self);
end;

destructor TMainForm.Destroy;
begin
  TACLMainThread.Unsubscribe(Self);
  ConfigSave;
  DemoShell := nil;
  TDemoPages.Clear;
  FLog := nil;
  inherited;
  FreeAndNil(FDefaultLayout);
  FreeAndNil(FConfig);
end;

function TMainForm.AddItem(AParent: TMenuItem; const ACaption: string;
  AOnClick, AOnShow: TNotifyEvent; ATag: NativeInt): TACLMenuItem;
begin
  Result := FMenu.CreateMenuItem as TACLMenuItem;
  Result.Caption := ACaption;
  Result.OnClick := AOnClick;
  Result.OnShow := AOnShow;
  Result.Tag := ATag;
  AParent.Add(Result);
end;

function TMainForm.AddPanel(AParent: TACLDockGroup; const AName, ACaption: string;
  AAlign: TAlign; ASize: Integer): TACLDockPanel;
begin
  Result := TACLDockPanel.Create(Self);
  Result.Name := AName;
  Result.Caption := ACaption;
  // CustomWidth and CustomHeight only resize a panel that is already docked and aligned.
  TDockControlAccess(Result).FCustomSize := TSize.Create(
    dpiApply(ASize, PixelsPerInch), dpiApply(ASize, PixelsPerInch));
  Result.Align := AAlign;
  Result.Parent := AParent;
end;

procedure TMainForm.ApplicationSettingsChanged(AChanges: TACLApplicationChanges);
begin
  inherited;
  if acDarkMode in AChanges then
    Log('Theme: ' + ThemeNames[TACLBoolean(Ord(TACLApplication.IsDarkMode) + 1)]);
  if acScalingMode in AChanges then
    Log(Format('Scale: %d dpi', [TACLApplication.GetTargetDPI(Self)]));
  TDemoPages.AppChanged(AChanges);
end;

procedure TMainForm.BuildDocking;
var
  LTop: TACLDockGroup;
  LWorkspace: TACLDockPanel;
begin
  FSite := TACLDockSite.Create(Self);
  FSite.Name := 'dsMain';
  FSite.Parent := Self;
  FSite.Align := alClient;
  FSite.Layout := TACLDockGroupLayout.Vertical;

  LTop := TACLDockGroup.Create(Self);
  LTop.Name := 'dgTop';
  LTop.Layout := TACLDockGroupLayout.Horizontal;
  LTop.Align := alClient;
  LTop.Parent := FSite;

  FExplorer := AddPanel(LTop, 'dpExplorer', 'Explorer', alLeft, 220);
  FFolders := TACLShellTreeView.Create(Self);
  FFolders.Parent := FExplorer;
  FFolders.Align := alClient;

  LWorkspace := AddPanel(LTop, 'dpWorkspace', 'Workspace', alClient, 400);
  LWorkspace.ShowCaption := False;
  FPages := TACLPageControl.Create(Self);
  FPages.Parent := LWorkspace;
  FPages.Align := alClient;

  FInspector := AddPanel(LTop, 'dpInspector', 'Inspector', alRight, 260);
  FProperties := TACLObjectInspector.Create(Self);
  FProperties.Parent := FInspector;
  FProperties.Align := alClient;

  FOutput := AddPanel(FSite, 'dpOutput', 'Output', alBottom, 150);
  FLog := TACLMemo.Create(Self);
  FLog.Parent := FOutput;
  FLog.Align := alClient;
  FLog.ReadOnly := True;
end;

procedure TMainForm.BuildMenu;
const
  Scales: array[0..4] of Integer = (0, 96, 120, 144, 192);
var
  LGroup: TMenuItem;
  LTheme: TACLBoolean;
  I: Integer;
begin
  FMenu := TACLPopupMenu.Create(Self);

  LGroup := AddItem(FMenu.Items, '&File', nil);
  AddItem(LGroup, 'E&xit', HandlerExit);

  // The panels do not exist yet: the tag is the panel's index, see HandlerPanelClick.
  LGroup := AddItem(FMenu.Items, '&View', nil);
  AddItem(LGroup, '&Explorer', HandlerPanelClick, HandlerPanelShow, 0);
  AddItem(LGroup, '&Inspector', HandlerPanelClick, HandlerPanelShow, 1);
  AddItem(LGroup, '&Output', HandlerPanelClick, HandlerPanelShow, 2);
  AddItem(LGroup, '-', nil);
  AddItem(LGroup, '&Reset layout', HandlerResetLayout);

  LGroup := AddItem(FMenu.Items, '&Theme', nil);
  for LTheme := Low(TACLBoolean) to High(TACLBoolean) do
  begin
    AddItem(LGroup, ThemeCaptions[LTheme], HandlerThemeClick, HandlerThemeShow, Ord(LTheme)).RadioItem := True;
  end;

  LGroup := AddItem(FMenu.Items, '&Scale', nil);
  for I := Low(Scales) to High(Scales) do
  begin
    if Scales[I] = 0 then
      AddItem(LGroup, '&Automatic', HandlerScaleClick, HandlerScaleShow, 0).RadioItem := True
    else
      AddItem(LGroup, Format('%d%%', [Scales[I] * 100 div 96]),
        HandlerScaleClick, HandlerScaleShow, Scales[I]).RadioItem := True;
  end;

  FMenuBar := TACLMainMenu.Create(Self);
  FMenuBar.Parent := Self;
  FMenuBar.Menu := FMenu;
end;

function TMainForm.Config: TACLIniFile;
begin
  Result := FConfig;
end;

procedure TMainForm.ConfigRestore;
begin
  if not FConfig.ReadBool(SettingsSection, SettingsRestore, True) then
    Exit;
  if FConfig.ReadBool(SettingsSection, SettingsRestoreWindow, True) and
    FConfig.ExistsKey('Window', 'Bounds') then
  begin
    Position := poDesigned;
    BoundsRect := FConfig.ReadRect('Window', 'Bounds');
  end;
  if FConfig.ReadBool(SettingsSection, SettingsRestoreLayout, True) then
    LayoutLoad;
end;

procedure TMainForm.ConfigSave;
begin
  TACLApplication.ConfigSave(FConfig, 'Application');
  if WindowState = wsNormal then
    FConfig.WriteRect('Window', 'Bounds', BoundsRect);
  if FConfig.ReadBool(SettingsSection, SettingsRestore, True) and
    FConfig.ReadBool(SettingsSection, SettingsRestoreLayout, True) then
    FSite.LayoutSave(LayoutFileName);
  FConfig.UpdateFile;
end;

procedure TMainForm.Inspect(AObject: TComponent);
begin
  if FProperties.InspectedObject <> AObject then
  begin
    FProperties.InspectedObject := AObject;
    FInspector.Caption := 'Inspector: ' + AObject.ClassName;
  end;
end;

function TMainForm.LayoutFileName: string;
begin
  Result := ChangeFileExt(ParamStr(0), '.layout.xml');
end;

procedure TMainForm.LayoutLoad;
begin
  if FileExists(LayoutFileName) then
  begin
    FSite.LayoutLoad(LayoutFileName);
    Log('Layout loaded.');
  end
  else
    Log('No saved layout yet.');
end;

procedure TMainForm.LayoutReset;
begin
  FSite.LayoutLoad(FDefaultLayout);
  Log('Layout reset.');
end;

procedure TMainForm.LayoutSave;
begin
  FSite.LayoutSave(LayoutFileName);
  Log('Layout saved to ' + LayoutFileName);
end;

procedure TMainForm.Log(const AText: string);
begin
  if FLog <> nil then
    FLog.Lines.Add(FormatDateTime('hh:nn:ss', Now) + '  ' + AText);
end;

procedure TMainForm.HandlerExit(Sender: TObject);
begin
  Close;
end;

procedure TMainForm.HandlerPanelClick(Sender: TObject);
var
  LPanel: TACLDockPanel;
begin
  case TComponent(Sender).Tag of
    0: LPanel := FExplorer;
    1: LPanel := FInspector;
  else
    LPanel := FOutput;
  end;
  LPanel.Visible := not LPanel.Visible;
end;

procedure TMainForm.HandlerPanelShow(Sender: TObject);
begin
  case TComponent(Sender).Tag of
    0: TMenuItem(Sender).Checked := FExplorer.Visible;
    1: TMenuItem(Sender).Checked := FInspector.Visible;
  else
    TMenuItem(Sender).Checked := FOutput.Visible;
  end;
end;

procedure TMainForm.HandlerResetLayout(Sender: TObject);
begin
  LayoutReset;
end;

procedure TMainForm.HandlerScaleClick(Sender: TObject);
begin
  FController.TargetDPI := TComponent(Sender).Tag;
end;

procedure TMainForm.HandlerScaleShow(Sender: TObject);
begin
  TMenuItem(Sender).Checked := FController.TargetDPI = TComponent(Sender).Tag;
end;

procedure TMainForm.HandlerThemeClick(Sender: TObject);
begin
  FController.DarkMode := TACLBoolean(TComponent(Sender).Tag);
end;

procedure TMainForm.HandlerThemeShow(Sender: TObject);
begin
  TMenuItem(Sender).Checked := Ord(FController.DarkMode) = TComponent(Sender).Tag;
end;

end.
