unit Gtk4Widgets;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, dynlibs, LCLType, LMessages, LCLProc, Controls, Forms, Graphics, LCLMessageGlue,
  {$IFDEF MSWINDOWS}FPimage, IntfGraphics,{$ENDIF}
  LazUTF8, gtk4, Gtk4Platform, Gtk4Frame, Gtk4Proc, Gtk4Stats, Gtk4Objects;

type
  TGtk4Window = class;

  TGtk4Tile = record
    Base: Boolean;
    Color: Cardinal;
    Node: PGskRenderNode;
    Surface: Pcairo_surface_t;
  end;

  TGtk4Widget = class
  private
    FBase: Pcairo_surface_t;
    FBaseNode: PGskRenderNode;
    FBounds: TRect;
    FDamage: Pcairo_region_t;
    FHosted: Boolean;
    FHostShrinks: Boolean;
    FHostWanted: TSize;
    FLCLObject: TWinControl;
    FNeedsPaint: Boolean;
    FPaintDamage: Pcairo_region_t;
    FPaintNode: PGskRenderNode;
    FPaintSize: TSize;
    FParent: TGtk4Widget;
    FTiles: array of TGtk4Tile;
    FTileScale: Integer;
    FUnderlay: PGtkWidget;
    FUnderlayScale: Single;
    FWidget: PGtkWidget;
    procedure DropPaintNode;
    procedure DropTiles;
    procedure Hidden;
    procedure PaintTiles(AWidth, AHeight, AScale: Integer; ADamage: Pcairo_region_t);
    procedure SyncHosted;
  protected
    procedure Allocated(AWidth, AHeight: Integer); virtual;
    procedure CreateWidget;
    procedure Measure(AOrientation: GtkOrientation; out AMinimum, ANatural: Integer); virtual;
    procedure Paint(ACairo: Pcairo_t; AWidth, AHeight: Integer); virtual;
    procedure Snapshot(ASnapshot: PGtkSnapshot);
  public
    constructor Create(ALCLObject: TWinControl; const AParams: TCreateParams); virtual;
    destructor Destroy; override;
    function ClientSize: TSize;
    function DeliverMessage(var AMessage): LRESULT;
    function HostInFrame(APlace: TGtk4FramePlace): Boolean;
    procedure Invalidate(ARect: PRect = nil);
    function OffsetInTopLevel: TPoint;
    function ScreenOrigin: TPoint;
    procedure SetBounds(const ARect: TRect); virtual;
    procedure SetChildOrder(AChild: TGtk4Widget; AOnTop: Boolean);
    procedure SetCursor(ACursor: PGdkCursor);
    procedure SetEnabled(AValue: Boolean); virtual;
    procedure SetParent(AParent: TGtk4Widget);
    procedure SetUnderlay(AWidget: PGtkWidget; AScale: Single = 1);
    procedure Unhost;
    procedure SetVisible(AValue: Boolean); virtual;
    function TopLevel: TGtk4Window;
    function Visible: Boolean;
    property Bounds: TRect read FBounds;
    property LCLObject: TWinControl read FLCLObject;
    property Parent: TGtk4Widget read FParent;
    property Underlay: PGtkWidget read FUnderlay;
    property Widget: PGtkWidget read FWidget;
  end;

  TGtk4Window = class(TGtk4Widget)
  private
    FClampDone: Boolean;
    FClampGot: TSize;
    FClampTimer: Cardinal;
    FClampTries: Integer;
    FClampWanted: TSize;
    FFocus: TGtk4Widget;
    FFrameHandle: PtrUInt;
    FIconBig: PtrUInt;
    FIconSmall: PtrUInt;
    FWinAlpha: Byte;
    FDisabled: Boolean;
    FMinSize: TSize;
    FMoveTime: Int64;
    FNormalSize: TSize;
    FPlaceTicks: Integer;
    FPlaceTimer: Cardinal;
    FPosition: TPoint;
    FWindow: PGtkWindow;
    function ContentOffset: TPoint;
    {$IFDEF MSWINDOWS}
    procedure InstallWinFrame;
    procedure MaximizedChanged;
    {$ENDIF}
    procedure MoveNative;
    function NativeScale: Integer;
    function WantsPosition: Boolean;
    function XWindow: PtrUInt;
  protected
    procedure Allocated(AWidth, AHeight: Integer); override;
    procedure AttachControllers(ANative: PGtkWidget);
    procedure CreateNative(const AParams: TCreateParams); virtual;
    procedure Measure(AOrientation: GtkOrientation; out AMinimum, ANatural: Integer); override;
  public
    constructor Create(ALCLObject: TWinControl; const AParams: TCreateParams); override;
    destructor Destroy; override;
    procedure ActiveChanged;
    procedure SetEnabled(AValue: Boolean); override;
    procedure Activate; virtual;
    function ClampRetry: Boolean;
    function NativeWidget: PGtkWidget; virtual;
    function PlaceRetry: Boolean;
    procedure SyncPosition;
    {$IFDEF MSWINDOWS}
    procedure ApplyWinAlpha;
    procedure SetWinAlpha(AValue: Byte);
    procedure UpdateIcon;
    {$ENDIF}
    procedure SetBounds(const ARect: TRect); override;
    procedure SetMinSize(AWidth, AHeight: Integer);
    procedure SetTitle(const ATitle: string);
    procedure SetVisible(AValue: Boolean); override;
    property Focus: TGtk4Widget read FFocus;
    property Position: TPoint read FPosition;
    property Disabled: Boolean read FDisabled;
    property Window: PGtkWindow read FWindow;
  end;

  TGtk4Popup = class(TGtk4Window)
  private
    FOwner: TGtk4Window;
    FOwnerHint: TGtk4Widget;
    FPopover: PGtkPopover;
    procedure Detach;
    function ResolveOwner: TGtk4Window;
    procedure UpdatePlacement;
  protected
    procedure Allocated(AWidth, AHeight: Integer); override;
    procedure CreateNative(const AParams: TCreateParams); override;
  public
    destructor Destroy; override;
    procedure Activate; override;
    function NativeWidget: PGtkWidget; override;
    procedure SetBounds(const ARect: TRect); override;
    procedure SetVisible(AValue: Boolean); override;
    property Owner: TGtk4Window read FOwner;
  end;

  TGtk4EventHook = function(AWindow: TGtk4Window; AEvent: PGdkEvent): Boolean of object;
  TGtk4ActiveHook = procedure(AWindow: TGtk4Window; AActive: Boolean) of object;

  PGtk4LCLWidget = ^TGtk4LCLWidget;
  TGtk4LCLWidget = record
    Parent: GtkWidget;
    Handle: TGtk4Widget;
  end;

function Gtk4LCLWidgetGetType: GType;
function Gtk4HandleFromWidget(AWidget: PGtkWidget): TGtk4Widget;
{$IFDEF MSWINDOWS}
function Gtk4IconHandle(AIcon: TIcon; ASmall: Boolean): PtrUInt;
{$ENDIF}
function Gtk4IsHandle(AHandle: PtrUInt): Boolean;
function Gtk4HandleCount: Integer;
function Gtk4HandleAt(AIndex: Integer): TGtk4Widget;

procedure Gtk4AddEventHook(AHook: TGtk4EventHook);
procedure Gtk4RemoveEventHook(AHook: TGtk4EventHook);
function Gtk4ProcessEvent(AWindow: TGtk4Window; AEvent: PGdkEvent): Boolean;

function Gtk4SetFocus(AWidget: TGtk4Widget): TGtk4Widget;
function Gtk4SetCapture(AWidget: TGtk4Widget): TGtk4Widget;
function Gtk4WidgetAtScreenPos(const APoint: TPoint): TGtk4Widget;
function Gtk4CursorPos: TPoint;
function Gtk4KeyState(AKey: Integer): SmallInt;
procedure Gtk4HandleException;

var
  Gtk4ActiveHook: TGtk4ActiveHook;
  Gtk4ActiveWindow: TGtk4Window;
  Gtk4AllocateDepth: Integer;
  Gtk4Capture: TGtk4Widget;
  Gtk4Focus: TGtk4Widget;
  Gtk4Grab: TGtk4Widget;
  Gtk4KeyTarget: TGtk4Widget;
  Gtk4Modifiers: Cardinal;
  Gtk4MouseDown: TGtk4Widget;
  Gtk4PointerPos: TPoint;
  Gtk4PointerWindow: TGtk4Window;

implementation

var
  FClickButton: Cardinal;
  FClickCount: Integer;
  FClickPos: TPoint;
  FClickTarget: TGtk4Widget;
  FClickTime: Cardinal;
  FEventHooks: array of TGtk4EventHook;
  FHandles: TFPList;
  FHiddenCheck: Cardinal;
  FLastSync: Int64;
  FSnapshotDepth: Integer;
  FTextureNodes: Boolean;
  FTextureNodesKnown: Boolean;
  FTileBaseKey: cairo_user_data_key_t;
  FX11Display: Pointer;
  FX11Root: PtrUInt;
  FX11State: Integer;
  GdkX11DisplayGetXDisplay: function(ADisplay: Pointer): Pointer; cdecl;
  GdkX11SurfaceGetXid: function(ASurface: Pointer): PtrUInt; cdecl;
  XDefaultRootWindowProc: function(ADisplay: Pointer): PtrUInt; cdecl;
  XFreeProc: function(AData: Pointer): LongInt; cdecl;
  XMoveWindowProc: function(ADisplay: Pointer; AWindow: PtrUInt; AX, AY: LongInt): LongInt; cdecl;
  XQueryTreeProc: function(ADisplay: Pointer; AWindow: PtrUInt; ARoot, AParent: PPtrUInt; AChildren: PPointer;
    ACount: PCardinal): LongInt; cdecl;
  XTranslateCoordinatesProc: function(ADisplay: Pointer; ASource, ADest: PtrUInt; AX, AY: LongInt; ADestX,
    ADestY: PLongInt; AChild: PPtrUInt): LongInt; cdecl;
  FIMContext: PGtkIMContext;
  FIMText: string;
  FKeyStates: array[Byte] of Boolean;
  FLCLWidgetType: GType;
  FParentClass: PGtkWidgetClass;
  FPopupCss: PGtkCssProvider;
  FScrollRest: Double;

procedure SyncWindowPositions; forward;

procedure Gtk4HandleException;
begin
  if Application <> nil then
    Application.HandleException(nil);
end;

function Gtk4IsHandle(AHandle: PtrUInt): Boolean;
begin
  Result := (AHandle > $FFFF) and (FHandles <> nil) and (FHandles.IndexOf(Pointer(AHandle)) >= 0);
end;

function Gtk4HandleCount: Integer;
begin
  if FHandles = nil then
    Result := 0
  else
    Result := FHandles.Count;
end;

function Gtk4HandleAt(AIndex: Integer): TGtk4Widget;
begin
  Result := TGtk4Widget(FHandles[AIndex]);
end;

function Gtk4HandleFromWidget(AWidget: PGtkWidget): TGtk4Widget;
begin
  Result := nil;
  if (AWidget <> nil) and (FLCLWidgetType <> 0) and
    (g_type_check_instance_is_a(PGTypeInstance(AWidget), FLCLWidgetType) <> 0) then
    Result := PGtk4LCLWidget(AWidget)^.Handle;
end;

procedure LCLWidgetMeasure(AWidget: PGtkWidget; AOrientation: GtkOrientation; AForSize: Integer; AMinimum, ANatural,
  AMinimumBaseline, ANaturalBaseline: PInteger); cdecl;
var
  LHandle: TGtk4Widget;
  LMinimum: Integer;
  LNatural: Integer;
begin
  LMinimum := 0;
  LNatural := 0;
  LHandle := PGtk4LCLWidget(AWidget)^.Handle;
  if LHandle <> nil then
    LHandle.Measure(AOrientation, LMinimum, LNatural);
  if AMinimum <> nil then
    AMinimum^ := LMinimum;
  if ANatural <> nil then
    ANatural^ := LNatural;
  if AMinimumBaseline <> nil then
    AMinimumBaseline^ := -1;
  if ANaturalBaseline <> nil then
    ANaturalBaseline^ := -1;
end;

procedure LCLWidgetSizeAllocate(AWidget: PGtkWidget; AWidth, AHeight, ABaseline: Integer); cdecl;
var
  I: Integer;
  LAllocation: GtkAllocation;
  LChild: PGtkWidget;
  LHandle: TGtk4Widget;
  LMinimum: Integer;
begin
  Inc(Gtk4AllocateDepth);
  try
    try
      LHandle := PGtk4LCLWidget(AWidget)^.Handle;
      if LHandle <> nil then
        LHandle.Allocated(AWidth, AHeight);
      if (LHandle is TGtk4Window) and (Gtk4FrameBar(TGtk4Window(LHandle).FWindow) <> nil) then
        for I := FHandles.Count - 1 downto 0 do
          if (I < FHandles.Count) and TGtk4Widget(FHandles[I]).FHosted and (TGtk4Widget(FHandles[I]).FParent = LHandle) then
            TGtk4Widget(FHandles[I]).SyncHosted;
    except
      Gtk4HandleException;
    end;
    LChild := gtk_widget_get_first_child(AWidget);
    while LChild <> nil do
    begin
      if g_type_check_instance_is_a(PGTypeInstance(LChild), gtk_popover_get_type) <> 0 then
      begin
        if gtk_widget_get_visible(LChild) <> 0 then
          gtk_popover_present(PGtkPopover(LChild));
      end
      else if gtk_widget_get_visible(LChild) <> 0 then
      begin
        LHandle := Gtk4HandleFromWidget(LChild);
        gtk_widget_measure(LChild, GTK_ORIENTATION_HORIZONTAL, -1, @LMinimum, nil, nil, nil);
        if LHandle <> nil then
        begin
          LAllocation.x := LHandle.FBounds.Left;
          LAllocation.y := LHandle.FBounds.Top;
          LAllocation.width := Max(0, LHandle.FBounds.Right - LHandle.FBounds.Left);
          LAllocation.height := Max(0, LHandle.FBounds.Bottom - LHandle.FBounds.Top);
        end
        else
        begin
          LAllocation.x := 0;
          LAllocation.y := 0;
          LAllocation.width := AWidth;
          LAllocation.height := AHeight;
          LHandle := PGtk4LCLWidget(AWidget)^.Handle;
          if (LHandle <> nil) and (LHandle.FUnderlay = LChild) and (LHandle.FUnderlayScale < 1) and
            (AWidth > 0) and (AHeight > 0) then
          begin
            LAllocation.width := Max(1, Round(AWidth * LHandle.FUnderlayScale));
            LAllocation.height := Max(1, Round(AHeight * LHandle.FUnderlayScale));
            gtk_widget_allocate(LChild, LAllocation.width, LAllocation.height, -1,
              gsk_transform_scale(nil, AWidth / LAllocation.width, AHeight / LAllocation.height));
            LChild := gtk_widget_get_next_sibling(LChild);
            Continue;
          end;
        end;
        gtk_widget_size_allocate(LChild, @LAllocation, -1);
      end;
      LChild := gtk_widget_get_next_sibling(LChild);
    end;
  finally
    Dec(Gtk4AllocateDepth);
  end;
end;

procedure LCLWidgetSnapshot(AWidget: PGtkWidget; ASnapshot: PGtkSnapshot); cdecl;
var
  LChild: PGtkWidget;
  LHandle: TGtk4Widget;
  LStart: Int64;
  LUnderlay: PGtkWidget;
