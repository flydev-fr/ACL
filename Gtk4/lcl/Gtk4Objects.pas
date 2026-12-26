unit Gtk4Objects;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, FPImage, LCLType, GraphType, IntfGraphics, gtk4, Gtk4Proc, Gtk4Stats;

type
  TGtk4GdiObject = class
  private
    FDeletePending: Boolean;
    FSelectCount: Integer;
    FStock: Boolean;
  public
    constructor Create;
    destructor Destroy; override;
    function Delete: Boolean;
    procedure Deselect;
    procedure Select;
    property SelectCount: Integer read FSelectCount;
    property Stock: Boolean read FStock write FStock;
  end;

  TGtk4Pen = class(TGtk4GdiObject)
  public
    Color: TColorRef;
    EndCap: Cardinal;
    Geometric: Boolean;
    Join: Cardinal;
    Style: Cardinal;
    Width: Integer;
    constructor Create(AStyle: Cardinal; AWidth: Integer; AColor: TColorRef);
  end;

  TGtk4Bitmap = class;

  TGtk4Brush = class(TGtk4GdiObject)
  public
    Color: TColorRef;
    Pattern: Pcairo_pattern_t;
    Style: Cardinal;
    constructor Create(AStyle: Cardinal; AColor: TColorRef);
    constructor CreatePattern(ABitmap: TGtk4Bitmap);
    destructor Destroy; override;
  end;

  TGtk4Font = class(TGtk4GdiObject)
  public
    Attributes: PPangoAttrList;
    Description: PPangoFontDescription;
    FamilyName: string;
    LogFont: TLogFont;
    PixelSize: Integer;
    constructor Create(const ALogFont: TLogFont; const ALongName: string);
    destructor Destroy; override;
  end;

  TGtk4Bitmap = class(TGtk4GdiObject)
  public
    Depth: Integer;
    Height: Integer;
    Surface: Pcairo_surface_t;
    Width: Integer;
    constructor Create(AWidth, AHeight, ADepth: Integer);
    constructor CreateForData(AData: Pointer; AWidth, AHeight: Integer);
    destructor Destroy; override;
  end;

  TGtk4Region = class(TGtk4GdiObject)
  public
    Region: Pcairo_region_t;
    constructor Create;
    constructor CreateOwned(ARegion: Pcairo_region_t);
    constructor CreateRect(const ARect: TRect);
    destructor Destroy; override;
    function Kind: Integer;
  end;

  TGtk4DCState = record
    BkColor: TColorRef;
    BkMode: Integer;
    Brush: TGtk4Brush;
    Clip: Pcairo_region_t;
    Font: TGtk4Font;
    Pen: TGtk4Pen;
    PenPos: TPoint;
    TextColor: TColorRef;
    ViewportOrg: TPoint;
    WindowOrg: TPoint;
  end;

  TGtk4DeviceContext = class
  private
    FBaseMatrix: cairo_matrix_t;
    FBitmap: TGtk4Bitmap;
    FBkColor: TColorRef;
    FBkMode: Integer;
    FBounds: TRect;
    FBrush: TGtk4Brush;
    FCairo: Pcairo_t;
    FClip: Pcairo_region_t;
    FPaintClip: Pcairo_region_t;
    FDefaultBitmap: TGtk4Bitmap;
    FFont: TGtk4Font;
    FLayout: PPangoLayout;
    FLayoutFont: TGtk4Font;
    FMemory: Boolean;
    FOwner: TObject;
    FOwnsCairo: Boolean;
    FPen: TGtk4Pen;
    FPenPos: TPoint;
    FStates: array of TGtk4DCState;
    FTextColor: TColorRef;
    FViewportOrg: TPoint;
    FWidget: PGtkWidget;
    FWindowOrg: TPoint;
    function ApplyBrush(ABrush: TGtk4Brush): Boolean;
    function ApplyPen: Boolean;
    procedure ClipChanged;
    function ClipOrBounds: Pcairo_region_t;
    function GetLayout: PPangoLayout;
    function GetOffset: TPoint;
    function PenOffset: Double;
    procedure ReleaseCairo;
    procedure ResetLayout;
    procedure SetBitmap(ABitmap: TGtk4Bitmap);
    procedure SetCairo(ACairo: Pcairo_t; AOwns: Boolean; AWidth, AHeight: Integer);
    procedure ShapePath(AEllipse: Boolean; X1, Y1, X2, Y2: Integer; AInset: Double; ARadiusX: Double = 0; ARadiusY: Double = 0);
  public
    constructor Create(ACairo: Pcairo_t; AWidget: PGtkWidget; AWidth, AHeight: Integer);
    constructor CreateMemory;
    destructor Destroy; override;
    procedure ApplyClip;
    procedure ApplyTransform;
    function CombineClip(ARegion: Pcairo_region_t; AMode: Integer): Integer;
    function ClipRectangle(const ARect: TRect; AExclude: Boolean): Integer;
    procedure DrawSurface(ASurface: Pcairo_surface_t; X, Y, AWidth, AHeight, XSrc, YSrc, ASrcWidth, ASrcHeight: Integer);
    function DrawText(AStr: PChar; ACount: Integer; var ARect: TRect; AFlags: Cardinal): Integer;
    procedure Ellipse(X1, Y1, X2, Y2: Integer);
    procedure FillRect(const ARect: TRect; ABrush: TGtk4Brush);
    procedure FillRegion(ARegion: Pcairo_region_t; ABrush: TGtk4Brush);
    procedure FrameRect(const ARect: TRect; ABrush: TGtk4Brush);
    function GetClipBox(out ARect: TRect): Integer;
    procedure SetPaintClip(ARegion: Pcairo_region_t);
    function GetPixel(X, Y: Integer): TColorRef;
    procedure LineTo(X, Y: Integer);
    procedure MoveTo(X, Y: Integer);
    procedure PolyBezier(APoints: PPoint; ACount: Integer; AFilled, AContinuous: Boolean);
    procedure Polygon(APoints: PPoint; ACount: Integer; AWinding: Boolean);
    procedure Polyline(APoints: PPoint; ACount: Integer);
    procedure RadialArc(ALeft, ATop, ARight, ABottom: Integer; AAngle1, AAngle2: Double; AKind: Integer);
    procedure Rectangle(X1, Y1, X2, Y2: Integer);
    function RestoreState(AIndex: Integer): Boolean;
    procedure RoundRect(X1, Y1, X2, Y2, ARadiusX, ARadiusY: Integer);
    function SaveState: Integer;
    function SelectObject(AObject: TGtk4GdiObject): TGtk4GdiObject;
    procedure SetPixel(X, Y: Integer; AColor: TColorRef);
    procedure SetViewportOrg(const APoint: TPoint);
    procedure SetWindowOrg(const APoint: TPoint);
    function Surface: Pcairo_surface_t;
    function TextExtent(AStr: PChar; ACount: Integer): TSize;
    procedure TextMetrics(out AMetrics: TTextMetric);
    procedure TextOut(X, Y: Integer; AStr: PChar; ACount: Integer; AOptions: Cardinal; ARect: PRect);
    function TextPartialWidths(AStr: PChar; ACount: Integer; AWidths: PInteger): Boolean;
  public
    Screen: Boolean;
    property Bitmap: TGtk4Bitmap read FBitmap;
    property BkColor: TColorRef read FBkColor write FBkColor;
    property BkMode: Integer read FBkMode write FBkMode;
    property Bounds: TRect read FBounds;
    property Brush: TGtk4Brush read FBrush;
    property Cairo: Pcairo_t read FCairo;
    property Clip: Pcairo_region_t read FClip;
    property Font: TGtk4Font read FFont;
    property IsMemory: Boolean read FMemory;
    property Offset: TPoint read GetOffset;
    property Owner: TObject read FOwner write FOwner;
    property Pen: TGtk4Pen read FPen;
    property PenPos: TPoint read FPenPos write FPenPos;
    property TextColor: TColorRef read FTextColor write FTextColor;
    property ViewportOrg: TPoint read FViewportOrg;
    property Widget: PGtkWidget read FWidget;
    property WindowOrg: TPoint read FWindowOrg;
  end;

function Gtk4StockBrush(AStyle: Cardinal; AColor: TColorRef): TGtk4Brush;
function Gtk4StockPen(AStyle: Cardinal; AColor: TColorRef): TGtk4Pen;
function Gtk4StockFont: TGtk4Font;
function Gtk4FontOptions: Pcairo_font_options_t;
function Gtk4IsGdiObject(AHandle: PtrUInt): Boolean;
function Gtk4IsDeviceContext(AHandle: PtrUInt): Boolean;
procedure Gtk4FreeStockObjects;

procedure Gtk4RawImageDescription(out ADesc: TRawImageDescription; AWidth, AHeight, ADepth: Integer);
function Gtk4BitmapFromRawImage(const ARawImage: TRawImage): TGtk4Bitmap;
function Gtk4RawImageFromSurface(out ARawImage: TRawImage; ASurface: Pcairo_surface_t; ADepth: Integer; ARect: PRect): Boolean;
function Gtk4RegionRect(const ARect: TRect): cairo_rectangle_int_t;
function Gtk4EllipseRegion(const ARect: TRect): Pcairo_region_t;
function Gtk4RoundRectRegion(const ARect: TRect; AEllipseWidth, AEllipseHeight: Integer): Pcairo_region_t;
function Gtk4PolygonRegion(APoints: PPoint; ACount: Integer; AWinding: Boolean): Pcairo_region_t;

type
  TGtk4CaptureScreen = function(const ARect: TRect): Pcairo_surface_t;

