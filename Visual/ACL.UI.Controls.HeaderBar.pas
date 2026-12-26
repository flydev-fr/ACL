////////////////////////////////////////////////////////////////////////////////
//
//  Project:   Artem's Controls Library aka ACL
//             v7.0
//
//  Purpose:   Header Bar - a row of controls at the start, the centre and the end
//             of the window's title bar.
//
//             Bar.Add(Control, Place) puts a control in the bar, in the order of
//             the calls. A control keeps the size the program gave it.
//
//             On GTK 4 with Gtk4FrameMode = gfmHeaderBar the controls sit in the
//             GTK header bar of the form, next to the window buttons, and the bar
//             takes the colour of the form. Elsewhere the bar is a row at the top
//             of its parent, under the caption of the window.
//
//  FPC:       OK
//
unit ACL.UI.Controls.HeaderBar;

{$I ACL.Config.inc}

interface

uses
{$IFDEF FPC}
  LCLIntf,
  LCLType,
{$ELSE}
  {Winapi.}Windows,
{$ENDIF}
  {Winapi.}Messages,{$IFDEF ACL_FPC_WINDOWS} ACL.Utils.Messages,{$ENDIF}
  // System
  {System.}Classes,
  {System.}Math,
  {System.}SysUtils,
  {System.}Types,
  System.UITypes,
  // Vcl
  {Vcl.}Controls,
  {Vcl.}Forms,
  {Vcl.}Graphics,
  // ACL
  ACL.Graphics,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.Labels,
  ACL.Utils.Common,
  ACL.Utils.DPIAware;