begin
  LStart := 0;
  if FSnapshotDepth = 0 then
    LStart := Gtk4Tick;
  Inc(FSnapshotDepth);
  LHandle := PGtk4LCLWidget(AWidget)^.Handle;
  LUnderlay := nil;
  if LHandle <> nil then
  begin
    LUnderlay := LHandle.FUnderlay;
    if LUnderlay <> nil then
      gtk_widget_snapshot_child(AWidget, LUnderlay, ASnapshot);
    try
      LHandle.Snapshot(ASnapshot);
    except
      Gtk4HandleException;
    end;
  end;
  LChild := gtk_widget_get_first_child(AWidget);
  while LChild <> nil do
  begin
    if (LChild <> LUnderlay) and (g_type_check_instance_is_a(PGTypeInstance(LChild), gtk_popover_get_type) = 0) then
      gtk_widget_snapshot_child(AWidget, LChild, ASnapshot);
    LChild := gtk_widget_get_next_sibling(LChild);
  end;
  Dec(FSnapshotDepth);
  if FSnapshotDepth = 0 then
    Gtk4Tock(gkSnapshot, LStart);
end;

procedure LCLWidgetDispose(AObject: PGObject); cdecl;
var
  LChild: PGtkWidget;
begin
  LChild := gtk_widget_get_first_child(PGtkWidget(AObject));
  while LChild <> nil do
  begin
    gtk_widget_unparent(LChild);
    LChild := gtk_widget_get_first_child(PGtkWidget(AObject));
  end;
  PGObjectClass(FParentClass)^.dispose(AObject);
end;

procedure LCLWidgetUnmap(AWidget: PGtkWidget); cdecl;
var
  LHandle: TGtk4Widget;
begin
  LHandle := PGtk4LCLWidget(AWidget)^.Handle;
  if (LHandle <> nil) and FTextureNodes then
  begin
    LHandle.DropTiles;
    LHandle.DropPaintNode;
  end;
  FParentClass^.unmap(AWidget);
end;

procedure LCLWidgetClassInit(AClass: gpointer; AData: gpointer); cdecl;
begin
  FParentClass := PGtkWidgetClass(g_type_class_peek_parent(AClass));
  PGObjectClass(AClass)^.dispose := @LCLWidgetDispose;
  PGtkWidgetClass(AClass)^.measure := @LCLWidgetMeasure;
  PGtkWidgetClass(AClass)^.size_allocate := @LCLWidgetSizeAllocate;
  PGtkWidgetClass(AClass)^.snapshot := @LCLWidgetSnapshot;
  PGtkWidgetClass(AClass)^.unmap := @LCLWidgetUnmap;
end;

function Gtk4LCLWidgetGetType: GType;
var
  LInfo: GTypeInfo;
begin
  if FLCLWidgetType = 0 then
  begin
    FillChar(LInfo, SizeOf(LInfo), 0);
    LInfo.class_size := SizeOf(GtkWidgetClass);
    LInfo.class_init := @LCLWidgetClassInit;
    LInfo.instance_size := SizeOf(TGtk4LCLWidget);
    FLCLWidgetType := g_type_register_static(gtk_widget_get_type, 'LCLGtk4Widget', @LInfo, GTypeFlags(0));
  end;
  Result := FLCLWidgetType;
end;

procedure Gtk4AddEventHook(AHook: TGtk4EventHook);
begin
  SetLength(FEventHooks, Length(FEventHooks) + 1);
  FEventHooks[High(FEventHooks)] := AHook;
end;

procedure Gtk4RemoveEventHook(AHook: TGtk4EventHook);
var
  I: Integer;
  J: Integer;
begin
  for I := High(FEventHooks) downto 0 do
    if (TMethod(FEventHooks[I]).Code = TMethod(AHook).Code) and (TMethod(FEventHooks[I]).Data = TMethod(AHook).Data) then
    begin
      for J := I to High(FEventHooks) - 1 do
        FEventHooks[J] := FEventHooks[J + 1];
      SetLength(FEventHooks, Length(FEventHooks) - 1);
    end;
end;

function Gtk4KeyState(AKey: Integer): SmallInt;
var
  LDown: Boolean;
begin
  case AKey of
    VK_SHIFT, VK_LSHIFT, VK_RSHIFT: LDown := Gtk4Modifiers and Cardinal(GDK_SHIFT_MASK) <> 0;
    VK_CONTROL, VK_LCONTROL, VK_RCONTROL: LDown := Gtk4Modifiers and Cardinal(GDK_CONTROL_MASK) <> 0;
    VK_MENU, VK_LMENU, VK_RMENU: LDown := Gtk4Modifiers and Cardinal(GDK_ALT_MASK) <> 0;
    VK_LBUTTON: LDown := Gtk4Modifiers and Cardinal(GDK_BUTTON1_MASK) <> 0;
    VK_MBUTTON: LDown := Gtk4Modifiers and Cardinal(GDK_BUTTON2_MASK) <> 0;
    VK_RBUTTON: LDown := Gtk4Modifiers and Cardinal(GDK_BUTTON3_MASK) <> 0;
    VK_CAPITAL: Exit(SmallInt(Ord(Gtk4Modifiers and Cardinal(GDK_LOCK_MASK) <> 0)));
  else
    LDown := (AKey >= 0) and (AKey <= 255) and FKeyStates[AKey];
  end;
  if LDown then
    Result := SmallInt($8000)
  else
    Result := 0;
end;

function Gtk4CursorPos: TPoint;
begin
  {$IFDEF MSWINDOWS}
  if Gtk4WinCursorPos(Result) then
    Exit;
  {$ENDIF}
  if Gtk4PointerWindow <> nil then
  begin
    Result.X := Gtk4PointerWindow.FPosition.X + Gtk4PointerPos.X;
    Result.Y := Gtk4PointerWindow.FPosition.Y + Gtk4PointerPos.Y;
  end
  else
    Result := Point(-32000, -32000);
end;

function PickHandle(AWindow: TGtk4Window; const APoint: TPoint): TGtk4Widget;
var
  LBar: PGtkWidget;
  LWidget: PGtkWidget;
  LX: Double;
  LY: Double;
begin
  Result := nil;
  if (APoint.X < 0) or (APoint.Y < 0) or (APoint.X >= gtk_widget_get_width(AWindow.FWidget)) or
    (APoint.Y >= gtk_widget_get_height(AWindow.FWidget)) then
  begin
    LBar := Gtk4FrameBar(AWindow.FWindow);
    if (LBar = nil) or (gtk_widget_translate_coordinates(AWindow.FWidget, LBar, APoint.X + 0.5, APoint.Y + 0.5,
      @LX, @LY) = 0) then
      Exit;
    LWidget := gtk_widget_pick(LBar, LX, LY, GTK_PICK_DEFAULT);
  end
  else
    LWidget := gtk_widget_pick(AWindow.FWidget, APoint.X + 0.5, APoint.Y + 0.5, GTK_PICK_DEFAULT);
  while (LWidget <> nil) and (Result = nil) do
  begin
    Result := Gtk4HandleFromWidget(LWidget);
    LWidget := gtk_widget_get_parent(LWidget);
  end;
end;

function Gtk4WidgetAtScreenPos(const APoint: TPoint): TGtk4Widget;
var
  I: Integer;
  LWindow: TGtk4Window;
begin
  Result := nil;
  if Gtk4PointerWindow <> nil then
  begin
    Result := PickHandle(Gtk4PointerWindow, Point(APoint.X - Gtk4PointerWindow.FPosition.X,
      APoint.Y - Gtk4PointerWindow.FPosition.Y));
    if Result <> nil then
      Exit;
  end;
  if (FHandles = nil) or (Gtk4PointerWindow = nil) then
    Exit;
  for I := FHandles.Count - 1 downto 0 do
    if TObject(FHandles[I]) is TGtk4Window then
    begin
      LWindow := TGtk4Window(FHandles[I]);
      if (LWindow <> Gtk4PointerWindow) and LWindow.Visible and (Gtk4Capture <> nil) then
      begin
        Result := PickHandle(LWindow, Point(APoint.X - LWindow.FPosition.X, APoint.Y - LWindow.FPosition.Y));
        if Result <> nil then
          Exit;
      end;
    end;
end;

function Gtk4SetFocus(AWidget: TGtk4Widget): TGtk4Widget;
var
  LMessage: TLMSetFocus;
  LOld: TGtk4Widget;
  LWindow: TGtk4Window;
begin
  Result := Gtk4Focus;
  if AWidget <> nil then
  begin
    LWindow := AWidget.TopLevel;
    if LWindow = nil then
      Exit;
    LWindow.FFocus := AWidget;
    if LWindow <> Gtk4ActiveWindow then
      Exit;
  end;
  if Gtk4Focus = AWidget then
    Exit;
  LOld := Gtk4Focus;
  Gtk4Focus := AWidget;
  if LOld <> nil then
  begin
    FillChar(LMessage, SizeOf(LMessage), 0);
    LMessage.Msg := LM_KILLFOCUS;
    LMessage.FocusedWnd := HWND(AWidget);
    LOld.DeliverMessage(LMessage);
  end;
  if (AWidget <> nil) and (Gtk4Focus = AWidget) and Gtk4IsHandle(PtrUInt(AWidget)) then
  begin
    if FIMContext <> nil then
      gtk_im_context_reset(FIMContext);
    FillChar(LMessage, SizeOf(LMessage), 0);
    LMessage.Msg := LM_SETFOCUS;
    if Gtk4IsHandle(PtrUInt(LOld)) then
      LMessage.FocusedWnd := HWND(LOld);
    AWidget.DeliverMessage(LMessage);
  end;
end;

function Gtk4SetCapture(AWidget: TGtk4Widget): TGtk4Widget;
begin
  Result := Gtk4Capture;
  if Result = AWidget then
    Exit;
  Gtk4Capture := AWidget;
  if Result <> nil then
    LCLSendCaptureChangedMsg(Result.FLCLObject);
end;

procedure IMCommit(AContext: PGtkIMContext; AText: PAnsiChar; AData: gpointer); cdecl;
begin
  FIMText := FIMText + AText;
end;

function IMContext: PGtkIMContext;
begin
  if FIMContext = nil then
  begin
    FIMContext := gtk_im_context_simple_new;
    Gtk4Connect(FIMContext, 'commit', @IMCommit, nil);
  end;
  Result := FIMContext;
end;

function SendKeyMessage(ATarget: TGtk4Widget; AMsg: Cardinal; var ACharCode: Word; AKeyData: PtrInt): Boolean;
var
  LMessage: TLMKey;
begin
  FillChar(LMessage, SizeOf(LMessage), 0);
  LMessage.Msg := AMsg;
  LMessage.CharCode := ACharCode;
  LMessage.KeyData := AKeyData;
  NotifyApplicationUserInput(ATarget.FLCLObject, PLMessage(@LMessage)^);
  Result := True;
  if not Gtk4IsHandle(PtrUInt(ATarget)) then
    Exit;
  Result := (ATarget.DeliverMessage(LMessage) <> 0) or (LMessage.CharCode = 0) or (LMessage.CharCode = VK_UNKNOWN);
  ACharCode := LMessage.CharCode;
  if not Gtk4IsHandle(PtrUInt(ATarget)) then
    Result := True;
end;

procedure SendText(ATarget: TGtk4Widget; const AText: string; AKeyData: PtrInt; ASysKey: Boolean);
const
  CNChar: array[Boolean] of Cardinal = (CN_CHAR, CN_SYSCHAR);
  LMChar: array[Boolean] of Cardinal = (LM_CHAR, LM_SYSCHAR);
var
  LChar: TUTF8Char;
  LCharCode: Word;
  LLength: Integer;
  LPos: Integer;