var
  Gtk4CaptureScreen: TGtk4CaptureScreen;

implementation

const
  DT_PATH_ELLIPSIS = $4000;
  DT_WORD_ELLIPSIS = $40000;

var
  FObjects: TFPList;
  FContexts: TFPList;
  FStockObjects: TFPList;
  FStockFont: TGtk4Font;
  FFontOptions: Pcairo_font_options_t;

function Gtk4IsGdiObject(AHandle: PtrUInt): Boolean;
begin
  Result := (AHandle > $FFFF) and (FObjects <> nil) and (FObjects.IndexOf(Pointer(AHandle)) >= 0);
end;

function Gtk4IsDeviceContext(AHandle: PtrUInt): Boolean;
begin
  Result := (AHandle > $FFFF) and (FContexts <> nil) and (FContexts.IndexOf(Pointer(AHandle)) >= 0);
end;

procedure RegisterObject(AObject: TObject);
begin
  if FObjects = nil then
    FObjects := TFPList.Create;
  FObjects.Add(AObject);
end;

procedure UnregisterObject(AObject: TObject);
begin
  if FObjects <> nil then
    FObjects.Remove(AObject);
end;

function Gtk4RegionRect(const ARect: TRect): cairo_rectangle_int_t;
begin
  Result.x := Min(ARect.Left, ARect.Right);
  Result.y := Min(ARect.Top, ARect.Bottom);
  Result.width := Abs(ARect.Right - ARect.Left);
  Result.height := Abs(ARect.Bottom - ARect.Top);
end;

function ShapeBegin(const ARect: TRect; out ASurface: Pcairo_surface_t): Pcairo_t;
begin
  ASurface := cairo_image_surface_create(CAIRO_FORMAT_A1, ARect.Right - ARect.Left, ARect.Bottom - ARect.Top);
  Result := cairo_create(ASurface);
  cairo_set_antialias(Result, CAIRO_ANTIALIAS_NONE);
  cairo_translate(Result, -ARect.Left, -ARect.Top);
end;

function ShapeEnd(const ARect: TRect; ASurface: Pcairo_surface_t; ACairo: Pcairo_t): Pcairo_region_t;
begin
  cairo_fill(ACairo);
  cairo_destroy(ACairo);
  cairo_surface_flush(ASurface);
  Result := gdk_cairo_region_create_from_surface(ASurface);
  cairo_surface_destroy(ASurface);
  cairo_region_translate(Result, ARect.Left, ARect.Top);
end;

procedure ShapeArc(ACairo: Pcairo_t; ACenterX, ACenterY, ARadiusX, ARadiusY, AAngle1, AAngle2: Double);
begin
  cairo_save(ACairo);
  cairo_translate(ACairo, ACenterX, ACenterY);
  cairo_scale(ACairo, ARadiusX, ARadiusY);
  cairo_arc(ACairo, 0, 0, 1, AAngle1, AAngle2);
  cairo_restore(ACairo);
end;

function NormalRect(const ARect: TRect): TRect;
begin
  Result := Rect(Min(ARect.Left, ARect.Right), Min(ARect.Top, ARect.Bottom), Max(ARect.Left, ARect.Right),
    Max(ARect.Top, ARect.Bottom));
end;

function Gtk4EllipseRegion(const ARect: TRect): Pcairo_region_t;
var
  LCairo: Pcairo_t;
  LRect: TRect;
  LSurface: Pcairo_surface_t;
begin
  LRect := NormalRect(ARect);
  if (LRect.Right - LRect.Left < 1) or (LRect.Bottom - LRect.Top < 1) then
    Exit(cairo_region_create);
  LCairo := ShapeBegin(LRect, LSurface);
  ShapeArc(LCairo, (LRect.Left + LRect.Right) / 2, (LRect.Top + LRect.Bottom) / 2, (LRect.Right - LRect.Left) / 2,
    (LRect.Bottom - LRect.Top) / 2, 0, 2 * Pi);
  Result := ShapeEnd(LRect, LSurface, LCairo);
end;

function Gtk4RoundRectRegion(const ARect: TRect; AEllipseWidth, AEllipseHeight: Integer): Pcairo_region_t;
var
  LCairo: Pcairo_t;
  LRadiusX: Double;
  LRadiusY: Double;
  LRect: TRect;
  LRegionRect: cairo_rectangle_int_t;
  LSurface: Pcairo_surface_t;
begin
  LRect := NormalRect(ARect);
  if (LRect.Right - LRect.Left < 1) or (LRect.Bottom - LRect.Top < 1) then
    Exit(cairo_region_create);
  LRadiusX := Min(Abs(AEllipseWidth), LRect.Right - LRect.Left) / 2;
  LRadiusY := Min(Abs(AEllipseHeight), LRect.Bottom - LRect.Top) / 2;
  if (LRadiusX < 1) or (LRadiusY < 1) then
  begin
    LRegionRect := Gtk4RegionRect(LRect);
    Exit(cairo_region_create_rectangle(@LRegionRect));
  end;
  LCairo := ShapeBegin(LRect, LSurface);
  ShapeArc(LCairo, LRect.Left + LRadiusX, LRect.Top + LRadiusY, LRadiusX, LRadiusY, Pi, 1.5 * Pi);
  ShapeArc(LCairo, LRect.Right - LRadiusX, LRect.Top + LRadiusY, LRadiusX, LRadiusY, 1.5 * Pi, 2 * Pi);
  ShapeArc(LCairo, LRect.Right - LRadiusX, LRect.Bottom - LRadiusY, LRadiusX, LRadiusY, 0, 0.5 * Pi);
  ShapeArc(LCairo, LRect.Left + LRadiusX, LRect.Bottom - LRadiusY, LRadiusX, LRadiusY, 0.5 * Pi, Pi);
  cairo_close_path(LCairo);
  Result := ShapeEnd(LRect, LSurface, LCairo);
end;

function Gtk4PolygonRegion(APoints: PPoint; ACount: Integer; AWinding: Boolean): Pcairo_region_t;
var
  I: Integer;
  LCairo: Pcairo_t;
  LRect: TRect;
  LSurface: Pcairo_surface_t;
begin
  if (APoints = nil) or (ACount < 3) then
    Exit(cairo_region_create);
  LRect := Rect(APoints[0].X, APoints[0].Y, APoints[0].X, APoints[0].Y);
  for I := 1 to ACount - 1 do
  begin
    LRect.Left := Min(LRect.Left, APoints[I].X);
    LRect.Top := Min(LRect.Top, APoints[I].Y);
    LRect.Right := Max(LRect.Right, APoints[I].X);
    LRect.Bottom := Max(LRect.Bottom, APoints[I].Y);
  end;
  if (LRect.Right - LRect.Left < 1) or (LRect.Bottom - LRect.Top < 1) then
    Exit(cairo_region_create);
  LCairo := ShapeBegin(LRect, LSurface);
  if AWinding then
    cairo_set_fill_rule(LCairo, CAIRO_FILL_RULE_WINDING)
  else
    cairo_set_fill_rule(LCairo, CAIRO_FILL_RULE_EVEN_ODD);
  cairo_move_to(LCairo, APoints[0].X, APoints[0].Y);
  for I := 1 to ACount - 1 do
    cairo_line_to(LCairo, APoints[I].X, APoints[I].Y);
  cairo_close_path(LCairo);
  Result := ShapeEnd(LRect, LSurface, LCairo);
end;

function Gtk4FontOptions: Pcairo_font_options_t;
begin
  if FFontOptions = nil then
  begin
    FFontOptions := cairo_font_options_create;
    cairo_font_options_set_hint_metrics(FFontOptions, CAIRO_HINT_METRICS_ON);
    cairo_font_options_set_hint_style(FFontOptions, CAIRO_HINT_STYLE_SLIGHT);
  end;
  Result := FFontOptions;
end;

function StockList: TFPList;
begin
  if FStockObjects = nil then
    FStockObjects := TFPList.Create;
  Result := FStockObjects;
end;

function Gtk4StockBrush(AStyle: Cardinal; AColor: TColorRef): TGtk4Brush;
var
  I: Integer;
begin
  for I := 0 to StockList.Count - 1 do
    if TObject(FStockObjects[I]) is TGtk4Brush then
    begin
      Result := TGtk4Brush(FStockObjects[I]);
      if (Result.Style = AStyle) and (Result.Color = AColor) then
        Exit;
    end;
  Result := TGtk4Brush.Create(AStyle, AColor);
  Result.Stock := True;
  FStockObjects.Add(Result);
end;

function Gtk4StockPen(AStyle: Cardinal; AColor: TColorRef): TGtk4Pen;
var
  I: Integer;
begin
  for I := 0 to StockList.Count - 1 do
    if TObject(FStockObjects[I]) is TGtk4Pen then
    begin
      Result := TGtk4Pen(FStockObjects[I]);
      if (Result.Style = AStyle) and (Result.Color = AColor) then
        Exit;
    end;
  Result := TGtk4Pen.Create(AStyle, 1, AColor);
  Result.Stock := True;
  FStockObjects.Add(Result);
end;

function Gtk4StockFont: TGtk4Font;
var
  LLogFont: TLogFont;
begin
  if FStockFont = nil then
  begin
    FillChar(LLogFont, SizeOf(LLogFont), 0);
    LLogFont.lfWeight := FW_NORMAL;
    FStockFont := TGtk4Font.Create(LLogFont, '');
    FStockFont.Stock := True;
    StockList.Add(FStockFont);
  end;
  Result := FStockFont;
end;

procedure Gtk4FreeStockObjects;
var
  I: Integer;
