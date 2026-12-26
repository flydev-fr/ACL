unit Gtk4Int;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, Math, dynlibs,
  InterfaceBase, LCLType, LCLProc, LMessages, LCLPlatformDef, LCLMessageGlue, Controls, Forms, Graphics, GraphType,
  gtk4, Gtk4Platform, Gtk4Frame, Gtk4Proc, Gtk4Stats, Gtk4Objects, Gtk4Widgets, Gtk4Prompt;

type
  TGtk4Timer = class
  public
    Proc: TWSTimerProc;
    SourceId: Cardinal;
  end;

  TGtk4WidgetSet = class(TWidgetSet)
  private
    FClipboardDone: Boolean;
    FClipboardFormats: TStringList;
    FClipboardRequest: array[TClipboardType] of TClipboardRequestEvent;
    FClipboardSignals: array[TClipboardType] of Boolean;
    FClipboardText: string;
    FGlobalCursor: HCURSOR;
    FTimers: TFPList;
    FWorkAreaProc: Pointer;
    function Clipboard(AType: TClipboardType): PGdkClipboard;
    function IsTextFormat(AFormat: TClipboardFormat): Boolean;
    function MonitorRect(AIndex: Integer; AWorkArea: Boolean): TRect;
    function MonitorCount: Integer;
    function MonitorAt(const APoint: TPoint): Integer;
    procedure WakeMainThreadHandler(Sender: TObject);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure ClipboardChanged(AClipboard: PGdkClipboard);
    procedure ClipboardTextReady(const AText: string);

    function LCLPlatform: TLCLPlatform; override;
    function AllocateHWnd(Method: TLCLWndMethod): HWND; override;
    procedure DeallocateHWnd(Wnd: HWND); override;
    function GetLCLCapability(ACapability: TLCLCapability): PtrUInt; override;
    procedure AppInit(var ScreenInfo: TScreenInfo); override;
    procedure AppProcessMessages; override;
    procedure AppWaitMessage; override;
    procedure AppTerminate; override;
    procedure AppMinimize; override;
    procedure AppRestore; override;
    procedure AppBringToFront; override;
    procedure AppSetTitle(const ATitle: string); override;
    function CreateTimer(Interval: integer; TimerProc: TWSTimerProc): TLCLHandle; override;
    function DestroyTimer(TimerHandle: TLCLHandle): boolean; override;
    function DCGetPixel(CanvasHandle: HDC; X, Y: integer): TGraphicsColor; override;
    procedure DCSetPixel(CanvasHandle: HDC; X, Y: integer; AColor: TGraphicsColor); override;
    procedure DCRedraw(CanvasHandle: HDC); override;
    procedure DCSetAntialiasing(CanvasHandle: HDC; AEnabled: Boolean); override;

    function Arc(DC: HDC; Left, Top, Right, Bottom, Angle16Deg, Angle16DegLength: Integer): Boolean; override;
    function BeginPaint(Handle: hwnd; var PS: TPaintStruct): hdc; override;
    function BitBlt(DestDC: HDC; X, Y, Width, Height: Integer; SrcDC: HDC; XSrc, YSrc: Integer; Rop: DWORD): Boolean; override;
    function ClientToScreen(Handle: HWND; var P: TPoint): Boolean; override;
    function CombineRgn(Dest, Src1, Src2: HRGN; fnCombineMode: Longint): Longint; override;
    function CreateBitmap(Width, Height: Integer; Planes, BitCount: Longint; BitmapBits: Pointer): HBITMAP; override;
    function CreateBrushIndirect(const LogBrush: TLogBrush): HBRUSH; override;
    function CreateCompatibleBitmap(DC: HDC; Width, Height: Integer): HBITMAP; override;
    function CreateCompatibleDC(DC: HDC): HDC; override;
    function CreateEllipticRgn(X1, Y1, X2, Y2: Integer): HRGN; override;
    function CreateFontIndirect(const LogFont: TLogFont): HFONT; override;
    function CreateFontIndirectEx(const LogFont: TLogFont; const LongFontName: string): HFONT; override;
    function CreatePatternBrush(ABitmap: HBITMAP): HBRUSH; override;
    function CreatePenIndirect(const LogPen: TLogPen): HPEN; override;
    function CreatePolygonRgn(Points: PPoint; NumPts: Integer; FillMode: integer): HRGN; override;
    function CreateRectRgn(X1, Y1, X2, Y2: Integer): HRGN; override;
    function CreateRoundRectRgn(X1, Y1, X2, Y2, nWidthEllipse, nHeightEllipse: Integer): HRGN; override;
    function DeleteDC(hDC: HDC): Boolean; override;
    function DeleteObject(GDIObject: HGDIOBJ): Boolean; override;
    function DestroyCursor(Handle: HCURSOR): Boolean; override;
    function DrawFocusRect(DC: HDC; const Rect: TRect): Boolean; override;
    function DrawText(DC: HDC; Str: PChar; Count: Integer; var Rect: TRect; Flags: Cardinal): Integer; override;
    function EnableWindow(hWnd: HWND; bEnable: Boolean): Boolean; override;
    function EndPaint(Handle: hwnd; var PS: TPaintStruct): Integer; override;
    function EnumDisplayMonitors(hdc: HDC; lprcClip: PRect; lpfnEnum: MonitorEnumProc; dwData: LPARAM): LongBool; override;
    function Ellipse(DC: HDC; x1, y1, x2, y2: Integer): Boolean; override;
    function EqualRgn(Rgn1: HRGN; Rgn2: HRGN): Boolean; override;
    function ExcludeClipRect(dc: hdc; Left, Top, Right, Bottom: Integer): Integer; override;
    function ExtCreatePen(dwPenStyle, dwWidth: DWord; const lplb: TLogBrush; dwStyleCount: DWord; lpStyle: PDWord): HPEN; override;
    function ExtTextOut(DC: HDC; X, Y: Integer; Options: Longint; Rect: PRect; Str: PChar; Count: Longint; Dx: PInteger): Boolean; override;
    function ExtSelectClipRGN(dc: hdc; rgn: hrgn; Mode: Longint): Integer; override;
    function FillRect(DC: HDC; const Rect: TRect; Brush: HBRUSH): Boolean; override;
    function FillRgn(DC: HDC; RegionHnd: HRGN; hbr: HBRUSH): BOOL; override;
    function FrameRect(DC: HDC; const ARect: TRect; hBr: HBRUSH): Integer; override;
    function GetActiveWindow: HWND; override;
    function GetBkColor(DC: HDC): TColorRef; override;
    function GetCapture: HWND; override;
    function GetClientRect(handle: HWND; var Rect: TRect): Boolean; override;
    function GetClipBox(DC: hDC; lpRect: PRect): Longint; override;
    function GetClipRGN(DC: hDC; RGN: hRGN): Longint; override;
    function GetCurrentObject(DC: HDC; uObjectType: UINT): HGDIOBJ; override;
    function GetCursorPos(var lpPoint: TPoint): Boolean; override;
    function GetDC(hWnd: HWND): HDC; override;
    function GetDeviceCaps(DC: HDC; Index: Integer): Integer; override;
    function GetDoubleClickTime: UINT; override;
    function GetFocus: HWND; override;
    function GetForegroundWindow: HWND; override;
    function GetKeyState(nVirtKey: Integer): Smallint; override;
    function GetMonitorInfo(hMonitor: HMONITOR; lpmi: PMonitorInfo): Boolean; override;
    function GetDpiForMonitor(hmonitor: HMONITOR; dpiType: TMonitorDpiType; out dpiX: UINT; out dpiY: UINT): HRESULT; override;
    function GetObject(GDIObject: HGDIOBJ; BufSize: Integer; Buf: Pointer): Integer; override;
    function GetParent(Handle: HWND): HWND; override;
    function GetProp(Handle: hwnd; Str: PChar): Pointer; override;
    function GetRgnBox(RGN: HRGN; lpRect: PRect): Longint; override;
    function GetStockObject(Value: Integer): TLCLHandle; override;
    function GetSysColor(nIndex: Integer): DWORD; override;
    function GetSysColorBrush(nIndex: Integer): HBrush; override;
    function GetSystemMetrics(nIndex: Integer): Integer; override;
    function GetTextColor(DC: HDC): TColorRef; override;
    function GetTextExtentExPoint(DC: HDC; Str: PChar; Count, MaxWidth: Integer; MaxCount, PartialWidths: PInteger; var Size: TSize): Boolean; override;
    function GetTextExtentPoint(DC: HDC; Str: PChar; Count: Integer; var Size: TSize): Boolean; override;
    function GetTextMetrics(DC: HDC; var TM: TTextMetric): Boolean; override;
    function GetViewPortOrgEx(DC: HDC; P: PPoint): Integer; override;
    function GetWindowOrgEx(dc: hdc; P: PPoint): Integer; override;
    function GetWindowRect(Handle: hwnd; var Rect: TRect): Integer; override;
    function IntersectClipRect(dc: hdc; Left, Top, Right, Bottom: Integer): Integer; override;
    function InvalidateRect(aHandle: HWND; ARect: pRect; bErase: Boolean): Boolean; override;
    function InvalidateRgn(Handle: HWND; Rgn: HRGN; Erase: Boolean): Boolean; override;
    function IsIconic(handle: HWND): boolean; override;
    function IsWindow(handle: HWND): boolean; override;
    function IsWindowEnabled(handle: HWND): boolean; override;
    function IsWindowVisible(handle: HWND): boolean; override;
    function IsZoomed(handle: HWND): boolean; override;
    function LineTo(DC: HDC; X, Y: Integer): Boolean; override;
    function MonitorFromPoint(ptScreenCoords: TPoint; dwFlags: DWord): HMONITOR; override;
    function MonitorFromRect(lprcScreenCoords: PRect; dwFlags: DWord): HMONITOR; override;
    function MonitorFromWindow(hWnd: HWND; dwFlags: DWord): HMONITOR; override;
    function MoveToEx(DC: HDC; X, Y: Integer; OldPoint: PPoint): Boolean; override;
    function OffsetRgn(RGN: HRGN; nXOffset, nYOffset: Integer): Integer; override;
    function PolyBezier(DC: HDC; Points: PPoint; NumPts: Integer; Filled, Continuous: boolean): boolean; override;
    function Polygon(DC: HDC; Points: PPoint; NumPts: Integer; Winding: boolean): boolean; override;
    function Polyline(DC: HDC; Points: PPoint; NumPts: Integer): boolean; override;
    function PostMessage(Handle: HWND; Msg: Cardinal; WParam: WParam; LParam: LParam): Boolean; override;
    function PtInRegion(RGN: HRGN; X, Y: Integer): Boolean; override;
    function Rectangle(DC: HDC; X1, Y1, X2, Y2: Integer): Boolean; override;
    function RectInRegion(RGN: HRGN; ARect: TRect): Boolean; override;
    function RectVisible(DC: HDC; const ARect: TRect): Boolean; override;
    function RedrawWindow(Wnd: HWND; lprcUpdate: PRECT; hrgnUpdate: HRGN; flags: UINT): Boolean; override;
    function ReleaseCapture: Boolean; override;
    function ReleaseDC(hWnd: HWND; DC: HDC): Integer; override;
    function RestoreDC(DC: HDC; SavedDC: Integer): Boolean; override;
    function RoundRect(DC: hDC; X1, Y1, X2, Y2: Integer; RX, RY: Integer): Boolean; override;
    function SaveDC(DC: HDC): Integer; override;
    function ScreenToClient(Handle: HWND; var P: TPoint): Integer; override;
    function ScrollWindowEx(hWnd: HWND; dx, dy: Integer; prcScroll, prcClip: PRect; hrgnUpdate: HRGN; prcUpdate: PRect; flags: UINT): Boolean; override;
    function SelectClipRGN(DC: hDC; RGN: HRGN): Longint; override;
    function SelectObject(DC: HDC; GDIObj: HGDIOBJ): HGDIOBJ; override;
    function SendMessage(HandleWnd: HWND; Msg: Cardinal; WParam: WParam; LParam: LParam): LResult; override;
    function SetActiveWindow(Handle: HWND): HWND; override;
    function SetBkColor(DC: HDC; Color: TColorRef): TColorRef; override;
    function SetBkMode(DC: HDC; bkMode: Integer): Integer; override;
    function SetCapture(AHandle: HWND): HWND; override;
    function SetCursor(hCursor: HICON): HCURSOR; override;
    function SetFocus(hWnd: HWND): HWND; override;
    function SetForegroundWindow(hWnd: HWND): Boolean; override;
    function SetParent(hWndChild: HWND; hWndParent: HWND): HWND; override;
    function SetRectRgn(aRGN: HRGN; X1, Y1, X2, Y2: Integer): Boolean; override;
    function SetTextColor(DC: HDC; Color: TColorRef): TColorRef; override;
    function SetViewPortOrgEx(DC: HDC; NewX, NewY: Integer; OldPoint: PPoint): Boolean; override;
    function SetWindowOrgEx(dc: hdc; NewX, NewY: Integer; OldPoint: PPoint): Boolean; override;
    function SetWindowPos(hWnd: HWND; hWndInsertAfter: HWND; X, Y, cx, cy: Integer; uFlags: UINT): Boolean; override;
    function ShowWindow(hWnd: HWND; nCmdShow: Integer): Boolean; override;
    function StretchBlt(DestDC: HDC; X, Y, Width, Height: Integer; SrcDC: HDC; XSrc, YSrc, SrcWidth, SrcHeight: Integer; Rop: Cardinal): Boolean; override;
    function SystemParametersInfo(uiAction: DWord; uiParam: DWord; pvParam: Pointer; fWinIni: DWord): LongBool; override;
    function TextOut(DC: HDC; X, Y: Integer; Str: Pchar; Count: Integer): Boolean; override;
    function UpdateWindow(Handle: HWND): Boolean; override;
    function WindowFromPoint(Point: TPoint): HWND; override;

    function ClipboardFormatToMimeType(FormatID: TClipboardFormat): string; override;
    function ClipboardGetData(ClipboardType: TClipboardType; FormatID: TClipboardFormat; Stream: TStream): boolean; override;
    function ClipboardGetFormats(ClipboardType: TClipboardType; var Count: integer; var List: PClipboardFormat): boolean; override;
    function ClipboardGetOwnerShip(ClipboardType: TClipboardType; OnRequestProc: TClipboardRequestEvent; FormatCount: integer; Formats: PClipboardFormat): boolean; override;
    function ClipboardRegisterFormat(const AMimeType: string): TClipboardFormat; override;
    function CreateEmptyRegion: hRGN; override;
    function CreateRegionCopy(SrcRGN: hRGN): hRGN; override;
    function CreateStandardCursor(ACursor: SmallInt): hCursor; override;
    function Frame3d(DC: HDC; var ARect: TRect; const FrameWidth: integer; const Style: TGraphicsBevelCut): Boolean; override;
    function GetClientBounds(handle: HWND; var ARect: TRect): Boolean; override;
    function GetDeviceSize(DC: HDC; var p: TPoint): boolean; override;
    function GetLCLOwnerObject(Handle: HWnd): TObject; override;
    function GetWindowRelativePosition(Handle: hwnd; var Left, Top: integer): boolean; override;
    function GetWindowSize(Handle: hwnd; var Width, Height: integer): boolean; override;
    function RadialChord(DC: HDC; x1, y1, x2, y2, sx, sy, ex, ey: Integer): Boolean; override;
    function RadialPie(DC: HDC; x1, y1, x2, y2, Angle1, Angle2: Integer): Boolean; override;
    function PromptUser(const DialogCaption, DialogMessage: String; DialogType: longint; Buttons: PLongint;
      ButtonCount, DefaultIndex, EscapeResult: Longint): Longint; override;
    function RawImage_CreateBitmaps(const ARawImage: TRawImage; out ABitmap, AMask: HBitmap; ASkipMask: Boolean = False): Boolean; override;
    function RawImage_DescriptionFromBitmap(ABitmap: HBITMAP; out ADesc: TRawImageDescription): Boolean; override;
    function RawImage_DescriptionFromDevice(ADC: HDC; out ADesc: TRawImageDescription): Boolean; override;
    function RawImage_FromBitmap(out ARawImage: TRawImage; ABitmap, AMask: HBITMAP; ARect: PRect = nil): Boolean; override;
    function RawImage_FromDevice(out ARawImage: TRawImage; ADC: HDC; const ARect: TRect): Boolean; override;
    function StretchMaskBlt(DestDC: HDC; X, Y, Width, Height: Integer; SrcDC: HDC; XSrc, YSrc, SrcWidth, SrcHeight: Integer; Mask: HBITMAP; XMask, YMask: Integer; Rop: DWORD): Boolean; override;
  end;