begin
  LPos := 1;
  while (LPos <= Length(AText)) and Gtk4IsHandle(PtrUInt(ATarget)) do
  begin
    LLength := UTF8CodepointSize(@AText[LPos]);
    LChar := Copy(AText, LPos, LLength);
    Inc(LPos, LLength);
    if (LChar >= ' ') and (LChar <> #127) then
    begin
      if ATarget.FLCLObject.IntfUTF8KeyPress(LChar, 1, ASysKey) then
        Continue;
      if not Gtk4IsHandle(PtrUInt(ATarget)) then
        Exit;
    end;
    if Length(LChar) <> 1 then
      Continue;
    LCharCode := Ord(LChar[1]);
    if SendKeyMessage(ATarget, CNChar[ASysKey], LCharCode, AKeyData) then
      Continue;
    SendKeyMessage(ATarget, LMChar[ASysKey], LCharCode, AKeyData);
  end;
end;

function HandleKey(AWindow: TGtk4Window; AEvent: PGdkEvent; APress: Boolean): Boolean;
const
  CNKeyDown: array[Boolean] of Cardinal = (CN_KEYDOWN, CN_SYSKEYDOWN);
  CNKeyUp: array[Boolean] of Cardinal = (CN_KEYUP, CN_SYSKEYUP);
  LMKeyDown: array[Boolean] of Cardinal = (LM_KEYDOWN, LM_SYSKEYDOWN);
  LMKeyUp: array[Boolean] of Cardinal = (LM_KEYUP, LM_SYSKEYUP);
var
  LBit: Cardinal;
  LCharCode: Word;
  LHandled: Boolean;
  LKeyCode: Cardinal;
  LKeyData: PtrInt;
  LKeyVal: Cardinal;
  LSysKey: Boolean;
  LTarget: TGtk4Widget;
  LText: string;
  LVK: Word;
begin
  LKeyVal := gdk_key_event_get_keyval(AEvent);
  LKeyCode := gdk_key_event_get_keycode(AEvent);
  LVK := Gtk4KeyValToVK(LKeyVal, LKeyCode);
  Gtk4Modifiers := (Gtk4Modifiers and $1F00) or (Cardinal(gdk_event_get_modifier_state(AEvent)) and not Cardinal($1F00));
  case LVK of
    VK_SHIFT: LBit := Cardinal(GDK_SHIFT_MASK);
    VK_CONTROL: LBit := Cardinal(GDK_CONTROL_MASK);
    VK_MENU: LBit := Cardinal(GDK_ALT_MASK);
  else
    LBit := 0;
  end;
  if APress then
    Gtk4Modifiers := Gtk4Modifiers or LBit
  else
    Gtk4Modifiers := Gtk4Modifiers and not LBit;
  if LVK <= 255 then
    FKeyStates[LVK] := APress;
  if Gtk4KeyTarget <> nil then
    LTarget := Gtk4KeyTarget
  else if (Gtk4Focus <> nil) and (Gtk4Focus.TopLevel = AWindow) then
    LTarget := Gtk4Focus
  else if (AWindow is TGtk4Popup) and (Gtk4Focus <> nil) then
    LTarget := Gtk4Focus
  else
    LTarget := AWindow;
  Result := True;
  LSysKey := (Gtk4Modifiers and Cardinal(GDK_ALT_MASK) <> 0) and (Gtk4Modifiers and Cardinal(GDK_CONTROL_MASK) = 0);
  LKeyData := 1 or PtrInt((LKeyCode and $FF) shl 16);
  if LSysKey then
    LKeyData := LKeyData or $20000000;
  if not APress then
  begin
    gtk_im_context_filter_keypress(IMContext, AEvent);
    LKeyData := LKeyData or PtrInt($C0000000);
    if LVK = VK_UNKNOWN then
      Exit;
    LCharCode := LVK;
    if not SendKeyMessage(LTarget, CNKeyUp[LSysKey], LCharCode, LKeyData) then
      SendKeyMessage(LTarget, LMKeyUp[LSysKey], LCharCode, LKeyData);
    Exit;
  end;
  if LVK <> VK_UNKNOWN then
  begin
    LCharCode := LVK;
    LHandled := SendKeyMessage(LTarget, CNKeyDown[LSysKey], LCharCode, LKeyData);
    if not LHandled then
      LHandled := SendKeyMessage(LTarget, LMKeyDown[LSysKey], LCharCode, LKeyData);
    if LHandled then
    begin
      gtk_im_context_reset(IMContext);
      Exit;
    end;
  end;
  if not Gtk4IsHandle(PtrUInt(LTarget)) then
    Exit;
  FIMText := '';
  gtk_im_context_filter_keypress(IMContext, AEvent);
  LText := FIMText;
  FIMText := '';
  if LText = '' then
    case LVK of
      VK_RETURN: LText := #13;
      VK_BACK: LText := #8;
      VK_TAB: LText := #9;
      VK_ESCAPE: LText := #27;
      VK_A..VK_Z:
        if (Gtk4Modifiers and Cardinal(GDK_CONTROL_MASK) <> 0) and (Gtk4Modifiers and Cardinal(GDK_ALT_MASK) = 0) then
          LText := Chr(LVK - VK_A + 1);
    end;
  if LText <> '' then
    SendText(LTarget, LText, LKeyData, LSysKey);
end;

function WindowOfEvent(AWindow: TGtk4Window; AEvent: PGdkEvent): TGtk4Window;
var
  I: Integer;
  LNative: PGtkWidget;
  LSurface: PGdkSurface;
begin
  Result := AWindow;
  LSurface := gdk_event_get_surface(AEvent);
  if (LSurface = nil) or (gtk_native_get_surface(PGtkNative(AWindow.NativeWidget)) = LSurface) then
    Exit;
  for I := FHandles.Count - 1 downto 0 do
    if TObject(FHandles[I]) is TGtk4Window then
    begin
      LNative := TGtk4Window(FHandles[I]).NativeWidget;
      if (LNative <> nil) and (gtk_widget_get_realized(LNative) <> 0) and
        (gtk_native_get_surface(PGtkNative(LNative)) = LSurface) then
        Exit(TGtk4Window(FHandles[I]));
    end;
end;

function EventPosition(AWindow: TGtk4Window; AEvent: PGdkEvent; out APoint: TPoint): Boolean;
var
  LNativeX: Double;
  LNativeY: Double;
  LX: Double;
  LY: Double;
begin
  Result := gdk_event_get_position(AEvent, @LX, @LY) <> 0;
  if not Result then
    Exit;
  gtk_native_get_surface_transform(PGtkNative(AWindow.NativeWidget), @LNativeX, @LNativeY);
  LX := LX - LNativeX;
  LY := LY - LNativeY;
  gtk_widget_translate_coordinates(AWindow.NativeWidget, AWindow.FWidget, LX, LY, @LX, @LY);
  APoint := Point(Floor(LX), Floor(LY));
end;

function LocalPoint(ATarget: TGtk4Widget; AWindow: TGtk4Window; const APoint: TPoint): TPoint;
var
  LOffset: TPoint;
  LTargetWindow: TGtk4Window;
begin
  LOffset := ATarget.OffsetInTopLevel;
  Result := Point(APoint.X - LOffset.X, APoint.Y - LOffset.Y);
  LTargetWindow := ATarget.TopLevel;
  if (LTargetWindow <> nil) and (LTargetWindow <> AWindow) then
  begin
    Inc(Result.X, AWindow.FPosition.X - LTargetWindow.FPosition.X);
    Inc(Result.Y, AWindow.FPosition.Y - LTargetWindow.FPosition.Y);
  end;
end;

function IsChildOf(AChild, AParent: TGtk4Widget): Boolean;
begin
  while AChild <> nil do
  begin
    if AChild = AParent then
      Exit(True);
    AChild := AChild.FParent;
  end;
  Result := False;
end;

function ButtonMask(AButton: Cardinal): Cardinal;
begin
  case AButton of
    1: Result := Cardinal(GDK_BUTTON1_MASK);
    2: Result := Cardinal(GDK_BUTTON2_MASK);
    3: Result := Cardinal(GDK_BUTTON3_MASK);
  else
    Result := 0;
  end;
end;

function HandleMouse(AWindow: TGtk4Window; AEvent: PGdkEvent; AType: GdkEventType): Boolean;
const
  DownMessages: array[1..3, 1..4] of Cardinal = (
    (LM_LBUTTONDOWN, LM_LBUTTONDBLCLK, LM_LBUTTONTRIPLECLK, LM_LBUTTONQUADCLK),
    (LM_MBUTTONDOWN, LM_MBUTTONDBLCLK, LM_MBUTTONTRIPLECLK, LM_MBUTTONQUADCLK),
    (LM_RBUTTONDOWN, LM_RBUTTONDBLCLK, LM_RBUTTONTRIPLECLK, LM_RBUTTONQUADCLK));
var
  LButton: Cardinal;
  LControl: TWinControl;
  LMenu: TLMContextMenu;
  LDeltaX: Double;
  LDeltaY: Double;
  LLocal: TPoint;
  LMouse: TLMMouse;
  LPicked: TGtk4Widget;
  LPoint: TPoint;
  LState: Cardinal;
  LTarget: TGtk4Widget;
  LTime: Cardinal;
  LWheel: TLMMouseEvent;
begin
  Result := False;
  if not EventPosition(AWindow, AEvent, LPoint) then
  begin
    if (AType <> GDK_SCROLL) or (Gtk4PointerWindow <> AWindow) then
      Exit;
    LPoint := Gtk4PointerPos;
  end;
  LState := Cardinal(gdk_event_get_modifier_state(AEvent));
  LPicked := PickHandle(AWindow, LPoint);
  LTarget := Gtk4Capture;
  if LTarget = nil then
    LTarget := Gtk4MouseDown;
  if LTarget = nil then
  begin
    LTarget := LPicked;
    if (Gtk4Grab <> nil) and not IsChildOf(LPicked, Gtk4Grab) then
      LTarget := Gtk4Grab;
  end;
  if LTarget = nil then
  begin
    if (AType = GDK_MOTION_NOTIFY) and (Gtk4PointerWindow = AWindow) then
    begin
      Gtk4PointerWindow := nil;
      Application.DoBeforeMouseMessage(nil);
    end;
    Exit;
  end;
  if (AType = GDK_MOTION_NOTIFY) and ((Gtk4MouseDown <> nil) or (Gtk4Capture <> nil)) and
    (Gtk4PointerWindow = AWindow) and (Gtk4PointerPos.X = LPoint.X) and (Gtk4PointerPos.Y = LPoint.Y) then
    Exit(True);
  if AType = GDK_MOTION_NOTIFY then
    Gtk4Count(gcMotionOut);
  Result := True;
  Gtk4PointerWindow := AWindow;
  Gtk4PointerPos := LPoint;
  LLocal := LocalPoint(LTarget, AWindow, LPoint);
  FillChar(LMouse, SizeOf(LMouse), 0);
  LMouse.XPos := SmallInt(EnsureRange(LLocal.X, -32768, 32767));
  LMouse.YPos := SmallInt(EnsureRange(LLocal.Y, -32768, 32767));
  case AType of
    GDK_MOTION_NOTIFY:
      begin
        Gtk4Modifiers := LState;
        LMouse.Msg := LM_MOUSEMOVE;
      end;
    GDK_BUTTON_PRESS:
      begin
        LButton := gdk_button_event_get_button(AEvent);
        LState := LState or ButtonMask(LButton);
        Gtk4Modifiers := LState;
        LTime := gdk_event_get_time(AEvent);
        if (FClickTarget = LTarget) and (FClickButton = LButton) and (FClickCount < 4) and
          (LTime - FClickTime <= Cardinal(Gtk4SettingInt('gtk-double-click-time', 400))) and
          (Abs(FClickPos.X - LPoint.X) <= 5) and (Abs(FClickPos.Y - LPoint.Y) <= 5) then
          Inc(FClickCount)
        else
          FClickCount := 1;
        FClickTarget := LTarget;
        FClickButton := LButton;
        FClickTime := LTime;
        FClickPos := LPoint;
        if Gtk4MouseDown = nil then
          Gtk4MouseDown := LTarget;
        if (AWindow <> Gtk4ActiveWindow) and (AWindow.FWindow <> nil) and (Gtk4Grab = nil) then
          gtk_window_present(AWindow.FWindow);
        if (LButton = 1) and (Gtk4Focus <> LTarget) and LTarget.FLCLObject.TabStop and LTarget.FLCLObject.CanFocus and
          not (csDesigning in LTarget.FLCLObject.ComponentState) then
        begin
          Gtk4SetFocus(LTarget);
          if not Gtk4IsHandle(PtrUInt(LTarget)) then
            Exit;
        end;
        case LButton of
          1..3: LMouse.Msg := DownMessages[LButton, FClickCount];
          8, 9: LMouse.Msg := LM_XBUTTONDOWN;
        else
          Exit;
        end;
      end;
    GDK_BUTTON_RELEASE:
      begin
        LButton := gdk_button_event_get_button(AEvent);
        LState := LState and not ButtonMask(LButton);
        Gtk4Modifiers := LState;
        if LState and $1F00 = 0 then
          Gtk4MouseDown := nil;
        case LButton of
          1: LMouse.Msg := LM_LBUTTONUP;
          2: LMouse.Msg := LM_MBUTTONUP;
          3: LMouse.Msg := LM_RBUTTONUP;
          8, 9: LMouse.Msg := LM_XBUTTONUP;
        else
          Exit;
        end;
      end;
    GDK_SCROLL:
      begin
        Gtk4Modifiers := LState;
        FillChar(LWheel, SizeOf(LWheel), 0);
        LWheel.Msg := LM_MOUSEWHEEL;
        LWheel.X := LMouse.XPos;
        LWheel.Y := LMouse.YPos;
        LWheel.State := Gtk4ModifiersToShiftState(LState);
        case gdk_scroll_event_get_direction(AEvent) of
          GDK_SCROLL_UP: LWheel.WheelDelta := 120;
          GDK_SCROLL_DOWN: LWheel.WheelDelta := -120;
          GDK_SCROLL_LEFT:
            begin
              LWheel.Msg := LM_MOUSEHWHEEL;
              LWheel.WheelDelta := -120;
            end;
          GDK_SCROLL_RIGHT:
            begin
              LWheel.Msg := LM_MOUSEHWHEEL;
              LWheel.WheelDelta := 120;
            end;
        else
          gdk_scroll_event_get_deltas(AEvent, @LDeltaX, @LDeltaY);
          if Abs(LDeltaX) > Abs(LDeltaY) then
          begin
            LWheel.Msg := LM_MOUSEHWHEEL;
            LWheel.WheelDelta := SmallInt(EnsureRange(Round(LDeltaX * 120), -32768, 32767));
          end
          else
          begin
            FScrollRest := FScrollRest - LDeltaY * 120;
            LWheel.WheelDelta := SmallInt(EnsureRange(Trunc(FScrollRest), -32768, 32767));
            FScrollRest := FScrollRest - LWheel.WheelDelta;
          end;
        end;
        if LWheel.WheelDelta = 0 then
          Exit;
        NotifyApplicationUserInput(LTarget.FLCLObject, PLMessage(@LWheel)^);
        while Gtk4IsHandle(PtrUInt(LTarget)) do
        begin
          LWheel.Result := 0;
          if (LTarget.DeliverMessage(LWheel) <> 0) or not Gtk4IsHandle(PtrUInt(LTarget)) or
            (LTarget is TGtk4Window) or (LTarget.FParent = nil) then
            Break;
          LWheel.X := SmallInt(EnsureRange(LWheel.X + LTarget.FBounds.Left, -32768, 32767));
          LWheel.Y := SmallInt(EnsureRange(LWheel.Y + LTarget.FBounds.Top, -32768, 32767));
          LTarget := LTarget.FParent;
        end;
        Exit;
      end;
  else
    Exit;
  end;
  LMouse.Keys := Gtk4ModifiersToKeys(LState);
  NotifyApplicationUserInput(LTarget.FLCLObject, PLMessage(@LMouse)^);
  if Gtk4IsHandle(PtrUInt(LTarget)) then
    LTarget.DeliverMessage(LMouse);
  if (LMouse.Msg = LM_RBUTTONUP) and (LMouse.Result = 0) and Gtk4IsHandle(PtrUInt(LTarget)) then
  begin
    LPoint := Gtk4CursorPos;
    LControl := LTarget.FLCLObject;
    while LControl <> nil do
    begin
      FillChar(LMenu, SizeOf(LMenu), 0);
      LMenu.Msg := LM_CONTEXTMENU;
      LMenu.hWnd := HWND(LTarget);
      LMenu.XPos := SmallInt(EnsureRange(LPoint.X, -32768, 32767));
      LMenu.YPos := SmallInt(EnsureRange(LPoint.Y, -32768, 32767));
      LControl.Dispatch(LMenu);
      if (LMenu.Result <> 0) or not Gtk4IsHandle(PtrUInt(LTarget)) then
        Break;
      LControl := LControl.Parent;
    end;
  end;
end;

function Gtk4ProcessEvent(AWindow: TGtk4Window; AEvent: PGdkEvent): Boolean;
var
  I: Integer;
  LType: GdkEventType;
begin
  Result := False;
  for I := High(FEventHooks) downto 0 do
    if FEventHooks[I](AWindow, AEvent) then
      Exit(True);
  if not Gtk4IsHandle(PtrUInt(AWindow)) then
    Exit;
  LType := gdk_event_get_event_type(AEvent);
  case LType of
    GDK_MOTION_NOTIFY, GDK_BUTTON_PRESS, GDK_BUTTON_RELEASE, GDK_SCROLL:
      begin
        AWindow := WindowOfEvent(AWindow, AEvent);
        if (LType <> GDK_MOTION_NOTIFY) or (g_get_monotonic_time - FLastSync > 100000) then
        begin
          SyncWindowPositions;
          FLastSync := g_get_monotonic_time;
        end;
        if Gtk4IsHandle(PtrUInt(AWindow)) then
          Result := AWindow.FDisabled or HandleMouse(AWindow, AEvent, LType);
      end;
    GDK_KEY_PRESS:
      Result := AWindow.FDisabled or HandleKey(AWindow, AEvent, True);
    GDK_KEY_RELEASE:
      Result := AWindow.FDisabled or HandleKey(AWindow, AEvent, False);
  else
    Result := False;
  end;
end;

function WindowEvent(AController: PGtkEventController; AEvent: PGdkEvent; AData: gpointer): gboolean; cdecl;
var
  LStart: Int64;
begin
  Result := 0;
  LStart := Gtk4Tick;
  Gtk4Count(gcEvents);
  if gdk_event_get_event_type(AEvent) = GDK_MOTION_NOTIFY then
    Gtk4Count(gcMotionIn);
  try
    if Gtk4ProcessEvent(TGtk4Window(AData), AEvent) then
      Result := 1;
  except
    Gtk4HandleException;
  end;
  Gtk4Tock(gkEvent, LStart);
end;

procedure WindowPointerLeave(AController: PGtkEventController; AData: gpointer); cdecl;
begin
  try
    if (Gtk4PointerWindow = TGtk4Window(AData)) and (Gtk4MouseDown = nil) and (Gtk4Capture = nil) then
    begin
      Gtk4PointerWindow := nil;
      Application.DoBeforeMouseMessage(nil);
    end;
  except
    Gtk4HandleException;
  end;
end;

function WindowCloseRequest(AWindow: PGtkWindow; AData: gpointer): gboolean; cdecl;
begin
  Result := 1;
  try
    if Gtk4IsHandle(PtrUInt(AData)) then
      LCLSendCloseQueryMsg(TGtk4Window(AData).FLCLObject);
  except
    Gtk4HandleException;
  end;
end;

procedure WindowActiveNotify(AObject: PGObject; ASpec: PGParamSpec; AData: gpointer); cdecl;
begin
  try
    if Gtk4IsHandle(PtrUInt(AData)) then
      TGtk4Window(AData).ActiveChanged;
  except
    Gtk4HandleException;
  end;
end;

{$IFDEF MSWINDOWS}
procedure WindowMaximizedNotify(AObject: PGObject; ASpec: PGParamSpec; AData: gpointer); cdecl;
begin
  try
    if Gtk4IsHandle(PtrUInt(AData)) then
      TGtk4Window(AData).MaximizedChanged;
  except
    Gtk4HandleException;
  end;
end;
{$ENDIF}

function X11Ready: Boolean;
var
  LDisplay: PGdkDisplay;
  LGtk: TLibHandle;
  LType: GType;
  LX: TLibHandle;
begin
  {$IFDEF MSWINDOWS}Exit(True);{$ENDIF}
  if FX11State = 0 then
  begin
    FX11State := -1;
    LDisplay := gdk_display_get_default;
    LType := g_type_from_name('GdkX11Display');
    if (LDisplay <> nil) and (LType <> 0) and (g_type_check_instance_is_a(PGTypeInstance(LDisplay), LType) <> 0) then
    begin
      LGtk := LoadLibrary('libgtk-4.so.1');
      LX := LoadLibrary('libX11.so.6');
      if (LGtk <> NilHandle) and (LX <> NilHandle) then
      begin
        Pointer(GdkX11DisplayGetXDisplay) := GetProcAddress(LGtk, 'gdk_x11_display_get_xdisplay');
        Pointer(GdkX11SurfaceGetXid) := GetProcAddress(LGtk, 'gdk_x11_surface_get_xid');
        Pointer(XDefaultRootWindowProc) := GetProcAddress(LX, 'XDefaultRootWindow');
        Pointer(XFreeProc) := GetProcAddress(LX, 'XFree');
        Pointer(XMoveWindowProc) := GetProcAddress(LX, 'XMoveWindow');
        Pointer(XQueryTreeProc) := GetProcAddress(LX, 'XQueryTree');
        Pointer(XTranslateCoordinatesProc) := GetProcAddress(LX, 'XTranslateCoordinates');
        if Assigned(GdkX11DisplayGetXDisplay) and Assigned(GdkX11SurfaceGetXid) and Assigned(XDefaultRootWindowProc) and
          Assigned(XFreeProc) and Assigned(XMoveWindowProc) and Assigned(XQueryTreeProc) and
          Assigned(XTranslateCoordinatesProc) then
        begin
          FX11Display := GdkX11DisplayGetXDisplay(LDisplay);
          if FX11Display <> nil then
          begin
            FX11Root := XDefaultRootWindowProc(FX11Display);
            FX11State := 1;
          end;
        end;
      end;
    end;
  end;
  Result := FX11State = 1;
end;

procedure SyncWindowPositions;
var
  I: Integer;
begin
  if (FHandles = nil) or not X11Ready then
    Exit;
  for I := FHandles.Count - 1 downto 0 do
    if (I < FHandles.Count) and (TObject(FHandles[I]) is TGtk4Window) then
      TGtk4Window(FHandles[I]).SyncPosition;
end;

function WindowPlaceTimer(AData: gpointer): gboolean; cdecl;
begin
  Result := 0;
  try
    if Gtk4IsHandle(PtrUInt(AData)) and TGtk4Window(AData).PlaceRetry then
      Result := 1;
  except
    Gtk4HandleException;
  end;
end;

function MonitorFits(AWidth, AHeight: Integer): Boolean;
var
  I: Cardinal;
  LCount: Cardinal;
  LList: PGListModel;
  LMonitor: PGdkMonitor;
  LRect: GdkRectangle;
begin
  Result := False;
  LList := gdk_display_get_monitors(gdk_display_get_default);
  if LList = nil then
    Exit;
  LCount := g_list_model_get_n_items(LList);
  I := 0;
  while (I < LCount) and not Result do
  begin
    LMonitor := PGdkMonitor(g_list_model_get_item(LList, I));
    if LMonitor <> nil then
    begin
      gdk_monitor_get_geometry(LMonitor, @LRect);
      Result := (LRect.width >= AWidth) and (LRect.height >= AHeight);
      g_object_unref(LMonitor);
    end;
    Inc(I);
  end;
end;

function WindowClampTimer(AData: gpointer): gboolean; cdecl;
begin
  Result := 0;
  try
    if Gtk4IsHandle(PtrUInt(AData)) and TGtk4Window(AData).ClampRetry then
      Result := 1;
  except
    Gtk4HandleException;
  end;
end;

procedure DrawWidgetTree(AWidget: TGtk4Widget; ACairo: Pcairo_t);
var
  LChild: PGtkWidget;
  LHandle: TGtk4Widget;
begin
  cairo_save(ACairo);
  cairo_new_path(ACairo);
  cairo_rectangle(ACairo, 0, 0, AWidget.FBounds.Right - AWidget.FBounds.Left, AWidget.FBounds.Bottom - AWidget.FBounds.Top);
  cairo_clip(ACairo);
  if AWidget.FPaintNode <> nil then
    gsk_render_node_draw(AWidget.FPaintNode, ACairo);
  LChild := gtk_widget_get_first_child(AWidget.FWidget);
  while LChild <> nil do
  begin
    if (g_type_check_instance_is_a(PGTypeInstance(LChild), Gtk4LCLWidgetGetType) <> 0) and
      (gtk_widget_get_visible(LChild) <> 0) then
    begin
      LHandle := PGtk4LCLWidget(LChild)^.Handle;
      if LHandle <> nil then
      begin
        cairo_save(ACairo);
        cairo_translate(ACairo, LHandle.FBounds.Left, LHandle.FBounds.Top);
        DrawWidgetTree(LHandle, ACairo);
        cairo_restore(ACairo);
      end;
    end;
    LChild := gtk_widget_get_next_sibling(LChild);
  end;
  cairo_restore(ACairo);
end;

function CaptureScreen(const ARect: TRect): Pcairo_surface_t;
var
  I: Integer;
  LCairo: Pcairo_t;
  LPass: Boolean;
  LWindow: TGtk4Window;
begin
  Gtk4Count(gcCaptures);
  Result := cairo_image_surface_create(CAIRO_FORMAT_RGB24, Max(1, ARect.Right - ARect.Left), Max(1, ARect.Bottom - ARect.Top));
  if FHandles = nil then
    Exit;
  LCairo := cairo_create(Result);
  for LPass := False to True do
    for I := 0 to FHandles.Count - 1 do
      if (TObject(FHandles[I]) is TGtk4Window) and ((TObject(FHandles[I]) is TGtk4Popup) = LPass) then
      begin
        LWindow := TGtk4Window(FHandles[I]);
        if gtk_widget_get_mapped(LWindow.FWidget) <> 0 then
        begin
          cairo_save(LCairo);
          cairo_translate(LCairo, LWindow.FPosition.X - ARect.Left, LWindow.FPosition.Y - ARect.Top);
          DrawWidgetTree(LWindow, LCairo);
          cairo_restore(LCairo);
        end;
      end;
  cairo_destroy(LCairo);
  cairo_surface_flush(Result);
end;

constructor TGtk4Widget.Create(ALCLObject: TWinControl; const AParams: TCreateParams);
begin
  inherited Create;
  if FHandles = nil then
    FHandles := TFPList.Create;
  FHandles.Add(Self);
  FLCLObject := ALCLObject;
  FBounds := Types.Bounds(AParams.X, AParams.Y, Max(0, AParams.Width), Max(0, AParams.Height));
  FNeedsPaint := True;
  CreateWidget;
  if (AParams.WndParent <> 0) and Gtk4IsHandle(AParams.WndParent) and not (Self is TGtk4Window) then
  begin
    FParent := TGtk4Widget(AParams.WndParent);
    gtk_widget_set_visible(FWidget, 0);
    gtk_widget_set_parent(FWidget, FParent.FWidget);
  end;
end;

destructor TGtk4Widget.Destroy;
var
  I: Integer;
begin
  FHandles.Remove(Self);
  for I := 0 to FHandles.Count - 1 do
    if TGtk4Widget(FHandles[I]).FParent = Self then
      TGtk4Widget(FHandles[I]).FParent := nil;
  if Gtk4Focus = Self then
    Gtk4Focus := nil;
  if Gtk4Capture = Self then
    Gtk4Capture := nil;
  if Gtk4MouseDown = Self then
    Gtk4MouseDown := nil;
  if Gtk4Grab = Self then
    Gtk4Grab := nil;
  if Gtk4KeyTarget = Self then
    Gtk4KeyTarget := nil;
  if FClickTarget = Self then
    FClickTarget := nil;
  if (FParent <> nil) and (FParent.TopLevel <> nil) and (FParent.TopLevel.FFocus = Self) then
    FParent.TopLevel.FFocus := nil;
  DropPaintNode;
  if FWidget <> nil then
  begin
    Unhost;
    SetUnderlay(nil);
    PGtk4LCLWidget(FWidget)^.Handle := nil;
    if not (Self is TGtk4Window) and (gtk_widget_get_parent(FWidget) <> nil) then
      gtk_widget_unparent(FWidget);
    g_object_unref(FWidget);
    FWidget := nil;
  end;
  DropTiles;
  if FDamage <> nil then
    cairo_region_destroy(FDamage);
  inherited Destroy;
end;

procedure TGtk4Widget.CreateWidget;
begin
  FWidget := PGtkWidget(g_object_new(Gtk4LCLWidgetGetType, nil));
  g_object_ref_sink(FWidget);
  PGtk4LCLWidget(FWidget)^.Handle := Self;
  gtk_widget_set_overflow(FWidget, GTK_OVERFLOW_HIDDEN);
  gtk_widget_set_focusable(FWidget, 1);
end;

procedure TGtk4Widget.DropPaintNode;
begin
  if FPaintNode <> nil then
  begin
    gsk_render_node_unref(FPaintNode);
    FPaintNode := nil;
  end;
end;

procedure TileBaseRelease(AData: Pointer); cdecl;
begin
  cairo_surface_destroy(Pcairo_surface_t(AData));
end;

function TextureNodes(AWidget: PGtkWidget): Boolean;
var
  LNative: PGtkNative;
  LRenderer: PGskRenderer;
begin
  if FTextureNodesKnown then
    Exit(FTextureNodes);
  Result := False;
  LNative := gtk_widget_get_native(AWidget);
  if LNative = nil then
    Exit;
  LRenderer := gtk_native_get_renderer(LNative);
  if LRenderer = nil then
    Exit;
  FTextureNodes := not Gtk4IsInstanceOf(LRenderer, 'GskCairoRenderer');
  FTextureNodesKnown := True;
  Result := FTextureNodes;
end;

function TileTextureNode(ASurface: Pcairo_surface_t; const ABounds: graphene_rect_t): PGskRenderNode;
var
  LBytes: PGBytes;
  LHeight: Integer;
  LStride: Integer;
  LTexture: PGdkTexture;
  LWidth: Integer;
begin
  cairo_surface_flush(ASurface);
  LWidth := cairo_image_surface_get_width(ASurface);
  LHeight := cairo_image_surface_get_height(ASurface);
  LStride := cairo_image_surface_get_stride(ASurface);
  LBytes := g_bytes_new_with_free_func(cairo_image_surface_get_data(ASurface),
    gsize(LStride) * gsize(LHeight - 1) + gsize(LWidth) * 4, @TileBaseRelease, cairo_surface_reference(ASurface));
  LTexture := gdk_memory_texture_new(LWidth, LHeight, GDK_MEMORY_B8G8R8A8_PREMULTIPLIED, LBytes, LStride);
  g_bytes_unref(LBytes);
  Result := gsk_texture_node_new(LTexture, @ABounds);
  g_object_unref(LTexture);
end;

function TileOneColor(AData: PByte; AStride, AWidth, AHeight: Integer; out AColor: Cardinal): Boolean;
var
  LPixel: PCardinal;
  X: Integer;
  Y: Integer;
begin
  AColor := PCardinal(AData)^;
  if (AColor shr 24 <> 0) and (AColor shr 24 <> 255) then
    Exit(False);
  for Y := 0 to AHeight - 1 do
  begin
    LPixel := PCardinal(AData + PtrInt(AStride) * Y);
    for X := 0 to AWidth - 1 do
    begin
      if LPixel^ <> AColor then
        Exit(False);
      Inc(LPixel);
    end;
  end;
  Result := True;
end;

function TileColorNode(AColor: Cardinal; const ABounds: graphene_rect_t): PGskRenderNode;
var
  LColor: GdkRGBA;
begin
  LColor.red := ((AColor shr 16) and $FF) / 255;
  LColor.green := ((AColor shr 8) and $FF) / 255;
  LColor.blue := (AColor and $FF) / 255;
  LColor.alpha := 1;
  Result := gsk_color_node_new(@LColor, @ABounds);
end;

procedure TGtk4Widget.DropTiles;
var
  I: Integer;
begin
  for I := 0 to High(FTiles) do
  begin
    if FTiles[I].Node <> nil then
      gsk_render_node_unref(FTiles[I].Node);
    if FTiles[I].Surface <> nil then
      cairo_surface_destroy(FTiles[I].Surface);
  end;
  FTiles := nil;
  if FBaseNode <> nil then
    gsk_render_node_unref(FBaseNode);
  FBaseNode := nil;
  if FBase <> nil then
    cairo_surface_destroy(FBase);
  FBase := nil;
end;

function TileSame(AFirst: PByte; AFirstStride: Integer; ASecond: PByte; ASecondStride: Integer;
  AWidth, AHeight: Integer): Boolean;
var
  Y: Integer;
begin
  for Y := 0 to AHeight - 1 do
    if CompareByte((AFirst + PtrInt(AFirstStride) * Y)^, (ASecond + PtrInt(ASecondStride) * Y)^, AWidth * 4) <> 0 then
      Exit(False);
  Result := True;
end;

function TileOpaque(AData: PByte; AStride, AWidth, AHeight: Integer): Boolean;
var
  LPixel: PCardinal;
  X: Integer;
  Y: Integer;
begin
  for Y := 0 to AHeight - 1 do
  begin
    LPixel := PCardinal(AData + PtrInt(AStride) * Y);
    for X := 0 to AWidth - 1 do
    begin
      if LPixel^ shr 24 <> 255 then
        Exit(False);
      Inc(LPixel);
    end;
  end;
  Result := True;
end;

procedure TGtk4Widget.PaintTiles(AWidth, AHeight, AScale: Integer; ADamage: Pcairo_region_t);
const
  TileHeight = 128;
  TileWidth = 256;
var
  I: Integer;
  J: Integer;
  LAnyBase: Boolean;
  LBase: Pcairo_surface_t;
  LBaseData: PByte;
  LBox: cairo_rectangle_int_t;
  LCairo: Pcairo_t;
  LChanged: array of Boolean;
  LChangedCount: Integer;
  LCols: Integer;
  LColor: Cardinal;
  LCount: Integer;
  LData: PByte;
  LKeep: Boolean;
  LNew: Pcairo_surface_t;
  LOneColor: array of Boolean;
  LOneCount: Integer;
  LShared: Boolean;
  LSplit: Boolean;
  LUsed: Integer;
  LNodes: array of PGskRenderNode;
  LRect: cairo_rectangle_int_t;
  LSnapshot: PGtkSnapshot;
  LStride: Integer;
  LTile: cairo_rectangle_int_t;
  LTileRect: graphene_rect_t;

  procedure TileBounds(AIndex: Integer);
  begin
    LTile.x := (AIndex mod LCols) * TileWidth;
    LTile.y := (AIndex div LCols) * TileHeight;
    LTile.width := Min(TileWidth, AWidth - LTile.x);
    LTile.height := Min(TileHeight, AHeight - LTile.y);
  end;

  function TileData(ASurface: Pcairo_surface_t): PByte;
  begin
    Result := cairo_image_surface_get_data(ASurface) + PtrInt(cairo_image_surface_get_stride(ASurface)) * LTile.y * AScale +
      PtrInt(LTile.x) * AScale * 4;
  end;

  procedure TileRelease(AIndex: Integer);
  begin
    if FTiles[AIndex].Node <> nil then
      gsk_render_node_unref(FTiles[AIndex].Node);
    if FTiles[AIndex].Surface <> nil then
      cairo_surface_destroy(FTiles[AIndex].Surface);
    FTiles[AIndex].Node := nil;
    FTiles[AIndex].Surface := nil;
    FTiles[AIndex].Base := False;
  end;

  procedure TileCopy(AIndex: Integer; ASource: PByte; ASourceStride: Integer);
  var
    LRow: Integer;
  begin
    FTiles[AIndex].Surface := cairo_image_surface_create(CAIRO_FORMAT_ARGB32, LTile.width * AScale, LTile.height * AScale);
    for LRow := 0 to LTile.height * AScale - 1 do
      Move((ASource + PtrInt(ASourceStride) * LRow)^, (cairo_image_surface_get_data(FTiles[AIndex].Surface) +
        PtrInt(cairo_image_surface_get_stride(FTiles[AIndex].Surface)) * LRow)^, LTile.width * AScale * 4);
    cairo_surface_mark_dirty(FTiles[AIndex].Surface);
    cairo_surface_set_device_scale(FTiles[AIndex].Surface, AScale, AScale);
  end;

  procedure TileShare(AIndex: Integer; ASource: Pcairo_surface_t);
  begin
    FTiles[AIndex].Surface := cairo_image_surface_create_for_data(TileData(ASource), CAIRO_FORMAT_ARGB32,
      LTile.width * AScale, LTile.height * AScale, cairo_image_surface_get_stride(ASource));
    cairo_surface_set_user_data(FTiles[AIndex].Surface, @FTileBaseKey, cairo_surface_reference(ASource), @TileBaseRelease);
    cairo_surface_set_device_scale(FTiles[AIndex].Surface, AScale, AScale);
  end;

  function TileCurrent(AIndex: Integer; AData: PByte): Boolean;
  begin
    if FTiles[AIndex].Base then
      Result := TileSame(AData, LStride, TileData(FBase), cairo_image_surface_get_stride(FBase),
        LTile.width * AScale, LTile.height * AScale)
    else if FTiles[AIndex].Surface <> nil then
      Result := TileSame(AData, LStride, cairo_image_surface_get_data(FTiles[AIndex].Surface),
        cairo_image_surface_get_stride(FTiles[AIndex].Surface), LTile.width * AScale, LTile.height * AScale)
    else
      Result := TileOneColor(AData, LStride, LTile.width * AScale, LTile.height * AScale, LColor) and
        (LColor = FTiles[AIndex].Color);
  end;

begin
  LCols := (AWidth + TileWidth - 1) div TileWidth;
  LCount := LCols * ((AHeight + TileHeight - 1) div TileHeight);
  if (ADamage = nil) or (Length(FTiles) <> LCount) then
  begin
    LKeep := (ADamage = nil) and (LCount > 0) and (Length(FTiles) = LCount);
    if not LKeep then
      DropTiles;
    LBase := cairo_image_surface_create(CAIRO_FORMAT_ARGB32, AWidth * AScale, AHeight * AScale);
    cairo_surface_set_device_scale(LBase, AScale, AScale);
    LCairo := cairo_create(LBase);
    try
      FPaintDamage := nil;
      Paint(LCairo, AWidth, AHeight);
    finally
      cairo_destroy(LCairo);
    end;
    cairo_surface_flush(LBase);
    LStride := cairo_image_surface_get_stride(LBase);
    LBaseData := cairo_image_surface_get_data(LBase);
    if LKeep then
    begin
      SetLength(LChanged, LCount);
      LChangedCount := 0;
      I := 0;
      while (I < LCount) and (LChangedCount * 3 <= LCount) do
      begin
        TileBounds(I);
        LChanged[I] := not TileCurrent(I, TileData(LBase));
        if LChanged[I] then
          Inc(LChangedCount);
        Inc(I);
      end;
      LKeep := LChangedCount * 3 <= LCount;
      if LKeep and (FBase <> nil) then
        for I := 0 to LCount - 1 do
          if LChanged[I] and LKeep then
          begin
            TileBounds(I);
            LKeep := TileOpaque(TileData(LBase), LStride, LTile.width * AScale, LTile.height * AScale);
          end;
    end;
    if LKeep then
    begin
      for I := 0 to LCount - 1 do
        if LChanged[I] then
        begin
          TileBounds(I);
          TileRelease(I);
          LData := TileData(LBase);
          if not TileOneColor(LData, LStride, LTile.width * AScale, LTile.height * AScale, FTiles[I].Color) or
            ((FBase <> nil) and (FTiles[I].Color shr 24 = 0)) then
            TileCopy(I, LData, LStride);
        end;
    end
    else
    begin
      DropTiles;
      SetLength(FTiles, LCount);
      SetLength(LOneColor, LCount);
      LOneCount := 0;
      for I := 0 to LCount - 1 do
      begin
        TileBounds(I);
        LOneColor[I] := TileOneColor(TileData(LBase), LStride, LTile.width * AScale, LTile.height * AScale,
          FTiles[I].Color);
        if LOneColor[I] then
          Inc(LOneCount);
      end;
      if (LCount > 1) and (LOneCount * 2 < LCount) and TextureNodes(FWidget) then
      begin
        for I := 0 to LCount - 1 do
        begin
          FTiles[I].Node := nil;
          FTiles[I].Surface := nil;
          FTiles[I].Base := True;
        end;
        FBase := cairo_surface_reference(LBase);
        LTileRect.origin.x := 0;
        LTileRect.origin.y := 0;
        LTileRect.size.width := AWidth;
        LTileRect.size.height := AHeight;
        Gtk4Count(gcTiles);
        FBaseNode := TileTextureNode(FBase, LTileRect);
      end
      else
      begin
        LShared := LOneCount = 0;
        for I := 0 to LCount - 1 do
        begin
          TileBounds(I);
          FTiles[I].Node := nil;
          FTiles[I].Surface := nil;
          FTiles[I].Base := False;
          if LOneColor[I] then
            Continue;
          if LShared then
            TileShare(I, LBase)
          else
            TileCopy(I, TileData(LBase), LStride);
        end;
      end;
    end;
    cairo_surface_destroy(LBase);
  end
  else
  begin
    cairo_region_get_extents(ADamage, @LBox);
    LBase := cairo_image_surface_create(CAIRO_FORMAT_ARGB32, LBox.width * AScale, LBox.height * AScale);
    cairo_surface_set_device_scale(LBase, AScale, AScale);
    cairo_surface_set_device_offset(LBase, -LBox.x * AScale, -LBox.y * AScale);
    LCairo := cairo_create(LBase);
    try
      FPaintDamage := ADamage;
      Paint(LCairo, AWidth, AHeight);
    finally
      FPaintDamage := nil;
      cairo_destroy(LCairo);
    end;
    cairo_surface_flush(LBase);
    LSplit := False;
    for I := 0 to LCount - 1 do
    begin
      TileBounds(I);
      if cairo_region_contains_rectangle(ADamage, @LTile) = CAIRO_REGION_OVERLAP_OUT then
        Continue;
      LNew := cairo_image_surface_create(CAIRO_FORMAT_ARGB32, LTile.width * AScale, LTile.height * AScale);
      if not FTiles[I].Base and (FTiles[I].Surface = nil) and (FTiles[I].Color <> 0) then
      begin
        FillDWord(cairo_image_surface_get_data(LNew)^,
          cairo_image_surface_get_stride(LNew) div 4 * LTile.height * AScale, FTiles[I].Color);
        cairo_surface_mark_dirty(LNew);
      end;
      cairo_surface_set_device_scale(LNew, AScale, AScale);
      LCairo := cairo_create(LNew);
      cairo_set_operator(LCairo, CAIRO_OPERATOR_SOURCE);
      if FTiles[I].Base then
      begin
        cairo_set_source_surface(LCairo, FBase, -LTile.x, -LTile.y);
        cairo_paint(LCairo);
      end
      else if FTiles[I].Surface <> nil then
      begin
        cairo_set_source_surface(LCairo, FTiles[I].Surface, 0, 0);
        cairo_paint(LCairo);
      end;
      for J := 0 to cairo_region_num_rectangles(ADamage) - 1 do
      begin
        cairo_region_get_rectangle(ADamage, J, @LRect);
        cairo_rectangle(LCairo, LRect.x - LTile.x, LRect.y - LTile.y, LRect.width, LRect.height);
      end;
      cairo_clip(LCairo);
      cairo_set_source_surface(LCairo, LBase, -LTile.x, -LTile.y);
      cairo_paint(LCairo);
      cairo_destroy(LCairo);
      TileRelease(I);
      FTiles[I].Surface := LNew;
      cairo_surface_flush(LNew);
      if (FBase <> nil) and not TileOpaque(cairo_image_surface_get_data(LNew), cairo_image_surface_get_stride(LNew),
        LTile.width * AScale, LTile.height * AScale) then
        LSplit := True
      else if TileOneColor(cairo_image_surface_get_data(LNew), cairo_image_surface_get_stride(LNew), LTile.width * AScale,
        LTile.height * AScale, LColor) then
      begin
        cairo_surface_destroy(LNew);
        FTiles[I].Surface := nil;
        FTiles[I].Color := LColor;
      end;
    end;
    cairo_surface_destroy(LBase);
    if LSplit then
      for I := 0 to LCount - 1 do
        if FTiles[I].Base then
        begin
          TileBounds(I);
          FTiles[I].Base := False;
          TileShare(I, FBase);
        end;
  end;
  LAnyBase := False;
  for I := 0 to LCount - 1 do
    LAnyBase := LAnyBase or FTiles[I].Base;
  if not LAnyBase then
  begin
    if FBaseNode <> nil then
      gsk_render_node_unref(FBaseNode);
    FBaseNode := nil;
    if FBase <> nil then
      cairo_surface_destroy(FBase);
    FBase := nil;
  end;
  SetLength(LNodes, LCount + 1);
  LUsed := 0;
  if FBaseNode <> nil then
  begin
    LNodes[0] := FBaseNode;
    LUsed := 1;
  end;
  for I := 0 to LCount - 1 do
  begin
    if FTiles[I].Base or ((FTiles[I].Surface = nil) and (FTiles[I].Color shr 24 = 0)) then
      Continue;
    if FTiles[I].Node = nil then
    begin
      Gtk4Count(gcTiles);
      TileBounds(I);
      LTileRect.origin.x := LTile.x;
      LTileRect.origin.y := LTile.y;
      LTileRect.size.width := LTile.width;
      LTileRect.size.height := LTile.height;
      if FTiles[I].Surface = nil then
        FTiles[I].Node := TileColorNode(FTiles[I].Color, LTileRect)
      else if TextureNodes(FWidget) then
        FTiles[I].Node := TileTextureNode(FTiles[I].Surface, LTileRect)
      else
      begin
        LSnapshot := gtk_snapshot_new;
        LCairo := gtk_snapshot_append_cairo(LSnapshot, @LTileRect);
        cairo_set_operator(LCairo, CAIRO_OPERATOR_SOURCE);
        cairo_set_source_surface(LCairo, FTiles[I].Surface, LTile.x, LTile.y);
        cairo_paint(LCairo);
        cairo_destroy(LCairo);
        FTiles[I].Node := gtk_snapshot_free_to_node(LSnapshot);
      end;
    end;
    LNodes[LUsed] := FTiles[I].Node;
    Inc(LUsed);
  end;
  DropPaintNode;
  if LCount > 0 then
    FPaintNode := gsk_container_node_new(@LNodes[0], LUsed);
end;

procedure TGtk4Widget.Allocated(AWidth, AHeight: Integer);
begin
  if FHosted then
    SyncHosted;
end;

procedure TGtk4Widget.SyncHosted;
var
  LHeight: Integer;
  LOrigin: graphene_point_t;
  LPoint: graphene_point_t;
  LRect: TRect;
  LResized: Boolean;
  LWidth: Integer;
  LWindow: TGtk4Window;
begin
  LWindow := TopLevel;
  if LWindow = nil then
    Exit;
  graphene_point_init(@LOrigin, 0, 0);
  if gtk_widget_compute_point(FWidget, LWindow.FWidget, @LOrigin, @LPoint) = 0 then
    Exit;
  LWidth := gtk_widget_get_width(FWidget);
  LHeight := gtk_widget_get_height(FWidget);
  LRect := Types.Bounds(Round(LPoint.x), Round(LPoint.y), LWidth, LHeight);
  LResized := (LWidth <> FBounds.Right - FBounds.Left) or (LHeight <> FBounds.Bottom - FBounds.Top);
  FBounds := LRect;
  if LResized then
    Invalidate;
  if (FLCLObject.Left <> LRect.Left) or (FLCLObject.Top <> LRect.Top) then
    LCLSendMoveMsg(FLCLObject, LRect.Left, LRect.Top, Move_SourceIsInterface);
  if Gtk4IsHandle(PtrUInt(Self)) and (LResized or (FLCLObject.Width <> LWidth) or (FLCLObject.Height <> LHeight)) then
    LCLSendSizeMsg(FLCLObject, LWidth, LHeight, SIZE_RESTORED);
end;

function HostResizeIdle(AData: gpointer): gboolean; cdecl;
begin
  Result := 0;
  if Gtk4IsHandle(PtrUInt(AData)) and TGtk4Widget(AData).FHosted then
    gtk_widget_queue_resize(TGtk4Widget(AData).FWidget);
end;

function TGtk4Widget.HostInFrame(APlace: TGtk4FramePlace): Boolean;
var
  LWindow: TGtk4Window;
begin
  Result := False;
  if (Self is TGtk4Window) or (FWidget = nil) then
    Exit;
  LWindow := TopLevel;
  if (LWindow = nil) or (LWindow.FWindow = nil) or (FParent <> LWindow) then
    Exit;
  Unhost;
  FHostWanted := ClientSize;
  FHostShrinks := APlace = gfpTitle;
  Result := Gtk4FramePack(LWindow.FWindow, FWidget, APlace);
  if not Result then
    Exit;
  FHosted := True;
  gtk_widget_set_valign(FWidget, GTK_ALIGN_CENTER);
  gtk_widget_set_halign(FWidget, GTK_ALIGN_CENTER);
  gtk_widget_queue_resize(FWidget);
end;

procedure TGtk4Widget.Unhost;
begin
  if not FHosted then
    Exit;
  FHosted := False;
  Gtk4FrameUnpack(FWidget);
  if gtk_widget_get_parent(FWidget) <> nil then
    gtk_widget_unparent(FWidget);
  gtk_widget_set_valign(FWidget, GTK_ALIGN_FILL);
  gtk_widget_set_halign(FWidget, GTK_ALIGN_FILL);
  if (FParent <> nil) and (FParent.FWidget <> nil) then
    gtk_widget_set_parent(FWidget, FParent.FWidget);
end;

procedure TGtk4Widget.Measure(AOrientation: GtkOrientation; out AMinimum, ANatural: Integer);
begin
  if FHosted then
  begin
    if AOrientation = GTK_ORIENTATION_HORIZONTAL then
      ANatural := FHostWanted.cx
    else
      ANatural := FHostWanted.cy;
    if FHostShrinks and (AOrientation = GTK_ORIENTATION_HORIZONTAL) then
      AMinimum := 0
    else
      AMinimum := ANatural;
    Exit;
  end;
  AMinimum := 0;
  if AOrientation = GTK_ORIENTATION_HORIZONTAL then
    ANatural := Max(0, FBounds.Right - FBounds.Left)
  else
    ANatural := Max(0, FBounds.Bottom - FBounds.Top);
end;

function TGtk4Widget.ClientSize: TSize;
begin
  Result.cx := Max(0, FBounds.Right - FBounds.Left);
  Result.cy := Max(0, FBounds.Bottom - FBounds.Top);
end;

function TGtk4Widget.DeliverMessage(var AMessage): LRESULT;
begin
  Result := LCLMessageGlue.DeliverMessage(FLCLObject, AMessage);
end;

procedure TGtk4Widget.Invalidate(ARect: PRect);
var
  LRect: TRect;
  LRegionRect: cairo_rectangle_int_t;
begin
  Gtk4Count(gcInvalidates);
  if ARect = nil then
    FNeedsPaint := True
  else if not FNeedsPaint then
  begin
    if not Types.IntersectRect(LRect, ARect^, Rect(0, 0, FBounds.Right - FBounds.Left, FBounds.Bottom - FBounds.Top)) then
      Exit;
    if (LRect.Left = 0) and (LRect.Top = 0) and (LRect.Right = FBounds.Right - FBounds.Left) and
      (LRect.Bottom = FBounds.Bottom - FBounds.Top) then
      FNeedsPaint := True
    else
    begin
      Gtk4Count(gcPartial);
      LRegionRect := Gtk4RegionRect(LRect);
      if FDamage = nil then
        FDamage := cairo_region_create_rectangle(@LRegionRect)
      else
        cairo_region_union_rectangle(FDamage, @LRegionRect);
    end;
  end;
  if FWidget <> nil then
    gtk_widget_queue_draw(FWidget);
end;

function TGtk4Widget.OffsetInTopLevel: TPoint;
var
  LWidget: TGtk4Widget;
begin
  Result := Point(0, 0);
  LWidget := Self;
  while (LWidget <> nil) and not (LWidget is TGtk4Window) do
  begin
    Inc(Result.X, LWidget.FBounds.Left);
    Inc(Result.Y, LWidget.FBounds.Top);
    LWidget := LWidget.FParent;
  end;
end;

function TGtk4Widget.ScreenOrigin: TPoint;
var
  LWindow: TGtk4Window;
begin
  Result := OffsetInTopLevel;
  LWindow := TopLevel;
  if LWindow <> nil then
  begin
    Inc(Result.X, LWindow.FPosition.X);
    Inc(Result.Y, LWindow.FPosition.Y);
  end;
end;

procedure TGtk4Widget.Paint(ACairo: Pcairo_t; AWidth, AHeight: Integer);
var
  LBrush: HBRUSH;
  LContext: TGtk4DeviceContext;
  LErase: TLMEraseBkgnd;
  LPaint: TLMPaint;
  LStart: Int64;
  LStruct: TPaintStruct;
begin
  Gtk4Count(gcPaints);
  LStart := Gtk4Tick;
  LContext := TGtk4DeviceContext.Create(ACairo, FWidget, AWidth, AHeight);
  try
    LContext.Owner := Self;
    FillChar(LStruct, SizeOf(LStruct), 0);
    LStruct.rcPaint := Rect(0, 0, AWidth, AHeight);
    if FPaintDamage <> nil then
    begin
      LContext.SetPaintClip(FPaintDamage);
      LContext.GetClipBox(LStruct.rcPaint);
    end;
    Gtk4Count(gcPixels, Int64(LStruct.rcPaint.Right - LStruct.rcPaint.Left) * (LStruct.rcPaint.Bottom - LStruct.rcPaint.Top));
    FillChar(LErase, SizeOf(LErase), 0);
    LErase.Msg := LM_ERASEBKGND;
    LErase.DC := HDC(LContext);
    if DeliverMessage(LErase) = 0 then
    begin
      LBrush := FLCLObject.Brush.Reference.Handle;
      if Gtk4IsGdiObject(LBrush) and (TObject(LBrush) is TGtk4Brush) then
        LContext.FillRect(Rect(0, 0, AWidth, AHeight), TGtk4Brush(LBrush));
    end;
    LStruct.hdc := HDC(LContext);
    FillChar(LPaint, SizeOf(LPaint), 0);
    LPaint.Msg := LM_PAINT;
    LPaint.DC := HDC(LContext);
    LPaint.PaintStruct := @LStruct;
    DeliverMessage(LPaint);
  finally
    LContext.Free;
    Gtk4Tock(gkHandler, LStart);
  end;
end;

procedure TGtk4Widget.Snapshot(ASnapshot: PGtkSnapshot);
var
  LCairo: Pcairo_t;
  LHeight: Integer;
  LExtents: cairo_rectangle_int_t;
  LFull: Boolean;
  LRect: graphene_rect_t;
  LScale: Integer;
  LSnapshot: PGtkSnapshot;
  LWidth: Integer;
begin
  LWidth := gtk_widget_get_width(FWidget);
  LHeight := gtk_widget_get_height(FWidget);
  if (LWidth <= 0) or (LHeight <= 0) then
    Exit;
  LScale := Max(1, gtk_widget_get_scale_factor(FWidget));
  LFull := FNeedsPaint or (FPaintNode = nil) or (FPaintSize.cx <> LWidth) or (FPaintSize.cy <> LHeight) or
    ((FTiles <> nil) and (FTileScale <> LScale));
  if LFull then
  begin
    if (FPaintNode = nil) or (FPaintSize.cx <> LWidth) or (FPaintSize.cy <> LHeight) or (FTileScale <> LScale) or
      not TextureNodes(FWidget) then
      DropTiles;
  end
  else if FDamage <> nil then
  begin
    if FTiles = nil then
    begin
      FTileScale := LScale;
      PaintTiles(LWidth, LHeight, LScale, nil);
    end
    else
    begin
      if cairo_region_num_rectangles(FDamage) > 16 then
      begin
        cairo_region_get_extents(FDamage, @LExtents);
        cairo_region_union_rectangle(FDamage, @LExtents);
      end;
      PaintTiles(LWidth, LHeight, LScale, FDamage);
    end;
  end;
  if FDamage <> nil then
  begin
    cairo_region_destroy(FDamage);
    FDamage := nil;
  end;
  if LFull then
  begin
    DropPaintNode;
    FNeedsPaint := False;
    FPaintSize.cx := LWidth;
    FPaintSize.cy := LHeight;
    if TextureNodes(FWidget) then
    begin
      FTileScale := LScale;
      PaintTiles(LWidth, LHeight, LScale, nil);
      if FPaintNode <> nil then
        gtk_snapshot_append_node(ASnapshot, FPaintNode);
      Exit;
    end;
    LRect.origin.x := 0;
    LRect.origin.y := 0;
    LRect.size.width := LWidth;
    LRect.size.height := LHeight;
    LSnapshot := gtk_snapshot_new;
    LCairo := gtk_snapshot_append_cairo(LSnapshot, @LRect);
    try
      Paint(LCairo, LWidth, LHeight);
    finally
      cairo_destroy(LCairo);
      FPaintNode := gtk_snapshot_free_to_node(LSnapshot);
    end;
  end;
  if FPaintNode <> nil then
    gtk_snapshot_append_node(ASnapshot, FPaintNode);
end;

procedure TGtk4Widget.SetBounds(const ARect: TRect);
var
  LMoved: Boolean;
  LResized: Boolean;
  LWanted: TSize;
begin
  if FHosted then
  begin
    if (ARect.Left = FBounds.Left) and (ARect.Top = FBounds.Top) and (ARect.Right = FBounds.Right) and
      (ARect.Bottom = FBounds.Bottom) then
      Exit;
    LWanted := Size(Max(0, ARect.Right - ARect.Left), Max(0, ARect.Bottom - ARect.Top));
    if (LWanted.cx <> FHostWanted.cx) or (LWanted.cy <> FHostWanted.cy) then
    begin
      FHostWanted := LWanted;
      if Gtk4AllocateDepth = 0 then
        gtk_widget_queue_resize(FWidget)
      else
        g_idle_add(@HostResizeIdle, Self);
    end
    else if Gtk4AllocateDepth = 0 then
      gtk_widget_queue_allocate(FWidget);
    Exit;
  end;
  if (ARect.Left = FBounds.Left) and (ARect.Top = FBounds.Top) and (ARect.Right = FBounds.Right) and
    (ARect.Bottom = FBounds.Bottom) then
    Exit;
  LResized := (ARect.Right - ARect.Left <> FBounds.Right - FBounds.Left) or
    (ARect.Bottom - ARect.Top <> FBounds.Bottom - FBounds.Top);
  LMoved := (ARect.Left <> FBounds.Left) or (ARect.Top <> FBounds.Top);
  FBounds := ARect;
  if (Gtk4AllocateDepth = 0) and (FParent <> nil) and (FParent.FWidget <> nil) then
    gtk_widget_queue_allocate(FParent.FWidget);
  if LResized then
    Invalidate;
  if LMoved then
    LCLSendMoveMsg(FLCLObject, FBounds.Left, FBounds.Top, Move_SourceIsInterface);
  if LResized and Gtk4IsHandle(PtrUInt(Self)) then
    LCLSendSizeMsg(FLCLObject, FBounds.Right - FBounds.Left, FBounds.Bottom - FBounds.Top, SIZE_RESTORED);
end;

procedure TGtk4Widget.SetChildOrder(AChild: TGtk4Widget; AOnTop: Boolean);
begin
  if AOnTop then
    gtk_widget_insert_before(AChild.FWidget, FWidget, nil)
  else
    gtk_widget_insert_after(AChild.FWidget, FWidget, nil);
  gtk_widget_queue_draw(FWidget);
end;

procedure TGtk4Widget.SetParent(AParent: TGtk4Widget);
begin
  if (AParent = FParent) or (Self is TGtk4Window) then
    Exit;
  Unhost;
  if gtk_widget_get_parent(FWidget) <> nil then
    gtk_widget_unparent(FWidget);
  FParent := AParent;
  if FParent <> nil then
    gtk_widget_set_parent(FWidget, FParent.FWidget);
end;

procedure TGtk4Widget.SetUnderlay(AWidget: PGtkWidget; AScale: Single);
begin
  if (AScale <= 0) or (AScale > 1) then
    AScale := 1;
  if (FUnderlay = AWidget) and (FUnderlayScale = AScale) then
    Exit;
  if FUnderlay <> AWidget then
  begin
    if (FUnderlay <> nil) and (gtk_widget_get_parent(FUnderlay) = FWidget) then
      gtk_widget_unparent(FUnderlay);
    FUnderlay := AWidget;
    if FUnderlay <> nil then
    begin
      gtk_widget_set_can_target(FUnderlay, 0);
      gtk_widget_set_focusable(FUnderlay, 0);
      gtk_widget_insert_after(FUnderlay, FWidget, nil);
    end;
  end;
  FUnderlayScale := AScale;
  gtk_widget_queue_allocate(FWidget);
  gtk_widget_queue_draw(FWidget);
end;

procedure TGtk4Widget.SetCursor(ACursor: PGdkCursor);
begin
  gtk_widget_set_cursor(FWidget, ACursor);
end;

procedure TGtk4Window.SetEnabled(AValue: Boolean);
begin
  FDisabled := not AValue;
end;

procedure TGtk4Widget.SetEnabled(AValue: Boolean);
begin
  gtk_widget_set_sensitive(FWidget, Ord(AValue));
end;

function HiddenCheck(AData: gpointer): gboolean; cdecl;

  function Gone(AWidget: TGtk4Widget): Boolean;
  begin
    Result := (AWidget <> nil) and (gtk_widget_get_mapped(AWidget.FWidget) = 0);
  end;

begin
  Result := 0;
  FHiddenCheck := 0;
  try
    if Gone(Gtk4MouseDown) then
      Gtk4MouseDown := nil;
    if Gone(Gtk4Grab) then
      Gtk4Grab := nil;
    if Gone(Gtk4KeyTarget) then
      Gtk4KeyTarget := nil;
    if Gone(Gtk4Capture) then
      Gtk4SetCapture(nil);
  except
    Gtk4HandleException;
  end;
end;

procedure TGtk4Widget.Hidden;
begin
  if not (Self is TGtk4Window) then
  begin
    if FHiddenCheck = 0 then
      FHiddenCheck := g_idle_add(@HiddenCheck, nil);
    Exit;
  end;
  if IsChildOf(Gtk4MouseDown, Self) then
    Gtk4MouseDown := nil;
  if IsChildOf(Gtk4Grab, Self) then
    Gtk4Grab := nil;
  if IsChildOf(Gtk4KeyTarget, Self) then
    Gtk4KeyTarget := nil;
  if IsChildOf(Gtk4Capture, Self) then
    Gtk4SetCapture(nil);
end;

procedure TGtk4Widget.SetVisible(AValue: Boolean);
begin
  if not AValue then
    Hidden;
  if not Gtk4IsHandle(PtrUInt(Self)) then
    Exit;
  gtk_widget_set_visible(FWidget, Ord(AValue));
  if (FParent <> nil) and (Gtk4AllocateDepth = 0) then
    gtk_widget_queue_allocate(FParent.FWidget);
end;

function TGtk4Widget.TopLevel: TGtk4Window;
var
  LWidget: TGtk4Widget;
begin
  LWidget := Self;
  while (LWidget <> nil) and not (LWidget is TGtk4Window) do
    LWidget := LWidget.FParent;
  Result := TGtk4Window(LWidget);
end;

function TGtk4Widget.Visible: Boolean;
begin
  Result := gtk_widget_get_visible(FWidget) <> 0;
end;

constructor TGtk4Window.Create(ALCLObject: TWinControl; const AParams: TCreateParams);
begin
  inherited Create(ALCLObject, AParams);
  FPosition := Point(AParams.X, AParams.Y);
  CreateNative(AParams);
end;

procedure TGtk4Window.AttachControllers(ANative: PGtkWidget);
var
  LController: PGtkEventController;
begin
  LController := gtk_event_controller_legacy_new;
  gtk_event_controller_set_propagation_phase(LController, GTK_PHASE_CAPTURE);
  Gtk4Connect(LController, 'event', @WindowEvent, Self);
  gtk_widget_add_controller(ANative, LController);
  LController := gtk_event_controller_motion_new;
  Gtk4Connect(LController, 'leave', @WindowPointerLeave, Self);
  gtk_widget_add_controller(ANative, LController);
end;

procedure TGtk4Window.CreateNative(const AParams: TCreateParams);
begin
  FWindow := PGtkWindow(gtk_window_new);
  g_object_ref(FWindow);
  gtk_window_set_child(FWindow, FWidget);
  if not (FLCLObject is TCustomForm) or (TCustomForm(FLCLObject).BorderStyle <> bsNone) then
    Gtk4FrameInstall(FWindow, FWidget);
  gtk_window_set_default_size(FWindow, Max(1, AParams.Width), Max(1, AParams.Height) + Gtk4FrameExtraHeight(FWindow));
  if AParams.Caption <> nil then
    gtk_window_set_title(FWindow, AParams.Caption);
  AttachControllers(PGtkWidget(FWindow));
  Gtk4Connect(FWindow, 'close-request', @WindowCloseRequest, Self);
  Gtk4Connect(FWindow, 'notify::is-active', @WindowActiveNotify, Self);
  {$IFDEF MSWINDOWS}
  Gtk4Connect(FWindow, 'notify::maximized', @WindowMaximizedNotify, Self);
  {$ENDIF}
end;

{$IFDEF MSWINDOWS}
function WindowFrameHitTest(AData: Pointer; AX, AY: LongInt): LongInt;
var
  LMessage: TLMNCHitTest;
  LPoint: TPoint;
  LWindow: TGtk4Window;
begin
  Result := 0;
  LWindow := TGtk4Window(AData);
  if not Gtk4IsHandle(PtrUInt(LWindow)) then
    Exit;
  try
    LPoint := LWindow.FLCLObject.ClientToScreen(Point(AX div Gtk4WinPrimaryScale, AY div Gtk4WinPrimaryScale));
    FillChar(LMessage, SizeOf(LMessage), 0);
    LMessage.Msg := LM_NCHITTEST;
    LMessage.XPos := LPoint.X;
    LMessage.YPos := LPoint.Y;
    LWindow.DeliverMessage(LMessage);
    Result := LMessage.Result;
  except
    Result := 0;
  end;
end;

procedure TGtk4Window.MaximizedChanged;
begin
  if gtk_window_is_maximized(FWindow) <> 0 then
    Exit;
  if (Gtk4FrameBar(FWindow) <> nil) and not Gtk4FrameSystem then
    Exit;
  if (FNormalSize.cx > 0) and (FNormalSize.cy > 0) then
    gtk_window_set_default_size(FWindow, FNormalSize.cx, FNormalSize.cy + Gtk4FrameExtraHeight(FWindow));
  gtk_window_unmaximize(FWindow);
end;

function WindowIconHandle(AIcon: TIcon; ASize: Integer): PtrUInt;
var
  LChange: TNotifyEvent;
  LColor: TFPColor;
  LCurrent: Integer;
  LImage: TLazIntfImage;
  LPixel: PByte;
  LPixels: array of Byte;
  X: Integer;
  Y: Integer;
begin
  Result := 0;
  LChange := AIcon.OnChange;
  LCurrent := AIcon.Current;
  AIcon.OnChange := nil;
  try
    AIcon.Current := AIcon.GetBestIndexForSize(Size(ASize, ASize));
    LImage := AIcon.CreateIntfImage;
    try
      if (LImage.Width <= 0) or (LImage.Height <= 0) then
        Exit;
      SetLength(LPixels, LImage.Width * LImage.Height * 4);
      LPixel := @LPixels[0];
      for Y := 0 to LImage.Height - 1 do
        for X := 0 to LImage.Width - 1 do
        begin
          LColor := LImage.Colors[X, Y];
          LPixel[0] := LColor.Blue shr 8;
          LPixel[1] := LColor.Green shr 8;
          LPixel[2] := LColor.Red shr 8;
          LPixel[3] := LColor.Alpha shr 8;
          Inc(LPixel, 4);
        end;
      Result := Gtk4WinCreateIcon(LImage.Width, LImage.Height, @LPixels[0]);
    finally
      LImage.Free;
    end;
  finally
    AIcon.Current := LCurrent;
    AIcon.OnChange := LChange;
  end;
end;

function Gtk4IconHandle(AIcon: TIcon; ASmall: Boolean): PtrUInt;
begin
  if (AIcon = nil) or AIcon.Empty then
    Result := 0
  else
    Result := WindowIconHandle(AIcon, Gtk4WinIconSize(not ASmall));
end;

procedure TGtk4Window.ApplyWinAlpha;
var
  LNative: PGtkWidget;
begin
  LNative := NativeWidget;
  if (FWinAlpha = 0) or (LNative = nil) or (gtk_widget_get_realized(LNative) = 0) or
    (gtk_native_get_surface(PGtkNative(LNative)) = nil) then
    Exit;
  Gtk4WinSetAlpha(Gtk4WinSurfaceHandle(gtk_native_get_surface(PGtkNative(LNative))), FWinAlpha);
end;

procedure TGtk4Window.SetWinAlpha(AValue: Byte);
begin
  if AValue = 0 then
    AValue := 1;
  if (FWinAlpha = 0) and (AValue = 255) then
    Exit;
  FWinAlpha := AValue;
  ApplyWinAlpha;
end;

procedure TGtk4Window.UpdateIcon;
var
  LBig: PtrUInt;
  LHandle: PtrUInt;
  LIcon: TIcon;
  LSmall: PtrUInt;
  LSurface: PGdkSurface;
begin
  if (FWindow = nil) or (gtk_widget_get_realized(PGtkWidget(FWindow)) = 0) or not (FLCLObject is TCustomForm) then
    Exit;
  LSurface := gtk_native_get_surface(PGtkNative(FWindow));
  if LSurface = nil then
    Exit;
  LHandle := Gtk4WinSurfaceHandle(LSurface);
  LIcon := TCustomForm(FLCLObject).Icon;
  if (LIcon = nil) or LIcon.Empty then
    LIcon := Application.Icon;
  if (LIcon = nil) or LIcon.Empty then
  begin
    Gtk4WinSetIcon(LHandle);
    Exit;
  end;
  LBig := WindowIconHandle(LIcon, Gtk4WinIconSize(True));
  LSmall := WindowIconHandle(LIcon, Gtk4WinIconSize(False));
  Gtk4WinSetIcons(LHandle, LBig, LSmall);
  if LBig <> 0 then
  begin
    Gtk4WinDestroyIcon(FIconBig);
    FIconBig := LBig;
  end;
  if LSmall <> 0 then
  begin
    Gtk4WinDestroyIcon(FIconSmall);
    FIconSmall := LSmall;
  end;
end;

procedure TGtk4Window.InstallWinFrame;
var
  LHandle: PtrUInt;
  LSurface: PGdkSurface;
begin
  gtk_widget_realize(PGtkWidget(FWindow));
  LSurface := gtk_native_get_surface(PGtkNative(FWindow));
  if LSurface = nil then
    Exit;
  LHandle := Gtk4WinSurfaceHandle(LSurface);
  UpdateIcon;
  ApplyWinAlpha;
  Gtk4WinApplyDark(LHandle);
  if not Gtk4FrameSystem then
    Exit;
  if Gtk4FrameOf(FWindow) = gfmCustom then
  begin
    FFrameHandle := LHandle;
    Gtk4WinFrameInstall(LHandle, @WindowFrameHitTest, Self, 0);
  end
  else if Gtk4FrameBar(FWindow) <> nil then
  begin
    FFrameHandle := LHandle;
    Gtk4WinFrameInstall(LHandle, nil, nil, 6 * Ord(gtk_window_get_resizable(FWindow) <> 0));
  end
  else if FLCLObject is TCustomForm then
    Gtk4WinRound(LHandle, FLCLObject is THintWindow);
end;
{$ENDIF}

function TGtk4Window.NativeWidget: PGtkWidget;
begin
  Result := PGtkWidget(FWindow);
end;

destructor TGtk4Window.Destroy;
var
  I: Integer;
  LWindow: PGtkWindow;
begin
  for I := FHandles.Count - 1 downto 0 do
    if (TObject(FHandles[I]) is TGtk4Popup) and (TGtk4Popup(FHandles[I]).FOwner = Self) then
      TGtk4Popup(FHandles[I]).Detach;
  if Gtk4ActiveWindow = Self then
    Gtk4ActiveWindow := nil;
  if Gtk4PointerWindow = Self then
    Gtk4PointerWindow := nil;
  if FClampTimer <> 0 then
  begin
    g_source_remove(FClampTimer);
    FClampTimer := 0;
  end;
  if FPlaceTimer <> 0 then
  begin
    g_source_remove(FPlaceTimer);
    FPlaceTimer := 0;
  end;
  {$IFDEF MSWINDOWS}
  Gtk4WinFrameRemove(FFrameHandle);
  Gtk4WinDestroyIcon(FIconBig);
  Gtk4WinDestroyIcon(FIconSmall);
  {$ENDIF}
  LWindow := FWindow;
  FWindow := nil;
  if LWindow <> nil then
  begin
    g_signal_handlers_disconnect_matched(LWindow, G_SIGNAL_MATCH_DATA, 0, 0, nil, nil, Self);
    gtk_window_set_child(LWindow, nil);
  end;
  inherited Destroy;
  if LWindow <> nil then
  begin
    gtk_window_destroy(LWindow);
    g_object_unref(LWindow);
  end;
end;

procedure TGtk4Window.ActiveChanged;
var
  LMessage: TLMSetFocus;
  LOld: TGtk4Widget;
begin
  if FWindow = nil then
    Exit;
  if gtk_window_is_active(FWindow) <> 0 then
  begin
    if Gtk4ActiveWindow = Self then
      Exit;
    Gtk4ActiveWindow := Self;
    if Assigned(Gtk4ActiveHook) then
      Gtk4ActiveHook(Self, True);
    gtk_im_context_set_client_widget(IMContext, FWidget);
    gtk_im_context_focus_in(IMContext);
    LCLSendActivateMsg(FLCLObject, WA_ACTIVE, False);
    if Gtk4IsHandle(PtrUInt(Self)) and (Gtk4ActiveWindow = Self) and
      ((Gtk4Focus = nil) or (Gtk4Focus.TopLevel <> Self)) then
    begin
      if Gtk4IsHandle(PtrUInt(FFocus)) then
        Gtk4SetFocus(FFocus)
      else
        Gtk4SetFocus(Self);
    end;
  end
  else
  begin
    if Gtk4ActiveWindow <> Self then
      Exit;
    if Assigned(Gtk4ActiveHook) then
      Gtk4ActiveHook(Self, False);
    if not Gtk4IsHandle(PtrUInt(Self)) or (Gtk4ActiveWindow <> Self) then
      Exit;
    FillChar(FKeyStates, SizeOf(FKeyStates), 0);
    Gtk4Modifiers := 0;
    LOld := Gtk4Focus;
    Gtk4Focus := nil;
    Gtk4ActiveWindow := nil;
    if Gtk4IsHandle(PtrUInt(LOld)) then
    begin
      FillChar(LMessage, SizeOf(LMessage), 0);
      LMessage.Msg := LM_KILLFOCUS;
      LOld.DeliverMessage(LMessage);
    end;
    if Gtk4IsHandle(PtrUInt(Self)) then
      LCLSendActivateMsg(FLCLObject, WA_INACTIVE, False);
  end;
end;

procedure TGtk4Window.Activate;
begin
  gtk_window_present(FWindow);
end;

function TGtk4Window.XWindow: PtrUInt;
var
  LSurface: PGdkSurface;
begin
  Result := 0;
  if (FWindow = nil) or not X11Ready then
    Exit;
  LSurface := gtk_native_get_surface(PGtkNative(FWindow));
  if LSurface <> nil then
    Result := {$IFDEF MSWINDOWS}Gtk4WinSurfaceHandle(LSurface){$ELSE}GdkX11SurfaceGetXid(LSurface){$ENDIF};
end;

function TGtk4Window.NativeScale: Integer;
begin
  Result := Max(1, gtk_widget_get_scale_factor(PGtkWidget(FWindow)));
end;

function TGtk4Window.ContentOffset: TPoint;
var
  LNativeX: Double;
  LNativeY: Double;
  LX: Double;
  LY: Double;
begin
  LNativeX := 0;
  LNativeY := 0;
  LX := 0;
  LY := 0;
  gtk_native_get_surface_transform(PGtkNative(FWindow), @LNativeX, @LNativeY);
  gtk_widget_translate_coordinates(FWidget, PGtkWidget(FWindow), 0, 0, @LX, @LY);
  Result := Point(Round(LNativeX + LX), Round(LNativeY + LY));
end;

function TGtk4Window.WantsPosition: Boolean;
begin
  Result := (FLCLObject is TCustomForm) and not (TCustomForm(FLCLObject).Position in [poDefault, poDefaultPosOnly]);
end;

procedure TGtk4Window.MoveNative;
var
  LChild: PtrUInt;
  LChildren: Pointer;
  LCount: Cardinal;
  LFrame: PtrUInt;
  LFrameX: LongInt;
  LFrameY: LongInt;
  LOffset: TPoint;
  LParent: PtrUInt;
  LRoot: PtrUInt;
  LScale: Integer;
  LWindow: PtrUInt;
begin
  LWindow := XWindow;
  if LWindow = 0 then
    Exit;
  if {$IFDEF MSWINDOWS}Gtk4WinZoomed(LWindow) or {$ENDIF}(gtk_window_is_maximized(FWindow) <> 0) then
    Exit;
  {$IFDEF MSWINDOWS}
  LScale := NativeScale;
  LOffset := ContentOffset;
  Gtk4WinMoveClient(LWindow, (FPosition.X - LOffset.X) * LScale, (FPosition.Y - LOffset.Y) * LScale);
  FMoveTime := g_get_monotonic_time;
  Exit;
  {$ENDIF}
  LFrame := LWindow;
  repeat
    LChildren := nil;
    LParent := 0;
    LRoot := 0;
    LCount := 0;
    if XQueryTreeProc(FX11Display, LFrame, @LRoot, @LParent, @LChildren, @LCount) = 0 then
      Break;
    if LChildren <> nil then
      XFreeProc(LChildren);
    if (LParent = 0) or (LParent = LRoot) then
      Break;
    LFrame := LParent;
  until False;
  LFrameX := 0;
  LFrameY := 0;
  if LFrame <> LWindow then
    XTranslateCoordinatesProc(FX11Display, LWindow, LFrame, 0, 0, @LFrameX, @LFrameY, @LChild);
  LScale := NativeScale;
  LOffset := ContentOffset;
  XMoveWindowProc(FX11Display, LWindow, (FPosition.X - LOffset.X) * LScale - LFrameX,
    (FPosition.Y - LOffset.Y) * LScale - LFrameY);
  FMoveTime := g_get_monotonic_time;
end;

procedure TGtk4Window.SyncPosition;
var
  LChild: PtrUInt;
  LNew: TPoint;
  LOffset: TPoint;
  LScale: Integer;
  LWindow: PtrUInt;
  LX: LongInt;
  LY: LongInt;
begin
  if (FWindow = nil) or (gtk_widget_get_mapped(PGtkWidget(FWindow)) = 0) then
    Exit;
  LWindow := XWindow;
  if LWindow = 0 then
    Exit;
  LX := 0;
  LY := 0;
  if (FLCLObject is TCustomForm) and (TCustomForm(FLCLObject).WindowState = wsNormal) and
    ({$IFDEF MSWINDOWS}Gtk4WinZoomed(LWindow) or {$ENDIF}(gtk_window_is_maximized(FWindow) <> 0)) then
    Exit;
  {$IFDEF MSWINDOWS}
  if not Gtk4WinClientOrigin(LWindow, LX, LY) then
    Exit;
  {$ELSE}
  if XTranslateCoordinatesProc(FX11Display, LWindow, FX11Root, 0, 0, @LX, @LY, @LChild) = 0 then
    Exit;
  {$ENDIF}
  LScale := NativeScale;
  LOffset := ContentOffset;
  LNew := Point(LX div LScale + LOffset.X, LY div LScale + LOffset.Y);
  if FMoveTime <> 0 then
  begin
    if ((LNew.X <> FPosition.X) or (LNew.Y <> FPosition.Y)) and (g_get_monotonic_time - FMoveTime < 500000) then
      Exit;
    FMoveTime := 0;
  end;
  if (LNew.X = FPosition.X) and (LNew.Y = FPosition.Y) then
    Exit;
  FPosition := LNew;
  OffsetRect(FBounds, LNew.X - FBounds.Left, LNew.Y - FBounds.Top);
  LCLSendMoveMsg(FLCLObject, LNew.X, LNew.Y, Move_SourceIsInterface);
end;

function TGtk4Window.PlaceRetry: Boolean;
var
  LChildren: Pointer;
  LCount: Cardinal;
  LParent: PtrUInt;
  LRoot: PtrUInt;
  LWindow: PtrUInt;
begin
  Inc(FPlaceTicks);
  Result := FPlaceTicks < 40;
  LWindow := XWindow;
  if (FWindow <> nil) and (LWindow <> 0) and (gtk_widget_get_mapped(PGtkWidget(FWindow)) <> 0) then
  begin
    if FPlaceTicks > 0 then
    begin
      {$IFDEF MSWINDOWS}
      FPlaceTicks := -100;
      if WantsPosition then
        MoveNative;
      Exit(True);
      {$ENDIF}
      LChildren := nil;
      LParent := 0;
      LRoot := 0;
      LCount := 0;
      if XQueryTreeProc(FX11Display, LWindow, @LRoot, @LParent, @LChildren, @LCount) <> 0 then
      begin
        if LChildren <> nil then
          XFreeProc(LChildren);
        if (LParent <> LRoot) or (FPlaceTicks > 8) then
        begin
          FPlaceTicks := -100;
          if WantsPosition then
            MoveNative;
        end;
      end;
    end
    else
      SyncPosition;
  end;
  if FPlaceTicks = -60 then
    Result := False;
  if not Result then
  begin
    FPlaceTimer := 0;
    if FPlaceTicks > 0 then
      FPlaceTicks := -1;
  end;
end;

function TGtk4Window.ClampRetry: Boolean;
begin
  Result := False;
  if (FWindow <> nil) and (FBounds.Right - FBounds.Left = FClampGot.cx) and (FBounds.Bottom - FBounds.Top = FClampGot.cy) then
  begin
    if MonitorFits(FClampWanted.cx, FClampWanted.cy) then
      gtk_window_set_default_size(FWindow, FClampWanted.cx, FClampWanted.cy + Gtk4FrameExtraHeight(FWindow))
    else
    begin
      Dec(FClampTries);
      Result := FClampTries > 0;
    end;
  end;
  if not Result then
    FClampTimer := 0;
end;

procedure TGtk4Window.Allocated(AWidth, AHeight: Integer);
var
  LSizeType: Integer;
begin
  if (AWidth = FBounds.Right - FBounds.Left) and (AHeight = FBounds.Bottom - FBounds.Top) then
    Exit;
  if (FWindow <> nil) and not FClampDone and
    ((AWidth < FBounds.Right - FBounds.Left) or (AHeight < FBounds.Bottom - FBounds.Top)) and
    (gtk_window_is_maximized(FWindow) = 0) and (gtk_window_is_fullscreen(FWindow) = 0) and
    not MonitorFits(FBounds.Right - FBounds.Left, FBounds.Bottom - FBounds.Top) then
  begin
    FClampDone := True;
    FClampWanted.cx := FBounds.Right - FBounds.Left;
    FClampWanted.cy := FBounds.Bottom - FBounds.Top;
    FClampGot.cx := AWidth;
    FClampGot.cy := AHeight;
    FClampTries := 40;
    FClampTimer := g_timeout_add(250, @WindowClampTimer, Self);
  end;
  FBounds.Right := FBounds.Left + AWidth;
  FBounds.Bottom := FBounds.Top + AHeight;
  if (FWindow <> nil) and (gtk_window_is_maximized(FWindow) <> 0) then
    LSizeType := SIZE_MAXIMIZED
  else
  begin
    LSizeType := SIZE_RESTORED;
    if (FWindow <> nil) and (gtk_window_is_fullscreen(FWindow) = 0) then
      FNormalSize := Size(AWidth, AHeight);
  end;
  LCLSendSizeMsg(FLCLObject, AWidth, AHeight, LSizeType);
end;

procedure TGtk4Window.Measure(AOrientation: GtkOrientation; out AMinimum, ANatural: Integer);
begin
  inherited Measure(AOrientation, AMinimum, ANatural);
  if AOrientation = GTK_ORIENTATION_HORIZONTAL then
    AMinimum := FMinSize.cx
  else
    AMinimum := FMinSize.cy;
  ANatural := Max(ANatural, AMinimum);
end;

procedure TGtk4Window.SetBounds(const ARect: TRect);
var
  LHeight: Integer;
  LOld: TSize;
  LWidth: Integer;
begin
  if ((ARect.Left <> FPosition.X) or (ARect.Top <> FPosition.Y)) and (Gtk4AllocateDepth = 0) and (FWindow <> nil) and
    (FPlaceTicks < 0) and (gtk_widget_get_mapped(PGtkWidget(FWindow)) <> 0) then
  begin
    FPosition := ARect.TopLeft;
    MoveNative;
  end;
  FPosition := ARect.TopLeft;
  LWidth := Max(1, ARect.Right - ARect.Left);
  LHeight := Max(1, ARect.Bottom - ARect.Top);
  if (LWidth = FBounds.Right - FBounds.Left) and (LHeight = FBounds.Bottom - FBounds.Top) then
  begin
    FBounds := ARect;
    Exit;
  end;
  LOld := Size(FBounds.Right - FBounds.Left, FBounds.Bottom - FBounds.Top);
  FBounds := ARect;
  if Gtk4AllocateDepth = 0 then
  begin
    if (gtk_window_is_maximized(FWindow) = 0) and (gtk_window_is_fullscreen(FWindow) = 0) then
      FNormalSize := Size(LWidth, LHeight);
    gtk_window_set_default_size(FWindow, LWidth, LHeight + Gtk4FrameExtraHeight(FWindow));
    gtk_widget_queue_resize(FWidget);
    {$IFDEF MSWINDOWS}
    if (gtk_widget_get_mapped(PGtkWidget(FWindow)) <> 0) and (gtk_window_is_fullscreen(FWindow) = 0) and
      (gtk_native_get_surface(PGtkNative(FWindow)) <> nil) then
      Gtk4WinResizeBy(Gtk4WinSurfaceHandle(gtk_native_get_surface(PGtkNative(FWindow))),
        (LWidth - LOld.cx) * NativeScale, (LHeight - LOld.cy) * NativeScale);
    {$ENDIF}
  end;
end;

procedure TGtk4Window.SetMinSize(AWidth, AHeight: Integer);
begin
  if (FMinSize.cx = AWidth) and (FMinSize.cy = AHeight) then
    Exit;
  FMinSize.cx := AWidth;
  FMinSize.cy := AHeight;
  gtk_widget_queue_resize(FWidget);
end;

procedure TGtk4Window.SetTitle(const ATitle: string);
begin
  if FWindow <> nil then
    gtk_window_set_title(FWindow, PAnsiChar(ATitle));
end;

procedure TGtk4Window.SetVisible(AValue: Boolean);
var
  LMapped: Boolean;
begin
  if AValue then
  begin
    LMapped := gtk_widget_get_mapped(PGtkWidget(FWindow)) <> 0;
    gtk_widget_set_visible(FWidget, 1);
    {$IFDEF MSWINDOWS}
    if not LMapped then
      InstallWinFrame;
    {$ENDIF}
    gtk_window_present(FWindow);
    Gtk4StatsWatchClock(gtk_widget_get_frame_clock(PGtkWidget(FWindow)));
    if X11Ready and (FPlaceTimer = 0) and not LMapped then
    begin
      FPlaceTicks := 0;
      FPlaceTimer := g_timeout_add(25, @WindowPlaceTimer, Self);
    end;
  end
  else
  begin
    Hidden;
    if Gtk4IsHandle(PtrUInt(Self)) then
      gtk_widget_set_visible(PGtkWidget(FWindow), 0);
  end;
end;

procedure TGtk4Popup.CreateNative(const AParams: TCreateParams);
const
  Css: PAnsiChar = 'popover.lcl-popup, popover.lcl-popup > contents { padding: 0; margin: 0; border: none; ' +
    'border-radius: 0; box-shadow: none; background: none; min-width: 0; min-height: 0; }';
begin
  if FPopupCss = nil then
  begin
    FPopupCss := gtk_css_provider_new;
    gtk_css_provider_load_from_data(FPopupCss, Css, -1);
    gtk_style_context_add_provider_for_display(gdk_display_get_default, PGtkStyleProvider(FPopupCss), 800);
  end;
  if Gtk4IsHandle(AParams.WndParent) then
    FOwnerHint := TGtk4Widget(AParams.WndParent);
  FPopover := PGtkPopover(gtk_popover_new);
  g_object_ref_sink(FPopover);
  gtk_popover_set_has_arrow(FPopover, 0);
  gtk_popover_set_autohide(FPopover, 0);
  gtk_popover_set_position(FPopover, GTK_POS_BOTTOM);
  gtk_widget_set_halign(PGtkWidget(FPopover), GTK_ALIGN_START);
  gtk_widget_add_css_class(PGtkWidget(FPopover), 'lcl-popup');
  gtk_widget_set_can_focus(PGtkWidget(FPopover), 0);
  gtk_popover_set_child(FPopover, FWidget);
  AttachControllers(PGtkWidget(FPopover));
end;

destructor TGtk4Popup.Destroy;
var
  LPopover: PGtkPopover;
begin
  LPopover := FPopover;
  if LPopover <> nil then
  begin
    gtk_widget_set_visible(PGtkWidget(LPopover), 0);
    Detach;
    gtk_popover_set_child(LPopover, nil);
  end;
  FPopover := nil;
  inherited Destroy;
  if LPopover <> nil then
    g_object_unref(LPopover);
end;

procedure TGtk4Popup.Activate;
begin
end;

procedure TGtk4Popup.Allocated(AWidth, AHeight: Integer);
begin
end;

procedure TGtk4Popup.Detach;
begin
  if FPopover = nil then
    Exit;
  gtk_widget_set_visible(PGtkWidget(FPopover), 0);
  if gtk_widget_get_parent(PGtkWidget(FPopover)) <> nil then
    gtk_widget_unparent(PGtkWidget(FPopover));
  FOwner := nil;
end;

function TGtk4Popup.NativeWidget: PGtkWidget;
begin
  Result := PGtkWidget(FPopover);
end;

function TGtk4Popup.ResolveOwner: TGtk4Window;
var
  I: Integer;
begin
  Result := nil;
  if Gtk4IsHandle(PtrUInt(FOwnerHint)) then
    Result := FOwnerHint.TopLevel;
  if (Result = nil) or (Result = Self) or not Result.Visible then
    Result := Gtk4ActiveWindow;
  if (Result = nil) or (Result = Self) or not Result.Visible then
    Result := Gtk4PointerWindow;
  if (Result = nil) or (Result = Self) or not Result.Visible then
  begin
    Result := nil;
    for I := 0 to FHandles.Count - 1 do
      if (TObject(FHandles[I]) is TGtk4Window) and not (TObject(FHandles[I]) is TGtk4Popup) and
        TGtk4Window(FHandles[I]).Visible then
        Exit(TGtk4Window(FHandles[I]));
  end;
end;

procedure TGtk4Popup.SetBounds(const ARect: TRect);
var
  LResized: Boolean;
begin
  LResized := (ARect.Right - ARect.Left <> FBounds.Right - FBounds.Left) or
    (ARect.Bottom - ARect.Top <> FBounds.Bottom - FBounds.Top);
  FPosition := ARect.TopLeft;
  FBounds := ARect;
  if LResized then
  begin
    Invalidate;
    gtk_widget_queue_resize(FWidget);
    LCLSendSizeMsg(FLCLObject, FBounds.Right - FBounds.Left, FBounds.Bottom - FBounds.Top, SIZE_RESTORED);
  end;
  if Gtk4IsHandle(PtrUInt(Self)) then
    UpdatePlacement;
end;

procedure TGtk4Popup.SetVisible(AValue: Boolean);
var
  LOwner: TGtk4Window;
begin
  if not AValue then
  begin
    Hidden;
    if not Gtk4IsHandle(PtrUInt(Self)) then
      Exit;
    gtk_widget_set_visible(PGtkWidget(FPopover), 0);
    if Gtk4PointerWindow = Self then
      Gtk4PointerWindow := FOwner;
    Exit;
  end;
  LOwner := ResolveOwner;
  if LOwner = nil then
    Exit;
  if LOwner <> FOwner then
  begin
    Detach;
    FOwner := LOwner;
    gtk_widget_set_parent(PGtkWidget(FPopover), FOwner.FWidget);
  end;
  gtk_widget_set_visible(FWidget, 1);
  UpdatePlacement;
  {$IFDEF MSWINDOWS}
  gtk_widget_realize(PGtkWidget(FPopover));
  if gtk_native_get_surface(PGtkNative(FPopover)) <> nil then
  begin
    Gtk4WinNoActivate(Gtk4WinSurfaceHandle(gtk_native_get_surface(PGtkNative(FPopover))));
    if not Gtk4TranslucentSurfaces then
      Gtk4WinRound(Gtk4WinSurfaceHandle(gtk_native_get_surface(PGtkNative(FPopover))), True);
  end;
  {$ENDIF}
  gtk_widget_set_visible(PGtkWidget(FPopover), 1);
  gtk_popover_present(FPopover);
  {$IFDEF MSWINDOWS}
  ApplyWinAlpha;
  {$ENDIF}
end;

procedure TGtk4Popup.UpdatePlacement;
var
  LRect: GdkRectangle;
begin
  if FOwner = nil then
    Exit;
  LRect.x := FPosition.X - FOwner.FPosition.X;
  LRect.y := FPosition.Y - FOwner.FPosition.Y - 1;
  LRect.width := 1;
  LRect.height := 1;
  gtk_popover_set_pointing_to(FPopover, @LRect);
  if gtk_widget_get_visible(PGtkWidget(FPopover)) <> 0 then
    gtk_popover_present(FPopover);
end;

initialization
  Gtk4CaptureScreen := @CaptureScreen;

finalization
  FreeAndNil(FHandles);

end.