begin
  if FStockObjects <> nil then
  begin
    for I := 0 to FStockObjects.Count - 1 do
      TObject(FStockObjects[I]).Free;
    FreeAndNil(FStockObjects);
  end;
  FStockFont := nil;
  if FFontOptions <> nil then
  begin
    cairo_font_options_destroy(FFontOptions);
    FFontOptions := nil;
  end;
end;

constructor TGtk4GdiObject.Create;
begin
  inherited Create;
  RegisterObject(Self);
end;

destructor TGtk4GdiObject.Destroy;
begin
  UnregisterObject(Self);
  inherited Destroy;
end;

function TGtk4GdiObject.Delete: Boolean;
begin
  Result := not FStock;
  if FStock then
    Exit;
  if FSelectCount > 0 then
    FDeletePending := True
  else
    Free;
end;

procedure TGtk4GdiObject.Deselect;
begin
  Dec(FSelectCount);
  if (FSelectCount <= 0) and FDeletePending then
    Free;
end;

procedure TGtk4GdiObject.Select;
begin
  Inc(FSelectCount);
end;

constructor TGtk4Pen.Create(AStyle: Cardinal; AWidth: Integer; AColor: TColorRef);
begin
  inherited Create;
  Style := AStyle and PS_STYLE_MASK;
  Geometric := AStyle and PS_TYPE_MASK = PS_GEOMETRIC;
  EndCap := AStyle and PS_ENDCAP_MASK;
  Join := AStyle and PS_JOIN_MASK;
  Width := AWidth;
  Color := AColor;
end;

constructor TGtk4Brush.Create(AStyle: Cardinal; AColor: TColorRef);
begin
  inherited Create;
  Style := AStyle;
  Color := AColor;
end;

constructor TGtk4Brush.CreatePattern(ABitmap: TGtk4Bitmap);
begin
  Create(BS_PATTERN, 0);
  if (ABitmap <> nil) and (ABitmap.Surface <> nil) then
  begin
    Pattern := cairo_pattern_create_for_surface(ABitmap.Surface);
    cairo_pattern_set_extend(Pattern, CAIRO_EXTEND_REPEAT);
  end;
end;

destructor TGtk4Brush.Destroy;
begin
  if Pattern <> nil then
    cairo_pattern_destroy(Pattern);
  inherited Destroy;
end;

constructor TGtk4Font.Create(const ALogFont: TLogFont; const ALongName: string);
var
  LAttr: PPangoAttribute;
  LDefaultSize: Integer;
  LName: string;
begin
  inherited Create;
  LogFont := ALogFont;
  LName := ALongName;
  if LName = '' then
    LName := ALogFont.lfFaceName;
  if (LName = '') or SameText(LName, 'default') then
    LName := Gtk4DefaultFontName(LDefaultSize)
  else
    Gtk4DefaultFontName(LDefaultSize);
  if ALogFont.lfHeight < 0 then
    PixelSize := -ALogFont.lfHeight
  else if ALogFont.lfHeight > 0 then
    PixelSize := Max(1, Round(ALogFont.lfHeight * 0.8))
  else
    PixelSize := LDefaultSize;
  FamilyName := LName;
  Description := pango_font_description_new;
  pango_font_description_set_family(Description, PAnsiChar(LName));
  pango_font_description_set_absolute_size(Description, Double(PixelSize) * PANGO_SCALE);
  if ALogFont.lfWeight > 0 then
    pango_font_description_set_weight(Description, PangoWeight(ALogFont.lfWeight));
  if ALogFont.lfItalic <> 0 then
    pango_font_description_set_style(Description, PANGO_STYLE_ITALIC);
  if (ALogFont.lfUnderline <> 0) or (ALogFont.lfStrikeOut <> 0) then
  begin
    Attributes := pango_attr_list_new;
    if ALogFont.lfUnderline <> 0 then
    begin
      LAttr := pango_attr_underline_new(PANGO_UNDERLINE_SINGLE);
      LAttr^.start_index := 0;
      LAttr^.end_index := High(Cardinal);
      pango_attr_list_insert(Attributes, LAttr);
    end;
    if ALogFont.lfStrikeOut <> 0 then
    begin
      LAttr := pango_attr_strikethrough_new(1);
      LAttr^.start_index := 0;
      LAttr^.end_index := High(Cardinal);
      pango_attr_list_insert(Attributes, LAttr);
    end;
  end;
end;

destructor TGtk4Font.Destroy;
begin
  if Attributes <> nil then
    pango_attr_list_unref(Attributes);
  if Description <> nil then
    pango_font_description_free(Description);
  inherited Destroy;
end;

constructor TGtk4Bitmap.Create(AWidth, AHeight, ADepth: Integer);
begin
  inherited Create;
  Width := Max(AWidth, 0);
  Height := Max(AHeight, 0);
  Depth := ADepth;
  Gtk4Count(gcSurfaces);
  Gtk4Count(gcSurfacePixels, Int64(Max(Width, 1)) * Max(Height, 1));
  if Depth = 32 then
    Surface := cairo_image_surface_create(CAIRO_FORMAT_ARGB32, Max(Width, 1), Max(Height, 1))
  else
    Surface := cairo_image_surface_create(CAIRO_FORMAT_RGB24, Max(Width, 1), Max(Height, 1));
end;

constructor TGtk4Bitmap.CreateForData(AData: Pointer; AWidth, AHeight: Integer);
begin
  if (AData = nil) or (AWidth <= 0) or (AHeight <= 0) then
  begin
    Create(AWidth, AHeight, 32);
    Exit;
  end;
  inherited Create;
  Width := AWidth;
  Height := AHeight;
  Depth := 32;
  Surface := cairo_image_surface_create_for_data(AData, CAIRO_FORMAT_ARGB32, AWidth, AHeight, AWidth * 4);
end;

destructor TGtk4Bitmap.Destroy;
begin
  if Surface <> nil then
    cairo_surface_destroy(Surface);
  inherited Destroy;
end;

constructor TGtk4Region.Create;
begin
  inherited Create;
  Region := cairo_region_create;
end;

constructor TGtk4Region.CreateOwned(ARegion: Pcairo_region_t);
begin
  inherited Create;
  Region := ARegion;
end;

constructor TGtk4Region.CreateRect(const ARect: TRect);
var
  LRect: cairo_rectangle_int_t;
begin
  inherited Create;
  LRect := Gtk4RegionRect(ARect);
  Region := cairo_region_create_rectangle(@LRect);
end;

destructor TGtk4Region.Destroy;
begin
  if Region <> nil then
    cairo_region_destroy(Region);
  inherited Destroy;
end;

function RegionKind(ARegion: Pcairo_region_t): Integer;
begin
  if ARegion = nil then
    Result := ERROR
  else
    case cairo_region_num_rectangles(ARegion) of
      0: Result := NULLREGION;
      1: Result := SIMPLEREGION;
    else
      Result := COMPLEXREGION;
    end;
end;

function TGtk4Region.Kind: Integer;
begin
  Result := RegionKind(Region);
end;

constructor TGtk4DeviceContext.Create(ACairo: Pcairo_t; AWidget: PGtkWidget; AWidth, AHeight: Integer);
begin
  inherited Create;
  if FContexts = nil then
    FContexts := TFPList.Create;
  FContexts.Add(Self);
  Gtk4Count(gcContexts);
  FWidget := AWidget;
  FBkColor := $FFFFFF;
  FBkMode := TRANSPARENT;
  FPen := Gtk4StockPen(PS_SOLID, 0);
  FPen.Select;
  FBrush := Gtk4StockBrush(BS_SOLID, $FFFFFF);
  FBrush.Select;
  FFont := Gtk4StockFont;
  FFont.Select;
  if ACairo <> nil then
    SetCairo(ACairo, False, AWidth, AHeight);
end;

constructor TGtk4DeviceContext.CreateMemory;
begin
  Create(nil, nil, 0, 0);
  FMemory := True;
  FDefaultBitmap := TGtk4Bitmap.Create(1, 1, 32);
  FDefaultBitmap.Stock := True;
  SetBitmap(FDefaultBitmap);
end;

destructor TGtk4DeviceContext.Destroy;
var
  I: Integer;
begin
  FContexts.Remove(Self);
  for I := 0 to High(FStates) do
  begin
    FStates[I].Pen.Deselect;
    FStates[I].Brush.Deselect;
    FStates[I].Font.Deselect;
    if FStates[I].Clip <> nil then
      cairo_region_destroy(FStates[I].Clip);
  end;
  FStates := nil;
  ReleaseCairo;
  if FClip <> nil then
    cairo_region_destroy(FClip);
  if FPaintClip <> nil then
    cairo_region_destroy(FPaintClip);
  FPen.Deselect;
  FBrush.Deselect;
  FFont.Deselect;
  if FBitmap <> nil then
    FBitmap.Deselect;
  FDefaultBitmap.Free;
  inherited Destroy;
end;

procedure TGtk4DeviceContext.ReleaseCairo;
begin
  if FLayout <> nil then
  begin
    g_object_unref(FLayout);
    FLayout := nil;
  end;
  FLayoutFont := nil;
  if (FCairo <> nil) and FOwnsCairo then
    cairo_destroy(FCairo);
  FCairo := nil;
end;

procedure TGtk4DeviceContext.SetCairo(ACairo: Pcairo_t; AOwns: Boolean; AWidth, AHeight: Integer);
begin
  ReleaseCairo;
  FCairo := ACairo;
  FOwnsCairo := AOwns;
  FBounds := Rect(0, 0, AWidth, AHeight);
  cairo_get_matrix(FCairo, @FBaseMatrix);
  ApplyTransform;
  ApplyClip;