var
  Gtk4WidgetSet: TGtk4WidgetSet;

implementation

type
  PGtk4PostedMessage = ^TGtk4PostedMessage;
  TGtk4PostedMessage = record
    Handle: HWND;
    Msg: Cardinal;
    WParam: WParam;
    LParam: LParam;
  end;

  TGtk4WorkAreaProc = procedure(AMonitor: PGdkMonitor; ARect: PGdkRectangle); cdecl;

  TGtk4MessageWindow = class
  public
    Method: TLCLWndMethod;
  end;

var
  FMessageWindows: TFPList;

function MessageWindowOf(AHandle: HWND): TGtk4MessageWindow;
begin
  if (AHandle > $FFFF) and (FMessageWindows <> nil) and (FMessageWindows.IndexOf(Pointer(AHandle)) >= 0) then
    Result := TGtk4MessageWindow(AHandle)
  else
    Result := nil;
end;

function ContextOf(DC: HDC; out AContext: TGtk4DeviceContext): Boolean;
begin
  Result := Gtk4IsDeviceContext(DC);
  if Result then
    AContext := TGtk4DeviceContext(DC)
  else
    AContext := nil;
end;

function ObjectOf(AHandle: HGDIOBJ): TGtk4GdiObject;
begin
  if Gtk4IsGdiObject(AHandle) then
    Result := TGtk4GdiObject(AHandle)
  else
    Result := nil;
end;

function RegionOf(AHandle: HRGN): TGtk4Region;
var
  LObject: TGtk4GdiObject;
begin
  LObject := ObjectOf(AHandle);
  if LObject is TGtk4Region then
    Result := TGtk4Region(LObject)
  else
    Result := nil;
end;

function WidgetOf(AHandle: HWND): TGtk4Widget;
begin
  if Gtk4IsHandle(AHandle) then
    Result := TGtk4Widget(AHandle)
  else
    Result := nil;
end;

function WindowOf(AHandle: HWND): TGtk4Window;
var
  LWidget: TGtk4Widget;
begin
  LWidget := WidgetOf(AHandle);
  if (LWidget is TGtk4Window) and (TGtk4Window(LWidget).Window <> nil) then
    Result := TGtk4Window(LWidget)
  else
    Result := nil;
end;

function TimerCallback(AData: gpointer): gboolean; cdecl;
var
  LStart: Int64;
  LTimer: TGtk4Timer;
begin
  Result := 1;
  LTimer := TGtk4Timer(AData);
  Gtk4Count(gcTimers);
  LStart := Gtk4Tick;
  try
    if (Gtk4WidgetSet <> nil) and (Gtk4WidgetSet.FTimers.IndexOf(LTimer) >= 0) and Assigned(LTimer.Proc) then
      LTimer.Proc();
  except
    Gtk4HandleException;
  end;
  Gtk4Tock(gkTimer, LStart);
end;

function PostedMessageCallback(AData: gpointer): gboolean; cdecl;
var
  LMessage: TLMessage;
  LPosted: PGtk4PostedMessage;
begin
  Result := 0;
  LPosted := PGtk4PostedMessage(AData);
  try
    try
      FillChar(LMessage, SizeOf(LMessage), 0);
      LMessage.Msg := LPosted^.Msg;
      LMessage.WParam := LPosted^.WParam;
      LMessage.LParam := LPosted^.LParam;
      if Gtk4IsHandle(LPosted^.Handle) then
        TGtk4Widget(LPosted^.Handle).DeliverMessage(LMessage)
      else if MessageWindowOf(LPosted^.Handle) <> nil then
        MessageWindowOf(LPosted^.Handle).Method(LMessage);
    finally
      Dispose(LPosted);
    end;
  except
    Gtk4HandleException;
  end;
end;

procedure ClipboardReadCallback(ASource: PGObject; AResult: PGAsyncResult; AData: gpointer); cdecl;
var
  LText: PAnsiChar;
begin
  LText := gdk_clipboard_read_text_finish(PGdkClipboard(ASource), AResult, nil);
  if Gtk4WidgetSet <> nil then
    Gtk4WidgetSet.ClipboardTextReady(LText);
  if LText <> nil then
    g_free(LText);
end;

procedure ClipboardChangedCallback(AClipboard: PGdkClipboard; AData: gpointer); cdecl;
begin
  try
    if Gtk4WidgetSet <> nil then
      Gtk4WidgetSet.ClipboardChanged(AClipboard);
  except
    Gtk4HandleException;
  end;
end;

constructor TGtk4WidgetSet.Create;
begin
  inherited Create;
  Gtk4WidgetSet := Self;
  FTimers := TFPList.Create;
  FClipboardFormats := TStringList.Create;
end;

destructor TGtk4WidgetSet.Destroy;
var
  I: Integer;
begin
  if TMethod(WakeMainThread).Data = Pointer(Self) then
    WakeMainThread := nil;
  for I := FTimers.Count - 1 downto 0 do
    DestroyTimer(TLCLHandle(FTimers[I]));
  FreeAndNil(FTimers);
  FreeAndNil(FClipboardFormats);
  Gtk4FreeStockObjects;
  Gtk4WidgetSet := nil;
  inherited Destroy;
end;

procedure TGtk4WidgetSet.WakeMainThreadHandler(Sender: TObject);
begin
  g_main_context_wakeup(nil);
end;

function TGtk4WidgetSet.LCLPlatform: TLCLPlatform;
begin
  Result := lpGtk3;
end;

function TGtk4WidgetSet.GetLCLCapability(ACapability: TLCLCapability): PtrUInt;
begin
  case ACapability of
    lcSendsUTF8KeyPress, lcAntialiasingEnabledByDefault, lcAllowChildControlsInNativeControls:
      Result := LCL_CAPABILITY_YES;
    lcCanDrawOutsideOnPaint, lcNeedMininimizeAppWithMainForm, lcApplicationTitle, lcApplicationWindow, lcFormIcon,
    lcModalWindow, lcDragDockStartOnTitleClick, lcLMHelpSupport, lcEmulatedMDI, lcAccessibilitySupport,
    lcRadialGradientBrush, lcTransparentWindow, lcTextHint, lcNativeTaskDialog, lcCanDrawHidden:
      Result := LCL_CAPABILITY_NO;
  else
    Result := inherited GetLCLCapability(ACapability);
  end;
end;

procedure TGtk4WidgetSet.AppInit(var ScreenInfo: TScreenInfo);
var
  LLibrary: TLibHandle;
begin
  SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide, exOverflow, exUnderflow, exPrecision]);
  {$IFDEF MSWINDOWS}Gtk4WinBeforeInit((Gtk4FrameCurrent = gfmNative) or Gtk4FrameSystem);{$ENDIF}
  g_set_prgname(PAnsiChar(AnsiString(ChangeFileExt(ExtractFileName(ParamStr(0)), ''))));
  g_setenv('GSK_RENDERER', 'cairo', 0);
  if gtk_init_check() = 0 then
    raise EInterfaceCritical.Create('GTK 4 could not open a display');
  SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide, exOverflow, exUnderflow, exPrecision]);
  {$IFDEF MSWINDOWS}
  if not Gtk4WinFixedLogicalDpi then
    Gtk4LogicalDpi := Gtk4WinLogicalDpi;
  {$ENDIF}
  Gtk4StatsStart;
  ScreenInfo.PixelsPerInchX := Gtk4LogicalDpi;
  ScreenInfo.PixelsPerInchY := Gtk4LogicalDpi;
  ScreenInfo.ColorDepth := 32;
  ScreenInfo.Initialized := True;
  WakeMainThread := @WakeMainThreadHandler;
  {$IFDEF MSWINDOWS}FWorkAreaProc := Gtk4WinWorkAreaProc;{$ENDIF}
  if Gtk4IsInstanceOf(gdk_display_get_default, 'GdkX11Display') then
  begin
    LLibrary := LoadLibrary(LIB_GTK4);
    if LLibrary <> NilHandle then
      FWorkAreaProc := GetProcAddress(LLibrary, 'gdk_x11_monitor_get_workarea');
  end;
