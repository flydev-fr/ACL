////////////////////////////////////////////////////////////////////////////////
//
//  Project:   Artem's Controls Library aka ACL
//             v7.0
//
//  Purpose:   Flow Palette - the list of card kinds that goes with TACLFlowDiagram.
//             A kind is dragged onto the diagram, or added with a double click or Enter.
//             The application builds the card in OnCreateNode.
//
//  FPC:       Not tested
//
unit ACL.UI.Controls.FlowPalette;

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
  {Vcl.}Graphics,
  {Vcl.}Forms,
  {Vcl.}StdCtrls,
  // ACL
  ACL.Geometry,
  ACL.Graphics,
  ACL.Graphics.Ex,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.FlowDiagram,
  ACL.UI.Controls.FlowDiagram.Types,
  ACL.UI.Controls.ScrollBar,
  ACL.UI.Resources,
  ACL.Utils.Common,
  ACL.Utils.DPIAware;

type
  TACLFlowPalette = class;

  { TACLFlowPaletteKind }

  // One entry of the palette: what the user sees, and what tells the application which card to build.
  TACLFlowPaletteKind = class(TCollectionItem)
  strict private
    FCaption: string;
    FDescription: string;
    FEnabled: Boolean;
    FKind: TACLFlowNodeKind;
    FName: string;
    FTag: NativeInt;
    procedure SetCaption(const AValue: string);
    procedure SetDescription(const AValue: string);
    procedure SetEnabled(AValue: Boolean);
    procedure SetKind(AValue: TACLFlowNodeKind);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
  published
    // The name in the list, and the title of the new card.
    property Caption: string read FCaption write SetCaption;
    // A short line under the name; the hint when the palette is compact.
    property Description: string read FDescription write SetDescription;
    property Enabled: Boolean read FEnabled write SetEnabled default True;
    // The kind of the card: it gives the glyph and the accent colour.
    property Kind: TACLFlowNodeKind read FKind write SetKind default fnkAgent;
    // Free text for the application ('mcp', 'router'...): several entries may share one Kind.
    property Name: string read FName write FName;
    property Tag: NativeInt read FTag write FTag default 0;
  end;

  { TACLFlowPaletteKinds }

  TACLFlowPaletteKinds = class(TCollection)
  strict private
    FPalette: TACLFlowPalette;
    function GetItem(AIndex: Integer): TACLFlowPaletteKind;
  protected
    function GetOwner: TPersistent; override;
    procedure Update(Item: TCollectionItem); override;
  public
    constructor Create(APalette: TACLFlowPalette);
    function Add: TACLFlowPaletteKind; overload;
    function Add(AKind: TACLFlowNodeKind; const AName, ACaption: string;
      const ADescription: string = ''): TACLFlowPaletteKind; overload;
    function Find(const AName: string): TACLFlowPaletteKind;
    property Items[AIndex: Integer]: TACLFlowPaletteKind read GetItem; default;
  end;

  // ANode is a new, empty card of AKind.Kind titled AKind.Caption: add its ports and fields.
  // Use ANode only. The event is also raised for a card that belongs to no diagram:
  // the palette builds one to learn the size of the outline it drags.
  TACLFlowPaletteCreateNodeEvent = procedure (Sender: TObject;
    AKind: TACLFlowPaletteKind; ANode: TACLFlowNode) of object;
  // The card is in the diagram, placed and selected.
  TACLFlowPaletteNodeAddedEvent = procedure (Sender: TObject;
    AKind: TACLFlowPaletteKind; ANode: TACLFlowNode) of object;

  { TACLFlowPalette }

  TACLFlowPalette = class(TACLCustomControl)
  strict private type
    TFontId = (fiText, fiBold, fiSmall);
  strict private const
    ItemGap = 6;
    ItemHeight = 46;
    ItemHeightCompact = 40;
    ItemRadius = 8;
    ItemPadding = 8;
  strict private
    FBorders: TACLBorders;
    FColors: TACLFlowColors;
    FCompact: Boolean;
    FDiagram: TACLFlowDiagram;
    FDragging: Boolean;
    FDragKind: TACLFlowPaletteKind;
    FDragOverDiagram: Boolean;
    FDragSize: TSize;
    FFonts: array[TFontId] of TFont;
    FGhost: TWinControl;
    FHotIndex: Integer;
    FInitKind: TACLFlowPaletteKind;
    FItemIndex: Integer;
    FKinds: TACLFlowPaletteKinds;
    FPressIndex: Integer;
    FPressPos: TPoint;
    FProto: TACLFlowData;
    FReady: Boolean;
    FRender: TACL2DRender;
    FScroll: TACLScrollBar;
    FScrollPos: Integer;
    FStyle: TACLStyleFlowDiagram;
    FStyleScrollBox: TACLStyleScrollBox;
    FUpdatingScroll: Boolean;

    FOnCreateNode: TACLFlowPaletteCreateNodeEvent;
    FOnNodeAdded: TACLFlowPaletteNodeAddedEvent;
    FOnSelectionChanged: TNotifyEvent;

    function GetScale: Single;
    procedure SetBorders(AValue: TACLBorders);
    procedure SetCompact(AValue: Boolean);
    procedure SetDiagram(AValue: TACLFlowDiagram);
    procedure SetHotIndex(AValue: Integer);
    procedure SetItemIndex(AValue: Integer);
    procedure SetKinds(AValue: TACLFlowPaletteKinds);
    procedure SetScrollPos(AValue: Integer);
    procedure SetStyle(AValue: TACLStyleFlowDiagram);
    procedure SetStyleScrollBox(AValue: TACLStyleScrollBox);
    //# Handlers
    procedure HandlerInitNode(Sender: TObject; ANode: TACLFlowNode);
    procedure HandlerScroll(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: Integer);
    //# Messages
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure WMCaptureChanged(var Message: TMessage); message WM_CAPTURECHANGED;
    procedure WMLButtonUp(var Message: TWMLButtonUp); message WM_LBUTTONUP;
    procedure WMGetDlgCode(var Message: TWMGetDlgCode); message WM_GETDLGCODE;
  protected
    //# Layout. "Logical" is pixels at 96 dpi, from the top-left corner of the content.
    function ContentHeight: Integer;
    function CurrentItemHeight: Integer;
    function ItemLogicalRect(AIndex: Integer): TRect;
    function ViewRect: TRect;
    procedure UpdateResources;
    procedure UpdateScrollBar;
    //# Drawing
    function Fit(const AText: string; AFont: TFontId; AWidth: Integer): string;
    procedure DrawGhostChip(ACanvas: TCanvas; const R: TRect);
    procedure DrawItem(AIndex: Integer; const R: TRect);
    procedure FillRound(const R: TRectF; ARadius: Single; AColor: TAlphaColor);
    procedure StrokeRound(const R: TRectF; ARadius: Single; AColor: TAlphaColor; AWidth: Single);
    //# Dragging
    procedure DragStart(AKind: TACLFlowPaletteKind);
    procedure DragMove(const AScreenPos: TPoint);
    procedure DragFinish(const AScreenPos: TPoint; AAccept: Boolean);
    procedure MeasureNode(AKind: TACLFlowPaletteKind; out ASize: TSize);
    procedure KindsChanged;

    procedure BoundsChanged; override;
    procedure DoGetHint(const P: TPoint; var AHint: string); override;
    procedure FocusChanged; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    function MouseWheel(Direction: TACLMouseWheelDirection;
      Shift: TShiftState; const MousePos: TPoint): Boolean; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure Paint; override;
    procedure ResourceChanged; override;
    procedure SetTargetDPI(AValue: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    // Adds a card of this kind to Diagram, in the middle of its view, where no card is.
    // What a double click and Enter do. Nil if there is no diagram or it is read-only.
    function AddToDiagram(AKind: TACLFlowPaletteKind): TACLFlowNode;
    // Adds a card under a point of the screen, snapped to the grid. What a drop does.
    // Nil if the point is not over the canvas of Diagram.
    function AddToDiagramAt(AKind: TACLFlowPaletteKind; const AScreenPos: TPoint): TACLFlowNode;
    procedure CancelDrag;
    function IsDragging: Boolean;
    // The width, in pixels at the current scale, that shows the glyphs only.
    function CompactWidth: Integer;
    function KindAt(const P: TPoint): TACLFlowPaletteKind;
    // Client pixels; empty if the kind is not in the list.
    function KindRect(AKind: TACLFlowPaletteKind): TRect;
    procedure MakeVisible(AKind: TACLFlowPaletteKind);
    function SelectedKind: TACLFlowPaletteKind;
  published
    property Borders: TACLBorders read FBorders write SetBorders default acAllBorders;
    // Glyphs only: the names move to the hints.
    property Compact: Boolean read FCompact write SetCompact default False;
    // Where the cards go.
    property Diagram: TACLFlowDiagram read FDiagram write SetDiagram;
    property ItemIndex: Integer read FItemIndex write SetItemIndex default -1;
    property Kinds: TACLFlowPaletteKinds read FKinds write SetKinds;
    property ResourceCollection;
    // The same style class as the diagram: the same resource keys give the same colours.
    property Style: TACLStyleFlowDiagram read FStyle write SetStyle;
    property StyleScrollBox: TACLStyleScrollBox read FStyleScrollBox write SetStyleScrollBox;
    property TabOrder;
    property TabStop default True;
    //# Events
    property OnCreateNode: TACLFlowPaletteCreateNodeEvent read FOnCreateNode write FOnCreateNode;
    property OnNodeAdded: TACLFlowPaletteNodeAddedEvent read FOnNodeAdded write FOnNodeAdded;
    property OnSelectionChanged: TNotifyEvent read FOnSelectionChanged write FOnSelectionChanged;
  end;

implementation

uses
{$IFDEF FPC}
  WSLCLClasses,
  ACL.Graphics.Ex.Cairo,
  {$I ACL.UI.Core.Impl.inc},
  ACL.UI.Forms.Base;
{$ELSE}
  ACL.Graphics.Ex.Gdip;
{$ENDIF}

type

  { TFlowPaletteGhost }

  // The chip that follows the pointer while a kind is dragged outside the diagram.
  // A window of its own, as a hint window is: it never takes the focus nor the mouse.
  TFlowPaletteGhost = class(TCustomControl)
  strict private
    FPalette: TACLFlowPalette;
    procedure WMNCHitTest(var Message: TWMNCHitTest); message WM_NCHITTEST;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure Paint; override;
  {$IFDEF FPC}
    class procedure WSRegisterClass; override;
  {$ENDIF}
  public
    constructor CreateEx(APalette: TACLFlowPalette);
    procedure MoveTo(const AScreenPos: TPoint; AWidth, AHeight: Integer);
  end;

function WithAlpha(AColor: TAlphaColor; AAlpha: Byte): TAlphaColor;
begin
  Result := AColor;
  Result.A := AAlpha;
end;

function RoundRectPath(ARender: TACL2DRender; const R: TRectF; ARadius: Single): TACL2DRenderPath;
begin
  ARadius := Min(ARadius, Min(R.Width, R.Height) / 2);
  Result := ARender.CreatePath;
  Result.FigureStart;
  Result.AddLine(R.Left + ARadius, R.Top, R.Right - ARadius, R.Top);
  Result.AddArc(R.Right - ARadius, R.Top + ARadius, ARadius, ARadius, 270, 90);
  Result.AddLine(R.Right, R.Top + ARadius, R.Right, R.Bottom - ARadius);
  Result.AddArc(R.Right - ARadius, R.Bottom - ARadius, ARadius, ARadius, 0, 90);
  Result.AddLine(R.Right - ARadius, R.Bottom, R.Left + ARadius, R.Bottom);
  Result.AddArc(R.Left + ARadius, R.Bottom - ARadius, ARadius, ARadius, 90, 90);
  Result.AddLine(R.Left, R.Bottom - ARadius, R.Left, R.Top + ARadius);
  Result.AddArc(R.Left + ARadius, R.Top + ARadius, ARadius, ARadius, 180, 90);
  Result.FigureClose;
end;

{ TFlowPaletteGhost }

constructor TFlowPaletteGhost.CreateEx(APalette: TACLFlowPalette);
begin
  inherited Create(nil);
  FPalette := APalette;
  ControlStyle := ControlStyle + [csOpaque] - [csCaptureMouse];
  Visible := False;
end;

procedure TFlowPaletteGhost.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.Style := WS_POPUP;
{$IFDEF FPC}
  Params.ExStyle := WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE or WS_EX_TOPMOST;
{$ELSE}
  Params.ExStyle := WS_EX_TOOLWINDOW or WS_EX_NOACTIVATE or WS_EX_TRANSPARENT or WS_EX_LAYERED or WS_EX_TOPMOST;
  Params.WndParent := Application.Handle;
{$ENDIF}
end;

procedure TFlowPaletteGhost.MoveTo(const AScreenPos: TPoint; AWidth, AHeight: Integer);
begin
  HandleNeeded;
{$IFDEF FPC}
  SetBounds(AScreenPos.X, AScreenPos.Y, AWidth, AHeight);
  Visible := True;
  Invalidate;
{$ELSE}
  SetLayeredWindowAttributes(Handle, 0, 225, LWA_ALPHA);
  SetWindowPos(Handle, HWND_TOPMOST, AScreenPos.X, AScreenPos.Y, AWidth, AHeight,
    SWP_NOACTIVATE or SWP_SHOWWINDOW);
  Windows.InvalidateRect(Handle, nil, False);
{$ENDIF}
end;

{$IFDEF FPC}
class procedure TFlowPaletteGhost.WSRegisterClass;
begin
  RegisterWSComponent(TFlowPaletteGhost, TACLWSPopupControl);
end;
{$ENDIF}

procedure TFlowPaletteGhost.Paint;
begin
  FPalette.DrawGhostChip(Canvas, ClientRect);
end;

procedure TFlowPaletteGhost.WMNCHitTest(var Message: TWMNCHitTest);
begin
  Message.Result := HTTRANSPARENT;
end;

{ TACLFlowPaletteKind }

constructor TACLFlowPaletteKind.Create(Collection: TCollection);
begin
  FEnabled := True;
  FKind := fnkAgent;
  inherited Create(Collection);
end;

procedure TACLFlowPaletteKind.Assign(Source: TPersistent);
var
  LSource: TACLFlowPaletteKind;
begin
  if Source is TACLFlowPaletteKind then
  begin
    LSource := TACLFlowPaletteKind(Source);
    FCaption := LSource.Caption;
    FDescription := LSource.Description;
    FEnabled := LSource.Enabled;
    FKind := LSource.Kind;
    FName := LSource.Name;
    FTag := LSource.Tag;
    Changed(False);
  end
  else
    inherited;
end;

function TACLFlowPaletteKind.GetDisplayName: string;
begin
  Result := FCaption;
  if Result = '' then
    Result := inherited GetDisplayName;
end;

procedure TACLFlowPaletteKind.SetCaption(const AValue: string);
begin
  if FCaption <> AValue then
  begin
    FCaption := AValue;
    Changed(False);
  end;
end;

procedure TACLFlowPaletteKind.SetDescription(const AValue: string);
begin
  if FDescription <> AValue then
  begin
    FDescription := AValue;
    Changed(False);
  end;
end;

procedure TACLFlowPaletteKind.SetEnabled(AValue: Boolean);
begin
  if FEnabled <> AValue then
  begin
    FEnabled := AValue;
    Changed(False);
  end;
end;

procedure TACLFlowPaletteKind.SetKind(AValue: TACLFlowNodeKind);
begin
  if FKind <> AValue then
  begin
    FKind := AValue;
    Changed(False);
  end;
end;

{ TACLFlowPaletteKinds }

constructor TACLFlowPaletteKinds.Create(APalette: TACLFlowPalette);
begin
  inherited Create(TACLFlowPaletteKind);
  FPalette := APalette;
end;

function TACLFlowPaletteKinds.Add: TACLFlowPaletteKind;
begin
  Result := TACLFlowPaletteKind(inherited Add);
end;

function TACLFlowPaletteKinds.Add(AKind: TACLFlowNodeKind;
  const AName, ACaption, ADescription: string): TACLFlowPaletteKind;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.Kind := AKind;
    Result.Name := AName;
    Result.Caption := ACaption;
    Result.Description := ADescription;
  finally
    EndUpdate;
  end;
end;

function TACLFlowPaletteKinds.Find(const AName: string): TACLFlowPaletteKind;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if SameText(Items[I].Name, AName) then
      Exit(Items[I]);
  Result := nil;
end;

function TACLFlowPaletteKinds.GetItem(AIndex: Integer): TACLFlowPaletteKind;
begin
  Result := TACLFlowPaletteKind(inherited Items[AIndex]);
end;

function TACLFlowPaletteKinds.GetOwner: TPersistent;
begin
  Result := FPalette;
end;

procedure TACLFlowPaletteKinds.Update(Item: TCollectionItem);
begin
  inherited;
  if FPalette <> nil then
    FPalette.KindsChanged;
end;

{ TACLFlowPalette }

constructor TACLFlowPalette.Create(AOwner: TComponent);
var
  LFont: TFontId;
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csCaptureMouse, csDoubleClicks] - [csAcceptsControls];
  FDefaultSize := TSize.Create(200, 320);
  FBorders := acAllBorders;
  FHotIndex := -1;
  FItemIndex := -1;
  FPressIndex := -1;
  for LFont := Low(TFontId) to High(TFontId) do
    FFonts[LFont] := TFont.Create;
  FKinds := TACLFlowPaletteKinds.Create(Self);
  FStyle := TACLStyleFlowDiagram.Create(Self);
  FStyleScrollBox := TACLStyleScrollBox.Create(Self);
  FScroll := TACLScrollBar.CreateEx(Self, sbVertical, FStyleScrollBox, soReference);
  FScroll.Visible := False;
  FScroll.Parent := Self;
  FScroll.OnScroll := HandlerScroll;
  DoubleBuffered := True;
  FocusOnClick := True;
  TabStop := True;
  FReady := True;
  UpdateResources;