end;

procedure TGtk4DeviceContext.SetBitmap(ABitmap: TGtk4Bitmap);
begin
  if FBitmap <> nil then
  begin
    cairo_surface_flush(FBitmap.Surface);
    FBitmap.Deselect;
  end;
  FBitmap := ABitmap;
  FBitmap.Select;
  SetCairo(cairo_create(FBitmap.Surface), True, FBitmap.Width, FBitmap.Height);
end;

function TGtk4DeviceContext.Surface: Pcairo_surface_t;
begin
  if FCairo <> nil then
    Result := cairo_get_target(FCairo)
  else
    Result := nil;
end;

function TGtk4DeviceContext.GetOffset: TPoint;
begin
  Result.X := FViewportOrg.X - FWindowOrg.X;
  Result.Y := FViewportOrg.Y - FWindowOrg.Y;
end;

procedure TGtk4DeviceContext.ApplyTransform;
begin
  cairo_set_matrix(FCairo, @FBaseMatrix);
  cairo_translate(FCairo, FViewportOrg.X - FWindowOrg.X, FViewportOrg.Y - FWindowOrg.Y);
end;

procedure TGtk4DeviceContext.ApplyClip;
var
  I: Integer;
  LCount: Integer;
  LRect: cairo_rectangle_int_t;
begin
  cairo_reset_clip(FCairo);
  if (FClip = nil) and (FPaintClip = nil) then
    Exit;
  cairo_set_matrix(FCairo, @FBaseMatrix);
  if FPaintClip <> nil then
  begin
    cairo_new_path(FCairo);
    for I := 0 to cairo_region_num_rectangles(FPaintClip) - 1 do
    begin
      cairo_region_get_rectangle(FPaintClip, I, @LRect);
      cairo_rectangle(FCairo, LRect.x, LRect.y, LRect.width, LRect.height);
    end;
    cairo_clip(FCairo);
  end;
  if FClip <> nil then
  begin
    cairo_new_path(FCairo);
    LCount := cairo_region_num_rectangles(FClip);
    if LCount = 0 then
      cairo_rectangle(FCairo, 0, 0, 0, 0)
    else
      for I := 0 to LCount - 1 do
      begin
        cairo_region_get_rectangle(FClip, I, @LRect);
        cairo_rectangle(FCairo, LRect.x, LRect.y, LRect.width, LRect.height);
      end;
    cairo_clip(FCairo);
  end;
  ApplyTransform;
end;

procedure TGtk4DeviceContext.SetPaintClip(ARegion: Pcairo_region_t);
begin
  if FPaintClip <> nil then
    cairo_region_destroy(FPaintClip);
  if ARegion <> nil then
    FPaintClip := cairo_region_copy(ARegion)
  else
    FPaintClip := nil;
  ApplyClip;
end;

procedure TGtk4DeviceContext.ClipChanged;
begin
  ApplyClip;
end;

function TGtk4DeviceContext.ClipOrBounds: Pcairo_region_t;
var
  LRect: cairo_rectangle_int_t;
begin
  if FClip <> nil then
    Result := cairo_region_copy(FClip)
  else if FPaintClip <> nil then
    Result := cairo_region_copy(FPaintClip)
  else
  begin
    if IsRectEmpty(FBounds) then
      LRect := Gtk4RegionRect(Rect(-32768, -32768, 32767, 32767))
    else
      LRect := Gtk4RegionRect(FBounds);
    Result := cairo_region_create_rectangle(@LRect);
  end;
end;

function TGtk4DeviceContext.CombineClip(ARegion: Pcairo_region_t; AMode: Integer): Integer;
var
  LNew: Pcairo_region_t;
begin
  if ARegion = nil then
  begin
    if AMode <> RGN_COPY then
      Exit(ERROR);
    if FClip <> nil then
      cairo_region_destroy(FClip);
    FClip := nil;
    ClipChanged;
    Exit(SIMPLEREGION);
  end;
  if AMode = RGN_COPY then
    LNew := cairo_region_copy(ARegion)
  else
  begin
    LNew := ClipOrBounds;
    case AMode of
      RGN_AND: cairo_region_intersect(LNew, ARegion);
      RGN_OR: cairo_region_union(LNew, ARegion);
      RGN_XOR: cairo_region_xor(LNew, ARegion);
      RGN_DIFF: cairo_region_subtract(LNew, ARegion);
    end;
  end;
  if FClip <> nil then
    cairo_region_destroy(FClip);
  FClip := LNew;
  ClipChanged;
  Result := RegionKind(FClip);
end;

function TGtk4DeviceContext.ClipRectangle(const ARect: TRect; AExclude: Boolean): Integer;
var
  LNew: Pcairo_region_t;
  LRect: TRect;
  LRegionRect: cairo_rectangle_int_t;
begin
  LRect := ARect;
  Types.OffsetRect(LRect, Offset.X, Offset.Y);
  LRegionRect := Gtk4RegionRect(LRect);
  LNew := ClipOrBounds;
  if AExclude then
    cairo_region_subtract_rectangle(LNew, @LRegionRect)
  else
    cairo_region_intersect_rectangle(LNew, @LRegionRect);
  if FClip <> nil then
    cairo_region_destroy(FClip);
  FClip := LNew;
  ClipChanged;
  Result := RegionKind(FClip);
end;

function TGtk4DeviceContext.GetClipBox(out ARect: TRect): Integer;
var
  LRect: cairo_rectangle_int_t;
begin
  if FClip <> nil then
  begin
    cairo_region_get_extents(FClip, @LRect);
    ARect := Rect(LRect.x, LRect.y, LRect.x + LRect.width, LRect.y + LRect.height);
    Result := RegionKind(FClip);
    if FPaintClip <> nil then
    begin
      cairo_region_get_extents(FPaintClip, @LRect);
      ARect.Left := Max(ARect.Left, LRect.x);
      ARect.Top := Max(ARect.Top, LRect.y);
      ARect.Right := Min(ARect.Right, LRect.x + LRect.width);
      ARect.Bottom := Min(ARect.Bottom, LRect.y + LRect.height);
      if (ARect.Right <= ARect.Left) or (ARect.Bottom <= ARect.Top) then
      begin
        ARect := Rect(0, 0, 0, 0);
        Result := NULLREGION;
      end;
    end;
  end
  else if FPaintClip <> nil then
  begin
    cairo_region_get_extents(FPaintClip, @LRect);
    ARect := Rect(LRect.x, LRect.y, LRect.x + LRect.width, LRect.y + LRect.height);
    Result := RegionKind(FPaintClip);
  end
  else
  begin
    ARect := FBounds;
    Result := SIMPLEREGION;
  end;
  Types.OffsetRect(ARect, -Offset.X, -Offset.Y);
end;

procedure TGtk4DeviceContext.SetViewportOrg(const APoint: TPoint);
begin
  FViewportOrg := APoint;
  ApplyTransform;
end;

procedure TGtk4DeviceContext.SetWindowOrg(const APoint: TPoint);
begin
  FWindowOrg := APoint;
  ApplyTransform;
end;

function TGtk4DeviceContext.SaveState: Integer;
var
  LState: TGtk4DCState;
begin
  LState.BkColor := FBkColor;
  LState.BkMode := FBkMode;
  LState.Brush := FBrush;
  LState.Font := FFont;
  LState.Pen := FPen;
  LState.PenPos := FPenPos;
  LState.TextColor := FTextColor;
  LState.ViewportOrg := FViewportOrg;
  LState.WindowOrg := FWindowOrg;
  if FClip <> nil then
    LState.Clip := cairo_region_copy(FClip)
  else
    LState.Clip := nil;
  FBrush.Select;
  FFont.Select;
  FPen.Select;
  SetLength(FStates, Length(FStates) + 1);
  FStates[High(FStates)] := LState;
  Result := Length(FStates);
end;

function TGtk4DeviceContext.RestoreState(AIndex: Integer): Boolean;
var
  I: Integer;
  LState: TGtk4DCState;
begin
  if AIndex < 0 then
    AIndex := Length(FStates) + AIndex + 1;
  Result := (AIndex >= 1) and (AIndex <= Length(FStates));
  if not Result then
    Exit;
  for I := High(FStates) downto AIndex do
  begin
    FStates[I].Pen.Deselect;
    FStates[I].Brush.Deselect;
    FStates[I].Font.Deselect;
    if FStates[I].Clip <> nil then
      cairo_region_destroy(FStates[I].Clip);
  end;
  LState := FStates[AIndex - 1];
  SetLength(FStates, AIndex - 1);
  FPen.Deselect;
  FBrush.Deselect;
  FFont.Deselect;
  FPen := LState.Pen;
  FBrush := LState.Brush;
  FFont := LState.Font;
  FLayoutFont := nil;
  FBkColor := LState.BkColor;
  FBkMode := LState.BkMode;
  FPenPos := LState.PenPos;
  FTextColor := LState.TextColor;
  FViewportOrg := LState.ViewportOrg;
  FWindowOrg := LState.WindowOrg;
  if FClip <> nil then
    cairo_region_destroy(FClip);
  FClip := LState.Clip;
  ApplyClip;
  ApplyTransform;
end;

