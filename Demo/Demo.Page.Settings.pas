unit Demo.Page.Settings;

interface

uses
  {System.}Classes,
  {System.}SysUtils,
  System.UITypes,
  {Vcl.}Controls,
  {Vcl.}Forms,
  ACL.Threading,
  ACL.UI.Application,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.Buttons,
  ACL.UI.Controls.Category,
  ACL.UI.Controls.ColorPalette,
  ACL.UI.Controls.GroupBox,
  ACL.UI.Controls.Labels,
  ACL.UI.Controls.Panel,
  ACL.UI.Controls.ScrollBox,
  ACL.UI.Controls.Slider,
  ACL.UI.Resources,
  ACL.Utils.Common,
  Demo.Pages;

type

  { TSettingsPage }

  // Options kept in ACLDemo.ini, next to the executable.
  TSettingsPage = class(TDemoPage)
  strict private
    FAccent: TACLResourceColor;
    FAccentPalette: TACLColorPalette;
    FRestore: TACLGroupBox;
    FRestoreLayout: TACLCheckBox;
    FRestoreWindow: TACLCheckBox;
    FScale: TACLSlider;
    FThemes: array[TACLBoolean] of TACLRadioButton;
    FUpdating: Boolean;

    function AddButton(AParent: TWinControl; const ACaption: string; AOnClick: TNotifyEvent): TACLButton;
    procedure ApplyScale;
    procedure BuildAppearance(AParent: TWinControl);
    procedure BuildLayout(AParent: TWinControl);
    procedure BuildRestore(AParent: TWinControl);
    procedure BuildSkin(AParent: TWinControl);
    procedure SyncAppearance;
    //# Handlers
    procedure HandlerAccent(Sender: TObject);
    procedure HandlerLayoutLoad(Sender: TObject);
    procedure HandlerLayoutReset(Sender: TObject);
    procedure HandlerLayoutSave(Sender: TObject);
    procedure HandlerOptions(Sender: TObject);
    procedure HandlerScale(Sender: TObject);
    procedure HandlerTheme(Sender: TObject);
  protected
    procedure AppChanged(AChanges: TACLApplicationChanges); override;
    procedure Build; override;
  public
    destructor Destroy; override;
    class function Title: string; override;
  end;

const
  // Keys of ACLDemo.ini, shared with the main form.
  SettingsSection = 'Options';
  SettingsRestore = 'Restore';
  SettingsRestoreLayout = 'RestoreLayout';
  SettingsRestoreWindow = 'RestoreWindow';

implementation

{ TSettingsPage }

destructor TSettingsPage.Destroy;
begin
  TACLMainThread.Unsubscribe(Self);
  inherited;
end;

class function TSettingsPage.Title: string;
begin
  Result := 'Settings';
end;

function TSettingsPage.AddButton(AParent: TWinControl;
  const ACaption: string; AOnClick: TNotifyEvent): TACLButton;
begin
  Result := TACLButton.Create(Self);
  Result.Left := AParent.ControlCount * 10000; // keeps the creation order for alLeft
  Result.Width := Scale(150);
  Result.Parent := AParent;
  Result.Align := alLeft;
  Result.AlignWithMargins := True;
  Result.Caption := ACaption;
  Result.OnClick := AOnClick;
end;

procedure TSettingsPage.AppChanged(AChanges: TACLApplicationChanges);
begin
  SyncAppearance;
end;

procedure TSettingsPage.ApplyScale;
var
  LDpi: Integer;
begin
  LDpi := Round(FScale.Position) * 96 div 100;
  if LDpi <> TACLApplication.GetTargetDPI(GetParentForm(Host)) then
    TACLApplication.TargetDPI := LDpi;
end;

procedure TSettingsPage.Build;
var
  LBox: TACLScrollBox;
begin
  LBox := TACLScrollBox.Create(Self);
  LBox.Parent := Host;
  LBox.Align := alClient;

  BuildAppearance(LBox);
  BuildRestore(LBox);
  BuildLayout(LBox);
  BuildSkin(LBox);
  SyncAppearance;
end;

procedure TSettingsPage.BuildAppearance(AParent: TWinControl);
const
  Captions: array[TACLBoolean] of string = (
    'Follow the system theme', 'Light theme', 'Dark theme');
var
  LCategory: TACLCategory;
  LTheme: TACLBoolean;
begin
  LCategory := TACLCategory.Create(Self);
  LCategory.Caption := 'Appearance';
  LCategory.Height := Scale(150);
  AlignTop(LCategory, AParent);

  for LTheme := Low(TACLBoolean) to High(TACLBoolean) do
  begin
    FThemes[LTheme] := TACLRadioButton.Create(Self);
    FThemes[LTheme].Caption := Captions[LTheme];
    FThemes[LTheme].GroupIndex := 1;
    FThemes[LTheme].Tag := Ord(LTheme);
    FThemes[LTheme].OnClick := HandlerTheme;
    AlignTop(FThemes[LTheme], LCategory);
  end;

  FScale := TACLSlider.Create(Self);
  FScale.Orientation := oHorizontal; // a slider is vertical by default
  FScale.Height := Scale(30);
  FScale.OptionsValue.Min := 100;
  FScale.OptionsValue.Max := 200;
  FScale.OptionsValue.Page := 25;
  FScale.OptionsValue.Paginate := True;
  FScale.OnChange := HandlerScale;
  AddRow(LCategory, 'Interface scale, 100% to 200%', FScale, 260, 36);
end;

