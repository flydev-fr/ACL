////////////////////////////////////////////////////////////////////////////////
//
//  Project:   Artem's Controls Library aka ACL
//             v7.0
//
//  Purpose:   Small controls around a conversation with an agent:
//             typing indicator, thinking state, model picker, prompt input
//
//  FPC:       Not tested
//
unit ACL.UI.Controls.ChatControls;

{$I ACL.Config.inc}

interface

uses
  Messages,{$IFDEF ACL_FPC_WINDOWS} ACL.Utils.Messages,{$ENDIF}
{$IFDEF FPC}
  LCLIntf,
  LCLType,
{$ELSE}
  {Winapi.}Windows,
{$ENDIF}
  // System
  {System.}Classes,
  {System.}Generics.Collections,
  {System.}Math,
  {System.}SysUtils,
  {System.}Types,
  System.UITypes,
  // Vcl
  {Vcl.}Controls,
  {Vcl.}Graphics,
  {Vcl.}Forms,
  {Vcl.}Menus,
  // ACL
  ACL.Classes,
  ACL.Geometry,
  ACL.Graphics,
  ACL.Graphics.Ex,
  ACL.Timers,
  ACL.UI.Application,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.Buttons,
  ACL.UI.Controls.ChatView,
  ACL.UI.Controls.CompoundControl.SubClass,
  ACL.UI.Controls.Memo,
  ACL.UI.Menus,
  ACL.UI.Resources,
  ACL.Utils.Common,
  ACL.Utils.DPIAware;