function TGtk4DeviceContext.SelectObject(AObject: TGtk4GdiObject): TGtk4GdiObject;
begin
  Result := nil;
  if AObject is TGtk4Pen then
  begin
    Result := FPen;
    AObject.Select;
    FPen := TGtk4Pen(AObject);
    Result.Deselect;
  end
  else if AObject is TGtk4Brush then
  begin
    Result := FBrush;
    AObject.Select;
    FBrush := TGtk4Brush(AObject);
    Result.Deselect;
  end
  else if AObject is TGtk4Font then
  begin
    Result := FFont;
    AObject.Select;
    FFont := TGtk4Font(AObject);
    FLayoutFont := nil;
    Result.Deselect;
  end
  else if AObject is TGtk4Bitmap then
  begin
    if not FMemory then
      Exit;
    Result := FBitmap;
    if AObject <> FBitmap then
      SetBitmap(TGtk4Bitmap(AObject));
  end
  else if AObject is TGtk4Region then
    CombineClip(TGtk4Region(AObject).Region, RGN_COPY);
end;

function TGtk4DeviceContext.ApplyBrush(ABrush: TGtk4Brush): Boolean;
begin
  Result := (ABrush <> nil) and (ABrush.Style <> BS_NULL);
  if not Result then
    Exit;
  if (ABrush.Style = BS_PATTERN) and (ABrush.Pattern <> nil) then
    cairo_set_source(FCairo, ABrush.Pattern)
  else
    Gtk4SetSourceColor(FCairo, ABrush.Color);
end;

function TGtk4DeviceContext.ApplyPen: Boolean;
const
  DashPatterns: array[PS_DASH..PS_DASHDOTDOT, 0..5] of Double = (
    (3, 1, 0, 0, 0, 0), (1, 1, 0, 0, 0, 0), (3, 1, 1, 1, 0, 0), (3, 1, 1, 1, 1, 1));
  DashCounts: array[PS_DASH..PS_DASHDOTDOT] of Integer = (2, 2, 4, 6);
var
  I: Integer;
  LDashes: array[0..5] of Double;
  LWidth: Integer;
begin
  Result := FPen.Style <> PS_NULL;
  if not Result then
    Exit;
  LWidth := Max(1, FPen.Width);
  Gtk4SetSourceColor(FCairo, FPen.Color);
  cairo_set_line_width(FCairo, LWidth);
  if (FPen.Style >= PS_DASH) and (FPen.Style <= PS_DASHDOTDOT) then
  begin
    for I := 0 to 5 do
      LDashes[I] := DashPatterns[FPen.Style, I] * LWidth;
    cairo_set_dash(FCairo, @LDashes[0], DashCounts[FPen.Style], 0);
  end
  else
    cairo_set_dash(FCairo, nil, 0, 0);
  if LWidth = 1 then
  begin
    cairo_set_line_cap(FCairo, CAIRO_LINE_CAP_SQUARE);
    cairo_set_line_join(FCairo, CAIRO_LINE_JOIN_MITER);
  end
  else
  begin
    case FPen.EndCap of
      PS_ENDCAP_SQUARE: cairo_set_line_cap(FCairo, CAIRO_LINE_CAP_SQUARE);
      PS_ENDCAP_FLAT: cairo_set_line_cap(FCairo, CAIRO_LINE_CAP_BUTT);
    else
      cairo_set_line_cap(FCairo, CAIRO_LINE_CAP_ROUND);
    end;
    case FPen.Join of
      PS_JOIN_BEVEL: cairo_set_line_join(FCairo, CAIRO_LINE_JOIN_BEVEL);
      PS_JOIN_MITER: cairo_set_line_join(FCairo, CAIRO_LINE_JOIN_MITER);
    else
      cairo_set_line_join(FCairo, CAIRO_LINE_JOIN_ROUND);
    end;
  end;
end;

function TGtk4DeviceContext.PenOffset: Double;
begin
  if Odd(Max(1, FPen.Width)) then
    Result := 0.5
  else
    Result := 0;
end;

procedure TGtk4DeviceContext.MoveTo(X, Y: Integer);
begin
  FPenPos := Point(X, Y);
end;

procedure TGtk4DeviceContext.LineTo(X, Y: Integer);
var
  LFrom: TPoint;
  LOffset: Double;
begin
  LFrom := FPenPos;
  FPenPos := Point(X, Y);
  if not ApplyPen then
    Exit;
  LOffset := PenOffset;
  cairo_new_path(FCairo);
  if (Max(1, FPen.Width) = 1) and ((LFrom.X = X) or (LFrom.Y = Y)) then
  begin
    cairo_set_line_cap(FCairo, CAIRO_LINE_CAP_BUTT);
    if LFrom.Y = Y then
    begin
      if X >= LFrom.X then
      begin
        cairo_move_to(FCairo, LFrom.X, Y + 0.5);
        cairo_line_to(FCairo, X, Y + 0.5);
      end
      else
      begin
        cairo_move_to(FCairo, LFrom.X + 1, Y + 0.5);
        cairo_line_to(FCairo, X + 1, Y + 0.5);
      end;
    end
    else if Y >= LFrom.Y then
    begin
      cairo_move_to(FCairo, X + 0.5, LFrom.Y);
      cairo_line_to(FCairo, X + 0.5, Y);
    end
    else
    begin
      cairo_move_to(FCairo, X + 0.5, LFrom.Y + 1);
      cairo_line_to(FCairo, X + 0.5, Y + 1);
    end;
  end
  else
  begin
    if Max(1, FPen.Width) = 1 then
      cairo_set_line_cap(FCairo, CAIRO_LINE_CAP_BUTT);
    cairo_move_to(FCairo, LFrom.X + LOffset, LFrom.Y + LOffset);
    cairo_line_to(FCairo, X + LOffset, Y + LOffset);
  end;
  cairo_stroke(FCairo);
end;

procedure TGtk4DeviceContext.Polyline(APoints: PPoint; ACount: Integer);
var
  I: Integer;
  LOffset: Double;
begin
  if (ACount < 2) or not ApplyPen then
    Exit;
  LOffset := PenOffset;
  cairo_new_path(FCairo);
  cairo_move_to(FCairo, APoints[0].X + LOffset, APoints[0].Y + LOffset);
  for I := 1 to ACount - 1 do
    cairo_line_to(FCairo, APoints[I].X + LOffset, APoints[I].Y + LOffset);
  cairo_stroke(FCairo);
end;

procedure TGtk4DeviceContext.Polygon(APoints: PPoint; ACount: Integer; AWinding: Boolean);
var
  I: Integer;
  LOffset: Double;
begin
  if ACount < 2 then
    Exit;
  if FPen.Style <> PS_NULL then
    LOffset := PenOffset
  else
    LOffset := 0;
  cairo_new_path(FCairo);
  cairo_move_to(FCairo, APoints[0].X + LOffset, APoints[0].Y + LOffset);
  for I := 1 to ACount - 1 do
    cairo_line_to(FCairo, APoints[I].X + LOffset, APoints[I].Y + LOffset);
  cairo_close_path(FCairo);
  if AWinding then
    cairo_set_fill_rule(FCairo, CAIRO_FILL_RULE_WINDING)
  else
    cairo_set_fill_rule(FCairo, CAIRO_FILL_RULE_EVEN_ODD);
  if ApplyBrush(FBrush) then
    cairo_fill_preserve(FCairo);
  if ApplyPen then
    cairo_stroke(FCairo)
  else
    cairo_new_path(FCairo);
  cairo_set_fill_rule(FCairo, CAIRO_FILL_RULE_WINDING);
end;

procedure TGtk4DeviceContext.PolyBezier(APoints: PPoint; ACount: Integer; AFilled, AContinuous: Boolean);
var
  I: Integer;
  LOffset: Double;
begin
  if ACount < 4 then
    Exit;
  LOffset := PenOffset;
  cairo_new_path(FCairo);
  I := 0;
  cairo_move_to(FCairo, APoints[0].X + LOffset, APoints[0].Y + LOffset);
  if AContinuous then
  begin
    I := 1;
    while I + 2 < ACount do
    begin
      cairo_curve_to(FCairo, APoints[I].X + LOffset, APoints[I].Y + LOffset, APoints[I + 1].X + LOffset,
        APoints[I + 1].Y + LOffset, APoints[I + 2].X + LOffset, APoints[I + 2].Y + LOffset);
      Inc(I, 3);
    end;
  end
  else
    while I + 3 < ACount do
    begin
      cairo_move_to(FCairo, APoints[I].X + LOffset, APoints[I].Y + LOffset);
      cairo_curve_to(FCairo, APoints[I + 1].X + LOffset, APoints[I + 1].Y + LOffset, APoints[I + 2].X + LOffset,
        APoints[I + 2].Y + LOffset, APoints[I + 3].X + LOffset, APoints[I + 3].Y + LOffset);
      Inc(I, 4);
    end;
  if AFilled then
  begin
    cairo_close_path(FCairo);
    if ApplyBrush(FBrush) then
      cairo_fill_preserve(FCairo);
  end;
  if ApplyPen then
    cairo_stroke(FCairo)
  else
    cairo_new_path(FCairo);
end;

procedure TGtk4DeviceContext.ShapePath(AEllipse: Boolean; X1, Y1, X2, Y2: Integer; AInset: Double;
  ARadiusX: Double; ARadiusY: Double);
var
  LHeight: Double;
  LLeft: Double;
  LTop: Double;
  LWidth: Double;