end;

procedure TGtk4WidgetSet.AppProcessMessages;
begin
  while g_main_context_pending(nil) <> 0 do
    g_main_context_iteration(nil, 0);
  if IsMultiThread then
    CheckSynchronize;
end;

procedure TGtk4WidgetSet.AppWaitMessage;
begin
  g_main_context_iteration(nil, 1);
  if IsMultiThread then
    CheckSynchronize;
end;

procedure TGtk4WidgetSet.AppTerminate;
begin
end;

procedure TGtk4WidgetSet.AppMinimize;
begin
  if (Application.MainForm <> nil) and Application.MainForm.HandleAllocated then
    ShowWindow(Application.MainForm.Handle, SW_MINIMIZE);
end;

procedure TGtk4WidgetSet.AppRestore;
begin
  if (Application.MainForm <> nil) and Application.MainForm.HandleAllocated then
    ShowWindow(Application.MainForm.Handle, SW_SHOWNORMAL);
end;

procedure TGtk4WidgetSet.AppBringToFront;
begin
  if (Application.MainForm <> nil) and Application.MainForm.HandleAllocated then
    SetForegroundWindow(Application.MainForm.Handle);
end;

procedure TGtk4WidgetSet.AppSetTitle(const ATitle: string);
begin
  g_set_application_name(PAnsiChar(ATitle));
end;

function TGtk4WidgetSet.CreateTimer(Interval: integer; TimerProc: TWSTimerProc): TLCLHandle;
var
  LTimer: TGtk4Timer;
begin
  Result := 0;
  if not Assigned(TimerProc) then
    Exit;
  LTimer := TGtk4Timer.Create;
  LTimer.Proc := TimerProc;
  FTimers.Add(LTimer);
  LTimer.SourceId := g_timeout_add(Max(1, Interval), @TimerCallback, LTimer);
  Result := TLCLHandle(LTimer);
end;

function TGtk4WidgetSet.DestroyTimer(TimerHandle: TLCLHandle): boolean;
var
  LIndex: Integer;
  LTimer: TGtk4Timer;
begin
  LIndex := FTimers.IndexOf(Pointer(TimerHandle));
  Result := LIndex >= 0;
  if not Result then
    Exit;
  LTimer := TGtk4Timer(FTimers[LIndex]);
  FTimers.Delete(LIndex);
  g_source_remove(LTimer.SourceId);
  LTimer.Free;
end;

function TGtk4WidgetSet.DCGetPixel(CanvasHandle: HDC; X, Y: integer): TGraphicsColor;
var
  LContext: TGtk4DeviceContext;
begin
  if ContextOf(CanvasHandle, LContext) then
    Result := TGraphicsColor(LContext.GetPixel(X, Y))
  else
    Result := 0;
end;

procedure TGtk4WidgetSet.DCSetPixel(CanvasHandle: HDC; X, Y: integer; AColor: TGraphicsColor);
var
  LContext: TGtk4DeviceContext;
begin
  if ContextOf(CanvasHandle, LContext) then
    LContext.SetPixel(X, Y, TColorRef(AColor));
end;

procedure TGtk4WidgetSet.DCRedraw(CanvasHandle: HDC);
begin
end;

procedure TGtk4WidgetSet.DCSetAntialiasing(CanvasHandle: HDC; AEnabled: Boolean);
var
  LContext: TGtk4DeviceContext;
begin
  if not ContextOf(CanvasHandle, LContext) then
    Exit;
  if AEnabled then
    cairo_set_antialias(LContext.Cairo, CAIRO_ANTIALIAS_DEFAULT)
  else
    cairo_set_antialias(LContext.Cairo, CAIRO_ANTIALIAS_NONE);
end;

function TGtk4WidgetSet.Arc(DC: HDC; Left, Top, Right, Bottom, Angle16Deg, Angle16DegLength: Integer): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    LContext.RadialArc(Left, Top, Right, Bottom, Angle16Deg * Pi / 2880, Angle16DegLength * Pi / 2880, 0);
end;

function TGtk4WidgetSet.RadialChord(DC: HDC; x1, y1, x2, y2, sx, sy, ex, ey: Integer): Boolean;
var
  LAngle1: Double;
  LAngle2: Double;
  LCenter: TPoint;
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if not Result then
    Exit;
  LCenter := Point((x1 + x2) div 2, (y1 + y2) div 2);
  LAngle1 := ArcTan2(LCenter.Y - sy, sx - LCenter.X);
  LAngle2 := ArcTan2(LCenter.Y - ey, ex - LCenter.X) - LAngle1;
  if LAngle2 <= 0 then
    LAngle2 := LAngle2 + 2 * Pi;
  LContext.RadialArc(x1, y1, x2, y2, LAngle1, LAngle2, 1);
end;

function TGtk4WidgetSet.RadialPie(DC: HDC; x1, y1, x2, y2, Angle1, Angle2: Integer): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    LContext.RadialArc(x1, y1, x2, y2, Angle1 * Pi / 2880, Angle2 * Pi / 2880, 2);
end;

function TGtk4WidgetSet.BeginPaint(Handle: hwnd; var PS: TPaintStruct): hdc;
begin
  Result := GetDC(Handle);
  PS.hdc := Result;
end;

function TGtk4WidgetSet.EndPaint(Handle: hwnd; var PS: TPaintStruct): Integer;
begin
  Result := ReleaseDC(Handle, PS.hdc);
end;

function TGtk4WidgetSet.BitBlt(DestDC: HDC; X, Y, Width, Height: Integer; SrcDC: HDC; XSrc, YSrc: Integer; Rop: DWORD): Boolean;
begin
  Result := StretchMaskBlt(DestDC, X, Y, Width, Height, SrcDC, XSrc, YSrc, Width, Height, 0, 0, 0, Rop);
end;

function TGtk4WidgetSet.StretchBlt(DestDC: HDC; X, Y, Width, Height: Integer; SrcDC: HDC; XSrc, YSrc, SrcWidth,
  SrcHeight: Integer; Rop: Cardinal): Boolean;
begin
  Result := StretchMaskBlt(DestDC, X, Y, Width, Height, SrcDC, XSrc, YSrc, SrcWidth, SrcHeight, 0, 0, 0, Rop);
end;

function TGtk4WidgetSet.StretchMaskBlt(DestDC: HDC; X, Y, Width, Height: Integer; SrcDC: HDC; XSrc, YSrc, SrcWidth,
  SrcHeight: Integer; Mask: HBITMAP; XMask, YMask: Integer; Rop: DWORD): Boolean;
var
  LCapture: Pcairo_surface_t;
  LDest: TGtk4DeviceContext;
  LSource: TGtk4DeviceContext;
begin
  Result := ContextOf(DestDC, LDest);
  if not Result then
    Exit;
  case Rop of
    BLACKNESS:
      LDest.FillRect(Bounds(X, Y, Width, Height), Gtk4StockBrush(BS_SOLID, 0));
    WHITENESS:
      LDest.FillRect(Bounds(X, Y, Width, Height), Gtk4StockBrush(BS_SOLID, $FFFFFF));
    PATCOPY:
      LDest.FillRect(Bounds(X, Y, Width, Height), LDest.Brush);
  else
    Result := ContextOf(SrcDC, LSource) and (LSource.Surface <> LDest.Surface);
    if Result and LSource.Screen and Assigned(Gtk4CaptureScreen) then
    begin
      LCapture := Gtk4CaptureScreen(Bounds(XSrc, YSrc, Abs(SrcWidth), Abs(SrcHeight)));
      if LCapture <> nil then
      begin
        LDest.DrawSurface(LCapture, X, Y, Width, Height, 0, 0, SrcWidth, SrcHeight);
        cairo_surface_destroy(LCapture);
      end;
    end
    else if Result then
      LDest.DrawSurface(LSource.Surface, X, Y, Width, Height, XSrc + LSource.Offset.X, YSrc + LSource.Offset.Y,
        SrcWidth, SrcHeight);
  end;
end;

function TGtk4WidgetSet.ClientToScreen(Handle: HWND; var P: TPoint): Boolean;
var
  LOrigin: TPoint;
  LWidget: TGtk4Widget;
begin
  LWidget := WidgetOf(Handle);
  Result := LWidget <> nil;
  if not Result then
    Exit;
  LOrigin := LWidget.ScreenOrigin;
  Inc(P.X, LOrigin.X);
  Inc(P.Y, LOrigin.Y);
end;

function TGtk4WidgetSet.ScreenToClient(Handle: HWND; var P: TPoint): Integer;
var
  LOrigin: TPoint;
  LWidget: TGtk4Widget;
begin
  LWidget := WidgetOf(Handle);
  Result := Ord(LWidget <> nil);
  if LWidget = nil then
    Exit;
  LOrigin := LWidget.ScreenOrigin;
  Dec(P.X, LOrigin.X);
  Dec(P.Y, LOrigin.Y);
end;

function TGtk4WidgetSet.CombineRgn(Dest, Src1, Src2: HRGN; fnCombineMode: Longint): Longint;
var
  LDest: TGtk4Region;
  LNew: Pcairo_region_t;
  LSource1: TGtk4Region;
  LSource2: TGtk4Region;
begin
  Result := ERROR;
  LDest := RegionOf(Dest);
  LSource1 := RegionOf(Src1);
  LSource2 := RegionOf(Src2);
  if (LDest = nil) or (LSource1 = nil) or ((LSource2 = nil) and (fnCombineMode <> RGN_COPY)) then
    Exit;
  LNew := cairo_region_copy(LSource1.Region);
  case fnCombineMode of
    RGN_AND: cairo_region_intersect(LNew, LSource2.Region);
    RGN_OR: cairo_region_union(LNew, LSource2.Region);
    RGN_XOR: cairo_region_xor(LNew, LSource2.Region);
    RGN_DIFF: cairo_region_subtract(LNew, LSource2.Region);
  end;
  cairo_region_destroy(LDest.Region);
  LDest.Region := LNew;
  Result := LDest.Kind;
end;

function TGtk4WidgetSet.CreateBitmap(Width, Height: Integer; Planes, BitCount: Longint; BitmapBits: Pointer): HBITMAP;
begin
  if BitCount = 32 then
    Result := HBITMAP(TGtk4Bitmap.Create(Width, Height, 32))
  else
    Result := HBITMAP(TGtk4Bitmap.Create(Width, Height, 24));
end;

function TGtk4WidgetSet.CreateBrushIndirect(const LogBrush: TLogBrush): HBRUSH;
begin
  if LogBrush.lbStyle = BS_PATTERN then
    Result := CreatePatternBrush(HBITMAP(LogBrush.lbHatch))
  else if LogBrush.lbStyle = BS_NULL then
    Result := HBRUSH(TGtk4Brush.Create(BS_NULL, LogBrush.lbColor))
  else
    Result := HBRUSH(TGtk4Brush.Create(BS_SOLID, LogBrush.lbColor));
end;

function TGtk4WidgetSet.CreateCompatibleBitmap(DC: HDC; Width, Height: Integer): HBITMAP;
begin
  Result := HBITMAP(TGtk4Bitmap.Create(Width, Height, 24));
end;

function TGtk4WidgetSet.CreateCompatibleDC(DC: HDC): HDC;
begin
  Result := HDC(TGtk4DeviceContext.CreateMemory);
end;

function TGtk4WidgetSet.CreateEllipticRgn(X1, Y1, X2, Y2: Integer): HRGN;
begin
  Result := HRGN(TGtk4Region.CreateOwned(Gtk4EllipseRegion(Rect(X1, Y1, X2, Y2))));
end;

function TGtk4WidgetSet.CreateFontIndirect(const LogFont: TLogFont): HFONT;
begin
  Result := HFONT(TGtk4Font.Create(LogFont, ''));