type

  { TACLStyleChatControl }

  // As in TACLStyleChatView, a colour the skin does not define is derived from the others.
  TACLStyleChatControl = class(TACLStyleContent)
  protected
    procedure InitializeResources; override;
  public
    function ActualAccent: TAlphaColor;
    function ActualBackground: TAlphaColor;
    function ActualBorder: TAlphaColor;
    function ActualText: TAlphaColor;
    function ActualTextMuted: TAlphaColor;
  published
    property ColorAccent: TACLResourceColor index 6 read GetColor write SetColor stored IsColorStored;
    property ColorTextMuted: TACLResourceColor index 7 read GetColor write SetColor stored IsColorStored;
    property FontText: TACLResourceFont index 0 read GetFont write SetFont stored IsFontStored;
  end;

  { TACLChatAnimatedControl }

  TACLChatAnimatedControl = class(TACLGraphicControl)
  strict private
    FStyle: TACLStyleChatControl;
    FTimer: TACLTimer;

    function GetActive: Boolean;
    procedure HandlerTimer(Sender: TObject);
    procedure SetActive(AValue: Boolean);
    procedure SetStyle(AValue: TACLStyleChatControl);
  protected
    FFont: TFont;
    procedure ResourceChanged; override;
    procedure SetTargetDPI(AValue: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Active: Boolean read GetActive write SetActive default False;
    property ResourceCollection;
    property Style: TACLStyleChatControl read FStyle write SetStyle;
  end;

  { TACLTypingIndicator }

  // Three dots that move while Active; nothing is drawn otherwise.
  TACLTypingIndicator = class(TACLChatAnimatedControl)
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  { TACLThinkingState }

  // A status line: "Reading the parkings..." with a highlight that sweeps over the words
  // while Active. With the animations of the system off the text is plain.
  TACLThinkingState = class(TACLChatAnimatedControl)
  strict private
    FShowDots: Boolean;
    procedure SetShowDots(AValue: Boolean);
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
  protected
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Caption;
    // The typing dots before the text, while Active.
    property ShowDots: Boolean read FShowDots write SetShowDots default True;
  end;

  { TACLModelPickerItem }

  TACLModelPicker = class;

  TACLModelPickerItem = class
  strict private
    FAvailable: Boolean;
    FCaption: string;
    FHint: string;
    FOwner: TACLModelPicker;
    FSubCaption: string;
    FTag: NativeInt;

    procedure SetAvailable(AValue: Boolean);
    procedure SetCaption(const AValue: string);
    procedure SetSubCaption(const AValue: string);
  public
    constructor Create(AOwner: TACLModelPicker);
    // False: the item is listed but cannot be chosen; Hint should say why.
    property Available: Boolean read FAvailable write SetAvailable;
    property Caption: string read FCaption write SetCaption;
    property Hint: string read FHint write FHint;
    // The second, muted part: "Claude Code / claude-work".
    property SubCaption: string read FSubCaption write SetSubCaption;
    property Tag: NativeInt read FTag write FTag;
  end;

  { TACLModelPicker }

  // A compact button showing the current model; a click opens a TACLPopupMenu with the others.
  TACLModelPicker = class(TACLCustomControl)
  strict private
    FAutoWidth: Boolean;
    FFont: TFont;
    FHot: Boolean;
    FItemIndex: Integer;
    FItems: TObjectList<TACLModelPickerItem>;
    FMenu: TACLPopupMenu;
    FStyle: TACLStyleChatControl;

    FOnChange: TNotifyEvent;

    function GetCount: Integer;
    function GetItem(AIndex: Integer): TACLModelPickerItem;
    function GetSelected: TACLModelPickerItem;
    procedure HandlerMenuClick(Sender: TObject);
    procedure SetAutoWidth(AValue: Boolean);
    procedure SetItemIndex(AValue: Integer);
    procedure SetStyle(AValue: TACLStyleChatControl);
    procedure CMMouseEnter(var Message: TMessage); message CM_MOUSEENTER;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
  protected
    procedure ItemChanged;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure Paint; override;
    procedure ResourceChanged; override;
    procedure SetTargetDPI(AValue: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    function AddItem(const ACaption: string; const ASubCaption: string = '';
      const AHint: string = ''): TACLModelPickerItem;
    procedure Clear;
    procedure DropDown;
    function MeasureWidth: Integer;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TACLModelPickerItem read GetItem; default;
    property Selected: TACLModelPickerItem read GetSelected;
  published
    // The control takes the width of the current item.
    property AutoWidth: Boolean read FAutoWidth write SetAutoWidth default True;
    property ItemIndex: Integer read FItemIndex write SetItemIndex default -1;
    property ResourceCollection;
    property Style: TACLStyleChatControl read FStyle write SetStyle;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  { TACLPromptInput }

  TACLPromptSendEvent = procedure (Sender: TObject; const AText: string) of object;

  // The composer: a TACLMemo that grows with its text, a Send button that turns into Stop
  // while Busy, a hint line and a place for one more control (the model picker).
  // Enter sends, Shift+Enter starts a new line. The control sets its own height:
  // align it to the bottom of its parent.
  TACLPromptInput = class(TACLCustomControl)
  public const
    DefaultCaptionSend = 'Send';
    DefaultCaptionStop = 'Stop';
  strict private
    FAccessory: TControl;
    FBusy: Boolean;
    FButton: TACLButton;
    FCaptionSend: string;
    FCaptionStop: string;
    FDisabledReason: string;
    FEnterPressed: Boolean;
    FFont: TFont;
    FHintText: string;
    FInLayout: Boolean;
    FMaxRows: Integer;
    FMemo: TACLMemo;
    FStyle: TACLStyleChatControl;

    FOnChange: TNotifyEvent;
    FOnSend: TACLPromptSendEvent;
    FOnStop: TNotifyEvent;

    function GetText: string;
    procedure HandlerButtonClick(Sender: TObject);
    procedure HandlerMemoCalculated(Sender: TObject);
    procedure HandlerMemoChange(Sender: TObject);
    procedure HandlerMemoKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure HandlerMemoKeyPress(Sender: TObject; var Key: Char);
    function IsCaptionStored(AIndex: Integer): Boolean;
    procedure SetAccessory(AValue: TControl);
    procedure SetBusy(AValue: Boolean);
    procedure SetCaption(AIndex: Integer; const AValue: string);
    procedure SetDisabledReason(const AValue: string);
    procedure SetHintText(const AValue: string);
    procedure SetMaxRows(AValue: Integer);
    procedure SetStyle(AValue: TACLStyleChatControl);
    procedure SetText(const AValue: string);
    procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
  protected
    procedure AlignControls(AControl: TControl; var Rect: TRect); override;
    procedure BoundsChanged; override;
    function GetFooterRect: TRect;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure Paint; override;
    procedure ResourceChanged; override;
    procedure SetTargetDPI(AValue: Integer); override;
    procedure UpdateButton;
    procedure UpdateLayout;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure Clear;
    // Does what the button does: OnStop while Busy, otherwise OnSend with the text, which is then cleared.
    procedure Send;
    procedure SetFocus; override;
    property Button: TACLButton read FButton;
    property Memo: TACLMemo read FMemo;
  published
    // A control shown at the left of the bottom line, such as a TACLModelPicker. Not owned.
    property Accessory: TControl read FAccessory write SetAccessory;
    property Busy: Boolean read FBusy write SetBusy default False;
    property CaptionSend: string index 0 read FCaptionSend write SetCaption stored IsCaptionStored;
    property CaptionStop: string index 1 read FCaptionStop write SetCaption stored IsCaptionStored;
    // Shown in place of HintText while Enabled is False: "Sign in to ask a question".
    property DisabledReason: string read FDisabledReason write SetDisabledReason;
    property Enabled;
    property HintText: string read FHintText write SetHintText;
    property MaxRows: Integer read FMaxRows write SetMaxRows default 5;
    property ResourceCollection;
    property Style: TACLStyleChatControl read FStyle write SetStyle;
    property Text: string read GetText write SetText;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnSend: TACLPromptSendEvent read FOnSend write FOnSend;
    property OnStop: TNotifyEvent read FOnStop write FOnStop;
  end;

implementation

type
  TWinControlAccess = class(TWinControl);

function Pick(AResource: TACLResourceColor; AFallback: TAlphaColor): TAlphaColor;
begin
  Result := AResource.Value;
  if (Result = TAlphaColor.None) or (Result = TAlphaColor.Default) then
    Result := AFallback
  else
    Result.A := MaxByte;
end;

{ TACLStyleChatControl }

procedure TACLStyleChatControl.InitializeResources;
begin
  inherited;
  ColorAccent.InitailizeDefaults('Labels.Colors.TextHyperlink');
  ColorTextMuted.InitailizeDefaults('ChatView.Colors.TextMuted');
  FontText.InitailizeDefaults('ChatView.Fonts.Text');
end;

function TACLStyleChatControl.ActualAccent: TAlphaColor;
begin
  Result := Pick(ColorAccent, TACLApplication.GetActualColor(TAlphaColor($FF1F6FBF), TAlphaColor($FF6CB2F0)));
end;

function TACLStyleChatControl.ActualBackground: TAlphaColor;
begin
  Result := Pick(ColorContent1, TACLApplication.GetActualColor(TAlphaColor($FFFFFFFF), TAlphaColor($FF202020)));
end;

function TACLStyleChatControl.ActualBorder: TAlphaColor;
begin
  Result := acChatBlend(ActualText, ActualBackground, 64);
end;

function TACLStyleChatControl.ActualText: TAlphaColor;
begin
  Result := Pick(ColorText, TACLApplication.GetActualColor(TAlphaColor($FF1E1E1E), TAlphaColor($FFE8E8E8)));
end;

function TACLStyleChatControl.ActualTextMuted: TAlphaColor;
begin
  Result := Pick(ColorTextMuted, acChatBlend(ActualText, ActualBackground, 150));
end;

{ TACLChatAnimatedControl }

constructor TACLChatAnimatedControl.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FFont := TFont.Create;
  FStyle := TACLStyleChatControl.Create(Self);
  FTimer := TACLTimer.CreateEx(HandlerTimer, 40);
  FTimer.Enabled := False;
  FFont.Assign(FStyle.FontText);
end;

destructor TACLChatAnimatedControl.Destroy;
begin
  FreeAndNil(FTimer);
  inherited;
  FreeAndNil(FStyle);
  FreeAndNil(FFont);
end;

function TACLChatAnimatedControl.GetActive: Boolean;
begin
  Result := FTimer.Enabled;
end;

procedure TACLChatAnimatedControl.HandlerTimer(Sender: TObject);
begin
  if Visible and (Parent <> nil) and Parent.Showing then
    Invalidate;
end;

procedure TACLChatAnimatedControl.ResourceChanged;
begin
  if (FTimer <> nil) and not (csDestroying in ComponentState) then
    FFont.Assign(FStyle.FontText);
  inherited;
end;

procedure TACLChatAnimatedControl.SetActive(AValue: Boolean);
begin
  if Active <> AValue then
  begin
    FTimer.Enabled := AValue;
    Invalidate;
  end;
end;

procedure TACLChatAnimatedControl.SetStyle(AValue: TACLStyleChatControl);
begin
  FStyle.Assign(AValue);
end;

procedure TACLChatAnimatedControl.SetTargetDPI(AValue: Integer);
begin
  inherited;
  FStyle.TargetDPI := AValue;
  FFont.Assign(FStyle.FontText);
end;

{ TACLTypingIndicator }

constructor TACLTypingIndicator.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FDefaultSize := TSize.Create(36, 20);
  SetBounds(Left, Top, 36, 20);
end;

procedure TACLTypingIndicator.Paint;
begin
  if not Active then
    Exit;
  ExPainter.BeginPaint(Canvas);
  try
    ExPainter.SetGeometrySmoothing(TACLBoolean.True);
    acChatDrawTypingDots(ExPainter, ClientRect, Style.ActualAccent, Style.ActualBackground,
      FCurrentPPI, acChatTicks, acChatAnimationsEnabled);
  finally
    ExPainter.EndPaint;
  end;
end;

{ TACLThinkingState }

constructor TACLThinkingState.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FShowDots := True;
  FDefaultSize := TSize.Create(200, 22);
  SetBounds(Left, Top, 200, 22);
end;

procedure TACLThinkingState.CMTextChanged(var Message: TMessage);
begin
  inherited;
  Invalidate;
end;

procedure TACLThinkingState.Paint;
var
  LRect: TRect;
begin
  LRect := ClientRect;
  if Active and ShowDots then
  begin
    ExPainter.BeginPaint(Canvas);
    try
      ExPainter.SetGeometrySmoothing(TACLBoolean.True);
      acChatDrawTypingDots(ExPainter, LRect, Style.ActualAccent, Style.ActualBackground,
        FCurrentPPI, acChatTicks, acChatAnimationsEnabled);
    finally
      ExPainter.EndPaint;
    end;
    Inc(LRect.Left, acChatTypingDotsWidth(FCurrentPPI) + dpiApply(8, FCurrentPPI));
  end;
  acChatDrawGlowText(Canvas, Caption, LRect, FFont, Style.ActualTextMuted.ToColor,
    Style.ActualText.ToColor, acChatTicks, Active and acChatAnimationsEnabled);
end;

procedure TACLThinkingState.SetShowDots(AValue: Boolean);
begin
  if FShowDots <> AValue then
  begin
    FShowDots := AValue;
    Invalidate;
  end;
end;

{ TACLModelPickerItem }

constructor TACLModelPickerItem.Create(AOwner: TACLModelPicker);
begin
  FOwner := AOwner;
  FAvailable := True;
end;

procedure TACLModelPickerItem.SetAvailable(AValue: Boolean);
begin
  if FAvailable <> AValue then
  begin
    FAvailable := AValue;
    FOwner.ItemChanged;
  end;
end;

procedure TACLModelPickerItem.SetCaption(const AValue: string);
begin
  if FCaption <> AValue then
  begin
    FCaption := AValue;
    FOwner.ItemChanged;
  end;
end;

procedure TACLModelPickerItem.SetSubCaption(const AValue: string);
begin
  if FSubCaption <> AValue then
  begin
    FSubCaption := AValue;
    FOwner.ItemChanged;
  end;
end;

{ TACLModelPicker }

constructor TACLModelPicker.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [csAcceptsControls];
  FAutoWidth := True;
  FItemIndex := -1;
  FFont := TFont.Create;
  FItems := TObjectList<TACLModelPickerItem>.Create;
  FStyle := TACLStyleChatControl.Create(Self);
  FFont.Assign(FStyle.FontText);
  FDefaultSize := TSize.Create(140, 24);
  SetBounds(Left, Top, 140, 24);
  DoubleBuffered := True;
  FocusOnClick := True;
  TabStop := True;
end;

destructor TACLModelPicker.Destroy;
begin
  inherited;
  FreeAndNil(FItems);
  FreeAndNil(FStyle);
  FreeAndNil(FFont);
end;

function TACLModelPicker.AddItem(const ACaption, ASubCaption, AHint: string): TACLModelPickerItem;
begin
  Result := TACLModelPickerItem.Create(Self);
  FItems.Add(Result);
  Result.Hint := AHint;
  Result.SubCaption := ASubCaption;
  Result.Caption := ACaption;
  if FItemIndex < 0 then
    ItemIndex := 0;
end;

procedure TACLModelPicker.Clear;
begin
  FItems.Clear;
  FItemIndex := -1;
  ItemChanged;
end;

procedure TACLModelPicker.CMMouseEnter(var Message: TMessage);
begin
  inherited;
  FHot := True;
  Invalidate;
end;

procedure TACLModelPicker.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  FHot := False;
  Invalidate;
end;

procedure TACLModelPicker.DropDown;
var
  LItem: TMenuItem;
  LRect: TRect;
  I: Integer;
begin
  if FItems.Count = 0 then
    Exit;
  if FMenu = nil then
    FMenu := TACLPopupMenu.Create(Self);
  FMenu.Items.Clear;
  for I := 0 to FItems.Count - 1 do
  begin
    LItem := FMenu.CreateMenuItem;
    LItem.Caption := FItems[I].Caption;
    if FItems[I].SubCaption <> '' then
      LItem.Caption := LItem.Caption + '  -  ' + FItems[I].SubCaption;
    // What makes an item unavailable is said in the menu itself: a hint may never show.
    if not FItems[I].Available and (FItems[I].Hint <> '') then
      LItem.Caption := LItem.Caption + '  (' + FItems[I].Hint + ')';
    LItem.Hint := FItems[I].Hint;
    LItem.Enabled := FItems[I].Available;
    LItem.RadioItem := True;
    LItem.Checked := I = FItemIndex;
    LItem.Tag := I;
    LItem.OnClick := HandlerMenuClick;
    FMenu.Items.Add(LItem);
  end;
  LRect.TopLeft := ClientToScreen(Point(0, 0));
  LRect.BottomRight := ClientToScreen(Point(Width, Height));
  FMenu.PopupUnderControl(LRect);
end;

function TACLModelPicker.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TACLModelPicker.GetItem(AIndex: Integer): TACLModelPickerItem;
begin
  Result := FItems[AIndex];
end;

function TACLModelPicker.GetSelected: TACLModelPickerItem;
begin
  if InRange(FItemIndex, 0, FItems.Count - 1) then
    Result := FItems[FItemIndex]
  else
    Result := nil;
end;

procedure TACLModelPicker.HandlerMenuClick(Sender: TObject);
begin
  ItemIndex := TComponent(Sender).Tag;
end;

procedure TACLModelPicker.ItemChanged;
begin
  if csDestroying in ComponentState then
    Exit;
  if AutoWidth then
    Width := MeasureWidth;
  if Selected <> nil then
    Hint := Selected.Hint;
  Invalidate;
end;

procedure TACLModelPicker.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited;
  if (Key = VK_SPACE) or (Key = VK_RETURN) or (Key = VK_DOWN) or (Key = VK_F4) then
  begin
    Key := 0;
    DropDown;
  end;
end;

function TACLModelPicker.MeasureWidth: Integer;
begin
  Result := dpiApply(8 + 8 + 16, FCurrentPPI);
  if Selected <> nil then
  begin
    Inc(Result, acTextSize(FFont, Selected.Caption).cx);
    if Selected.SubCaption <> '' then
      Inc(Result, acTextSize(FFont, ' / ' + Selected.SubCaption).cx);
  end;
end;

procedure TACLModelPicker.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if Button = mbLeft then
    DropDown;
end;

procedure TACLModelPicker.Paint;
var
  LBackground: TAlphaColor;
  LCenter: TPoint;
  LPath: TACL2DRenderPath;
  LPen: Single;
  LRect: TRect;
  LSize: Integer;
  LWidth: Integer;
begin
  LBackground := FStyle.ActualBackground;
  acFillRect(Canvas, ClientRect, LBackground.ToColor);
  LRect := ClientRect;
  LPen := 1.6 * FCurrentPPI / acDefaultDPI;

  ExPainter.BeginPaint(Canvas);
  try
    ExPainter.SetGeometrySmoothing(TACLBoolean.True);
    LPath := ExPainter.CreatePath;
    try
      LPath.AddRoundRect(Rect(LRect.Left, LRect.Top, LRect.Right - 1, LRect.Bottom - 1),
        dpiApply(4, FCurrentPPI), dpiApply(4, FCurrentPPI));
      if FHot then
        ExPainter.FillPath(LPath, acChatBlend(FStyle.ActualText, LBackground, 28));
      if Focused then
        ExPainter.DrawPath(LPath, FStyle.ActualAccent)
      else
        ExPainter.DrawPath(LPath, FStyle.ActualBorder);
    finally
      LPath.Free;
    end;
    // The arrow at the right.
    LSize := dpiApply(3, FCurrentPPI);
    LCenter := Point(LRect.Right - dpiApply(12, FCurrentPPI), LRect.CenterPoint.Y);
    ExPainter.Line(LCenter.X - LSize, LCenter.Y - LSize div 2, LCenter.X, LCenter.Y + LSize - LSize div 2,
      FStyle.ActualTextMuted, LPen);
    ExPainter.Line(LCenter.X + LSize, LCenter.Y - LSize div 2, LCenter.X, LCenter.Y + LSize - LSize div 2,
      FStyle.ActualTextMuted, LPen);
  finally
    ExPainter.EndPaint;
  end;

  if Selected = nil then
    Exit;
  LRect.Left := LRect.Left + dpiApply(8, FCurrentPPI);
  LRect.Right := LRect.Right - dpiApply(22, FCurrentPPI);
  Canvas.SetScaledFont(FFont);
  Canvas.Brush.Style := bsClear;
  if Selected.Available then
    Canvas.Font.Color := FStyle.ActualText.ToColor
  else
    Canvas.Font.Color := FStyle.ActualTextMuted.ToColor;
  acTextDraw(Canvas, Selected.Caption, LRect, taLeftJustify, taVerticalCenter, True);
  if Selected.SubCaption <> '' then
  begin
    LWidth := acTextSize(Canvas, Selected.Caption).cx;
    LRect.Left := LRect.Left + LWidth;
    if LRect.Width > 0 then
    begin
      Canvas.Font.Color := FStyle.ActualTextMuted.ToColor;
      acTextDraw(Canvas, ' / ' + Selected.SubCaption, LRect, taLeftJustify, taVerticalCenter, True);
    end;
  end;
end;

procedure TACLModelPicker.ResourceChanged;
begin
  if (FItems <> nil) and (FStyle <> nil) and not (csDestroying in ComponentState) then
  begin
    FFont.Assign(FStyle.FontText);
    ItemChanged;
  end;
  inherited;
end;

procedure TACLModelPicker.SetAutoWidth(AValue: Boolean);
begin
  if FAutoWidth <> AValue then
  begin
    FAutoWidth := AValue;
    ItemChanged;
  end;
end;

procedure TACLModelPicker.SetItemIndex(AValue: Integer);
begin
  AValue := EnsureRange(AValue, -1, FItems.Count - 1);
  if FItemIndex <> AValue then
  begin
    FItemIndex := AValue;
    ItemChanged;
    if Assigned(OnChange) then
      OnChange(Self);
  end;
end;

procedure TACLModelPicker.SetStyle(AValue: TACLStyleChatControl);
begin
  FStyle.Assign(AValue);
end;

procedure TACLModelPicker.SetTargetDPI(AValue: Integer);
begin
  inherited;
  FStyle.TargetDPI := AValue;
  FFont.Assign(FStyle.FontText);
  ItemChanged;
end;

{ TACLPromptInput }

constructor TACLPromptInput.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FCaptionSend := DefaultCaptionSend;
  FCaptionStop := DefaultCaptionStop;
  FMaxRows := 5;
  FFont := TFont.Create;
  FStyle := TACLStyleChatControl.Create(Self);
  FFont.Assign(FStyle.FontText);
  FDefaultSize := TSize.Create(320, 72);
  SetBounds(Left, Top, 320, 72);

  FMemo := TACLMemo.Create(Self);
  FMemo.Parent := Self;
  FMemo.Borders := False;
  // The memo shows the background of this control, whatever the skin gives to editors.
  FMemo.Transparent := True;
  FMemo.WordWrap := True;
  FMemo.OnCalculated := HandlerMemoCalculated;
  FMemo.OnChange := HandlerMemoChange;
  TWinControlAccess(FMemo).OnKeyDown := HandlerMemoKeyDown;
  TWinControlAccess(FMemo).OnKeyPress := HandlerMemoKeyPress;

  FButton := TACLButton.Create(Self);
  FButton.Parent := Self;
  FButton.OnClick := HandlerButtonClick;
  DoubleBuffered := True;
  UpdateButton;
end;

destructor TACLPromptInput.Destroy;
begin
  inherited;
  FreeAndNil(FStyle);
  FreeAndNil(FFont);
end;

procedure TACLPromptInput.AlignControls(AControl: TControl; var Rect: TRect);
begin
  // The children are placed by UpdateLayout.
  UpdateLayout;
end;

procedure TACLPromptInput.BoundsChanged;
begin
  inherited;
  UpdateLayout;
end;

procedure TACLPromptInput.Clear;
begin
  Text := '';
end;

procedure TACLPromptInput.CMEnabledChanged(var Message: TMessage);
begin
  inherited;
  FMemo.Enabled := Enabled;
  UpdateButton;
  Invalidate;
end;

function TACLPromptInput.GetFooterRect: TRect;
var
  LPad: Integer;
begin
  LPad := dpiApply(6, FCurrentPPI);
  Result := ClientRect;
  Result.Inflate(-LPad, -LPad);
  Result.Top := Result.Bottom - dpiApply(26, FCurrentPPI);
end;

function TACLPromptInput.GetText: string;
begin
  Result := FMemo.Text;
end;

procedure TACLPromptInput.HandlerButtonClick(Sender: TObject);
begin
  Send;
end;

procedure TACLPromptInput.HandlerMemoCalculated(Sender: TObject);
begin
  UpdateLayout;
end;

procedure TACLPromptInput.HandlerMemoChange(Sender: TObject);
begin
  UpdateButton;
  if Assigned(OnChange) then
    OnChange(Self);
end;

procedure TACLPromptInput.HandlerMemoKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
begin
  FEnterPressed := (Key = VK_RETURN) and (Shift * [ssShift, ssCtrl, ssAlt] = []);
  if FEnterPressed then
  begin
    Key := 0;
    Send;
  end;
end;

procedure TACLPromptInput.HandlerMemoKeyPress(Sender: TObject; var Key: Char);
begin
  // The memo inserts the line break when it gets the character, not the key.
  if ((Key = #13) or (Key = #10)) and FEnterPressed then
    Key := #0;
end;

function TACLPromptInput.IsCaptionStored(AIndex: Integer): Boolean;
begin
  if AIndex = 0 then
    Result := FCaptionSend <> DefaultCaptionSend
  else
    Result := FCaptionStop <> DefaultCaptionStop;
end;

// A click anywhere in the frame, the hint line included, gives the keyboard to the editor.
procedure TACLPromptInput.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if (Button = mbLeft) and Enabled then
    SetFocus;
end;

procedure TACLPromptInput.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FAccessory) then
    FAccessory := nil;
end;

procedure TACLPromptInput.Paint;
var
  LPath: TACL2DRenderPath;
  LRect: TRect;
  LText: string;
begin
  acFillRect(Canvas, ClientRect, FStyle.ActualBackground.ToColor);
  ExPainter.BeginPaint(Canvas);
  try
    ExPainter.SetGeometrySmoothing(TACLBoolean.True);
    LPath := ExPainter.CreatePath;
    try
      LPath.AddRoundRect(Rect(0, 0, Width - 1, Height - 1),
        dpiApply(6, FCurrentPPI), dpiApply(6, FCurrentPPI));
      if FMemo.Focused then
        ExPainter.DrawPath(LPath, FStyle.ActualAccent)
      else
        ExPainter.DrawPath(LPath, FStyle.ActualBorder);
    finally
      LPath.Free;
    end;
  finally
    ExPainter.EndPaint;
  end;

  if Enabled then
    LText := FHintText
  else
    LText := FDisabledReason;
  if LText = '' then
    Exit;
  LRect := GetFooterRect;
  LRect.Right := FButton.Left - dpiApply(8, FCurrentPPI);
  if (FAccessory <> nil) and FAccessory.Visible then
    LRect.Left := FAccessory.BoundsRect.Right + dpiApply(8, FCurrentPPI)
  else
    LRect.Left := LRect.Left + dpiApply(4, FCurrentPPI);
  if LRect.Width > dpiApply(24, FCurrentPPI) then
  begin
    Canvas.SetScaledFont(FFont);
    Canvas.Font.Height := MulDiv(Canvas.Font.Height, 9, 10);
    Canvas.Font.Color := FStyle.ActualTextMuted.ToColor;
    Canvas.Brush.Style := bsClear;
    acTextDraw(Canvas, LText, LRect, taLeftJustify, taVerticalCenter, True);
  end;
end;

procedure TACLPromptInput.ResourceChanged;
begin
  if (FMemo <> nil) and not (csDestroying in ComponentState) then
  begin
    FFont.Assign(FStyle.FontText);
    UpdateLayout;
  end;
  inherited;
end;

procedure TACLPromptInput.Send;
var
  LText: string;
begin
  if Busy then
  begin
    if Assigned(OnStop) then
      OnStop(Self);
  end
  else
    if Enabled and (Trim(Text) <> '') then
    begin
      LText := Trim(Text);
      Clear;
      if Assigned(OnSend) then
        OnSend(Self, LText);
    end;
end;

procedure TACLPromptInput.SetAccessory(AValue: TControl);
begin
  if FAccessory <> AValue then
  begin
    if FAccessory <> nil then
      FAccessory.RemoveFreeNotification(Self);
    FAccessory := AValue;
    if FAccessory <> nil then
    begin
      FAccessory.FreeNotification(Self);
      FAccessory.Parent := Self;
    end;
    UpdateLayout;
    Invalidate;
  end;
end;

procedure TACLPromptInput.SetBusy(AValue: Boolean);
begin
  if FBusy <> AValue then
  begin
    FBusy := AValue;
    UpdateButton;
  end;
end;

procedure TACLPromptInput.SetCaption(AIndex: Integer; const AValue: string);
begin
  if AIndex = 0 then
    FCaptionSend := AValue
  else
    FCaptionStop := AValue;
  UpdateButton;
end;

procedure TACLPromptInput.SetDisabledReason(const AValue: string);
begin
  if FDisabledReason <> AValue then
  begin
    FDisabledReason := AValue;
    Invalidate;
  end;
end;

procedure TACLPromptInput.SetFocus;
begin
  if FMemo.CanFocus then
    FMemo.SetFocus
  else
    inherited;
end;

procedure TACLPromptInput.SetHintText(const AValue: string);
begin
  if FHintText <> AValue then
  begin
    FHintText := AValue;
    Invalidate;
  end;
end;

procedure TACLPromptInput.SetMaxRows(AValue: Integer);
begin
  AValue := Max(AValue, 1);
  if FMaxRows <> AValue then
  begin
    FMaxRows := AValue;
    UpdateLayout;
  end;
end;

procedure TACLPromptInput.SetStyle(AValue: TACLStyleChatControl);
begin
  FStyle.Assign(AValue);
end;

procedure TACLPromptInput.SetTargetDPI(AValue: Integer);
begin
  inherited;
  FStyle.TargetDPI := AValue;
  FFont.Assign(FStyle.FontText);
  UpdateLayout;
end;

procedure TACLPromptInput.SetText(const AValue: string);
begin
  FMemo.Text := AValue;
end;

procedure TACLPromptInput.UpdateButton;
begin
  if FBusy then
    FButton.Caption := FCaptionStop
  else
    FButton.Caption := FCaptionSend;
  // While the agent works the button must stay usable: it stops the agent.
  FButton.Enabled := Enabled or FBusy;
  Invalidate;
end;

procedure TACLPromptInput.UpdateLayout;
var
  LContent: Integer;
  LFooter: TRect;
  LHeight: Integer;
  LMemoHeight: Integer;
  LPad: Integer;
  LRow: Integer;
begin
  if FInLayout or (FMemo = nil) or (FButton = nil) or (csDestroying in ComponentState) then
    Exit;
  FInLayout := True;
  try
    LPad := dpiApply(6, FCurrentPPI);
    LRow := acFontHeight(FMemo.Font);
    // The memo is as tall as its text, between one row and MaxRows; beyond that it scrolls.
    LContent := TACLCompoundControlScrollContainerViewInfo(FMemo.SubClass.ViewInfo).ContentSize.cy;
    LMemoHeight := EnsureRange(LContent, LRow, FMaxRows * LRow) + dpiApply(6, FCurrentPPI);
    LHeight := LMemoHeight + dpiApply(26, FCurrentPPI) + 3 * LPad;
    if Height <> LHeight then
      Height := LHeight;

    LFooter := GetFooterRect;
    FMemo.SetBounds(LPad, LPad, Width - 2 * LPad, LMemoHeight);
    FButton.SetBounds(LFooter.Right - dpiApply(76, FCurrentPPI), LFooter.Top, dpiApply(76, FCurrentPPI), LFooter.Height);
    if FAccessory <> nil then
      FAccessory.SetBounds(LFooter.Left, LFooter.Top + (LFooter.Height - FAccessory.Height) div 2,
        FAccessory.Width, FAccessory.Height);
  finally
    FInLayout := False;
  end;
end;

end.