end;

destructor TACLFlowPalette.Destroy;
var
  LFont: TFontId;
begin
  FReady := False;
  FreeAndNil(FGhost);
  inherited;
  FreeAndNil(FRender);
  FreeAndNil(FProto);
  FreeAndNil(FKinds);
  FreeAndNil(FStyleScrollBox);
  FreeAndNil(FStyle);
  for LFont := Low(TFontId) to High(TFontId) do
    FreeAndNil(FFonts[LFont]);
end;

{$REGION ' Layout and resources '}

function TACLFlowPalette.GetScale: Single;
begin
  Result := FCurrentPPI / acDefaultDPI;
end;

function TACLFlowPalette.CurrentItemHeight: Integer;
begin
  if FCompact then
    Result := ItemHeightCompact
  else
    Result := ItemHeight;
end;

function TACLFlowPalette.ContentHeight: Integer;
begin
  if (FKinds = nil) or (FKinds.Count = 0) then
    Result := 0
  else
    Result := Ceil((2 * ItemPadding + FKinds.Count * (CurrentItemHeight + ItemGap) - ItemGap) * GetScale);
end;

function TACLFlowPalette.CompactWidth: Integer;
begin
  Result := Ceil((2 * ItemPadding + ItemHeightCompact) * GetScale) + 2 * Ord(FBorders <> []);