end;

function TGtk4WidgetSet.CreateFontIndirectEx(const LogFont: TLogFont; const LongFontName: string): HFONT;
begin
  Result := HFONT(TGtk4Font.Create(LogFont, LongFontName));
end;

function TGtk4WidgetSet.CreatePatternBrush(ABitmap: HBITMAP): HBRUSH;
var
  LObject: TGtk4GdiObject;
begin
  LObject := ObjectOf(ABitmap);
  if LObject is TGtk4Bitmap then
    Result := HBRUSH(TGtk4Brush.CreatePattern(TGtk4Bitmap(LObject)))
  else
    Result := HBRUSH(TGtk4Brush.Create(BS_NULL, 0));
end;

function TGtk4WidgetSet.CreatePenIndirect(const LogPen: TLogPen): HPEN;
begin
  Result := HPEN(TGtk4Pen.Create(LogPen.lopnStyle, LogPen.lopnWidth.X, LogPen.lopnColor));
end;

function TGtk4WidgetSet.ExtCreatePen(dwPenStyle, dwWidth: DWord; const lplb: TLogBrush; dwStyleCount: DWord; lpStyle: PDWord): HPEN;
begin
  Result := HPEN(TGtk4Pen.Create(dwPenStyle, dwWidth, lplb.lbColor));
end;

function TGtk4WidgetSet.CreatePolygonRgn(Points: PPoint; NumPts: Integer; FillMode: integer): HRGN;
begin
  Result := HRGN(TGtk4Region.CreateOwned(Gtk4PolygonRegion(Points, NumPts, FillMode = WINDING)));
end;

function TGtk4WidgetSet.CreateRectRgn(X1, Y1, X2, Y2: Integer): HRGN;
begin
  Result := HRGN(TGtk4Region.CreateRect(Rect(X1, Y1, X2, Y2)));
end;

function TGtk4WidgetSet.CreateRoundRectRgn(X1, Y1, X2, Y2, nWidthEllipse, nHeightEllipse: Integer): HRGN;
begin
  Result := HRGN(TGtk4Region.CreateOwned(Gtk4RoundRectRegion(Rect(X1, Y1, X2, Y2), nWidthEllipse, nHeightEllipse)));
end;

function TGtk4WidgetSet.CreateEmptyRegion: hRGN;
begin
  Result := HRGN(TGtk4Region.Create);
end;

function TGtk4WidgetSet.CreateRegionCopy(SrcRGN: hRGN): hRGN;
var
  LResult: TGtk4Region;
  LSource: TGtk4Region;
begin
  LSource := RegionOf(SrcRGN);
  if LSource = nil then
    Exit(0);
  LResult := TGtk4Region.Create;
  cairo_region_destroy(LResult.Region);
  LResult.Region := cairo_region_copy(LSource.Region);
  Result := HRGN(LResult);
end;

function TGtk4WidgetSet.DeleteDC(hDC: HDC): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(hDC, LContext);
  if Result then
    LContext.Free;
end;

function TGtk4WidgetSet.DeleteObject(GDIObject: HGDIOBJ): Boolean;
var
  LObject: TGtk4GdiObject;
begin
  LObject := ObjectOf(GDIObject);
  Result := LObject <> nil;
  if Result then
    LObject.Delete;
end;

function TGtk4WidgetSet.DestroyCursor(Handle: HCURSOR): Boolean;
begin
  Result := Handle <> 0;
  if Result then
    g_object_unref(Pointer(Handle));
end;

function TGtk4WidgetSet.DrawFocusRect(DC: HDC; const Rect: TRect): Boolean;
const
  Dashes: array[0..1] of Double = (1, 1);
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if not Result or (Rect.Right - Rect.Left < 2) or (Rect.Bottom - Rect.Top < 2) then
    Exit;
  cairo_save(LContext.Cairo);
  cairo_new_path(LContext.Cairo);
  Gtk4SetSourceColor(LContext.Cairo, $808080);
  cairo_set_line_width(LContext.Cairo, 1);
  cairo_set_dash(LContext.Cairo, @Dashes[0], 2, 0);
  cairo_rectangle(LContext.Cairo, Rect.Left + 0.5, Rect.Top + 0.5, Rect.Right - Rect.Left - 1, Rect.Bottom - Rect.Top - 1);
  cairo_stroke(LContext.Cairo);
  cairo_restore(LContext.Cairo);
end;

function TGtk4WidgetSet.DrawText(DC: HDC; Str: PChar; Count: Integer; var Rect: TRect; Flags: Cardinal): Integer;
var
  LContext: TGtk4DeviceContext;
begin
  if ContextOf(DC, LContext) then
    Result := LContext.DrawText(Str, Count, Rect, Flags)
  else
    Result := 0;
end;

function TGtk4WidgetSet.EnableWindow(hWnd: HWND; bEnable: Boolean): Boolean;
var
  LWidget: TGtk4Widget;
begin
  LWidget := WidgetOf(hWnd);
  Result := LWidget <> nil;
  if Result then
    LWidget.SetEnabled(bEnable);
end;

function TGtk4WidgetSet.MonitorCount: Integer;
var
  LDisplay: PGdkDisplay;
begin
  LDisplay := gdk_display_get_default;
  if LDisplay = nil then
    Result := 0
  else
    Result := g_list_model_get_n_items(gdk_display_get_monitors(LDisplay));
end;

function TGtk4WidgetSet.MonitorRect(AIndex: Integer; AWorkArea: Boolean): TRect;
var
  LDisplay: PGdkDisplay;
  LMonitor: PGdkMonitor;
  LRect: GdkRectangle;
begin
  Result := Rect(0, 0, 1920, 1080);
  LDisplay := gdk_display_get_default;
  if LDisplay = nil then
    Exit;
  LMonitor := PGdkMonitor(g_list_model_get_item(gdk_display_get_monitors(LDisplay), AIndex));
  if LMonitor = nil then
    Exit;
  FillChar(LRect, SizeOf(LRect), 0);
  if AWorkArea and (FWorkAreaProc <> nil) then
    TGtk4WorkAreaProc(FWorkAreaProc)(LMonitor, @LRect);
  if (LRect.width <= 0) or (LRect.height <= 0) then
    gdk_monitor_get_geometry(LMonitor, @LRect);
  g_object_unref(LMonitor);
  if (LRect.width > 0) and (LRect.height > 0) then
    Result := Bounds(LRect.x, LRect.y, LRect.width, LRect.height);
end;

function TGtk4WidgetSet.MonitorAt(const APoint: TPoint): Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to MonitorCount - 1 do
    if PtInRect(MonitorRect(I, False), APoint) then
      Exit(I);
end;

function TGtk4WidgetSet.EnumDisplayMonitors(hdc: HDC; lprcClip: PRect; lpfnEnum: MonitorEnumProc; dwData: LPARAM): LongBool;
var
  I: Integer;
  LRect: TRect;
begin
  Result := True;
  for I := 0 to MonitorCount - 1 do
  begin
    LRect := MonitorRect(I, False);
    Result := lpfnEnum(HMONITOR(I + 1), 0, @LRect, dwData);
    if not Result then
      Break;
  end;
end;

function TGtk4WidgetSet.GetMonitorInfo(hMonitor: HMONITOR; lpmi: PMonitorInfo): Boolean;
begin
  Result := (lpmi <> nil) and (hMonitor >= 1) and (Integer(hMonitor) <= MonitorCount);
  if not Result then
    Exit;
  lpmi^.rcMonitor := MonitorRect(hMonitor - 1, False);
  lpmi^.rcWork := MonitorRect(hMonitor - 1, True);
  if hMonitor = 1 then
    lpmi^.dwFlags := MONITORINFOF_PRIMARY
  else
    lpmi^.dwFlags := 0;
end;

function TGtk4WidgetSet.GetDpiForMonitor(hmonitor: HMONITOR; dpiType: TMonitorDpiType; out dpiX: UINT; out dpiY: UINT): HRESULT;
begin
  dpiX := Gtk4LogicalDpi;
  dpiY := Gtk4LogicalDpi;
  Result := S_OK;
end;

function TGtk4WidgetSet.MonitorFromPoint(ptScreenCoords: TPoint; dwFlags: DWord): HMONITOR;
begin
  Result := HMONITOR(MonitorAt(ptScreenCoords) + 1);
end;

function TGtk4WidgetSet.MonitorFromRect(lprcScreenCoords: PRect; dwFlags: DWord): HMONITOR;
begin
  if lprcScreenCoords = nil then
    Result := 1
  else
    Result := HMONITOR(MonitorAt(Point((lprcScreenCoords^.Left + lprcScreenCoords^.Right) div 2,
      (lprcScreenCoords^.Top + lprcScreenCoords^.Bottom) div 2)) + 1);
end;

function TGtk4WidgetSet.MonitorFromWindow(hWnd: HWND; dwFlags: DWord): HMONITOR;
var
  LRect: TRect;
begin
  if GetWindowRect(hWnd, LRect) <> 0 then
    Result := MonitorFromRect(@LRect, dwFlags)
  else
    Result := 1;
end;

function TGtk4WidgetSet.Ellipse(DC: HDC; x1, y1, x2, y2: Integer): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    LContext.Ellipse(x1, y1, x2, y2);
end;

function TGtk4WidgetSet.EqualRgn(Rgn1: HRGN; Rgn2: HRGN): Boolean;
begin
  Result := (RegionOf(Rgn1) <> nil) and (RegionOf(Rgn2) <> nil) and
    (cairo_region_equal(RegionOf(Rgn1).Region, RegionOf(Rgn2).Region) <> 0);
end;

function TGtk4WidgetSet.ExcludeClipRect(dc: hdc; Left, Top, Right, Bottom: Integer): Integer;
var
  LContext: TGtk4DeviceContext;
begin
  if ContextOf(dc, LContext) then
    Result := LContext.ClipRectangle(Rect(Left, Top, Right, Bottom), True)
  else
    Result := ERROR;
end;

function TGtk4WidgetSet.IntersectClipRect(dc: hdc; Left, Top, Right, Bottom: Integer): Integer;
var
  LContext: TGtk4DeviceContext;
begin
  if ContextOf(dc, LContext) then
    Result := LContext.ClipRectangle(Rect(Left, Top, Right, Bottom), False)
  else
    Result := ERROR;
end;

function TGtk4WidgetSet.ExtTextOut(DC: HDC; X, Y: Integer; Options: Longint; Rect: PRect; Str: PChar; Count: Longint; Dx: PInteger): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    LContext.TextOut(X, Y, Str, Count, Options, Rect);
end;

function TGtk4WidgetSet.TextOut(DC: HDC; X, Y: Integer; Str: Pchar; Count: Integer): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    LContext.TextOut(X, Y, Str, Count, 0, nil);
end;

function TGtk4WidgetSet.ExtSelectClipRGN(dc: hdc; rgn: hrgn; Mode: Longint): Integer;
var
  LContext: TGtk4DeviceContext;
  LRegion: TGtk4Region;
begin
  Result := ERROR;
  if not ContextOf(dc, LContext) then
    Exit;
  LRegion := RegionOf(rgn);
  if LRegion <> nil then
    Result := LContext.CombineClip(LRegion.Region, Mode)
  else if rgn = 0 then
    Result := LContext.CombineClip(nil, Mode);
end;

function TGtk4WidgetSet.SelectClipRGN(DC: hDC; RGN: HRGN): Longint;
begin
  Result := ExtSelectClipRGN(DC, RGN, RGN_COPY);
end;

function TGtk4WidgetSet.FillRect(DC: HDC; const Rect: TRect; Brush: HBRUSH): Boolean;
var
  LBrush: TGtk4GdiObject;
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if not Result then
    Exit;
  LBrush := ObjectOf(Brush);
  if LBrush is TGtk4Brush then
    LContext.FillRect(Rect, TGtk4Brush(LBrush))
  else if (Brush > 0) and (Brush <= MAX_SYS_COLORS + 1) then
    LContext.FillRect(Rect, TGtk4Brush(GetSysColorBrush(Brush - 1)));
end;

function TGtk4WidgetSet.FillRgn(DC: HDC; RegionHnd: HRGN; hbr: HBRUSH): BOOL;
var
  LBrush: TGtk4GdiObject;
  LContext: TGtk4DeviceContext;