begin
  LLeft := Min(X1, X2) + AInset;
  LTop := Min(Y1, Y2) + AInset;
  LWidth := Abs(X2 - X1) - 2 * AInset;
  LHeight := Abs(Y2 - Y1) - 2 * AInset;
  cairo_new_path(FCairo);
  if (LWidth <= 0) or (LHeight <= 0) then
    Exit;
  if AEllipse then
  begin
    cairo_save(FCairo);
    cairo_translate(FCairo, LLeft + LWidth / 2, LTop + LHeight / 2);
    cairo_scale(FCairo, LWidth / 2, LHeight / 2);
    cairo_arc(FCairo, 0, 0, 1, 0, 2 * Pi);
    cairo_close_path(FCairo);
    cairo_restore(FCairo);
  end
  else if (ARadiusX > 0) and (ARadiusY > 0) then
  begin
    ARadiusX := Min(ARadiusX, LWidth / 2);
    ARadiusY := Min(ARadiusY, LHeight / 2);
    cairo_save(FCairo);
    cairo_translate(FCairo, LLeft, LTop);
    cairo_scale(FCairo, ARadiusX, ARadiusY);
    LWidth := LWidth / ARadiusX;
    LHeight := LHeight / ARadiusY;
    cairo_arc(FCairo, 1, 1, 1, Pi, 1.5 * Pi);
    cairo_arc(FCairo, LWidth - 1, 1, 1, 1.5 * Pi, 2 * Pi);
    cairo_arc(FCairo, LWidth - 1, LHeight - 1, 1, 0, 0.5 * Pi);
    cairo_arc(FCairo, 1, LHeight - 1, 1, 0.5 * Pi, Pi);
    cairo_close_path(FCairo);
    cairo_restore(FCairo);
  end
  else
    cairo_rectangle(FCairo, LLeft, LTop, LWidth, LHeight);
end;

procedure TGtk4DeviceContext.Rectangle(X1, Y1, X2, Y2: Integer);
begin
  if ApplyBrush(FBrush) then
  begin
    ShapePath(False, X1, Y1, X2, Y2, 0);
    cairo_fill(FCairo);
  end;
  if ApplyPen then
  begin
    ShapePath(False, X1, Y1, X2, Y2, 0.5);
    cairo_stroke(FCairo);
  end;
end;

procedure TGtk4DeviceContext.RoundRect(X1, Y1, X2, Y2, ARadiusX, ARadiusY: Integer);
begin
  if ApplyBrush(FBrush) then
  begin
    ShapePath(False, X1, Y1, X2, Y2, 0.5, ARadiusX / 2, ARadiusY / 2);
    cairo_fill(FCairo);
  end;
  if ApplyPen then
  begin
    ShapePath(False, X1, Y1, X2, Y2, 0.5, ARadiusX / 2, ARadiusY / 2);
    cairo_stroke(FCairo);
  end;
end;

procedure TGtk4DeviceContext.Ellipse(X1, Y1, X2, Y2: Integer);
begin
  if ApplyBrush(FBrush) then
  begin
    ShapePath(True, X1, Y1, X2, Y2, 0.5);
    cairo_fill(FCairo);
  end;
  if ApplyPen then
  begin
    ShapePath(True, X1, Y1, X2, Y2, 0.5);
    cairo_stroke(FCairo);
  end;
end;

procedure TGtk4DeviceContext.RadialArc(ALeft, ATop, ARight, ABottom: Integer; AAngle1, AAngle2: Double; AKind: Integer);
var
  LHeight: Double;
  LWidth: Double;
begin
  LWidth := Abs(ARight - ALeft) - 1;
  LHeight := Abs(ABottom - ATop) - 1;
  if (LWidth <= 0) or (LHeight <= 0) then
    Exit;
  cairo_new_path(FCairo);
  cairo_save(FCairo);
  cairo_translate(FCairo, Min(ALeft, ARight) + 0.5 + LWidth / 2, Min(ATop, ABottom) + 0.5 + LHeight / 2);
  cairo_scale(FCairo, LWidth / 2, LHeight / 2);
  if AKind = 2 then
    cairo_move_to(FCairo, 0, 0);
  if AAngle2 >= 0 then
    cairo_arc_negative(FCairo, 0, 0, 1, -AAngle1, -(AAngle1 + AAngle2))
  else
    cairo_arc(FCairo, 0, 0, 1, -AAngle1, -(AAngle1 + AAngle2));
  if AKind <> 0 then
    cairo_close_path(FCairo);
  cairo_restore(FCairo);
  if (AKind <> 0) and ApplyBrush(FBrush) then
    cairo_fill_preserve(FCairo);
  if ApplyPen then
    cairo_stroke(FCairo)
  else
    cairo_new_path(FCairo);
end;

procedure TGtk4DeviceContext.FillRect(const ARect: TRect; ABrush: TGtk4Brush);
begin
  if not ApplyBrush(ABrush) then
    Exit;
  cairo_new_path(FCairo);
  cairo_rectangle(FCairo, ARect.Left, ARect.Top, ARect.Right - ARect.Left, ARect.Bottom - ARect.Top);
  cairo_fill(FCairo);
end;

procedure TGtk4DeviceContext.FillRegion(ARegion: Pcairo_region_t; ABrush: TGtk4Brush);
var
  I: Integer;
  LRect: cairo_rectangle_int_t;
begin
  if (ARegion = nil) or not ApplyBrush(ABrush) then
    Exit;
  cairo_new_path(FCairo);
  for I := 0 to cairo_region_num_rectangles(ARegion) - 1 do
  begin
    cairo_region_get_rectangle(ARegion, I, @LRect);
    cairo_rectangle(FCairo, LRect.x, LRect.y, LRect.width, LRect.height);
  end;
  cairo_fill(FCairo);
end;

procedure TGtk4DeviceContext.FrameRect(const ARect: TRect; ABrush: TGtk4Brush);
begin
  if not ApplyBrush(ABrush) then
    Exit;
  if (ARect.Right - ARect.Left < 1) or (ARect.Bottom - ARect.Top < 1) then
    Exit;
  cairo_new_path(FCairo);
  cairo_set_line_width(FCairo, 1);
  cairo_set_dash(FCairo, nil, 0, 0);
  cairo_set_line_join(FCairo, CAIRO_LINE_JOIN_MITER);
  cairo_rectangle(FCairo, ARect.Left + 0.5, ARect.Top + 0.5, ARect.Right - ARect.Left - 1, ARect.Bottom - ARect.Top - 1);
  cairo_stroke(FCairo);
end;

function ImageSurface(ASurface: Pcairo_surface_t): Boolean;
begin
  Result := (ASurface <> nil) and (cairo_surface_get_type(ASurface) = CAIRO_SURFACE_TYPE_IMAGE);
end;

function TGtk4DeviceContext.GetPixel(X, Y: Integer): TColorRef;
var
  LPixel: PCardinal;
  LSurface: Pcairo_surface_t;
begin
  Result := 0;
  LSurface := Surface;
  Inc(X, Offset.X);
  Inc(Y, Offset.Y);
  if not ImageSurface(LSurface) or (X < 0) or (Y < 0) or (X >= cairo_image_surface_get_width(LSurface)) or
    (Y >= cairo_image_surface_get_height(LSurface)) then
    Exit;
  cairo_surface_flush(LSurface);
  LPixel := PCardinal(cairo_image_surface_get_data(LSurface) + Y * cairo_image_surface_get_stride(LSurface) + X * 4);
  Result := ((LPixel^ shr 16) and $FF) or (LPixel^ and $FF00) or ((LPixel^ and $FF) shl 16);
end;

procedure TGtk4DeviceContext.SetPixel(X, Y: Integer; AColor: TColorRef);
begin
  Gtk4SetSourceColor(FCairo, AColor);
  cairo_new_path(FCairo);
  cairo_rectangle(FCairo, X, Y, 1, 1);
  cairo_fill(FCairo);
end;

procedure TGtk4DeviceContext.DrawSurface(ASurface: Pcairo_surface_t; X, Y, AWidth, AHeight, XSrc, YSrc, ASrcWidth,
  ASrcHeight: Integer);
begin
  if (ASurface = nil) or (AWidth = 0) or (AHeight = 0) or (ASrcWidth = 0) or (ASrcHeight = 0) then
    Exit;
  Gtk4Count(gcBlits);
  cairo_surface_flush(ASurface);
  cairo_save(FCairo);
  cairo_translate(FCairo, X, Y);
  if (AWidth <> ASrcWidth) or (AHeight <> ASrcHeight) then
    cairo_scale(FCairo, AWidth / ASrcWidth, AHeight / ASrcHeight);
  cairo_set_source_surface(FCairo, ASurface, -XSrc, -YSrc);
  if (AWidth <> ASrcWidth) or (AHeight <> ASrcHeight) then
    cairo_pattern_set_extend(cairo_get_source(FCairo), CAIRO_EXTEND_PAD);
  cairo_new_path(FCairo);
  cairo_rectangle(FCairo, 0, 0, ASrcWidth, ASrcHeight);
  cairo_fill(FCairo);
  cairo_restore(FCairo);
end;

function TGtk4DeviceContext.GetLayout: PPangoLayout;
begin
  if FLayout = nil then
  begin
    Gtk4Count(gcLayouts);
    FLayout := pango_cairo_create_layout(FCairo);
    pango_cairo_context_set_font_options(pango_layout_get_context(FLayout), Gtk4FontOptions);
    FLayoutFont := nil;
  end;
  if FLayoutFont <> FFont then
  begin
    pango_layout_set_font_description(FLayout, FFont.Description);
    pango_layout_set_attributes(FLayout, FFont.Attributes);
    FLayoutFont := FFont;
  end;
  Result := FLayout;
end;

procedure TGtk4DeviceContext.ResetLayout;
begin
  pango_layout_set_width(FLayout, -1);
  pango_layout_set_ellipsize(FLayout, PANGO_ELLIPSIZE_NONE);
  pango_layout_set_alignment(FLayout, PANGO_ALIGN_LEFT);
  pango_layout_set_attributes(FLayout, FFont.Attributes);