end;

function TACLFlowPalette.ViewRect: TRect;
begin
  Result := ClientRect;
  if FBorders <> [] then
    Result.Inflate(-1, -1);
  if (FScroll <> nil) and FScroll.Visible then
    Dec(Result.Right, FScroll.Width);
end;

function TACLFlowPalette.ItemLogicalRect(AIndex: Integer): TRect;
var
  LWidth: Integer;
begin
  LWidth := Floor(ViewRect.Width / GetScale);
  Result := Rect(ItemPadding, ItemPadding + AIndex * (CurrentItemHeight + ItemGap), LWidth - ItemPadding, 0);
  Result.Bottom := Result.Top + CurrentItemHeight;
end;

function TACLFlowPalette.KindRect(AKind: TACLFlowPaletteKind): TRect;
var
  LRect: TRect;
  LScale: Single;
  LView: TRect;
begin
  if (AKind = nil) or (AKind.Collection <> FKinds) then
    Exit(Rect(0, 0, 0, 0));
  LRect := ItemLogicalRect(AKind.Index);
  LScale := GetScale;
  LView := ViewRect;
  Result := Rect(LView.Left + Round(LRect.Left * LScale), LView.Top + Round(LRect.Top * LScale) - FScrollPos,
    LView.Left + Round(LRect.Right * LScale), LView.Top + Round(LRect.Bottom * LScale) - FScrollPos);