begin
  LBrush := ObjectOf(hbr);
  Result := ContextOf(DC, LContext) and (RegionOf(RegionHnd) <> nil) and (LBrush is TGtk4Brush);
  if Result then
    LContext.FillRegion(RegionOf(RegionHnd).Region, TGtk4Brush(LBrush));
end;

function TGtk4WidgetSet.FrameRect(DC: HDC; const ARect: TRect; hBr: HBRUSH): Integer;
var
  LBrush: TGtk4GdiObject;
  LContext: TGtk4DeviceContext;
begin
  LBrush := ObjectOf(hBr);
  Result := Ord(ContextOf(DC, LContext) and (LBrush is TGtk4Brush));
  if Result <> 0 then
    LContext.FrameRect(ARect, TGtk4Brush(LBrush));
end;

function TGtk4WidgetSet.Frame3d(DC: HDC; var ARect: TRect; const FrameWidth: integer; const Style: TGraphicsBevelCut): Boolean;
var
  I: Integer;
  LBottomRight: TColorRef;
  LContext: TGtk4DeviceContext;
  LTopLeft: TColorRef;
begin
  Result := ContextOf(DC, LContext);
  if not Result then
    Exit;
  case Style of
    bvRaised:
      begin
        LTopLeft := Gtk4SysColor(COLOR_BTNHIGHLIGHT);
        LBottomRight := Gtk4SysColor(COLOR_BTNSHADOW);
      end;
    bvLowered:
      begin
        LTopLeft := Gtk4SysColor(COLOR_BTNSHADOW);
        LBottomRight := Gtk4SysColor(COLOR_BTNHIGHLIGHT);
      end;
    bvSpace:
      begin
        InflateRect(ARect, -FrameWidth, -FrameWidth);
        Exit;
      end;
  else
    Exit;
  end;
  for I := 1 to FrameWidth do
  begin
    if (ARect.Right - ARect.Left < 2) or (ARect.Bottom - ARect.Top < 2) then
      Break;
    LContext.FillRect(Rect(ARect.Left, ARect.Top, ARect.Right - 1, ARect.Top + 1), Gtk4StockBrush(BS_SOLID, LTopLeft));
    LContext.FillRect(Rect(ARect.Left, ARect.Top + 1, ARect.Left + 1, ARect.Bottom - 1), Gtk4StockBrush(BS_SOLID, LTopLeft));
    LContext.FillRect(Rect(ARect.Right - 1, ARect.Top, ARect.Right, ARect.Bottom), Gtk4StockBrush(BS_SOLID, LBottomRight));
    LContext.FillRect(Rect(ARect.Left, ARect.Bottom - 1, ARect.Right - 1, ARect.Bottom), Gtk4StockBrush(BS_SOLID, LBottomRight));
    InflateRect(ARect, -1, -1);
  end;
end;

function TGtk4WidgetSet.GetActiveWindow: HWND;
begin
  Result := HWND(Gtk4ActiveWindow);
end;

function TGtk4WidgetSet.GetForegroundWindow: HWND;
begin
  Result := HWND(Gtk4ActiveWindow);
end;

function TGtk4WidgetSet.GetBkColor(DC: HDC): TColorRef;
var
  LContext: TGtk4DeviceContext;
begin
  if ContextOf(DC, LContext) then
    Result := LContext.BkColor
  else
    Result := CLR_INVALID;
end;

function TGtk4WidgetSet.SetBkColor(DC: HDC; Color: TColorRef): TColorRef;
var
  LContext: TGtk4DeviceContext;
begin
  Result := CLR_INVALID;
  if not ContextOf(DC, LContext) then
    Exit;
  Result := LContext.BkColor;
  LContext.BkColor := Color;
end;

function TGtk4WidgetSet.SetBkMode(DC: HDC; bkMode: Integer): Integer;
var
  LContext: TGtk4DeviceContext;
begin
  Result := 0;
  if not ContextOf(DC, LContext) then
    Exit;
  Result := LContext.BkMode;
  LContext.BkMode := bkMode;
end;

function TGtk4WidgetSet.GetTextColor(DC: HDC): TColorRef;
var
  LContext: TGtk4DeviceContext;
begin
  if ContextOf(DC, LContext) then
    Result := LContext.TextColor
  else
    Result := CLR_INVALID;
end;

function TGtk4WidgetSet.SetTextColor(DC: HDC; Color: TColorRef): TColorRef;
var
  LContext: TGtk4DeviceContext;
begin
  Result := CLR_INVALID;
  if not ContextOf(DC, LContext) then
    Exit;
  Result := LContext.TextColor;
  LContext.TextColor := Color;
end;

function TGtk4WidgetSet.GetCapture: HWND;
begin
  Result := HWND(Gtk4Capture);
end;

function TGtk4WidgetSet.SetCapture(AHandle: HWND): HWND;
begin
  Result := HWND(Gtk4SetCapture(WidgetOf(AHandle)));
end;

function TGtk4WidgetSet.ReleaseCapture: Boolean;
begin
  Gtk4SetCapture(nil);
  Result := True;
end;

function TGtk4WidgetSet.GetClientRect(handle: HWND; var Rect: TRect): Boolean;
var
  LSize: TSize;
  LWidget: TGtk4Widget;
begin
  LWidget := WidgetOf(handle);
  Result := LWidget <> nil;
  if not Result then
    Exit;
  LSize := LWidget.ClientSize;
  Rect := Types.Rect(0, 0, LSize.cx, LSize.cy);
end;

function TGtk4WidgetSet.GetClientBounds(handle: HWND; var ARect: TRect): Boolean;
begin
  Result := GetClientRect(handle, ARect);
end;

function TGtk4WidgetSet.GetClipBox(DC: hDC; lpRect: PRect): Longint;
var
  LContext: TGtk4DeviceContext;
  LRect: TRect;
begin
  Result := ERROR;
  if not ContextOf(DC, LContext) then
    Exit;
  Result := LContext.GetClipBox(LRect);
  if lpRect <> nil then
    lpRect^ := LRect;
end;

function TGtk4WidgetSet.GetClipRGN(DC: hDC; RGN: hRGN): Longint;
var
  LContext: TGtk4DeviceContext;
  LRegion: TGtk4Region;
begin
  Result := -1;
  LRegion := RegionOf(RGN);
  if not ContextOf(DC, LContext) or (LRegion = nil) then
    Exit;
  if LContext.Clip = nil then
    Exit(0);
  cairo_region_destroy(LRegion.Region);
  LRegion.Region := cairo_region_copy(LContext.Clip);
  Result := 1;
end;

function TGtk4WidgetSet.GetCurrentObject(DC: HDC; uObjectType: UINT): HGDIOBJ;
var
  LContext: TGtk4DeviceContext;
begin
  Result := 0;
  if not ContextOf(DC, LContext) then
    Exit;
  case uObjectType of
    OBJ_BITMAP: Result := HGDIOBJ(LContext.Bitmap);
    OBJ_BRUSH: Result := HGDIOBJ(LContext.Brush);
    OBJ_FONT: Result := HGDIOBJ(LContext.Font);
    OBJ_PEN: Result := HGDIOBJ(LContext.Pen);
  end;
end;

function TGtk4WidgetSet.GetCursorPos(var lpPoint: TPoint): Boolean;
begin
  lpPoint := Gtk4CursorPos;
  Result := True;
end;

function TGtk4WidgetSet.GetDC(hWnd: HWND): HDC;
var
  LContext: TGtk4DeviceContext;
begin
  LContext := TGtk4DeviceContext.CreateMemory;
  LContext.Owner := WidgetOf(hWnd);
  LContext.Screen := hWnd = 0;
  Result := HDC(LContext);
end;

function TGtk4WidgetSet.ReleaseDC(hWnd: HWND; DC: HDC): Integer;
begin
  Result := Ord(DeleteDC(DC));
end;

function TGtk4WidgetSet.GetDeviceCaps(DC: HDC; Index: Integer): Integer;
var
  LRect: TRect;
begin
  case Index of
    LOGPIXELSX, LOGPIXELSY: Result := Gtk4LogicalDpi;
    BITSPIXEL: Result := 32;
    PLANES: Result := 1;
    HORZRES:
      begin
        LRect := MonitorRect(0, False);
        Result := LRect.Right - LRect.Left;
      end;
    VERTRES:
      begin
        LRect := MonitorRect(0, False);
        Result := LRect.Bottom - LRect.Top;
      end;
  else
    Result := 0;
  end;
end;

function TGtk4WidgetSet.GetDeviceSize(DC: HDC; var p: TPoint): boolean;
var
  LContext: TGtk4DeviceContext;
  LRect: TRect;
begin
  Result := True;
  if ContextOf(DC, LContext) and not IsRectEmpty(LContext.Bounds) and
    ((LContext.Bitmap = nil) or not LContext.Bitmap.Stock) then
    LRect := LContext.Bounds
  else
    LRect := MonitorRect(0, False);
  p := Point(LRect.Right - LRect.Left, LRect.Bottom - LRect.Top);
end;

function TGtk4WidgetSet.GetDoubleClickTime: UINT;
begin
  Result := Gtk4SettingInt('gtk-double-click-time', 400);
end;

function TGtk4WidgetSet.GetFocus: HWND;
begin
  Result := HWND(Gtk4Focus);
end;

function TGtk4WidgetSet.SetFocus(hWnd: HWND): HWND;
var
  LWidget: TGtk4Widget;
begin
  LWidget := WidgetOf(hWnd);
  if (LWidget = nil) and (hWnd <> 0) then
    Exit(TLCLHandle(Gtk4Focus));
  Result := TLCLHandle(Gtk4SetFocus(LWidget));
end;

function TGtk4WidgetSet.GetKeyState(nVirtKey: Integer): Smallint;
begin
  Result := Gtk4KeyState(nVirtKey);
end;

function TGtk4WidgetSet.GetObject(GDIObject: HGDIOBJ; BufSize: Integer; Buf: Pointer): Integer;
var
  LBitmap: tagBITMAP;
  LBrush: TLogBrush;
  LObject: TGtk4GdiObject;
  LPen: TLogPen;
  LSection: TDIBSection;