end;

function SafeCount(AStr: PChar; ACount: Integer): Integer;
begin
  if AStr = nil then
    Result := 0
  else if ACount < 0 then
    Result := StrLen(AStr)
  else
    Result := ACount;
end;

function TGtk4DeviceContext.TextExtent(AStr: PChar; ACount: Integer): TSize;
var
  LLayout: PPangoLayout;
begin
  LLayout := GetLayout;
  ACount := SafeCount(AStr, ACount);
  if ACount = 0 then
    pango_layout_set_text(LLayout, '', 0)
  else
    pango_layout_set_text(LLayout, AStr, ACount);
  pango_layout_get_pixel_size(LLayout, @Result.cx, @Result.cy);
  if ACount = 0 then
    Result.cx := 0;
end;

function TGtk4DeviceContext.TextPartialWidths(AStr: PChar; ACount: Integer; AWidths: PInteger): Boolean;
var
  I: Integer;
  LLayout: PPangoLayout;
  LPos: PangoRectangle;
begin
  LLayout := GetLayout;
  ACount := SafeCount(AStr, ACount);
  Result := ACount > 0;
  if not Result then
    Exit;
  pango_layout_set_text(LLayout, AStr, ACount);
  for I := 1 to ACount do
  begin
    if (I < ACount) and (Byte(AStr[I]) and $C0 = $80) then
    begin
      AWidths[I - 1] := -1;
      Continue;
    end;
    if I = ACount then
    begin
      pango_layout_get_pixel_size(LLayout, @LPos.x, @LPos.y);
      AWidths[I - 1] := LPos.x;
    end
    else
    begin
      pango_layout_index_to_pos(LLayout, I, @LPos);
      AWidths[I - 1] := (LPos.x + PANGO_SCALE div 2) div PANGO_SCALE;
    end;
  end;
  for I := ACount - 2 downto 0 do
    if AWidths[I] < 0 then
      AWidths[I] := AWidths[I + 1];
end;

procedure TGtk4DeviceContext.TextMetrics(out AMetrics: TTextMetric);
var
  LHeight: Integer;
  LLayout: PPangoLayout;
  LMetrics: PPangoFontMetrics;
  LWidth: Integer;
begin
  FillChar(AMetrics, SizeOf(AMetrics), 0);
  LLayout := GetLayout;
  pango_layout_set_text(LLayout, 'Ag', 2);
  pango_layout_get_pixel_size(LLayout, @LWidth, @LHeight);
  AMetrics.tmHeight := LHeight;
  AMetrics.tmAscent := (pango_layout_get_baseline(LLayout) + PANGO_SCALE div 2) div PANGO_SCALE;
  AMetrics.tmDescent := LHeight - AMetrics.tmAscent;
  AMetrics.tmInternalLeading := Max(0, LHeight - FFont.PixelSize);
  LMetrics := pango_context_get_metrics(pango_layout_get_context(LLayout), FFont.Description, nil);
  if LMetrics <> nil then
  begin
    AMetrics.tmAveCharWidth := Max(1, (pango_font_metrics_get_approximate_char_width(LMetrics) + PANGO_SCALE div 2) div PANGO_SCALE);
    pango_font_metrics_unref(LMetrics);
  end
  else
    AMetrics.tmAveCharWidth := Max(1, LWidth div 2);
  AMetrics.tmMaxCharWidth := AMetrics.tmAveCharWidth * 2;
  AMetrics.tmWeight := FFont.LogFont.lfWeight;
  if AMetrics.tmWeight = 0 then
    AMetrics.tmWeight := FW_NORMAL;
  AMetrics.tmItalic := FFont.LogFont.lfItalic;
  AMetrics.tmUnderlined := FFont.LogFont.lfUnderline;
  AMetrics.tmStruckOut := FFont.LogFont.lfStrikeOut;
  AMetrics.tmFirstChar := ' ';
  AMetrics.tmLastChar := #255;
  AMetrics.tmDefaultChar := '?';
  AMetrics.tmBreakChar := ' ';
  AMetrics.tmPitchAndFamily := 7;
  AMetrics.tmCharSet := DEFAULT_CHARSET;
end;

procedure TGtk4DeviceContext.TextOut(X, Y: Integer; AStr: PChar; ACount: Integer; AOptions: Cardinal; ARect: PRect);
var
  LHeight: Integer;
  LLayout: PPangoLayout;
  LSaved: Boolean;
  LWidth: Integer;
begin
  ACount := SafeCount(AStr, ACount);
  if (ARect <> nil) and (AOptions and ETO_OPAQUE <> 0) then
  begin
    Gtk4SetSourceColor(FCairo, FBkColor);
    cairo_new_path(FCairo);
    cairo_rectangle(FCairo, ARect^.Left, ARect^.Top, ARect^.Right - ARect^.Left, ARect^.Bottom - ARect^.Top);
    cairo_fill(FCairo);
  end;
  if ACount = 0 then
    Exit;
  LLayout := GetLayout;
  pango_layout_set_text(LLayout, AStr, ACount);
  LSaved := ((ARect <> nil) and (AOptions and ETO_CLIPPED <> 0)) or (FFont.LogFont.lfEscapement <> 0);
  if LSaved then
    cairo_save(FCairo);
  if (ARect <> nil) and (AOptions and ETO_CLIPPED <> 0) then
  begin
    cairo_new_path(FCairo);
    cairo_rectangle(FCairo, ARect^.Left, ARect^.Top, ARect^.Right - ARect^.Left, ARect^.Bottom - ARect^.Top);
    cairo_clip(FCairo);
  end;
  cairo_new_path(FCairo);
  if FFont.LogFont.lfEscapement <> 0 then
  begin
    cairo_translate(FCairo, X, Y);
    cairo_rotate(FCairo, -FFont.LogFont.lfEscapement * Pi / 1800);
    X := 0;
    Y := 0;
  end;
  if (FBkMode = OPAQUE) and ((ARect = nil) or (AOptions and ETO_OPAQUE = 0)) then
  begin
    pango_layout_get_pixel_size(LLayout, @LWidth, @LHeight);
    Gtk4SetSourceColor(FCairo, FBkColor);
    cairo_rectangle(FCairo, X, Y, LWidth, LHeight);
    cairo_fill(FCairo);
  end;
  Gtk4SetSourceColor(FCairo, FTextColor);
  cairo_move_to(FCairo, X, Y);
  pango_cairo_update_layout(FCairo, LLayout);
  pango_cairo_show_layout(FCairo, LLayout);
  cairo_new_path(FCairo);
  if LSaved then
    cairo_restore(FCairo);
end;

function TGtk4DeviceContext.DrawText(AStr: PChar; ACount: Integer; var ARect: TRect; AFlags: Cardinal): Integer;
var
  I: Integer;
  LAttr: PPangoAttribute;
  LAttrs: PPangoAttrList;
  LHeight: Integer;
  LLayout: PPangoLayout;
  LLayoutWidth: Boolean;
  LPrefix: Integer;
  LText: string;
  LWidth: Integer;
  LX: Integer;
  LY: Integer;
