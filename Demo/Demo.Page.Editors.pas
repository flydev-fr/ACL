unit Demo.Page.Editors;

interface

uses
  {System.}Classes,
  {System.}SysUtils,
  System.UITypes,
  {System.}Variants,
  {Vcl.}Controls,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.Buttons,
  ACL.UI.Controls.Calendar,
  ACL.UI.Controls.CheckComboBox,
  ACL.UI.Controls.ColorPalette,
  ACL.UI.Controls.ColorPicker,
  ACL.UI.Controls.ComboBox,
  ACL.UI.Controls.DateTimeEdit,
  ACL.UI.Controls.DropDown,
  ACL.UI.Controls.GroupBox,
  ACL.UI.Controls.ImageComboBox,
  ACL.UI.Controls.Labels,
  ACL.UI.Controls.Memo,
  ACL.UI.Controls.ScrollBox,
  ACL.UI.Controls.Slider,
  ACL.UI.Controls.SpinEdit,
  ACL.UI.Controls.TextEdit,
  ACL.UI.Controls.TimeEdit,
  ACL.UI.Dialogs.ColorPicker,
  ACL.Utils.Common,
  Demo.Pages;

type

  { TEditorsPage }

  // A "track properties" form that uses every editor and picker once.
  TEditorsPage = class(TDemoPage)
  strict private
    FAdded: TACLDateTimeEdit;
    FArtist: TACLComboBox;
    FCalendar: TACLCalendar;
    FColor: TACLColorButton;
    FDuration: TACLTimeEdit;
    FGain: TACLSpinEdit;
    FGenre: TACLComboBox;
    FKey: TACLEdit;
    FLanguage: TACLImageComboBox;
    FNotes: TACLMemo;
    FPalette: TACLColorPalette;
    FPicker: TACLColorPicker;
    FRating: TACLSlider;
    FRelease: TACLDropDown;
    FReleaseCalendar: TACLCalendar;
    FSummary: TACLFormattedLabel;
    FTags: TACLCheckComboBox;
    FTitle: TACLEdit;
    FTitleCheck: TACLValidationLabel;
    FYear: TACLSpinEdit;

    procedure BuildPickers(AParent: TWinControl);
    procedure BuildTrack(AParent: TWinControl);
    function NewGroup(AParent: TWinControl; const ACaption: string; AHeight: Integer): TACLGroupBox;
    procedure Watch(AControl: TWinControl);
    //# Handlers
    procedure HandlerChange(Sender: TObject);
    procedure HandlerEnter(Sender: TObject);
    procedure HandlerPaletteChanged(Sender: TObject);
    procedure HandlerPickerChanged(Sender: TObject);
    procedure HandlerReleaseSelect(Sender: TObject);
    procedure UpdateSummary;
  protected
    procedure Build; override;
  public
    class function Title: string; override;
  end;

implementation

type
  TWinControlAccess = class(TWinControl);

{ TEditorsPage }

class function TEditorsPage.Title: string;
begin
  Result := 'Editors';
end;

procedure TEditorsPage.Build;
var
  LBox: TACLScrollBox;
begin
  FSummary := TACLFormattedLabel.Create(Self);
  FSummary.Parent := Host;
  FSummary.Align := alBottom;
  FSummary.AlignWithMargins := True;

  LBox := TACLScrollBox.Create(Self);
  LBox.Parent := Host;
  LBox.Align := alClient;

  BuildTrack(NewGroup(LBox, 'Track', 590));
  BuildPickers(NewGroup(LBox, 'Pickers', 560));
  UpdateSummary;
end;

procedure TEditorsPage.BuildPickers(AParent: TWinControl);
begin
  FPalette := TACLColorPalette.Create(Self);
  AlignTop(FPalette, AParent);
  FPalette.OnColorChanged := HandlerPaletteChanged;
  Watch(FPalette);

  FPicker := TACLColorPicker.Create(Self);
  AlignTop(FPicker, AParent);
  FPicker.OnColorChanged := HandlerPickerChanged;
  Watch(FPicker);

  FCalendar := TACLCalendar.Create(Self);
  AlignTop(FCalendar, AParent);
  FCalendar.Height := Scale(190);
  FCalendar.Value := Date;
  Watch(FCalendar);