end;

function TACLFlowPalette.KindAt(const P: TPoint): TACLFlowPaletteKind;
var
  I: Integer;
begin
  Result := nil;
  if not ViewRect.Contains(P) then
    Exit;
  for I := 0 to FKinds.Count - 1 do
    if KindRect(FKinds[I]).Contains(P) then
      Exit(FKinds[I]);
end;

function TACLFlowPalette.SelectedKind: TACLFlowPaletteKind;
begin
  if (FItemIndex >= 0) and (FItemIndex < FKinds.Count) then
    Result := FKinds[FItemIndex]
  else
    Result := nil;
end;

procedure TACLFlowPalette.MakeVisible(AKind: TACLFlowPaletteKind);
var
  LRect, LView: TRect;
begin
  LRect := KindRect(AKind);
  if LRect.IsEmpty then
    Exit;
  LView := ViewRect;
  LRect.Inflate(0, Round(ItemPadding * GetScale));
  if LRect.Bottom > LView.Bottom then
    SetScrollPos(FScrollPos + LRect.Bottom - LView.Bottom)
  else if LRect.Top < LView.Top then
    SetScrollPos(FScrollPos - (LView.Top - LRect.Top));
end;

procedure TACLFlowPalette.UpdateResources;
var
  LHeight: Integer;
begin
  if not FReady then
    Exit;
  FColors.Update(Style);
  // The fonts are kept at 96 dpi: the world transform of the render scales them with the items.
  FFonts[fiText].Assign(Style.FontText);
  LHeight := MulDiv(FFonts[fiText].Height, acDefaultDPI, Max(Style.TargetDPI, 1));
  if LHeight = 0 then
    LHeight := -12;
  FFonts[fiText].Height := LHeight;
  FFonts[fiBold].Assign(Style.FontTitle);
  FFonts[fiBold].Height := MulDiv(FFonts[fiBold].Height, acDefaultDPI, Max(Style.TargetDPI, 1));
  if FFonts[fiBold].Style = FFonts[fiText].Style then
    FFonts[fiBold].Style := FFonts[fiBold].Style + [fsBold];
  FFonts[fiSmall].Assign(FFonts[fiText]);
  FFonts[fiSmall].Height := MulDiv(LHeight, 11, 12);
end;

procedure TACLFlowPalette.UpdateScrollBar;
var
  LBounds: TRect;
  LContent, LPage: Integer;
begin
  if FUpdatingScroll or not FReady or not HandleAllocated or (csDestroying in ComponentState) then
    Exit;
  FUpdatingScroll := True;
  try
    LBounds := ClientRect;
    if FBorders <> [] then
      LBounds.Inflate(-1, -1);
    LContent := ContentHeight;
    LPage := LBounds.Height;
    FScroll.Visible := LContent > LPage;
    FScrollPos := EnsureRange(FScrollPos, 0, Max(0, LContent - LPage));
    if FScroll.Visible then
    begin
      FScroll.SetBounds(LBounds.Right - FScroll.Width, LBounds.Top, FScroll.Width, LBounds.Height);
      FScroll.SetScrollParams(0, LContent - 1, FScrollPos, LPage);
    end;
  finally
    FUpdatingScroll := False;
  end;
end;

procedure TACLFlowPalette.SetScrollPos(AValue: Integer);
begin
  AValue := EnsureRange(AValue, 0, Max(0, ContentHeight - ViewRect.Height));
  if AValue <> FScrollPos then
  begin
    FScrollPos := AValue;
    UpdateScrollBar;
    Invalidate;
  end;
end;

procedure TACLFlowPalette.HandlerScroll(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: Integer);
begin
  if not FUpdatingScroll then
  begin
    FScrollPos := EnsureRange(ScrollPos, 0, Max(0, ContentHeight - ViewRect.Height));
    Invalidate;
  end;
end;

procedure TACLFlowPalette.KindsChanged;
begin
  if not FReady or (csDestroying in ComponentState) then
    Exit;
  if FDragging then
    CancelDrag;
  FHotIndex := -1;
  FPressIndex := -1;
  if FItemIndex >= FKinds.Count then
    FItemIndex := FKinds.Count - 1;
  UpdateScrollBar;
  Invalidate;