begin
  Result := 0;
  LObject := ObjectOf(GDIObject);
  if LObject = nil then
    Exit;
  if LObject is TGtk4Font then
  begin
    Result := SizeOf(TLogFont);
    if (Buf <> nil) and (BufSize >= Result) then
    begin
      Move(TGtk4Font(LObject).LogFont, Buf^, Result);
      if PLogFont(Buf)^.lfHeight = 0 then
        PLogFont(Buf)^.lfHeight := -TGtk4Font(LObject).PixelSize;
      if (PLogFont(Buf)^.lfFaceName[0] = #0) or SameText(PLogFont(Buf)^.lfFaceName, 'default') then
        StrPLCopy(PLogFont(Buf)^.lfFaceName, TGtk4Font(LObject).FamilyName, LF_FACESIZE - 1);
    end;
  end
  else if LObject is TGtk4Pen then
  begin
    Result := SizeOf(TLogPen);
    LPen.lopnStyle := TGtk4Pen(LObject).Style;
    LPen.lopnWidth := Point(TGtk4Pen(LObject).Width, 0);
    LPen.lopnColor := TGtk4Pen(LObject).Color;
    if (Buf <> nil) and (BufSize >= Result) then
      Move(LPen, Buf^, Result);
  end
  else if LObject is TGtk4Brush then
  begin
    Result := SizeOf(TLogBrush);
    LBrush.lbStyle := TGtk4Brush(LObject).Style;
    LBrush.lbColor := TGtk4Brush(LObject).Color;
    LBrush.lbHatch := 0;
    if (Buf <> nil) and (BufSize >= Result) then
      Move(LBrush, Buf^, Result);
  end
  else if LObject is TGtk4Bitmap then
  begin
    FillChar(LBitmap, SizeOf(LBitmap), 0);
    LBitmap.bmWidth := TGtk4Bitmap(LObject).Width;
    LBitmap.bmHeight := TGtk4Bitmap(LObject).Height;
    LBitmap.bmWidthBytes := cairo_image_surface_get_stride(TGtk4Bitmap(LObject).Surface);
    LBitmap.bmPlanes := 1;
    LBitmap.bmBitsPixel := 32;
    LBitmap.bmBits := cairo_image_surface_get_data(TGtk4Bitmap(LObject).Surface);
    if BufSize >= SizeOf(TDIBSection) then
    begin
      Result := SizeOf(TDIBSection);
      FillChar(LSection, SizeOf(LSection), 0);
      LSection.dsBm := LBitmap;
      LSection.dsBmih.biSize := SizeOf(TBitmapInfoHeader);
      LSection.dsBmih.biWidth := LBitmap.bmWidth;
      LSection.dsBmih.biHeight := LBitmap.bmHeight;
      LSection.dsBmih.biPlanes := 1;
      LSection.dsBmih.biBitCount := 32;
      LSection.dsBmih.biSizeImage := LBitmap.bmWidthBytes * LBitmap.bmHeight;
      if Buf <> nil then
        Move(LSection, Buf^, Result);
    end
    else
    begin
      Result := SizeOf(tagBITMAP);
      if (Buf <> nil) and (BufSize >= Result) then
        Move(LBitmap, Buf^, Result);
    end;
  end;
end;

function TGtk4WidgetSet.GetParent(Handle: HWND): HWND;
var
  LWidget: TGtk4Widget;
begin
  LWidget := WidgetOf(Handle);
  if LWidget <> nil then
    Result := HWND(LWidget.Parent)
  else
    Result := 0;
end;

function TGtk4WidgetSet.SetParent(hWndChild: HWND; hWndParent: HWND): HWND;
var
  LWidget: TGtk4Widget;
begin
  Result := 0;
  LWidget := WidgetOf(hWndChild);
  if LWidget = nil then
    Exit;
  Result := HWND(LWidget.Parent);
  LWidget.SetParent(WidgetOf(hWndParent));
end;

function TGtk4WidgetSet.GetProp(Handle: hwnd; Str: PChar): Pointer;
begin
  if (WidgetOf(Handle) <> nil) and (StrComp(Str, 'WinControl') = 0) then
    Result := WidgetOf(Handle).LCLObject
  else
    Result := nil;
end;

function TGtk4WidgetSet.GetLCLOwnerObject(Handle: HWnd): TObject;
begin
  if WidgetOf(Handle) <> nil then
    Result := WidgetOf(Handle).LCLObject
  else
    Result := nil;
end;

function TGtk4WidgetSet.GetRgnBox(RGN: HRGN; lpRect: PRect): Longint;
var
  LRect: cairo_rectangle_int_t;
  LRegion: TGtk4Region;
begin
  LRegion := RegionOf(RGN);
  if LRegion = nil then
    Exit(ERROR);
  cairo_region_get_extents(LRegion.Region, @LRect);
  if lpRect <> nil then
    lpRect^ := Bounds(LRect.x, LRect.y, LRect.width, LRect.height);
  Result := LRegion.Kind;
end;

function TGtk4WidgetSet.GetStockObject(Value: Integer): TLCLHandle;
begin
  case Value of
    WHITE_BRUSH: Result := TLCLHandle(Gtk4StockBrush(BS_SOLID, $FFFFFF));
    LTGRAY_BRUSH: Result := TLCLHandle(Gtk4StockBrush(BS_SOLID, $C0C0C0));
    GRAY_BRUSH: Result := TLCLHandle(Gtk4StockBrush(BS_SOLID, $808080));
    DKGRAY_BRUSH: Result := TLCLHandle(Gtk4StockBrush(BS_SOLID, $404040));
    BLACK_BRUSH: Result := TLCLHandle(Gtk4StockBrush(BS_SOLID, 0));
    NULL_BRUSH: Result := TLCLHandle(Gtk4StockBrush(BS_NULL, 0));
    WHITE_PEN: Result := TLCLHandle(Gtk4StockPen(PS_SOLID, $FFFFFF));
    BLACK_PEN: Result := TLCLHandle(Gtk4StockPen(PS_SOLID, 0));
    NULL_PEN: Result := TLCLHandle(Gtk4StockPen(PS_NULL, 0));
    OEM_FIXED_FONT, ANSI_FIXED_FONT, ANSI_VAR_FONT, SYSTEM_FONT, DEVICE_DEFAULT_FONT, SYSTEM_FIXED_FONT,
    DEFAULT_GUI_FONT:
      Result := TLCLHandle(Gtk4StockFont);
  else
    Result := 0;
  end;
end;

function TGtk4WidgetSet.GetSysColor(nIndex: Integer): DWORD;
begin
  Result := Gtk4SysColor(nIndex);
end;

function TGtk4WidgetSet.GetSysColorBrush(nIndex: Integer): HBrush;
begin
  Result := HBRUSH(Gtk4StockBrush(BS_SOLID, $80000000 or Cardinal(nIndex)));
end;

function TGtk4WidgetSet.GetSystemMetrics(nIndex: Integer): Integer;
var
  I: Integer;
  LRect: TRect;
  LUnion: TRect;
begin
  case nIndex of
    SM_CXSCREEN, SM_CXFULLSCREEN, SM_CXMAXIMIZED:
      begin
        LRect := MonitorRect(0, nIndex <> SM_CXSCREEN);
        Result := LRect.Right - LRect.Left;
      end;
    SM_CYSCREEN, SM_CYFULLSCREEN, SM_CYMAXIMIZED:
      begin
        LRect := MonitorRect(0, nIndex <> SM_CYSCREEN);
        Result := LRect.Bottom - LRect.Top;
      end;
    SM_XVIRTUALSCREEN, SM_YVIRTUALSCREEN, SM_CXVIRTUALSCREEN, SM_CYVIRTUALSCREEN:
      begin
        LUnion := MonitorRect(0, False);
        for I := 1 to MonitorCount - 1 do
        begin
          LRect := MonitorRect(I, False);
          UnionRect(LUnion, LUnion, LRect);
        end;
        case nIndex of
          SM_XVIRTUALSCREEN: Result := LUnion.Left;
          SM_YVIRTUALSCREEN: Result := LUnion.Top;
          SM_CXVIRTUALSCREEN: Result := LUnion.Right - LUnion.Left;
        else
          Result := LUnion.Bottom - LUnion.Top;
        end;
      end;
    SM_CMONITORS: Result := Max(1, MonitorCount);
    SM_CXVSCROLL, SM_CYHSCROLL, SM_CXHSCROLL, SM_CYVSCROLL, SM_CXHTHUMB, SM_CYVTHUMB: Result := 16;
    SM_CXBORDER, SM_CYBORDER: Result := 1;
    SM_CXEDGE, SM_CYEDGE: Result := 2;
    SM_CXFRAME, SM_CYFRAME, SM_CXDLGFRAME, SM_CYDLGFRAME: Result := 0;
    SM_CYCAPTION, SM_CYSMCAPTION: Result := 0;
    SM_CYMENU: Result := 24;
    SM_CXICON, SM_CYICON: Result := 32;
    SM_CXSMICON, SM_CYSMICON, SM_CXMENUCHECK, SM_CYMENUCHECK: Result := 16;
    SM_CXCURSOR, SM_CYCURSOR: Result := 24;
    SM_CXDOUBLECLK, SM_CYDOUBLECLK: Result := 5;
    SM_CXDRAG, SM_CYDRAG: Result := Gtk4SettingInt('gtk-dnd-drag-threshold', 8);
    SM_CXMIN, SM_CYMIN, SM_CXMINTRACK, SM_CYMINTRACK: Result := 1;
    SM_CXMAXTRACK: Result := 32767;
    SM_CYMAXTRACK: Result := 32767;
    SM_MOUSEPRESENT: Result := 1;
    SM_CMOUSEBUTTONS: Result := 3;
    SM_MOUSEWHEELPRESENT: Result := 1;
  else
    Result := 0;
  end;
end;

function TGtk4WidgetSet.SystemParametersInfo(uiAction: DWord; uiParam: DWord; pvParam: Pointer; fWinIni: DWord): LongBool;
begin
  Result := True;
  case uiAction of
    SPI_GETWORKAREA: PRect(pvParam)^ := MonitorRect(0, True);
    SPI_GETWHEELSCROLLLINES: PDword(pvParam)^ := 3;
  else
    Result := inherited SystemParametersInfo(uiAction, uiParam, pvParam, fWinIni);
  end;
end;

function TGtk4WidgetSet.GetTextExtentExPoint(DC: HDC; Str: PChar; Count, MaxWidth: Integer; MaxCount, PartialWidths: PInteger; var Size: TSize): Boolean;
var
  I: Integer;
  LContext: TGtk4DeviceContext;
  LWidths: array of Integer;
begin
  Result := ContextOf(DC, LContext);
  if not Result then
    Exit;
  Size := LContext.TextExtent(Str, Count);
  if (MaxCount = nil) and (PartialWidths = nil) then
    Exit;
  if Count < 0 then
    Count := StrLen(Str);
  if MaxCount <> nil then
    MaxCount^ := 0;
  if Count = 0 then
    Exit;
  SetLength(LWidths, Count);
  LContext.TextPartialWidths(Str, Count, @LWidths[0]);
  for I := 0 to Count - 1 do
  begin
    if (MaxCount <> nil) and (LWidths[I] > MaxWidth) then
      Break;
    if MaxCount <> nil then
      MaxCount^ := I + 1;
    if PartialWidths <> nil then
      PartialWidths[I] := LWidths[I];
  end;
end;

function TGtk4WidgetSet.GetTextExtentPoint(DC: HDC; Str: PChar; Count: Integer; var Size: TSize): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    Size := LContext.TextExtent(Str, Count);
end;

function TGtk4WidgetSet.GetTextMetrics(DC: HDC; var TM: TTextMetric): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    LContext.TextMetrics(TM);
end;

function TGtk4WidgetSet.GetViewPortOrgEx(DC: HDC; P: PPoint): Integer;
var
  LContext: TGtk4DeviceContext;
begin
  Result := Ord(ContextOf(DC, LContext));
  if (Result <> 0) and (P <> nil) then
    P^ := LContext.ViewportOrg;
end;

function TGtk4WidgetSet.SetViewPortOrgEx(DC: HDC; NewX, NewY: Integer; OldPoint: PPoint): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if not Result then
    Exit;
  if OldPoint <> nil then
    OldPoint^ := LContext.ViewportOrg;
  LContext.SetViewportOrg(Point(NewX, NewY));
end;

function TGtk4WidgetSet.GetWindowOrgEx(dc: hdc; P: PPoint): Integer;
var
  LContext: TGtk4DeviceContext;
begin
  Result := Ord(ContextOf(dc, LContext));
  if (Result <> 0) and (P <> nil) then
    P^ := LContext.WindowOrg;
end;

function TGtk4WidgetSet.SetWindowOrgEx(dc: hdc; NewX, NewY: Integer; OldPoint: PPoint): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(dc, LContext);
  if not Result then
    Exit;
  if OldPoint <> nil then
    OldPoint^ := LContext.WindowOrg;
  LContext.SetWindowOrg(Point(NewX, NewY));
end;

function TGtk4WidgetSet.GetWindowRect(Handle: hwnd; var Rect: TRect): Integer;
var
  LOrigin: TPoint;
  LSize: TSize;
  LWidget: TGtk4Widget;
begin
  LWidget := WidgetOf(Handle);
  Result := Ord(LWidget <> nil);
  if LWidget = nil then
    Exit;
  LOrigin := LWidget.ScreenOrigin;
  LSize := LWidget.ClientSize;
  Rect := Bounds(LOrigin.X, LOrigin.Y, LSize.cx, LSize.cy);
end;

function TGtk4WidgetSet.GetWindowRelativePosition(Handle: hwnd; var Left, Top: integer): boolean;
var
  LWidget: TGtk4Widget;
begin
  LWidget := WidgetOf(Handle);
  Result := LWidget <> nil;
  if not Result then
    Exit;
  if LWidget is TGtk4Window then
  begin
    Left := TGtk4Window(LWidget).Position.X;
    Top := TGtk4Window(LWidget).Position.Y;
  end
  else
  begin
    Left := LWidget.Bounds.Left;
    Top := LWidget.Bounds.Top;
  end;
end;

function TGtk4WidgetSet.GetWindowSize(Handle: hwnd; var Width, Height: integer): boolean;
var
  LSize: TSize;
  LWidget: TGtk4Widget;
begin
  LWidget := WidgetOf(Handle);
  Result := LWidget <> nil;
  if not Result then
    Exit;
  LSize := LWidget.ClientSize;
  Width := LSize.cx;
  Height := LSize.cy;
end;

function TGtk4WidgetSet.InvalidateRect(aHandle: HWND; ARect: pRect; bErase: Boolean): Boolean;
var
  LWidget: TGtk4Widget;
begin
  LWidget := WidgetOf(aHandle);
  Result := LWidget <> nil;
  if Result then
    LWidget.Invalidate(ARect);
end;

function TGtk4WidgetSet.InvalidateRgn(Handle: HWND; Rgn: HRGN; Erase: Boolean): Boolean;
var
  I: Integer;
  LRect: TRect;
  LRegion: TGtk4Region;
  LRegionRect: cairo_rectangle_int_t;
  LWidget: TGtk4Widget;
begin
  LRegion := RegionOf(Rgn);
  LWidget := WidgetOf(Handle);
  if (LRegion = nil) or (LWidget = nil) or (cairo_region_num_rectangles(LRegion.Region) > 16) then
    Exit(InvalidateRect(Handle, nil, Erase));
  Result := True;
  for I := 0 to cairo_region_num_rectangles(LRegion.Region) - 1 do
  begin
    cairo_region_get_rectangle(LRegion.Region, I, @LRegionRect);
    LRect := Rect(LRegionRect.x, LRegionRect.y, LRegionRect.x + LRegionRect.width, LRegionRect.y + LRegionRect.height);
    LWidget.Invalidate(@LRect);
  end;
end;

function TGtk4WidgetSet.RedrawWindow(Wnd: HWND; lprcUpdate: PRECT; hrgnUpdate: HRGN; flags: UINT): Boolean;
begin
  Result := InvalidateRect(Wnd, lprcUpdate, False);
end;

function TGtk4WidgetSet.UpdateWindow(Handle: HWND): Boolean;
begin
  Result := WidgetOf(Handle) <> nil;
end;

function TGtk4WidgetSet.ScrollWindowEx(hWnd: HWND; dx, dy: Integer; prcScroll, prcClip: PRect; hrgnUpdate: HRGN;
  prcUpdate: PRect; flags: UINT): Boolean;
begin
  Result := InvalidateRect(hWnd, nil, False);
end;

function TGtk4WidgetSet.IsIconic(handle: HWND): boolean;
begin
  Result := False;
end;

function TGtk4WidgetSet.IsWindow(handle: HWND): boolean;
begin
  Result := Gtk4IsHandle(handle);
end;

function TGtk4WidgetSet.IsWindowEnabled(handle: HWND): boolean;
begin
  Result := (WidgetOf(handle) <> nil) and (gtk_widget_is_sensitive(WidgetOf(handle).Widget) <> 0) and
    not ((WidgetOf(handle).TopLevel <> nil) and WidgetOf(handle).TopLevel.Disabled);
end;

function TGtk4WidgetSet.IsWindowVisible(handle: HWND): boolean;
begin
  Result := (WidgetOf(handle) <> nil) and WidgetOf(handle).Visible;
end;

function TGtk4WidgetSet.IsZoomed(handle: HWND): boolean;
begin
  Result := (WindowOf(handle) <> nil) and (gtk_window_is_maximized(WindowOf(handle).Window) <> 0);
end;

function TGtk4WidgetSet.LineTo(DC: HDC; X, Y: Integer): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    LContext.LineTo(X, Y);
end;

function TGtk4WidgetSet.MoveToEx(DC: HDC; X, Y: Integer; OldPoint: PPoint): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if not Result then
    Exit;
  if OldPoint <> nil then
    OldPoint^ := LContext.PenPos;
  LContext.MoveTo(X, Y);
end;

function TGtk4WidgetSet.OffsetRgn(RGN: HRGN; nXOffset, nYOffset: Integer): Integer;
var
  LRegion: TGtk4Region;
begin
  LRegion := RegionOf(RGN);
  if LRegion = nil then
    Exit(ERROR);
  cairo_region_translate(LRegion.Region, nXOffset, nYOffset);
  Result := LRegion.Kind;
end;

function TGtk4WidgetSet.PolyBezier(DC: HDC; Points: PPoint; NumPts: Integer; Filled, Continuous: boolean): boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    LContext.PolyBezier(Points, NumPts, Filled, Continuous);
end;

function TGtk4WidgetSet.Polygon(DC: HDC; Points: PPoint; NumPts: Integer; Winding: boolean): boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    LContext.Polygon(Points, NumPts, Winding);
end;

function TGtk4WidgetSet.Polyline(DC: HDC; Points: PPoint; NumPts: Integer): boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    LContext.Polyline(Points, NumPts);
end;

function TGtk4WidgetSet.AllocateHWnd(Method: TLCLWndMethod): HWND;
var
  LWindow: TGtk4MessageWindow;
begin
  LWindow := TGtk4MessageWindow.Create;
  LWindow.Method := Method;
  if FMessageWindows = nil then
    FMessageWindows := TFPList.Create;
  FMessageWindows.Add(LWindow);
  Result := HWND(LWindow);
end;

procedure TGtk4WidgetSet.DeallocateHWnd(Wnd: HWND);
var
  LWindow: TGtk4MessageWindow;
begin
  LWindow := MessageWindowOf(Wnd);
  if LWindow <> nil then
  begin
    FMessageWindows.Remove(LWindow);
    LWindow.Free;
  end;
end;

function TGtk4WidgetSet.PostMessage(Handle: HWND; Msg: Cardinal; WParam: WParam; LParam: LParam): Boolean;
var
  LPosted: PGtk4PostedMessage;
begin
  Result := Gtk4IsHandle(Handle) or (MessageWindowOf(Handle) <> nil);
  if not Result then
    Exit;
  New(LPosted);
  LPosted^.Handle := Handle;
  LPosted^.Msg := Msg;
  LPosted^.WParam := WParam;
  LPosted^.LParam := LParam;
  g_idle_add(@PostedMessageCallback, LPosted);
end;

function TGtk4WidgetSet.SendMessage(HandleWnd: HWND; Msg: Cardinal; WParam: WParam; LParam: LParam): LResult;
var
  LMessage: TLMessage;
begin
  Result := 0;
  FillChar(LMessage, SizeOf(LMessage), 0);
  LMessage.Msg := Msg;
  LMessage.WParam := WParam;
  LMessage.LParam := LParam;
  if Gtk4IsHandle(HandleWnd) then
    Result := TGtk4Widget(HandleWnd).DeliverMessage(LMessage)
  else if MessageWindowOf(HandleWnd) <> nil then
  begin
    MessageWindowOf(HandleWnd).Method(LMessage);
    Result := LMessage.Result;
  end;
end;

function TGtk4WidgetSet.PtInRegion(RGN: HRGN; X, Y: Integer): Boolean;
begin
  Result := (RegionOf(RGN) <> nil) and (cairo_region_contains_point(RegionOf(RGN).Region, X, Y) <> 0);
end;

function TGtk4WidgetSet.RectInRegion(RGN: HRGN; ARect: TRect): Boolean;
var
  LRect: cairo_rectangle_int_t;
begin
  LRect := Gtk4RegionRect(ARect);
  Result := (RegionOf(RGN) <> nil) and
    (cairo_region_contains_rectangle(RegionOf(RGN).Region, @LRect) <> CAIRO_REGION_OVERLAP_OUT);
end;

function TGtk4WidgetSet.RectVisible(DC: HDC; const ARect: TRect): Boolean;
var
  LClip: TRect;
  LContext: TGtk4DeviceContext;
  LRect: TRect;
begin
  Result := ContextOf(DC, LContext);
  if not Result then
    Exit;
  LContext.GetClipBox(LClip);
  LRect := ARect;
  Result := (LRect.Left < LClip.Right) and (LClip.Left < LRect.Right) and (LRect.Top < LClip.Bottom) and
    (LClip.Top < LRect.Bottom);
end;

function TGtk4WidgetSet.Rectangle(DC: HDC; X1, Y1, X2, Y2: Integer): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    LContext.Rectangle(X1, Y1, X2, Y2);
end;

function TGtk4WidgetSet.RoundRect(DC: hDC; X1, Y1, X2, Y2: Integer; RX, RY: Integer): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext);
  if Result then
    LContext.RoundRect(X1, Y1, X2, Y2, RX, RY);