end;

procedure TEditorsPage.BuildTrack(AParent: TWinControl);
const
  Artists: array[0..3] of string = ('Belye Nochi', 'Nevsky Prospekt', 'Baikal Sound', 'Ladoga');
  Genres: array[0..4] of string = ('Ambient', 'Electronic', 'Folk', 'Jazz', 'Pop');
  Languages: array[0..3] of string = ('English', 'French', 'German', 'Instrumental');
  Tags: array[0..3] of string = ('Live', 'Remastered', 'Favourite', 'Explicit');
var
  S: string;
begin
  FTitle := TACLEdit.Create(Self);
  FTitle.Text := 'Silver River';
  FTitle.TextHint := 'Required';
  FTitle.OnChange := HandlerChange;
  AddRow(AParent, 'Title', FTitle);
  Watch(FTitle);

  FTitleCheck := TACLValidationLabel.Create(Self);
  AlignTop(FTitleCheck, AParent);

  FArtist := TACLComboBox.Create(Self);
  FArtist.Mode := cbmEdit;
  for S in Artists do
    FArtist.Items.Add(S);
  FArtist.Text := Artists[0];
  FArtist.OnChange := HandlerChange;
  AddRow(AParent, 'Artist (editable list)', FArtist);
  Watch(FArtist);

  FGenre := TACLComboBox.Create(Self);
  FGenre.Mode := cbmList;
  for S in Genres do
    FGenre.Items.Add(S);
  FGenre.ItemIndex := 0;
  FGenre.OnChange := HandlerChange;
  AddRow(AParent, 'Genre (fixed list)', FGenre);
  Watch(FGenre);

  FTags := TACLCheckComboBox.Create(Self);
  for S in Tags do
    FTags.Items.Add(S, S = Tags[1]);
  FTags.OnChange := HandlerChange;
  AddRow(AParent, 'Tags', FTags);
  Watch(FTags);

  FLanguage := TACLImageComboBox.Create(Self);
  for S in Languages do
    FLanguage.Items.Add(S, -1);
  FLanguage.ItemIndex := 0;
  FLanguage.OnChange := HandlerChange;
  AddRow(AParent, 'Language', FLanguage);
  Watch(FLanguage);

  FYear := TACLSpinEdit.Create(Self);
  FYear.OptionsValue.MinValue := 1900;
  FYear.OptionsValue.MaxValue := 2100;
  FYear.Value := 2024;
  FYear.OnChange := HandlerChange;
  AddRow(AParent, 'Year', FYear, 100);
  Watch(FYear);

  FGain := TACLSpinEdit.Create(Self);
  FGain.OptionsValue.ValueType := evtFloat;
  FGain.OptionsValue.MinValue := -12.0;
  FGain.OptionsValue.MaxValue := 12.0;
  FGain.OptionsValue.IncCount := 0.5;
  FGain.Value := -1.5;
  FGain.OnChange := HandlerChange;
  AddRow(AParent, 'Gain (dB)', FGain, 100);
  Watch(FGain);

  FDuration := TACLTimeEdit.Create(Self);
  FDuration.Time := EncodeTime(0, 3, 45, 0);
  AddRow(AParent, 'Duration', FDuration, 100);
  Watch(FDuration);

  FAdded := TACLDateTimeEdit.Create(Self);
  FAdded.Mode := dtmDateAndTime;
  FAdded.Value := Now;
  AddRow(AParent, 'Added on', FAdded);
  Watch(FAdded);

  FReleaseCalendar := TACLCalendar.Create(Self);
  FReleaseCalendar.Visible := False;
  FReleaseCalendar.Parent := AParent;
  FReleaseCalendar.SetBounds(0, 0, Scale(240), Scale(190));
  FReleaseCalendar.Value := EncodeDate(2024, 3, 15);
  FReleaseCalendar.OnSelect := HandlerReleaseSelect;
  FRelease := TACLDropDown.Create(Self);
  FRelease.Control := FReleaseCalendar;
  AddRow(AParent, 'Release (drop-down calendar)', FRelease);
  Watch(FRelease);

  FRating := TACLSlider.Create(Self);
  FRating.Orientation := oHorizontal; // a slider is vertical by default
  FRating.Height := Scale(30);
  FRating.OptionsValue.Min := 0;
  FRating.OptionsValue.Max := 5;
  FRating.OptionsValue.Page := 1;
  FRating.OptionsValue.Paginate := True;
  FRating.Position := 4;
  FRating.OnChange := HandlerChange;
  AddRow(AParent, 'Rating', FRating, 220, 36);
  Watch(FRating);

  FKey := TACLEdit.Create(Self);
  FKey.PasswordChar := True;
  FKey.Text := 'not-a-real-key';
  AddRow(AParent, 'Lyrics service key', FKey);
  Watch(FKey);

  FColor := TACLColorButton.Create(Self);
  FColor.Color := TAlphaColor($FF3D8BCD);
  AddRow(AParent, 'Label colour', FColor, 100);
  Watch(FColor);

  FNotes := TACLMemo.Create(Self);
  AlignTop(FNotes, AParent);
  FNotes.Height := Scale(70);
  FNotes.Lines.Add('Notes. A path such as https://www.aimp.ru is clickable.');
  Watch(FNotes);