end;

procedure TACLFlowPalette.BoundsChanged;
begin
  inherited;
  UpdateScrollBar;
end;

procedure TACLFlowPalette.ResourceChanged;
begin
  if FReady and not (csDestroying in ComponentState) then
  begin
    UpdateResources;
    UpdateScrollBar;
  end;
  inherited;
end;

procedure TACLFlowPalette.SetTargetDPI(AValue: Integer);
begin
  inherited SetTargetDPI(AValue);
  if FDragging then
    CancelDrag;
  FStyle.TargetDPI := AValue;
  FStyleScrollBox.TargetDPI := AValue;
  UpdateResources;
  UpdateScrollBar;
  Invalidate;
end;

{$ENDREGION}

{$REGION ' Drawing '}

procedure TACLFlowPalette.FillRound(const R: TRectF; ARadius: Single; AColor: TAlphaColor);
var
  LPath: TACL2DRenderPath;
begin
  LPath := RoundRectPath(FRender, R, ARadius);
  try
    FRender.FillPath(LPath, AColor);
  finally
    LPath.Free;
  end;
end;

procedure TACLFlowPalette.StrokeRound(const R: TRectF; ARadius: Single; AColor: TAlphaColor; AWidth: Single);
var
  LPath: TACL2DRenderPath;
begin
  LPath := RoundRectPath(FRender, R, ARadius);
  try
    FRender.DrawPath(LPath, AColor, AWidth);
  finally
    LPath.Free;
  end;
end;

function TACLFlowPalette.Fit(const AText: string; AFont: TFontId; AWidth: Integer): string;
var
  LHigh, LLow, LMid: Integer;

  function Fits(const S: string): Boolean;
  begin
    // The text is drawn through the world transform; small glyphs come out a little wider
    // than their size at 96 dpi says.
    Result := FRender.MeasureText(S, FFonts[AFont]).cx * 1.06 + 1 <= AWidth;
  end;