end;

function TGtk4WidgetSet.SaveDC(DC: HDC): Integer;
var
  LContext: TGtk4DeviceContext;
begin
  if ContextOf(DC, LContext) then
    Result := LContext.SaveState
  else
    Result := 0;
end;

function TGtk4WidgetSet.RestoreDC(DC: HDC; SavedDC: Integer): Boolean;
var
  LContext: TGtk4DeviceContext;
begin
  Result := ContextOf(DC, LContext) and LContext.RestoreState(SavedDC);
end;

function TGtk4WidgetSet.SelectObject(DC: HDC; GDIObj: HGDIOBJ): HGDIOBJ;
var
  LContext: TGtk4DeviceContext;
  LObject: TGtk4GdiObject;
begin
  Result := 0;
  LObject := ObjectOf(GDIObj);
  if ContextOf(DC, LContext) and (LObject <> nil) then
    Result := HGDIOBJ(LContext.SelectObject(LObject));
end;

function TGtk4WidgetSet.SetActiveWindow(Handle: HWND): HWND;
begin
  Result := HWND(Gtk4ActiveWindow);
  if WindowOf(Handle) <> nil then
    WindowOf(Handle).Activate;
end;

function TGtk4WidgetSet.SetForegroundWindow(hWnd: HWND): Boolean;
begin
  Result := WindowOf(hWnd) <> nil;
  if Result then
    WindowOf(hWnd).Activate;
end;

function TGtk4WidgetSet.SetCursor(hCursor: HICON): HCURSOR;
var
  I: Integer;
begin
  Result := FGlobalCursor;
  FGlobalCursor := hCursor;
  for I := 0 to Gtk4HandleCount - 1 do
    if Gtk4HandleAt(I) is TGtk4Window then
      gtk_widget_set_cursor(TGtk4Window(Gtk4HandleAt(I)).NativeWidget, PGdkCursor(hCursor));
end;

function TGtk4WidgetSet.SetRectRgn(aRGN: HRGN; X1, Y1, X2, Y2: Integer): Boolean;
var
  LRect: cairo_rectangle_int_t;
  LRegion: TGtk4Region;
begin
  LRegion := RegionOf(aRGN);
  Result := LRegion <> nil;
  if not Result then
    Exit;
  LRect := Gtk4RegionRect(Rect(X1, Y1, X2, Y2));
  cairo_region_destroy(LRegion.Region);
  LRegion.Region := cairo_region_create_rectangle(@LRect);
end;

function TGtk4WidgetSet.SetWindowPos(hWnd: HWND; hWndInsertAfter: HWND; X, Y, cx, cy: Integer; uFlags: UINT): Boolean;
var
  LRect: TRect;
  LWidget: TGtk4Widget;
begin
  LWidget := WidgetOf(hWnd);
  Result := LWidget <> nil;
  if not Result then
    Exit;
  if uFlags and SWP_NOZORDER = 0 then
  begin
    if LWidget is TGtk4Window then
    begin
      if (hWndInsertAfter = HWND_TOP) or (hWndInsertAfter = HWND_TOPMOST) then
        TGtk4Window(LWidget).Activate;
    end
    else if LWidget.Parent <> nil then
      LWidget.Parent.SetChildOrder(LWidget, hWndInsertAfter <> HWND_BOTTOM);
  end;
  if uFlags and (SWP_NOMOVE or SWP_NOSIZE) <> (SWP_NOMOVE or SWP_NOSIZE) then
  begin
    LRect := LWidget.Bounds;
    if LWidget is TGtk4Window then
      LRect := Bounds(TGtk4Window(LWidget).Position.X, TGtk4Window(LWidget).Position.Y, LRect.Right - LRect.Left,
        LRect.Bottom - LRect.Top);
    if uFlags and SWP_NOMOVE = 0 then
      LRect := Bounds(X, Y, LRect.Right - LRect.Left, LRect.Bottom - LRect.Top);
    if uFlags and SWP_NOSIZE = 0 then
      LRect := Bounds(LRect.Left, LRect.Top, cx, cy);
    LWidget.SetBounds(LRect);
  end;