end;

function TEditorsPage.NewGroup(AParent: TWinControl;
  const ACaption: string; AHeight: Integer): TACLGroupBox;
begin
  Result := TACLGroupBox.Create(Self);
  Result.Caption := ACaption;
  Result.Height := Scale(AHeight);
  AlignTop(Result, AParent);
end;

procedure TEditorsPage.Watch(AControl: TWinControl);
begin
  // OnEnter is not published by the ACL controls.
  TWinControlAccess(AControl).OnEnter := HandlerEnter;
end;

procedure TEditorsPage.HandlerChange(Sender: TObject);
begin
  UpdateSummary;
end;

procedure TEditorsPage.HandlerEnter(Sender: TObject);
begin
  if DemoShell <> nil then
    DemoShell.Inspect(TComponent(Sender));
end;

procedure TEditorsPage.HandlerPaletteChanged(Sender: TObject);
begin
  FPicker.Color := FPalette.Color;
  FColor.Color := FPalette.Color;
end;

procedure TEditorsPage.HandlerPickerChanged(Sender: TObject);
begin
  FColor.Color := FPicker.Color;
end;

procedure TEditorsPage.HandlerReleaseSelect(Sender: TObject);
begin
  FRelease.DroppedDown := False;
  UpdateSummary;
end;

procedure TEditorsPage.UpdateSummary;
var
  LTitle: string;
begin
  if (FRating = nil) or (FSummary = nil) then
    Exit; // still building
  FRelease.Caption := DateToStr(FReleaseCalendar.Value);

  LTitle := Trim(FTitle.Text);
  if LTitle = '' then
    FTitleCheck.SetCaption('The title is required.', vliError)
  else if Length(LTitle) > 30 then
    FTitleCheck.SetCaption('Long titles are cut in narrow columns.', vliWarning)
  else
    FTitleCheck.SetCaption('The title looks good.', vliSuccess);

  FSummary.Caption := Format(
    '[b]%s[/b] by [b]%s[/b], %s, %s, released %s, rating %d of 5, tags: %s',
    [LTitle, FArtist.Text, FGenre.Text, VarToStr(FYear.Value),
     FRelease.Caption, Round(FRating.Position), FTags.Text]);
end;

initialization
  TDemoPages.Register(TEditorsPage);
end.