begin
  if (AText = '') or (AWidth < 6) then
    Exit('');
  if Fits(AText) then
    Exit(AText);
  LLow := 0;
  LHigh := Length(AText) - 1;
  while LLow < LHigh do
  begin
    LMid := (LLow + LHigh + 1) div 2;
    if Fits(TrimRight(Copy(AText, 1, LMid)) + #$2026) then
      LLow := LMid
    else
      LHigh := LMid - 1;
  end;
  if LLow = 0 then
    Result := ''
  else
    Result := TrimRight(Copy(AText, 1, LLow)) + #$2026;
end;

procedure TACLFlowPalette.DrawItem(AIndex: Integer; const R: TRect);
var
  LAccent, LBorder, LCard: TAlphaColor;
  LGlyph, LRect: TRectF;
  LKind: TACLFlowPaletteKind;
  LMid: Integer;
  LText: string;
  LWidth: Single;
begin
  LKind := FKinds[AIndex];
  LAccent := FColors.Kinds[LKind.Kind];
  LCard := FColors.Colors[fciCard];
  LRect := TRectF.Create(R.Left, R.Top, R.Right, R.Bottom);
  LMid := (R.Top + R.Bottom) div 2;

  // The same card as on the canvas, in small: a soft shadow, a tint of the accent, the glyph.
  FillRound(TRectF.Create(LRect.Left - 1, LRect.Top + 1, LRect.Right + 1, LRect.Bottom + 3), ItemRadius + 1,
    TAlphaColor(IfThen(FColors.Dark, $40000000, $1C000000)));
  FillRound(LRect, ItemRadius, LCard);
  FillRound(LRect, ItemRadius, WithAlpha(LAccent, IfThen(FColors.Dark, 34, 24)));
  if LKind.Enabled and ((AIndex = FHotIndex) or (AIndex = FPressIndex)) and not FDragging then
    FillRound(LRect, ItemRadius, WithAlpha(FColors.Colors[fciText], 16));

  if FCompact then
    LGlyph := TRectF.Create((R.Left + R.Right) / 2 - 11, LMid - 11, (R.Left + R.Right) / 2 + 11, LMid + 11)
  else
    LGlyph := TRectF.Create(R.Left + 10, LMid - 11, R.Left + 32, LMid + 11);
  FillRound(LGlyph, 5, LAccent);
  LGlyph.Inflate(-5, -5);
  if acFlowContrast(LCard, LAccent) >= 2.2 then
    acFlowDrawKindGlyph(FRender, LKind.Kind, LGlyph, LCard)
  else
    acFlowDrawKindGlyph(FRender, LKind.Kind, LGlyph, FColors.Colors[fciText]);

  if not FCompact then
  begin
    LWidth := R.Right - 10 - (R.Left + 42);
    if LKind.Description <> '' then
    begin
      LText := Fit(LKind.Caption, fiBold, Round(LWidth));
      FRender.DrawText(LText, Rect(R.Left + 42, R.Top + 5, R.Right - 10, R.Top + 25),
        FColors.Colors[fciText], FFonts[fiBold], taLeftJustify, taVerticalCenter, False);
      LText := Fit(LKind.Description, fiSmall, Round(LWidth));
      FRender.DrawText(LText, Rect(R.Left + 42, R.Top + 23, R.Right - 10, R.Bottom - 5),
        FColors.Colors[fciMuted], FFonts[fiSmall], taLeftJustify, taVerticalCenter, False);
    end
    else
    begin
      LText := Fit(LKind.Caption, fiBold, Round(LWidth));
      FRender.DrawText(LText, Rect(R.Left + 42, R.Top, R.Right - 10, R.Bottom),
        FColors.Colors[fciText], FFonts[fiBold], taLeftJustify, taVerticalCenter, False);
    end;
  end;

  LBorder := FColors.Colors[fciBorder];
  LWidth := 1;
  if LKind.Enabled and (AIndex = FHotIndex) and not FDragging then
    LBorder := acFlowBlend(FColors.Colors[fciText], LCard, 130);
  StrokeRound(LRect, ItemRadius, LBorder, LWidth);
  if AIndex = FItemIndex then
  begin
    // The selection ring of a card; brighter while the palette has the focus.
    LRect.Inflate(2, 2);
    if Focused then
    begin
      StrokeRound(LRect, ItemRadius + 2, FColors.Colors[fciAccent], 2);
      LRect.Inflate(2.5, 2.5);
      StrokeRound(LRect, ItemRadius + 4.5, WithAlpha(FColors.Colors[fciAccent], 60), 3);
    end
    else
      StrokeRound(LRect, ItemRadius + 2, WithAlpha(FColors.Colors[fciAccent], 150), 1.5);
    LRect := TRectF.Create(R.Left, R.Top, R.Right, R.Bottom);
  end;
  if not LKind.Enabled or FDragging and (LKind = FDragKind) then
    FillRound(LRect, ItemRadius, WithAlpha(FColors.Colors[fciCanvas], 150));
end;

procedure TACLFlowPalette.Paint;
var
  LClipData: TACL2DRenderRawData;
  LHeight: Integer;
  LRect: TRect;
  LScale: Single;
  LState: TACL2DRenderRawData;
  LView: TRect;
  LXForm: TXForm;
  I: Integer;
begin
  if FRender = nil then
  {$IFDEF FPC}
    FRender := TACLCairoRender.Create;
  {$ELSE}
    FRender := TACLGdiplusRender.Create;
  {$ENDIF}
  FRender.BeginPaint(Canvas.Handle, ClientRect, Canvas.ClipRect);
  try
    FRender.SetGeometrySmoothing(TACLBoolean.True);
    FRender.FillRectangle(ClientRect, FColors.Colors[fciCanvas]);
    LView := ViewRect;
    if FRender.Clip(LView, LClipData) then
    try
      LScale := GetScale;
      LHeight := Ceil(LView.Height / LScale);
      FRender.SaveWorldTransform(LState);
      try
        LXForm.eM11 := LScale;
        LXForm.eM12 := 0;
        LXForm.eM21 := 0;
        LXForm.eM22 := LScale;
        LXForm.eDx := LView.Left;
        LXForm.eDy := LView.Top - FScrollPos;
        FRender.ModifyWorldTransform(LXForm);
        for I := 0 to FKinds.Count - 1 do
        begin
          LRect := ItemLogicalRect(I);
          if (LRect.Bottom + 8 >= FScrollPos / LScale) and (LRect.Top - 8 <= FScrollPos / LScale + LHeight) then
            DrawItem(I, LRect);
        end;
      finally
        FRender.RestoreWorldTransform(LState);
      end;
    finally
      FRender.ClipRestore(LClipData);
    end;
    if FBorders <> [] then
    begin
      FRender.FillRectangle(Rect(0, 0, ClientWidth, 1), FColors.Colors[fciBorder]);
      FRender.FillRectangle(Rect(0, ClientHeight - 1, ClientWidth, ClientHeight), FColors.Colors[fciBorder]);
      FRender.FillRectangle(Rect(0, 1, 1, ClientHeight - 1), FColors.Colors[fciBorder]);
      FRender.FillRectangle(Rect(ClientWidth - 1, 1, ClientWidth, ClientHeight - 1), FColors.Colors[fciBorder]);
    end;
  finally
    FRender.EndPaint;
  end;
end;

procedure TACLFlowPalette.DrawGhostChip(ACanvas: TCanvas; const R: TRect);
var
  LAccent, LCard: TAlphaColor;
  LGlyph: TRectF;
  LHeight: Single;
  LRender: TACL2DRender;
  LScale: Single;
  LState: TACL2DRenderRawData;
  LWidth: Single;
  LXForm: TXForm;
begin
  if FDragKind = nil then
    Exit;
{$IFDEF FPC}
  LRender := TACLCairoRender.Create;
{$ELSE}
  LRender := TACLGdiplusRender.Create;
{$ENDIF}
  try
    LRender.BeginPaint(ACanvas.Handle, R, R);
    try
      LAccent := FColors.Kinds[FDragKind.Kind];
      LCard := FColors.Colors[fciCard];
      LScale := GetScale;
      LWidth := R.Width / LScale;
      LHeight := R.Height / LScale;
      LRender.SetGeometrySmoothing(TACLBoolean.True);
      LRender.FillRectangle(R, LCard);
      LRender.FillRectangle(R, WithAlpha(LAccent, 60));
      LRender.DrawRectangle(R, LAccent, Max(1, Round(1.5 * LScale)));
      LRender.SaveWorldTransform(LState);
      try
        LXForm.eM11 := LScale;
        LXForm.eM12 := 0;
        LXForm.eM21 := 0;
        LXForm.eM22 := LScale;
        LXForm.eDx := 0;
        LXForm.eDy := 0;
        LRender.ModifyWorldTransform(LXForm);
        LGlyph := TRectF.Create(8, LHeight / 2 - 10, 28, LHeight / 2 + 10);
        LRender.FillRectangle(LGlyph.Left, LGlyph.Top, LGlyph.Right, LGlyph.Bottom, LAccent);
        LGlyph.Inflate(-4, -4);
        if acFlowContrast(LCard, LAccent) >= 2.2 then
          acFlowDrawKindGlyph(LRender, FDragKind.Kind, LGlyph, LCard)
        else
          acFlowDrawKindGlyph(LRender, FDragKind.Kind, LGlyph, FColors.Colors[fciText]);
        LRender.DrawText(FDragKind.Caption, Rect(36, 0, Floor(LWidth) - 6, Floor(LHeight)),
          FColors.Colors[fciText], FFonts[fiBold], taLeftJustify, taVerticalCenter, False);
      finally
        LRender.RestoreWorldTransform(LState);
      end;
    finally
      LRender.EndPaint;
    end;
  finally
    LRender.Free;
  end;
end;

{$ENDREGION}

{$REGION ' Adding cards '}

procedure TACLFlowPalette.HandlerInitNode(Sender: TObject; ANode: TACLFlowNode);
begin
  if Assigned(FOnCreateNode) and (FInitKind <> nil) then
    FOnCreateNode(Self, FInitKind, ANode);
end;

procedure TACLFlowPalette.MeasureNode(AKind: TACLFlowPaletteKind; out ASize: TSize);
var
  LNode: TACLFlowNode;
begin
  // A card that belongs to no diagram, built by the application as the real one will be:
  // its size is the size of the outline.
  ASize := TSize.Create(acFlowNodeDefaultWidth, acFlowHeaderHeight);
  if FProto = nil then
    FProto := TACLFlowData.Create;
  try
    FProto.Clear;
    LNode := FProto.AddNode(AKind.Kind, AKind.Caption);
    if Assigned(FOnCreateNode) then
      FOnCreateNode(Self, AKind, LNode);
    ASize := TSize.Create(LNode.Width, LNode.Height);
  except
    // The size is only for the look of the drag: the error will show at the drop.
  end;
  FProto.Clear;
end;

function TACLFlowPalette.AddToDiagram(AKind: TACLFlowPaletteKind): TACLFlowNode;
begin
  Result := nil;
  if (FDiagram = nil) or (AKind = nil) or not AKind.Enabled then
    Exit;
  FInitKind := AKind;
  try
    Result := FDiagram.InsertNodeAtCenter(AKind.Kind, AKind.Caption, HandlerInitNode);
  finally
    FInitKind := nil;
  end;
  if (Result <> nil) and Assigned(FOnNodeAdded) then
    FOnNodeAdded(Self, AKind, Result);
end;

function TACLFlowPalette.AddToDiagramAt(AKind: TACLFlowPaletteKind; const AScreenPos: TPoint): TACLFlowNode;
var
  LPoint: TPoint;
  LSize: TSize;
begin
  Result := nil;
  if (FDiagram = nil) or (AKind = nil) or not AKind.Enabled or not FDiagram.HandleAllocated then
    Exit;
  LPoint := FDiagram.ScreenToClient(AScreenPos);
  // The outline answers whether the point is over the canvas.
  MeasureNode(AKind, LSize);
  if not FDiagram.ShowDropGhost(LPoint, AKind.Kind, AKind.Caption, LSize.cx, LSize.cy) then
    Exit;
  FInitKind := AKind;
  try
    Result := FDiagram.InsertNode(AKind.Kind, AKind.Caption, LPoint, HandlerInitNode);
  finally
    FInitKind := nil;
    FDiagram.HideDropGhost;
  end;
  if (Result <> nil) and Assigned(FOnNodeAdded) then
    FOnNodeAdded(Self, AKind, Result);
end;

{$ENDREGION}

{$REGION ' Dragging '}

function TACLFlowPalette.IsDragging: Boolean;
begin
  Result := FDragging;
end;

procedure TACLFlowPalette.DragStart(AKind: TACLFlowPaletteKind);
begin
  FDragging := True;
  FDragKind := AKind;
  FDragOverDiagram := False;
  MeasureNode(AKind, FDragSize);
  if FGhost = nil then
    FGhost := TFlowPaletteGhost.CreateEx(Self);
  Application.CancelHint;
  Invalidate;
end;

procedure TACLFlowPalette.DragMove(const AScreenPos: TPoint);
var
  LScale: Single;
begin
  if not FDragging then
    Exit;
  FDragOverDiagram := (FDiagram <> nil) and FDiagram.HandleAllocated and FDiagram.Showing and
    FDiagram.ShowDropGhost(FDiagram.ScreenToClient(AScreenPos), FDragKind.Kind, FDragKind.Caption,
      FDragSize.cx, FDragSize.cy);
  if FDragOverDiagram then
  begin
    // Over the canvas the outline of the card is the ghost: it shows where the card will land.
    if FGhost.HandleAllocated then
    {$IFDEF FPC}
      FGhost.Visible := False;
    {$ELSE}
      ShowWindow(FGhost.Handle, SW_HIDE);
    {$ENDIF}
    Cursor := crDrag;
  end
  else
  begin
    LScale := GetScale;
    TFlowPaletteGhost(FGhost).MoveTo(Point(AScreenPos.X + Round(12 * LScale), AScreenPos.Y + Round(14 * LScale)),
      Round(Min(190, 48 + 8 * Length(FDragKind.Caption)) * LScale), Round(34 * LScale));
    if ClientRect.Contains(ScreenToClient(AScreenPos)) then
      Cursor := crDrag
    else
      Cursor := crNoDrop;
  end;
end;

procedure TACLFlowPalette.DragFinish(const AScreenPos: TPoint; AAccept: Boolean);
var
  LKind: TACLFlowPaletteKind;
begin
  if not FDragging then
    Exit;
  LKind := FDragKind;
  FDragging := False;
  FDragOverDiagram := False;
  if (FGhost <> nil) and FGhost.HandleAllocated then
  {$IFDEF FPC}
    FGhost.Visible := False;
  {$ELSE}
    ShowWindow(FGhost.Handle, SW_HIDE);
  {$ENDIF}
  Cursor := crDefault;
  try
    // The new card is selected on the canvas: the keyboard follows it there (Delete, Ctrl+Z).
    if AAccept and (AddToDiagramAt(LKind, AScreenPos) <> nil) and FDiagram.CanFocus then
      FDiagram.SetFocus;
  finally
    FDragKind := nil;
    if FDiagram <> nil then
      FDiagram.HideDropGhost;
    Invalidate;
  end;
end;

procedure TACLFlowPalette.CancelDrag;
begin
  FPressIndex := -1;
  DragFinish(Point(0, 0), False);
end;

{$ENDREGION}

{$REGION ' Input '}

procedure TACLFlowPalette.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  LKind: TACLFlowPaletteKind;
begin
  inherited;
  if FDragging then
    CancelDrag;
  if Button <> mbLeft then
    Exit;
  LKind := KindAt(Point(X, Y));
  if (LKind = nil) or not LKind.Enabled then
    Exit;
  ItemIndex := LKind.Index;
  if ssDouble in Shift then
  begin
    FPressIndex := -1;
    AddToDiagram(LKind);
  end
  else
  begin
    FPressIndex := LKind.Index;
    FPressPos := Point(X, Y);
    Invalidate;
  end;
end;

procedure TACLFlowPalette.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  LKind: TACLFlowPaletteKind;
begin
  inherited;
  if FDragging then
    DragMove(ClientToScreen(Point(X, Y)))
  else if (FPressIndex >= 0) and (ssLeft in Shift) then
  begin
    if (Abs(X - FPressPos.X) > 4) or (Abs(Y - FPressPos.Y) > 4) then
    begin
      if FPressIndex < FKinds.Count then
      begin
        DragStart(FKinds[FPressIndex]);
        DragMove(ClientToScreen(Point(X, Y)));
      end;
      FPressIndex := -1;
    end;
  end
  else
  begin
    LKind := KindAt(Point(X, Y));
    if LKind <> nil then
      SetHotIndex(LKind.Index)
    else
      SetHotIndex(-1);
  end;
end;

procedure TACLFlowPalette.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if Button = mbLeft then
  begin
    if FDragging then
      DragFinish(ClientToScreen(Point(X, Y)), True);
    if FPressIndex >= 0 then
    begin
      FPressIndex := -1;
      Invalidate;
    end;
  end;
end;

function TACLFlowPalette.MouseWheel(Direction: TACLMouseWheelDirection;
  Shift: TShiftState; const MousePos: TPoint): Boolean;
var
  LStep: Integer;
begin
  Result := True;
  LStep := Round((CurrentItemHeight + ItemGap) * GetScale);
  if Direction = mwdUp then
    SetScrollPos(FScrollPos - LStep)
  else
    SetScrollPos(FScrollPos + LStep);
end;

procedure TACLFlowPalette.KeyDown(var Key: Word; Shift: TShiftState);
var
  LIndex, LPage: Integer;
begin
  inherited;
  if Key = VK_ESCAPE then
  begin
    if FDragging or (FPressIndex >= 0) then
    begin
      CancelDrag;
      Invalidate;
      Key := 0;
    end;
    Exit;
  end;
  if FDragging or (FKinds.Count = 0) then
    Exit;
  LIndex := FItemIndex;
  LPage := Max(1, Floor(ViewRect.Height / ((CurrentItemHeight + ItemGap) * GetScale)) - 1);
  case Key of
    VK_UP:
      LIndex := Max(LIndex - 1, 0);
    VK_DOWN:
      LIndex := Min(LIndex + 1, FKinds.Count - 1);
    VK_HOME:
      LIndex := 0;
    VK_END:
      LIndex := FKinds.Count - 1;
    VK_PRIOR:
      LIndex := Max(LIndex - LPage, 0);
    VK_NEXT:
      LIndex := Min(LIndex + LPage, FKinds.Count - 1);
    VK_RETURN, VK_SPACE:
      begin
        AddToDiagram(SelectedKind);
        Key := 0;
        Exit;
      end;
  else
    Exit;
  end;
  Key := 0;
  ItemIndex := LIndex;
end;

procedure TACLFlowPalette.DoGetHint(const P: TPoint; var AHint: string);
var
  LKind: TACLFlowPaletteKind;
begin
  LKind := KindAt(P);
  if LKind <> nil then
  begin
    if FCompact and (LKind.Description <> '') then
      AHint := LKind.Caption + ': ' + LKind.Description
    else if FCompact then
      AHint := LKind.Caption
    else
      AHint := LKind.Description;
  end;
  inherited;
end;

procedure TACLFlowPalette.FocusChanged;
begin
  inherited;
  if (FItemIndex < 0) and Focused and (FKinds.Count > 0) then
    FItemIndex := 0;
  Invalidate;
end;

procedure TACLFlowPalette.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  SetHotIndex(-1);
end;

procedure TACLFlowPalette.WMCaptureChanged(var Message: TMessage);
begin
  inherited;
  // Another window took the mouse (Alt+Tab, a dialog): the drag is over.
  if FDragging and HandleAllocated and (HWND(Message.LParam) <> Handle) then
    CancelDrag;
end;

procedure TACLFlowPalette.WMLButtonUp(var Message: TWMLButtonUp);
begin
  // The drop is done here and not in MouseUp: the VCL lets go of the mouse before it calls MouseUp,
  // and letting go of the mouse cancels a drag.
  if FDragging then
    DragFinish(ClientToScreen(SmallPointToPoint(Message.Pos)), True);
  inherited;
end;

procedure TACLFlowPalette.WMGetDlgCode(var Message: TWMGetDlgCode);
begin
  Message.Result := DLGC_WANTARROWS;
  // Escape belongs to the palette only while it has something to cancel.
  if FDragging then
    Message.Result := Message.Result or DLGC_WANTALLKEYS;
end;

procedure TACLFlowPalette.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FDiagram) then
  begin
    FDragging := False;
    FDiagram := nil;
  end;