end;

function TGtk4WidgetSet.ShowWindow(hWnd: HWND; nCmdShow: Integer): Boolean;
var
  LWidget: TGtk4Widget;
  LWindow: TGtk4Window;
begin
  LWidget := WidgetOf(hWnd);
  Result := LWidget <> nil;
  if not Result then
    Exit;
  LWindow := WindowOf(hWnd);
  if LWindow = nil then
  begin
    LWidget.SetVisible(nCmdShow <> SW_HIDE);
    Exit;
  end;
  case nCmdShow of
    SW_HIDE: LWindow.SetVisible(False);
    SW_MINIMIZE, SW_SHOWMINIMIZED: gtk_window_minimize(LWindow.Window);
    SW_SHOWMAXIMIZED:
      begin
        gtk_window_maximize(LWindow.Window);
        LWindow.SetVisible(True);
      end;
    SW_SHOWFULLSCREEN:
      begin
        gtk_window_fullscreen(LWindow.Window);
        LWindow.SetVisible(True);
      end;
  else
    gtk_window_unfullscreen(LWindow.Window);
    gtk_window_unmaximize(LWindow.Window);
    gtk_window_unminimize(LWindow.Window);
    LWindow.SetVisible(True);
  end;
end;

function TGtk4WidgetSet.WindowFromPoint(Point: TPoint): HWND;
begin
  Result := HWND(Gtk4WidgetAtScreenPos(Point));
end;

function TGtk4WidgetSet.Clipboard(AType: TClipboardType): PGdkClipboard;
var
  LDisplay: PGdkDisplay;
begin
  Result := nil;
  LDisplay := gdk_display_get_default;
  if LDisplay = nil then
    Exit;
  if AType = ctPrimarySelection then
    Result := gdk_display_get_primary_clipboard(LDisplay)
  else
    Result := gdk_display_get_clipboard(LDisplay);
  if (Result <> nil) and not FClipboardSignals[AType] then
  begin
    FClipboardSignals[AType] := True;
    Gtk4Connect(Result, 'changed', @ClipboardChangedCallback, nil);
  end;
end;

procedure TGtk4WidgetSet.ClipboardChanged(AClipboard: PGdkClipboard);
var
  LRequest: TClipboardRequestEvent;
  LType: TClipboardType;
begin
  if gdk_clipboard_is_local(AClipboard) <> 0 then
    Exit;
  for LType := Low(TClipboardType) to High(TClipboardType) do
    if FClipboardSignals[LType] and (Clipboard(LType) = AClipboard) and Assigned(FClipboardRequest[LType]) then
    begin
      LRequest := FClipboardRequest[LType];
      FClipboardRequest[LType] := nil;
      LRequest(0, nil);
    end;
end;

procedure TGtk4WidgetSet.ClipboardTextReady(const AText: string);
begin
  FClipboardText := AText;
  FClipboardDone := True;
end;

function TGtk4WidgetSet.IsTextFormat(AFormat: TClipboardFormat): Boolean;
var
  LMime: string;
begin
  LMime := LowerCase(ClipboardFormatToMimeType(AFormat));
  Result := (LMime = 'text/plain') or (LMime = 'text/plain;charset=utf-8') or (LMime = 'utf8_string') or
    (LMime = 'string') or (LMime = 'text');
end;

function TGtk4WidgetSet.ClipboardFormatToMimeType(FormatID: TClipboardFormat): string;
begin
  if (FormatID >= 1) and (FormatID <= TClipboardFormat(FClipboardFormats.Count)) then
    Result := FClipboardFormats[FormatID - 1]
  else
    Result := '';
end;

function TGtk4WidgetSet.ClipboardRegisterFormat(const AMimeType: string): TClipboardFormat;
var
  LIndex: Integer;
begin
  if AMimeType = '' then
    Exit(0);
  LIndex := FClipboardFormats.IndexOf(AMimeType);
  if LIndex < 0 then
    LIndex := FClipboardFormats.Add(AMimeType);
  Result := LIndex + 1;
end;

function TGtk4WidgetSet.ClipboardGetData(ClipboardType: TClipboardType; FormatID: TClipboardFormat; Stream: TStream): boolean;
var
  LClipboard: PGdkClipboard;
  LDeadline: QWord;
begin
  Result := False;
  LClipboard := Clipboard(ClipboardType);
  if (LClipboard = nil) or not IsTextFormat(FormatID) then
    Exit;
  FClipboardDone := False;
  FClipboardText := '';
  gdk_clipboard_read_text_async(LClipboard, nil, @ClipboardReadCallback, nil);
  LDeadline := GetTickCount64 + 2000;
  while not FClipboardDone and (GetTickCount64 < LDeadline) do
    if g_main_context_iteration(nil, 0) = 0 then
      Sleep(1);
  Result := FClipboardDone and (FClipboardText <> '');
  if Result then
    Stream.WriteBuffer(FClipboardText[1], Length(FClipboardText));
end;

function TGtk4WidgetSet.ClipboardGetFormats(ClipboardType: TClipboardType; var Count: integer; var List: PClipboardFormat): boolean;
var
  LClipboard: PGdkClipboard;
  LFormats: PGdkContentFormats;
begin
  Count := 0;
  List := nil;
  Result := False;
  LClipboard := Clipboard(ClipboardType);
  if LClipboard = nil then
    Exit;
  LFormats := gdk_clipboard_get_formats(LClipboard);
  if (LFormats = nil) or ((gdk_content_formats_contain_gtype(LFormats, GType(16 shl 2)) = 0) and
    (gdk_content_formats_contain_mime_type(LFormats, 'text/plain;charset=utf-8') = 0) and
    (gdk_content_formats_contain_mime_type(LFormats, 'text/plain') = 0)) then
    Exit;
  Count := 1;
  GetMem(List, SizeOf(TClipboardFormat));
  List[0] := ClipboardRegisterFormat('text/plain');
  Result := True;
end;

function TGtk4WidgetSet.ClipboardGetOwnerShip(ClipboardType: TClipboardType; OnRequestProc: TClipboardRequestEvent;
  FormatCount: integer; Formats: PClipboardFormat): boolean;
var
  I: Integer;
  LClipboard: PGdkClipboard;
  LStream: TMemoryStream;
  LText: string;
begin
  Result := False;
  LClipboard := Clipboard(ClipboardType);
  if LClipboard = nil then
    Exit;
  FClipboardRequest[ClipboardType] := nil;
  Result := True;
  if not Assigned(OnRequestProc) or (FormatCount = 0) then
    Exit;
  for I := 0 to FormatCount - 1 do
    if IsTextFormat(Formats[I]) then
    begin
      LStream := TMemoryStream.Create;
      try
        OnRequestProc(Formats[I], LStream);
        SetString(LText, PAnsiChar(LStream.Memory), LStream.Size);
        LText := PAnsiChar(LText);
      finally
        LStream.Free;
      end;
      gdk_clipboard_set_text(LClipboard, PAnsiChar(LText));
      FClipboardRequest[ClipboardType] := OnRequestProc;
      Exit;
    end;
  FClipboardRequest[ClipboardType] := OnRequestProc;
end;

function TGtk4WidgetSet.CreateStandardCursor(ACursor: SmallInt): hCursor;
var
  LName: PAnsiChar;
begin
  case TCursor(ACursor) of
    crNone: LName := 'none';
    crCross: LName := 'crosshair';
    crIBeam: LName := 'text';
    crSizeAll: LName := 'move';
    crSizeNESW: LName := 'nesw-resize';
    crSizeNS: LName := 'ns-resize';
    crSizeNWSE: LName := 'nwse-resize';
    crSizeWE: LName := 'ew-resize';
    crSizeNW: LName := 'nw-resize';
    crSizeN: LName := 'n-resize';
    crSizeNE: LName := 'ne-resize';
    crSizeW: LName := 'w-resize';
    crSizeE: LName := 'e-resize';
    crSizeSW: LName := 'sw-resize';
    crSizeS: LName := 's-resize';
    crSizeSE: LName := 'se-resize';
    crHourGlass: LName := 'wait';
    crDrag, crMultiDrag: LName := 'grabbing';
    crNoDrop: LName := 'no-drop';
    crHSplit: LName := 'col-resize';
    crVSplit: LName := 'row-resize';
    crSQLWait, crAppStart: LName := 'progress';
    crNo: LName := 'not-allowed';
    crHelp: LName := 'help';
    crHandPoint: LName := 'pointer';
  else
    LName := 'default';
  end;
  Result := HCURSOR(gdk_cursor_new_from_name(LName, nil));
end;

function TGtk4WidgetSet.PromptUser(const DialogCaption, DialogMessage: String; DialogType: longint; Buttons: PLongint;
  ButtonCount, DefaultIndex, EscapeResult: Longint): Longint;
begin
  Result := Gtk4PromptUser(DialogCaption, DialogMessage, Buttons, ButtonCount, DefaultIndex, EscapeResult);
end;

function TGtk4WidgetSet.RawImage_CreateBitmaps(const ARawImage: TRawImage; out ABitmap, AMask: HBitmap; ASkipMask: Boolean): Boolean;
begin
  ABitmap := HBITMAP(Gtk4BitmapFromRawImage(ARawImage));
  AMask := 0;
  Result := True;
end;

function TGtk4WidgetSet.RawImage_DescriptionFromBitmap(ABitmap: HBITMAP; out ADesc: TRawImageDescription): Boolean;
var
  LObject: TGtk4GdiObject;
begin
  LObject := ObjectOf(ABitmap);
  Result := LObject is TGtk4Bitmap;
  if Result then
    Gtk4RawImageDescription(ADesc, TGtk4Bitmap(LObject).Width, TGtk4Bitmap(LObject).Height, TGtk4Bitmap(LObject).Depth)
  else
    ADesc.Init;
end;

function TGtk4WidgetSet.RawImage_DescriptionFromDevice(ADC: HDC; out ADesc: TRawImageDescription): Boolean;
var
  LSize: TPoint;
begin
  LSize := Point(0, 0);
  GetDeviceSize(ADC, LSize);
  Gtk4RawImageDescription(ADesc, LSize.X, LSize.Y, 32);
  ADesc.MaskBitsPerPixel := 1;
  ADesc.MaskShift := 0;
  ADesc.MaskLineEnd := rileByteBoundary;
  ADesc.MaskBitOrder := riboBitsInOrder;
  Result := True;
end;

function TGtk4WidgetSet.RawImage_FromBitmap(out ARawImage: TRawImage; ABitmap, AMask: HBITMAP; ARect: PRect): Boolean;
var
  LObject: TGtk4GdiObject;
begin
  LObject := ObjectOf(ABitmap);
  if LObject is TGtk4Bitmap then
    Result := Gtk4RawImageFromSurface(ARawImage, TGtk4Bitmap(LObject).Surface, TGtk4Bitmap(LObject).Depth, ARect)
  else
  begin
    ARawImage.Init;
    Result := False;
  end;
end;

function TGtk4WidgetSet.RawImage_FromDevice(out ARawImage: TRawImage; ADC: HDC; const ARect: TRect): Boolean;
var
  LCapture: Pcairo_surface_t;
  LContext: TGtk4DeviceContext;
begin
  if ContextOf(ADC, LContext) and LContext.Screen and Assigned(Gtk4CaptureScreen) then
  begin
    LCapture := Gtk4CaptureScreen(ARect);
    Result := Gtk4RawImageFromSurface(ARawImage, LCapture, 24, nil);
    cairo_surface_destroy(LCapture);
  end
  else if ContextOf(ADC, LContext) then
    Result := Gtk4RawImageFromSurface(ARawImage, LContext.Surface, 24, @ARect)
  else
  begin
    ARawImage.Init;
    Result := False;
  end;
end;

end.