begin
  ACount := SafeCount(AStr, ACount);
  SetString(LText, AStr, ACount);
  LPrefix := -1;
  if AFlags and DT_NOPREFIX = 0 then
  begin
    I := 1;
    while I <= Length(LText) do
    begin
      if LText[I] = '&' then
      begin
        System.Delete(LText, I, 1);
        if (I <= Length(LText)) and (LText[I] <> '&') and (LPrefix < 0) then
          LPrefix := I - 1;
      end;
      Inc(I);
    end;
  end;
  if AFlags and DT_SINGLELINE <> 0 then
  begin
    LText := StringReplace(LText, #13#10, ' ', [rfReplaceAll]);
    LText := StringReplace(LText, #10, ' ', [rfReplaceAll]);
    LText := StringReplace(LText, #13, ' ', [rfReplaceAll]);
  end;
  LLayout := GetLayout;
  pango_layout_set_text(LLayout, PAnsiChar(LText), Length(LText));
  LLayoutWidth := False;
  if (AFlags and DT_WORDBREAK <> 0) and (AFlags and DT_SINGLELINE = 0) then
  begin
    pango_layout_set_width(LLayout, Max(1, ARect.Right - ARect.Left) * PANGO_SCALE);
    pango_layout_set_wrap(LLayout, PANGO_WRAP_WORD_CHAR);
    LLayoutWidth := True;
  end
  else if (AFlags and (DT_END_ELLIPSIS or DT_PATH_ELLIPSIS or DT_WORD_ELLIPSIS) <> 0) and (AFlags and DT_CALCRECT = 0) then
  begin
    pango_layout_set_width(LLayout, Max(1, ARect.Right - ARect.Left) * PANGO_SCALE);
    if AFlags and DT_PATH_ELLIPSIS <> 0 then
      pango_layout_set_ellipsize(LLayout, PANGO_ELLIPSIZE_MIDDLE)
    else
      pango_layout_set_ellipsize(LLayout, PANGO_ELLIPSIZE_END);
    LLayoutWidth := True;
  end;
  if LLayoutWidth and (AFlags and DT_CALCRECT = 0) then
  begin
    if AFlags and DT_CENTER <> 0 then
      pango_layout_set_alignment(LLayout, PANGO_ALIGN_CENTER)
    else if AFlags and DT_RIGHT <> 0 then
      pango_layout_set_alignment(LLayout, PANGO_ALIGN_RIGHT);
  end;
  pango_layout_get_pixel_size(LLayout, @LWidth, @LHeight);
  Result := LHeight;
  if AFlags and DT_CALCRECT <> 0 then
  begin
    ARect.Right := ARect.Left + LWidth;
    ARect.Bottom := ARect.Top + LHeight;
    ResetLayout;
    Exit;
  end;
  LX := ARect.Left;
  if not LLayoutWidth then
  begin
    if AFlags and DT_CENTER <> 0 then
      LX := ARect.Left + (ARect.Right - ARect.Left - LWidth) div 2
    else if AFlags and DT_RIGHT <> 0 then
      LX := ARect.Right - LWidth;
  end;
  LY := ARect.Top;
  if AFlags and DT_SINGLELINE <> 0 then
  begin
    if AFlags and DT_VCENTER <> 0 then
      LY := ARect.Top + (ARect.Bottom - ARect.Top - LHeight) div 2
    else if AFlags and DT_BOTTOM <> 0 then
      LY := ARect.Bottom - LHeight;
  end;
  if LPrefix >= 0 then
  begin
    if FFont.Attributes <> nil then
      LAttrs := pango_attr_list_copy(FFont.Attributes)
    else
      LAttrs := pango_attr_list_new;
    LAttr := pango_attr_underline_new(PANGO_UNDERLINE_SINGLE);
    LAttr^.start_index := LPrefix;
    I := LPrefix + 1;
    while (I < Length(LText)) and (Byte(LText[I + 1]) and $C0 = $80) do
      Inc(I);
    LAttr^.end_index := I;
    pango_attr_list_insert(LAttrs, LAttr);
    pango_layout_set_attributes(LLayout, LAttrs);
    pango_attr_list_unref(LAttrs);
  end;
  cairo_save(FCairo);
  cairo_new_path(FCairo);
  if AFlags and DT_NOCLIP = 0 then
  begin
    cairo_rectangle(FCairo, ARect.Left, ARect.Top, ARect.Right - ARect.Left, ARect.Bottom - ARect.Top);
    cairo_clip(FCairo);
  end;
  if FBkMode = OPAQUE then
  begin
    Gtk4SetSourceColor(FCairo, FBkColor);
    if LLayoutWidth then
      cairo_rectangle(FCairo, LX, LY, ARect.Right - ARect.Left, LHeight)
    else
      cairo_rectangle(FCairo, LX, LY, LWidth, LHeight);
    cairo_fill(FCairo);
  end;
  Gtk4SetSourceColor(FCairo, FTextColor);
  cairo_move_to(FCairo, LX, LY);
  pango_cairo_update_layout(FCairo, LLayout);
  pango_cairo_show_layout(FCairo, LLayout);
  cairo_new_path(FCairo);
  cairo_restore(FCairo);
  ResetLayout;
end;

procedure Gtk4RawImageDescription(out ADesc: TRawImageDescription; AWidth, AHeight, ADepth: Integer);
begin
  ADesc.Init;
  ADesc.Format := ricfRGBA;
  ADesc.Width := AWidth;
  ADesc.Height := AHeight;
  ADesc.Depth := ADepth;
  ADesc.BitOrder := riboBitsInOrder;
  ADesc.ByteOrder := riboLSBFirst;
  ADesc.LineOrder := riloTopToBottom;
  ADesc.LineEnd := rileDWordBoundary;
  ADesc.BitsPerPixel := 32;
  ADesc.RedPrec := 8;
  ADesc.RedShift := 16;
  ADesc.GreenPrec := 8;
  ADesc.GreenShift := 8;
  ADesc.BluePrec := 8;
  ADesc.BlueShift := 0;
  if ADepth = 32 then
  begin
    ADesc.AlphaPrec := 8;
    ADesc.AlphaShift := 24;
  end;
end;

function NativeDescription(const ADesc: TRawImageDescription): Boolean;
begin
  Result := (ADesc.Format = ricfRGBA) and (ADesc.BitsPerPixel = 32) and (ADesc.ByteOrder = riboLSBFirst) and
    (ADesc.LineOrder = riloTopToBottom) and (ADesc.RedPrec = 8) and (ADesc.GreenPrec = 8) and (ADesc.BluePrec = 8) and
    (ADesc.RedShift = 16) and (ADesc.GreenShift = 8) and (ADesc.BlueShift = 0) and
    ((ADesc.AlphaPrec = 0) or ((ADesc.AlphaPrec = 8) and (ADesc.AlphaShift = 24)));
end;

function Premultiply(APixel: Cardinal): Cardinal; inline;
var
  LAlpha: Cardinal;
begin
  LAlpha := APixel shr 24;
  if LAlpha = 255 then
    Result := APixel
  else if LAlpha = 0 then
    Result := 0
  else
    Result := (LAlpha shl 24) or ((((APixel shr 16) and $FF) * LAlpha div 255) shl 16) or
      ((((APixel shr 8) and $FF) * LAlpha div 255) shl 8) or ((APixel and $FF) * LAlpha div 255);
end;

function Unpremultiply(APixel: Cardinal): Cardinal; inline;
var
  LAlpha: Cardinal;
begin
  LAlpha := APixel shr 24;
  if (LAlpha = 255) or (LAlpha = 0) then
    Result := APixel
  else
    Result := (LAlpha shl 24) or (Min(255, ((APixel shr 16) and $FF) * 255 div LAlpha) shl 16) or
      (Min(255, ((APixel shr 8) and $FF) * 255 div LAlpha) shl 8) or Min(255, (APixel and $FF) * 255 div LAlpha);
end;

function Gtk4BitmapFromRawImage(const ARawImage: TRawImage): TGtk4Bitmap;
var
  LAlpha: Boolean;
  LColor: TFPColor;
  LDest: PCardinal;
  LImage: TLazIntfImage;
  LSource: PCardinal;
  LStride: Integer;
  X: Integer;
  Y: Integer;
begin
  LAlpha := ARawImage.Description.AlphaPrec > 0;
  if LAlpha then
    Result := TGtk4Bitmap.Create(ARawImage.Description.Width, ARawImage.Description.Height, 32)
  else
    Result := TGtk4Bitmap.Create(ARawImage.Description.Width, ARawImage.Description.Height, 24);
  if (ARawImage.Data = nil) or (Result.Width = 0) or (Result.Height = 0) then
    Exit;
  cairo_surface_flush(Result.Surface);
  LStride := cairo_image_surface_get_stride(Result.Surface);
  if NativeDescription(ARawImage.Description) then
  begin
    for Y := 0 to Result.Height - 1 do
    begin
      LSource := PCardinal(ARawImage.Data + PtrUInt(Y) * ARawImage.Description.BytesPerLine);
      LDest := PCardinal(cairo_image_surface_get_data(Result.Surface) + Y * LStride);
      if LAlpha then
        for X := 0 to Result.Width - 1 do
          LDest[X] := Premultiply(LSource[X])
      else
        for X := 0 to Result.Width - 1 do
          LDest[X] := LSource[X] or $FF000000;
    end;
  end
  else
  begin
    LImage := TLazIntfImage.Create(0, 0);
    try
      LImage.SetRawImage(ARawImage, False);
      for Y := 0 to Result.Height - 1 do
      begin
        LDest := PCardinal(cairo_image_surface_get_data(Result.Surface) + Y * LStride);
        for X := 0 to Result.Width - 1 do
        begin
          LColor := LImage.Colors[X, Y];
          if LAlpha then
            LDest[X] := Premultiply((Cardinal(LColor.Alpha shr 8) shl 24) or (Cardinal(LColor.Red shr 8) shl 16) or
              (Cardinal(LColor.Green shr 8) shl 8) or (LColor.Blue shr 8))
          else
            LDest[X] := $FF000000 or (Cardinal(LColor.Red shr 8) shl 16) or (Cardinal(LColor.Green shr 8) shl 8) or
              (LColor.Blue shr 8);
        end;
      end;
    finally
      LImage.Free;
    end;
  end;
  cairo_surface_mark_dirty(Result.Surface);
end;

function Gtk4RawImageFromSurface(out ARawImage: TRawImage; ASurface: Pcairo_surface_t; ADepth: Integer; ARect: PRect): Boolean;
var
  LDest: PCardinal;
  LRect: TRect;
  LSource: PCardinal;
  X: Integer;
  Y: Integer;
begin
  ARawImage.Init;
  Result := ImageSurface(ASurface);
  if not Result then
    Exit;
  cairo_surface_flush(ASurface);
  LRect := Rect(0, 0, cairo_image_surface_get_width(ASurface), cairo_image_surface_get_height(ASurface));
  if ARect <> nil then
    Types.IntersectRect(LRect, LRect, ARect^);
  if IsRectEmpty(LRect) then
    LRect := Rect(0, 0, 0, 0);
  Gtk4RawImageDescription(ARawImage.Description, LRect.Right - LRect.Left, LRect.Bottom - LRect.Top, ADepth);
  ARawImage.CreateData(False);
  for Y := LRect.Top to LRect.Bottom - 1 do
  begin
    LSource := PCardinal(cairo_image_surface_get_data(ASurface) + Y * cairo_image_surface_get_stride(ASurface));
    LDest := PCardinal(ARawImage.Data + PtrUInt(Y - LRect.Top) * ARawImage.Description.BytesPerLine);
    if ADepth = 32 then
      for X := LRect.Left to LRect.Right - 1 do
        LDest[X - LRect.Left] := Unpremultiply(LSource[X])
    else
      for X := LRect.Left to LRect.Right - 1 do
        LDest[X - LRect.Left] := LSource[X] or $FF000000;
  end;
end;

finalization
  FreeAndNil(FObjects);
  FreeAndNil(FContexts);

end.