end;

{$ENDREGION}

{$REGION ' Properties '}

procedure TACLFlowPalette.SetBorders(AValue: TACLBorders);
begin
  if FBorders <> AValue then
  begin
    FBorders := AValue;
    UpdateScrollBar;
    Invalidate;
  end;
end;

procedure TACLFlowPalette.SetCompact(AValue: Boolean);
begin
  if FCompact <> AValue then
  begin
    if FDragging then
      CancelDrag;
    FCompact := AValue;
    FScrollPos := 0;
    UpdateScrollBar;
    Invalidate;
  end;
end;

procedure TACLFlowPalette.SetDiagram(AValue: TACLFlowDiagram);
begin
  if FDiagram <> AValue then
  begin
    if FDragging then
      CancelDrag;
    if FDiagram <> nil then
      FDiagram.RemoveFreeNotification(Self);
    FDiagram := AValue;
    if FDiagram <> nil then
      FDiagram.FreeNotification(Self);
  end;
end;

procedure TACLFlowPalette.SetHotIndex(AValue: Integer);
begin
  if FHotIndex <> AValue then
  begin
    FHotIndex := AValue;
    if ShowHint then
      Application.CancelHint;
    Invalidate;
  end;
end;

procedure TACLFlowPalette.SetItemIndex(AValue: Integer);
begin
  AValue := EnsureRange(AValue, -1, FKinds.Count - 1);
  if FItemIndex <> AValue then
  begin
    FItemIndex := AValue;
    if HandleAllocated then
      MakeVisible(SelectedKind);
    Invalidate;
    if Assigned(FOnSelectionChanged) and not (csDestroying in ComponentState) then
      FOnSelectionChanged(Self);
  end;
end;

procedure TACLFlowPalette.SetKinds(AValue: TACLFlowPaletteKinds);
begin
  FKinds.Assign(AValue);
end;

procedure TACLFlowPalette.SetStyle(AValue: TACLStyleFlowDiagram);
begin
  FStyle.Assign(AValue);
end;

procedure TACLFlowPalette.SetStyleScrollBox(AValue: TACLStyleScrollBox);
begin
  FStyleScrollBox.Assign(AValue);
end;

{$ENDREGION}

end.