procedure TSettingsPage.BuildLayout(AParent: TWinControl);
var
  LBar: TACLPanel;
  LCategory: TACLCategory;
  LPath: TACLLabel;
begin
  LCategory := TACLCategory.Create(Self);
  LCategory.Caption := 'Dock layout';
  LCategory.Height := Scale(120);
  AlignTop(LCategory, AParent);

  LBar := TACLPanel.Create(Self);
  LBar.Height := Scale(34);
  LBar.Borders := [];
  AlignTop(LBar, LCategory);
  AddButton(LBar, 'Save the layout now', HandlerLayoutSave);
  AddButton(LBar, 'Load the saved layout', HandlerLayoutLoad);
  AddButton(LBar, 'Reset to default', HandlerLayoutReset);

  LPath := TACLLabel.Create(Self);
  LPath.Caption := 'Settings folder: ' + ExtractFilePath(DemoShell.Config.FileName);
  LPath.URL := ExtractFilePath(DemoShell.Config.FileName);
  AlignTop(LPath, LCategory);
end;

procedure TSettingsPage.BuildRestore(AParent: TWinControl);
begin
  FRestore := TACLGroupBox.Create(Self);
  FRestore.Caption := 'Restore on start';
  FRestore.Height := Scale(100);
  AlignTop(FRestore, AParent);
  FRestore.CheckBox.Visible := True;
  FRestore.CheckBox.Checked := DemoShell.Config.ReadBool(SettingsSection, SettingsRestore, True);
  FRestore.OnCheckBoxStateChanged := HandlerOptions;

  FRestoreWindow := TACLCheckBox.Create(Self);
  FRestoreWindow.Caption := 'Window position and size';
  FRestoreWindow.Checked := DemoShell.Config.ReadBool(SettingsSection, SettingsRestoreWindow, True);
  FRestoreWindow.OnClick := HandlerOptions;
  AlignTop(FRestoreWindow, FRestore);

  FRestoreLayout := TACLCheckBox.Create(Self);
  FRestoreLayout.Caption := 'Dock layout';
  FRestoreLayout.Checked := DemoShell.Config.ReadBool(SettingsSection, SettingsRestoreLayout, True);
  FRestoreLayout.OnClick := HandlerOptions;
  AlignTop(FRestoreLayout, FRestore);
end;

procedure TSettingsPage.BuildSkin(AParent: TWinControl);
var
  LCategory: TACLCategory;
  LSample: TACLLabel;
  LSkin: TACLResourceCollection;
begin
  LCategory := TACLCategory.Create(Self);
  LCategory.Caption := 'Skin';
  LCategory.Height := Scale(190);
  AlignTop(LCategory, AParent);

  // A collection holds named resources; a control's style picks one by its ID.
  LSkin := TACLResourceCollection.Create(Self);
  FAccent := LSkin.Items.AddColor('Demo.Accent', TColor($CD8B3D));


  LSample := TACLLabel.Create(Self);
  LSample.Caption := 'This label takes its text colour from the resource "Demo.Accent".';
  AlignTop(LSample, LCategory);
  LSample.ResourceCollection := LSkin;
  LSample.Style.ColorText.ID := 'Demo.Accent';

  FAccentPalette := TACLColorPalette.Create(Self);
  AlignTop(FAccentPalette, LCategory);
  FAccentPalette.OnColorChanged := HandlerAccent;
end;

procedure TSettingsPage.SyncAppearance;
var
  LTheme: TACLBoolean;
begin
  if FScale = nil then
    Exit; // still building
  FUpdating := True;
  try
    for LTheme := Low(TACLBoolean) to High(TACLBoolean) do
      FThemes[LTheme].Checked := LTheme = TACLApplication.DarkMode;
    FScale.Position := TACLApplication.GetTargetDPI(GetParentForm(Host)) * 100 div 96;
  finally
    FUpdating := False;
  end;
end;

procedure TSettingsPage.HandlerAccent(Sender: TObject);
begin
  // Every control that uses the resource is repainted.
  FAccent.Value := FAccentPalette.Color;
end;

procedure TSettingsPage.HandlerLayoutLoad(Sender: TObject);
begin
  DemoShell.LayoutLoad;
end;

procedure TSettingsPage.HandlerLayoutReset(Sender: TObject);
begin
  DemoShell.LayoutReset;
end;

procedure TSettingsPage.HandlerLayoutSave(Sender: TObject);
begin
  DemoShell.LayoutSave;
end;

procedure TSettingsPage.HandlerOptions(Sender: TObject);
begin
  if (FRestoreLayout = nil) or FUpdating then
    Exit;
  DemoShell.Config.WriteBool(SettingsSection, SettingsRestore, FRestore.CheckBox.Checked);
  DemoShell.Config.WriteBool(SettingsSection, SettingsRestoreWindow, FRestoreWindow.Checked);
  DemoShell.Config.WriteBool(SettingsSection, SettingsRestoreLayout, FRestoreLayout.Checked);
  Log('Options saved.');
end;

procedure TSettingsPage.HandlerScale(Sender: TObject);
begin
  // Rescaling the form inside the slider's own mouse handler is asking for trouble.
  if not FUpdating then
    TACLMainThread.RunPostponed(ApplyScale, Self);
end;

procedure TSettingsPage.HandlerTheme(Sender: TObject);
begin
  if not FUpdating then
    TACLApplication.DarkMode := TACLBoolean(TComponent(Sender).Tag);
end;

initialization
  TDemoPages.Register(TSettingsPage);
end.