type
  TACLHeaderBar = class;
  TACLHeaderBarPlace = (hbpStart, hbpCenter, hbpEnd);

  { TACLBadge }

  TACLBadge = class(TACLLabel)
  strict private
    FColor: TAlphaColor;
    FTextColor: TColor;
    procedure SetColor(AValue: TAlphaColor);
    procedure SetTextColor(AValue: TColor);
  protected
    function GetDefaultTextColor: TColor; override;
    procedure Paint; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property BadgeColor: TAlphaColor read FColor write SetColor;
    property TextColor: TColor read FTextColor write SetTextColor default clWhite;
  end;

  { TACLHeaderBarSlot }

  TACLHeaderBarSlot = class(TACLCustomControl, IACLCompositedBackground)
  strict private
    FApplied: array of Integer;
    FArranging: Boolean;
    FBar: TACLHeaderBar;
    FNatural: array of Integer;
    FNaturalSize: TSize;
    FPlace: TACLHeaderBarPlace;
    FRequested: TSize;
    // IACLCompositedBackground
    function IsBackgroundComposited: Boolean;
  protected
    procedure AlignControls(AControl: TControl; var Rect: TRect); override;
    procedure BoundsChanged; override;
    procedure CreateWnd; override;
    procedure Paint; override;
    procedure SetParent(NewParent: TWinControl); override;
    procedure SetTargetDPI(AValue: Integer); override;
    procedure TryHost;
  public
    constructor CreateSlot(ABar: TACLHeaderBar; APlace: TACLHeaderBarPlace);
    procedure Arrange;
    property NaturalSize: TSize read FNaturalSize;
  end;

  { TACLHeaderBar }

  TACLHeaderBar = class(TACLCustomControl)
  public const
    DefaultSpacing = 6;
  strict private
    FArranging: Boolean;
    FInTitleBar: Boolean;
    FSlots: array[TACLHeaderBarPlace] of TACLHeaderBarSlot;
    FSpacing: Integer;
    function CanUseTitleBar: Boolean;
    procedure SetSpacing(AValue: Integer);
    procedure UpdateMode;
    procedure UpdateTitleBarColors;
    //# Messages
    procedure CMParentColorChanged(var Message: TMessage); message CM_PARENTCOLORCHANGED;
  protected
    procedure BoundsChanged; override;
    procedure Paint; override;
    procedure ResourceChanged; override;
    procedure SetParent(NewParent: TWinControl); override;
    procedure SetTargetDPI(AValue: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Add(AControl: TControl; APlace: TACLHeaderBarPlace = hbpEnd);
    procedure ArrangeSlots;
    procedure Changed;
    property InTitleBar: Boolean read FInTitleBar;
  published
    property Align default alTop;
    property ResourceCollection;
    property Spacing: Integer read FSpacing write SetSpacing default DefaultSpacing;
  end;

implementation

{$IFDEF LCLGtk4}
uses
  Gtk4Frame,
  Gtk4Widgets,
  Gtk4WSControls;
{$ENDIF}

{ TACLBadge }

constructor TACLBadge.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FColor := TAlphaColor($FF2E9E5B);
  FTextColor := clWhite;
  AutoSize := False;
  Alignment := taCenter;
  Transparent := True;
end;

function TACLBadge.GetDefaultTextColor: TColor;
begin
  Result := FTextColor;
end;

procedure TACLBadge.Paint;
begin
  acFillRect(Canvas, ClientRect, FColor, Height div 2);
  inherited Paint;
end;

procedure TACLBadge.SetColor(AValue: TAlphaColor);
begin
  if FColor <> AValue then
  begin
    FColor := AValue;
    Invalidate;
  end;
end;

procedure TACLBadge.SetTextColor(AValue: TColor);
begin
  if FTextColor <> AValue then
  begin
    FTextColor := AValue;
    Invalidate;
  end;
end;

{ TACLHeaderBarSlot }

constructor TACLHeaderBarSlot.CreateSlot(ABar: TACLHeaderBar; APlace: TACLHeaderBarPlace);
begin
  inherited Create(ABar);
  FBar := ABar;
  FPlace := APlace;
  ControlStyle := ControlStyle + [csAcceptsControls];
  FRequested := TSize.Create(-1, -1);
  Transparent := True;
end;

procedure TACLHeaderBarSlot.AlignControls(AControl: TControl; var Rect: TRect);
begin
  Arrange;
end;

procedure TACLHeaderBarSlot.Arrange;
var
  I: Integer;
  LControl: TControl;
  LHeight: Integer;
  LLast: Integer;
  LNatural: Integer;
  LOffset: Integer;
  LSpacing: Integer;
  LWidth: Integer;
begin
  if FArranging or (csDestroying in ComponentState) or (FBar = nil) then
    Exit;
  FArranging := True;
  try
    if Length(FNatural) <> ControlCount then
    begin
      SetLength(FNatural, ControlCount);
      SetLength(FApplied, ControlCount);
      for I := 0 to ControlCount - 1 do
        FApplied[I] := -1;
    end;
    LSpacing := dpiApply(FBar.Spacing, FCurrentPPI);
    LHeight := 0;
    LNatural := 0;
    LLast := -1;
    for I := 0 to ControlCount - 1 do
    begin
      LControl := Controls[I];
      if LControl.Width <> FApplied[I] then
        FNatural[I] := LControl.Width;
      if LControl.Visible then
      begin
        if LLast >= 0 then
          Inc(LNatural, LSpacing);
        Inc(LNatural, FNatural[I]);
        LHeight := Max(LHeight, LControl.Height);
        LLast := I;
      end;
    end;
    FNaturalSize := TSize.Create(LNatural, LHeight);
    if (FRequested.cx <> LNatural) or (FRequested.cy <> LHeight) then
    begin
      FRequested := FNaturalSize;
      SetBounds(Left, Top, LNatural, LHeight);
    end;
    LOffset := 0;
    for I := 0 to ControlCount - 1 do
    begin
      LControl := Controls[I];
      LWidth := FNatural[I];
      if (I = LLast) and (Width < LNatural) then
        LWidth := Max(dpiApply(24, FCurrentPPI), LWidth - (LNatural - Width));
      FApplied[I] := LWidth;
      if LControl.Visible then
      begin
        LControl.SetBounds(LOffset, (Height - LControl.Height) div 2, LWidth, LControl.Height);
        Inc(LOffset, LWidth + LSpacing);
      end;
    end;
  finally
    FArranging := False;
  end;
  FBar.ArrangeSlots;
end;

procedure TACLHeaderBarSlot.BoundsChanged;
begin
  inherited;
  Arrange;
end;

procedure TACLHeaderBarSlot.CreateWnd;
begin
  inherited;
  TryHost;
end;

function TACLHeaderBarSlot.IsBackgroundComposited: Boolean;
begin
  Result := (FBar <> nil) and FBar.InTitleBar;
end;

procedure TACLHeaderBarSlot.Paint;
begin
end;

procedure TACLHeaderBarSlot.SetParent(NewParent: TWinControl);
begin
  inherited;
  if NewParent <> nil then
    TryHost;
end;

procedure TACLHeaderBarSlot.SetTargetDPI(AValue: Integer);
begin
  inherited;
  Arrange;
end;

procedure TACLHeaderBarSlot.TryHost;
{$IFDEF LCLGtk4}
const
  Places: array[TACLHeaderBarPlace] of TGtk4FramePlace = (gfpStart, gfpTitle, gfpEnd);
begin
  if (FBar <> nil) and FBar.InTitleBar and HandleAllocated and (Parent = FBar.Parent) and
    (Gtk4HandleOf(Self) <> nil) then
    Gtk4HandleOf(Self).HostInFrame(Places[FPlace]);
end;
{$ELSE}
begin
end;
{$ENDIF}

{ TACLHeaderBar }

constructor TACLHeaderBar.Create(AOwner: TComponent);
var
  LPlace: TACLHeaderBarPlace;
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle - [csAcceptsControls];
  FSpacing := DefaultSpacing;
  Align := alTop;
  Transparent := True;
  for LPlace := Low(LPlace) to High(LPlace) do
    FSlots[LPlace] := TACLHeaderBarSlot.CreateSlot(Self, LPlace);
end;

procedure TACLHeaderBar.Add(AControl: TControl; APlace: TACLHeaderBarPlace);
begin
  AControl.Parent := FSlots[APlace];
  FSlots[APlace].Arrange;
end;

procedure TACLHeaderBar.ArrangeSlots;
var
  LCenter: TSize;
  LEnd: TSize;
  LHeight: Integer;
  LLeft: Integer;
  LPadding: Integer;
  LRight: Integer;
  LStart: TSize;
  LWidth: Integer;
begin
  if FInTitleBar or FArranging or (Parent = nil) or (csDestroying in ComponentState) then
    Exit;
  FArranging := True;
  try
    LStart := FSlots[hbpStart].NaturalSize;
    LCenter := FSlots[hbpCenter].NaturalSize;
    LEnd := FSlots[hbpEnd].NaturalSize;
    LPadding := dpiApply(8, FCurrentPPI);
    LHeight := Max(dpiApply(38, FCurrentPPI),
      Max(LStart.cy, Max(LCenter.cy, LEnd.cy)) + 2 * dpiApply(5, FCurrentPPI));
    if Height <> LHeight then
      Height := LHeight;
    FSlots[hbpStart].SetBounds(LPadding, (LHeight - LStart.cy) div 2, LStart.cx, LStart.cy);
    FSlots[hbpEnd].SetBounds(Width - LPadding - LEnd.cx, (LHeight - LEnd.cy) div 2, LEnd.cx, LEnd.cy);
    LLeft := LPadding + LStart.cx + LPadding;
    LRight := Width - LPadding - LEnd.cx - LPadding;
    LWidth := Max(0, Min(LCenter.cx, LRight - LLeft));
    FSlots[hbpCenter].SetBounds(Max(LLeft, Min(LRight - LWidth, (Width - LWidth) div 2)),
      (LHeight - LCenter.cy) div 2, LWidth, LCenter.cy);
  finally
    FArranging := False;
  end;
end;

procedure TACLHeaderBar.BoundsChanged;
begin
  inherited;
  ArrangeSlots;
end;

function TACLHeaderBar.CanUseTitleBar: Boolean;
begin
{$IFDEF LCLGtk4}
  Result := (Gtk4FrameCurrent = gfmHeaderBar) and (Parent is TCustomForm) and (Parent.Parent = nil) and
    (TCustomForm(Parent).BorderStyle <> bsNone) and not (csDesigning in ComponentState);
{$ELSE}
  Result := False;
{$ENDIF}
end;

procedure TACLHeaderBar.Changed;
var
  LPlace: TACLHeaderBarPlace;
begin
  for LPlace := Low(LPlace) to High(LPlace) do
    FSlots[LPlace].Arrange;
  ArrangeSlots;
end;

procedure TACLHeaderBar.CMParentColorChanged(var Message: TMessage);
begin
  inherited;
  UpdateTitleBarColors;
end;

procedure TACLHeaderBar.Paint;
begin
end;

procedure TACLHeaderBar.ResourceChanged;
begin
  inherited;
  UpdateTitleBarColors;
end;

procedure TACLHeaderBar.SetParent(NewParent: TWinControl);
begin
  inherited;
  if (NewParent <> nil) and not (csDestroying in ComponentState) then
    UpdateMode;
end;

procedure TACLHeaderBar.SetSpacing(AValue: Integer);
begin
  AValue := Max(0, AValue);
  if FSpacing <> AValue then
  begin
    FSpacing := AValue;
    Changed;
  end;
end;

procedure TACLHeaderBar.SetTargetDPI(AValue: Integer);
begin
  inherited;
  Changed;
end;

procedure TACLHeaderBar.UpdateMode;
var
  LPlace: TACLHeaderBarPlace;
begin
  FInTitleBar := CanUseTitleBar;
  for LPlace := Low(LPlace) to High(LPlace) do
  begin
    FSlots[LPlace].Transparent := not FInTitleBar;
    if FInTitleBar then
      FSlots[LPlace].Parent := Parent
    else
      FSlots[LPlace].Parent := Self;
  end;
  Visible := not FInTitleBar;
  UpdateTitleBarColors;
  Changed;
end;

procedure TACLHeaderBar.UpdateTitleBarColors;
{$IFDEF LCLGtk4}

  function Hex(AColor: TColor): string;
  begin
    AColor := ColorToRGB(AColor);
    Result := Format('#%.2x%.2x%.2x', [AColor and $FF, AColor shr 8 and $FF, AColor shr 16 and $FF]);
  end;

const
  Borders: array[Boolean] of string = ('black', 'white');
  Texts: array[Boolean] of string = ('#202020', '#f2f2f2');
var
  LBack: TColor;
  LDark: Boolean;
begin
  if not FInTitleBar or (Parent = nil) then
    Exit;
  LBack := ColorToRGB(Parent.Color);
  LDark := (LBack and $FF) * 299 + (LBack shr 8 and $FF) * 587 + (LBack shr 16 and $FF) * 114 < 128000;
  Gtk4FrameSetCss(AnsiString(Format(
    'window.lcl-frame-bar headerbar, window.lcl-frame-bar headerbar:backdrop { ' +
    'background: %s; color: %s; box-shadow: none; border: none; border-bottom: 1px solid alpha(%s, 0.12); }',
    [Hex(LBack), Texts[LDark], Borders[LDark]])));
end;
{$ELSE}
begin
end;
{$ENDIF}

end.
