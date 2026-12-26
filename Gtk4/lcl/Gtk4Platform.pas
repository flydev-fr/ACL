unit Gtk4Platform;

{$mode objfpc}{$H+}

interface

uses
  {$IFDEF MSWINDOWS}Windows, MultiMon,{$ENDIF}
  Types, gtk4;

{$IFDEF MSWINDOWS}
type
  TGtk4WinHitTest = function(AData: Pointer; AX, AY: LongInt): LongInt;
  TGtk4WinTrayEvent = procedure(AData: Pointer; AMessage: LongInt);
  TGtk4WinSettingEvent = procedure(AData: Pointer; const AName: UnicodeString);

procedure Gtk4WinApplyDark(AWindow: PtrUInt);
function Gtk4WinCreateIcon(AWidth, AHeight: LongInt; APixels: Pointer): PtrUInt;
procedure Gtk4WinDestroyIcon(AIcon: PtrUInt);
procedure Gtk4WinBeforeInit(AGpuAllowed: Boolean);
procedure Gtk4WinFrameInstall(AWindow: PtrUInt; AHitTest: TGtk4WinHitTest; AData: Pointer; ABorder: LongInt);
procedure Gtk4WinFrameRemove(AWindow: PtrUInt);
procedure Gtk4WinRound(AWindow: PtrUInt; ASmall: Boolean);
procedure Gtk4WinSetAlpha(AWindow: PtrUInt; AAlpha: Byte);
procedure Gtk4WinSetBorderColor(AWindow: PtrUInt; AColor: LongInt);
procedure Gtk4WinSetDark(ADark: Boolean);
procedure Gtk4WinSetIcon(AWindow: PtrUInt);
procedure Gtk4WinSetIcons(AWindow, ABig, ASmall: PtrUInt);
function Gtk4WinClientOrigin(AWindow: PtrUInt; out AX, AY: LongInt): Boolean;
function Gtk4WinCursorPos(out APoint: TPoint): Boolean;
function Gtk4WinIconSize(ABig: Boolean): LongInt;
function Gtk4WinLogicalDpi: Integer;
procedure Gtk4WinMoveClient(AWindow: PtrUInt; AX, AY: LongInt);
procedure Gtk4WinNoActivate(AWindow: PtrUInt);
procedure Gtk4WinResizeBy(AWindow: PtrUInt; AWidth, AHeight: LongInt);
function Gtk4WinPrimaryScale: Integer;
procedure Gtk4WinSetTopMost(AWindow: PtrUInt; AValue: Boolean);
function Gtk4WinSurfaceHandle(ASurface: PGdkSurface): PtrUInt;
function Gtk4WinSettingsWatch(AEvent: TGtk4WinSettingEvent; AData: Pointer): Pointer;
procedure Gtk4WinSettingsUnwatch(AWatch: Pointer);
procedure Gtk4WinTrayBalloon(ATray: Pointer; const ATitle, AText: UnicodeString; AKind: LongInt);
function Gtk4WinTrayCreate(AEvent: TGtk4WinTrayEvent; AData: Pointer): Pointer;
procedure Gtk4WinTrayFree(ATray: Pointer);
procedure Gtk4WinTraySet(ATray: Pointer; AIcon: PtrUInt; const AHint: UnicodeString);
function Gtk4WinWorkAreaProc: Pointer;
function Gtk4WinZoomed(AWindow: PtrUInt): Boolean;

var
  Gtk4WinFixedLogicalDpi: Boolean;
  Gtk4WinGpuRenderer: Boolean = True;
{$ENDIF}

function Gtk4TranslucentSurfaces: Boolean;

implementation

{$IFDEF MSWINDOWS}
function gdk_win32_surface_get_handle(surface: PGdkSurface): PtrUInt; cdecl;
  external LIB_GTK4 name 'gdk_win32_surface_get_handle';

procedure MonitorWorkArea(AMonitor: PGdkMonitor; ARect: PGdkRectangle); cdecl;
var
  LHandle: HMONITOR;
  LInfo: TMonitorInfo;
  LPoint: Windows.TPoint;
  LRect: GdkRectangle;
  LScale: Integer;
begin
  gdk_monitor_get_geometry(AMonitor, @LRect);
  LScale := gdk_monitor_get_scale_factor(AMonitor);
  if LScale < 1 then
    LScale := 1;
  LPoint.X := (LRect.x + LRect.width div 2) * LScale;
  LPoint.Y := (LRect.y + LRect.height div 2) * LScale;
  LHandle := MonitorFromPoint(LPoint, MONITOR_DEFAULTTONEAREST);
  LInfo.cbSize := SizeOf(LInfo);
  if (LHandle = 0) or not GetMonitorInfo(LHandle, @LInfo) then
    Exit;
  ARect^.x := LInfo.rcWork.Left div LScale;
  ARect^.y := LInfo.rcWork.Top div LScale;
  ARect^.width := (LInfo.rcWork.Right - LInfo.rcWork.Left) div LScale;
  ARect^.height := (LInfo.rcWork.Bottom - LInfo.rcWork.Top) div LScale;
end;

procedure Gtk4WinBeforeInit(AGpuAllowed: Boolean);
begin
  if GetEnvironmentVariableW('GTK_CSD', nil, 0) = 0 then
    SetEnvironmentVariableW('GTK_CSD', '0');
  if AGpuAllowed and Gtk4WinGpuRenderer and (GetEnvironmentVariableW('GSK_RENDERER', nil, 0) = 0) and
    (GetSystemMetrics(SM_REMOTESESSION) = 0) then
  begin
    if GetEnvironmentVariableW('GDK_WIN32_FORCE_DCOMP', nil, 0) = 0 then
      SetEnvironmentVariableW('GDK_WIN32_FORCE_DCOMP', '1');
    SetEnvironmentVariableW('GSK_RENDERER', 'vulkan');
  end;
end;

function Gtk4WinClientOrigin(AWindow: PtrUInt; out AX, AY: LongInt): Boolean;
var
  LPoint: Windows.TPoint;
begin
  LPoint.X := 0;
  LPoint.Y := 0;
  Result := Windows.ClientToScreen(HWND(AWindow), LPoint);
  AX := LPoint.X;
  AY := LPoint.Y;
end;

function Gtk4WinPrimaryScale: Integer;
var
  LList: PGListModel;
  LMonitor: PGdkMonitor;
begin
  Result := 1;
  if gdk_display_get_default = nil then
    Exit;
  LList := gdk_display_get_monitors(gdk_display_get_default);
  if (LList = nil) or (g_list_model_get_n_items(LList) = 0) then
    Exit;
  LMonitor := PGdkMonitor(g_list_model_get_item(LList, 0));
  if LMonitor <> nil then
  begin
    Result := gdk_monitor_get_scale_factor(LMonitor);
    g_object_unref(LMonitor);
  end;
  if Result < 1 then
    Result := 1;
end;

function Gtk4WinCursorPos(out APoint: TPoint): Boolean;
var
  LPoint: Windows.TPoint;
  LScale: Integer;
begin
  Result := Windows.GetCursorPos(LPoint);
  if Result then
  begin
    LScale := Gtk4WinPrimaryScale;
    APoint.X := LPoint.X div LScale;
    APoint.Y := LPoint.Y div LScale;
  end;
end;

function Gtk4WinLogicalDpi: Integer;
var
  LDC: HDC;
begin
  Result := 96;
  LDC := Windows.GetDC(0);
  if LDC <> 0 then
  begin
    Result := Windows.GetDeviceCaps(LDC, LOGPIXELSX);
    Windows.ReleaseDC(0, LDC);
  end;
  Result := Result div Gtk4WinPrimaryScale;
  if Result < 96 then
    Result := 96;
end;

procedure Gtk4WinMoveClient(AWindow: PtrUInt; AX, AY: LongInt);
var
  LPoint: Windows.TPoint;
  LRect: Windows.TRect;
begin
  LPoint.X := 0;
  LPoint.Y := 0;
  if not Windows.ClientToScreen(HWND(AWindow), LPoint) or not Windows.GetWindowRect(HWND(AWindow), LRect) then
    Exit;
  Windows.SetWindowPos(HWND(AWindow), 0, AX - (LPoint.X - LRect.Left), AY - (LPoint.Y - LRect.Top), 0, 0,
    SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE);
end;

const
  NoActivateProp = 'LclGtk4NoActivate';

function NoActivateProc(AWindow: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
var
  LProc: WNDPROC;
begin
  LProc := WNDPROC(GetPropW(AWindow, NoActivateProp));
  if AMsg = WM_MOUSEACTIVATE then
    Exit(MA_NOACTIVATE);
  if AMsg = WM_NCDESTROY then
  begin
    SetWindowLongPtrW(AWindow, GWLP_WNDPROC, PtrInt(LProc));
    RemovePropW(AWindow, NoActivateProp);
  end;
  Result := CallWindowProcW(LProc, AWindow, AMsg, AWParam, ALParam);
end;

procedure Gtk4WinNoActivate(AWindow: PtrUInt);
begin
  if (AWindow = 0) or (GetPropW(HWND(AWindow), NoActivateProp) <> 0) then
    Exit;
  SetPropW(HWND(AWindow), NoActivateProp, HANDLE(GetWindowLongPtrW(HWND(AWindow), GWLP_WNDPROC)));
  SetWindowLongPtrW(HWND(AWindow), GWLP_WNDPROC, PtrInt(@NoActivateProc));
end;

procedure Gtk4WinResizeBy(AWindow: PtrUInt; AWidth, AHeight: LongInt);
var
  LRect: Windows.TRect;
begin
  if (AWindow = 0) or IsZoomed(HWND(AWindow)) or IsIconic(HWND(AWindow)) or
    not Windows.GetWindowRect(HWND(AWindow), LRect) then
    Exit;
  Windows.SetWindowPos(HWND(AWindow), 0, 0, 0, LRect.Right - LRect.Left + AWidth, LRect.Bottom - LRect.Top + AHeight,
    SWP_NOMOVE or SWP_NOZORDER or SWP_NOACTIVATE);
end;

function Gtk4WinZoomed(AWindow: PtrUInt): Boolean;
begin
  Result := IsZoomed(HWND(AWindow));
end;

const
  FrameProp = 'LclGtk4Frame';
  BorderProp = 'LclGtk4Border';
  DwmColorNone = $FFFFFFFE;
  DwmCornerSquare = 1;
  DwmUseImmersiveDarkMode = 20;
  DwmBorderColor = 34;
  DwmWindowCornerPreference = 33;
  DwmCornerRound = 2;
  DwmCornerRoundSmall = 3;

type
  PFrameData = ^TFrameData;
  TFrameData = record
    Proc: WNDPROC;
    HitTest: TGtk4WinHitTest;
    Data: Pointer;
    Border: LongInt;
  end;

var
  FWinDark: LongBool;

function DwmSetWindowAttribute(AWindow: HWND; AAttribute: DWORD; AValue: Pointer; ASize: DWORD): HRESULT; stdcall;
  external 'dwmapi.dll' name 'DwmSetWindowAttribute';

procedure FrameStateChanged(AWindow: HWND);
var
  LColor: DWORD;
  LCorner: DWORD;
  LStored: PtrUInt;
begin
  LStored := PtrUInt(GetPropW(AWindow, BorderProp));
  if IsZoomed(AWindow) then
  begin
    LCorner := DwmCornerSquare;
    LColor := DwmColorNone;
  end
  else
  begin
    LCorner := DwmCornerRound;
    LColor := DWORD(LStored - 1);
  end;
  DwmSetWindowAttribute(AWindow, DwmWindowCornerPreference, @LCorner, SizeOf(LCorner));
  if LStored <> 0 then
    DwmSetWindowAttribute(AWindow, DwmBorderColor, @LColor, SizeOf(LColor));
end;

function FrameProc(AWindow: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
var
  LBorder: LongInt;
  LClient: Windows.TRect;
  LCode: LongInt;
  LData: PFrameData;
  LPoint: Windows.TPoint;
  LProc: WNDPROC;
begin
  LData := PFrameData(GetPropW(AWindow, FrameProp));
  if LData = nil then
    Exit(DefWindowProcW(AWindow, AMsg, AWParam, ALParam));
  LProc := LData^.Proc;
  case AMsg of
    WM_NCHITTEST:
      if (Assigned(LData^.HitTest) or (LData^.Border > 0)) and not IsZoomed(AWindow) then
      begin
        LPoint.X := SmallInt(LoWord(DWORD(ALParam)));
        LPoint.Y := SmallInt(HiWord(DWORD(ALParam)));
        Windows.ScreenToClient(AWindow, LPoint);
        Windows.GetClientRect(AWindow, LClient);
        if Windows.PtInRect(LClient, LPoint) then
        begin
          if Assigned(LData^.HitTest) then
            LCode := LData^.HitTest(LData^.Data, LPoint.X, LPoint.Y)
          else
          begin
            LBorder := MulDiv(LData^.Border, Gtk4WinLogicalDpi * Gtk4WinPrimaryScale, 96);
            LCode := Ord(LPoint.X < LBorder) + 2 * Ord(LPoint.X >= LClient.Right - LBorder) +
              3 * Ord(LPoint.Y < LBorder) + 6 * Ord(LPoint.Y >= LClient.Bottom - LBorder);
            if LCode > 0 then
              Inc(LCode, HTLEFT - 1);
          end;
          if (LCode >= HTLEFT) and (LCode <= HTBOTTOMRIGHT) then
            Exit(LCode);
        end;
      end;
    WM_NCDESTROY:
      begin
        SetWindowLongPtrW(AWindow, GWLP_WNDPROC, PtrInt(LProc));
        RemovePropW(AWindow, FrameProp);
        RemovePropW(AWindow, BorderProp);
        Dispose(LData);
      end;
  end;
  Result := CallWindowProcW(LProc, AWindow, AMsg, AWParam, ALParam);
  if AMsg = WM_WINDOWPOSCHANGED then
    FrameStateChanged(AWindow);
end;

procedure Gtk4WinApplyDark(AWindow: PtrUInt);
begin
  if AWindow = 0 then
    Exit;
  DwmSetWindowAttribute(HWND(AWindow), DwmUseImmersiveDarkMode, @FWinDark, SizeOf(FWinDark));
end;

function Gtk4WinCreateIcon(AWidth, AHeight: LongInt; APixels: Pointer): PtrUInt;
var
  LBits: Pointer;
  LHeader: TBitmapInfo;
  LInfo: TIconInfo;
begin
  Result := 0;
  if (AWidth <= 0) or (AHeight <= 0) or (APixels = nil) then
    Exit;
  FillChar(LHeader, SizeOf(LHeader), 0);
  LHeader.bmiHeader.biSize := SizeOf(LHeader.bmiHeader);
  LHeader.bmiHeader.biWidth := AWidth;
  LHeader.bmiHeader.biHeight := -AHeight;
  LHeader.bmiHeader.biPlanes := 1;
  LHeader.bmiHeader.biBitCount := 32;
  LHeader.bmiHeader.biCompression := BI_RGB;
  FillChar(LInfo, SizeOf(LInfo), 0);
  LInfo.fIcon := True;
  LBits := nil;
  LInfo.hbmColor := CreateDIBSection(0, LHeader, DIB_RGB_COLORS, LBits, 0, 0);
  if (LInfo.hbmColor = 0) or (LBits = nil) then
    Exit;
  Move(APixels^, LBits^, AWidth * AHeight * 4);
  LInfo.hbmMask := CreateBitmap(AWidth, AHeight, 1, 1, nil);
  if LInfo.hbmMask <> 0 then
    Result := CreateIconIndirect(@LInfo);
  DeleteObject(LInfo.hbmColor);
  if LInfo.hbmMask <> 0 then
    DeleteObject(LInfo.hbmMask);
end;

function Gtk4WinIconSize(ABig: Boolean): LongInt;
begin
  if ABig then
    Result := Windows.GetSystemMetrics(SM_CXICON)
  else
    Result := Windows.GetSystemMetrics(SM_CXSMICON);
end;

procedure Gtk4WinDestroyIcon(AIcon: PtrUInt);
begin
  if AIcon <> 0 then
    DestroyIcon(HICON(AIcon));
end;

procedure Gtk4WinFrameInstall(AWindow: PtrUInt; AHitTest: TGtk4WinHitTest; AData: Pointer; ABorder: LongInt);
var
  LData: PFrameData;
begin
  if (AWindow = 0) or (GetPropW(HWND(AWindow), FrameProp) <> 0) then
    Exit;
  New(LData);
  LData^.Proc := WNDPROC(GetWindowLongPtrW(HWND(AWindow), GWLP_WNDPROC));
  LData^.HitTest := AHitTest;
  LData^.Data := AData;
  LData^.Border := ABorder;
  SetPropW(HWND(AWindow), FrameProp, HANDLE(LData));
  SetWindowLongPtrW(HWND(AWindow), GWLP_WNDPROC, PtrInt(@FrameProc));
  Gtk4WinRound(AWindow, False);
  Gtk4WinApplyDark(AWindow);
  Windows.SetWindowPos(HWND(AWindow), 0, 0, 0, 0, 0,
    SWP_FRAMECHANGED or SWP_NOMOVE or SWP_NOSIZE or SWP_NOZORDER or SWP_NOACTIVATE);
end;

procedure Gtk4WinFrameRemove(AWindow: PtrUInt);
var
  LData: PFrameData;
begin
  if AWindow = 0 then
    Exit;
  LData := PFrameData(GetPropW(HWND(AWindow), FrameProp));
  if LData <> nil then
    LData^.HitTest := nil;
end;

procedure Gtk4WinRound(AWindow: PtrUInt; ASmall: Boolean);
var
  LValue: DWORD;
begin
  if AWindow = 0 then
    Exit;
  if ASmall then
    LValue := DwmCornerRoundSmall
  else
    LValue := DwmCornerRound;
  DwmSetWindowAttribute(HWND(AWindow), DwmWindowCornerPreference, @LValue, SizeOf(LValue));
end;

function DarkEnum(AWindow: HWND; AParam: LPARAM): BOOL; stdcall;
begin
  Gtk4WinApplyDark(AWindow);
  Result := True;
end;

procedure Gtk4WinSetBorderColor(AWindow: PtrUInt; AColor: LongInt);
var
  LColor: DWORD;
begin
  if AWindow = 0 then
    Exit;
  LColor := DWORD(AColor);
  if GetPropW(HWND(AWindow), FrameProp) <> 0 then
  begin
    SetPropW(HWND(AWindow), BorderProp, HANDLE(PtrUInt(LColor) + 1));
    if IsZoomed(HWND(AWindow)) then
      Exit;
  end;
  DwmSetWindowAttribute(HWND(AWindow), DwmBorderColor, @LColor, SizeOf(LColor));
end;

procedure Gtk4WinSetAlpha(AWindow: PtrUInt; AAlpha: Byte);
var
  LStyle: PtrInt;
begin
  if AWindow = 0 then
    Exit;
  LStyle := GetWindowLongPtrW(HWND(AWindow), GWL_EXSTYLE);
  if LStyle and WS_EX_LAYERED = 0 then
  begin
    if AAlpha = 255 then
      Exit;
    SetWindowLongPtrW(HWND(AWindow), GWL_EXSTYLE, LStyle or WS_EX_LAYERED);
  end;
  SetLayeredWindowAttributes(HWND(AWindow), 0, AAlpha, LWA_ALPHA);
end;

procedure Gtk4WinSetDark(ADark: Boolean);
begin
  FWinDark := ADark;
  EnumThreadWindows(GetCurrentThreadId, @DarkEnum, 0);
end;

procedure Gtk4WinSetIcons(AWindow, ABig, ASmall: PtrUInt);
begin
  if AWindow = 0 then
    Exit;
  if ABig <> 0 then
    SendMessageW(HWND(AWindow), WM_SETICON, ICON_BIG, LPARAM(ABig));
  if ASmall <> 0 then
    SendMessageW(HWND(AWindow), WM_SETICON, ICON_SMALL, LPARAM(ASmall));
end;

procedure Gtk4WinSetIcon(AWindow: PtrUInt);
var
  LBig: HICON;
  LSmall: HICON;
begin
  if (AWindow = 0) or (FindResourceW(HInstance, 'MAINICON', PWideChar(RT_GROUP_ICON)) = 0) then
    Exit;
  LBig := LoadImageW(HInstance, 'MAINICON', IMAGE_ICON, GetSystemMetrics(SM_CXICON), GetSystemMetrics(SM_CYICON), LR_SHARED);
  LSmall := LoadImageW(HInstance, 'MAINICON', IMAGE_ICON, GetSystemMetrics(SM_CXSMICON), GetSystemMetrics(SM_CYSMICON), LR_SHARED);
  if LBig <> 0 then
    SendMessageW(HWND(AWindow), WM_SETICON, ICON_BIG, LPARAM(LBig));
  if LSmall <> 0 then
    SendMessageW(HWND(AWindow), WM_SETICON, ICON_SMALL, LPARAM(LSmall));
end;

procedure Gtk4WinSetTopMost(AWindow: PtrUInt; AValue: Boolean);
const
  Order: array[Boolean] of HWND = (HWND_NOTOPMOST, HWND_TOPMOST);
begin
  Windows.SetWindowPos(HWND(AWindow), Order[AValue], 0, 0, 0, 0, SWP_NOSIZE or SWP_NOMOVE or SWP_NOACTIVATE);
end;

function Gtk4WinSurfaceHandle(ASurface: PGdkSurface): PtrUInt;
begin
  Result := gdk_win32_surface_get_handle(ASurface);
end;

function Gtk4WinWorkAreaProc: Pointer;
begin
  Result := @MonitorWorkArea;
end;

const
  WatchClass = 'LclGtk4Settings';

type
  PSettingsWatch = ^TSettingsWatch;
  TSettingsWatch = record
    Wnd: HWND;
    Event: TGtk4WinSettingEvent;
    Data: Pointer;
  end;

var
  FWatchClassDone: Boolean;

function WatchProc(AWindow: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
var
  LWatch: PSettingsWatch;
begin
  LWatch := PSettingsWatch(GetWindowLongPtrW(AWindow, GWLP_USERDATA));
  if (LWatch <> nil) and (AMsg = WM_SETTINGCHANGE) and Assigned(LWatch^.Event) then
  begin
    if ALParam <> 0 then
      LWatch^.Event(LWatch^.Data, UnicodeString(PWideChar(ALParam)))
    else
      LWatch^.Event(LWatch^.Data, '');
  end;
  Result := DefWindowProcW(AWindow, AMsg, AWParam, ALParam);
end;

function Gtk4WinSettingsWatch(AEvent: TGtk4WinSettingEvent; AData: Pointer): Pointer;
var
  LClass: TWndClassW;
  LWatch: PSettingsWatch;
begin
  if not FWatchClassDone then
  begin
    FWatchClassDone := True;
    FillChar(LClass, SizeOf(LClass), 0);
    LClass.lpfnWndProc := @WatchProc;
    LClass.hInstance := HInstance;
    LClass.lpszClassName := WatchClass;
    Windows.RegisterClassW(LClass);
  end;
  New(LWatch);
  LWatch^.Event := AEvent;
  LWatch^.Data := AData;
  LWatch^.Wnd := CreateWindowExW(0, WatchClass, nil, WS_POPUP, 0, 0, 0, 0, 0, 0, HInstance, nil);
  SetWindowLongPtrW(LWatch^.Wnd, GWLP_USERDATA, PtrInt(LWatch));
  Result := LWatch;
end;

procedure Gtk4WinSettingsUnwatch(AWatch: Pointer);
begin
  if AWatch = nil then
    Exit;
  SetWindowLongPtrW(PSettingsWatch(AWatch)^.Wnd, GWLP_USERDATA, 0);
  DestroyWindow(PSettingsWatch(AWatch)^.Wnd);
  Dispose(PSettingsWatch(AWatch));
end;

const
  TrayClass = 'LclGtk4Tray';
  TrayMessage = WM_USER + 1024;
  NIM_ADD = 0;
  NIM_MODIFY = 1;
  NIM_DELETE = 2;
  NIF_MESSAGE = 1;
  NIF_ICON = 2;
  NIF_TIP = 4;
  NIF_INFO = $10;

type
  {$PACKRECORDS C}
  TTrayIconData = record
    cbSize: DWORD;
    Wnd: HWND;
    uID: UINT;
    uFlags: UINT;
    uCallbackMessage: UINT;
    hIcon: HICON;
    szTip: array[0..127] of WideChar;
    dwState: DWORD;
    dwStateMask: DWORD;
    szInfo: array[0..255] of WideChar;
    uVersion: UINT;
    szInfoTitle: array[0..63] of WideChar;
    dwInfoFlags: DWORD;
    guidItem: TGUID;
    hBalloonIcon: HICON;
  end;
  {$PACKRECORDS DEFAULT}

  PTray = ^TTray;
  TTray = record
    Wnd: HWND;
    Event: TGtk4WinTrayEvent;
    Data: Pointer;
    Icon: HICON;
    Hint: UnicodeString;
    Added: Boolean;
  end;

var
  FTrayClassDone: Boolean;
  FTrayRestart: UINT;

function Shell_NotifyIconW(AMessage: DWORD; AData: Pointer): BOOL; stdcall; external 'shell32.dll' name 'Shell_NotifyIconW';

procedure TrayFill(ATray: PTray; out AData: TTrayIconData);
var
  LLength: Integer;
begin
  FillChar(AData, SizeOf(AData), 0);
  AData.cbSize := SizeOf(AData);
  AData.Wnd := ATray^.Wnd;
  AData.uID := 1;
  AData.uFlags := NIF_ICON or NIF_MESSAGE or NIF_TIP;
  AData.uCallbackMessage := TrayMessage;
  AData.hIcon := ATray^.Icon;
  if AData.hIcon = 0 then
    AData.hIcon := LoadIconW(0, PWideChar(IDI_APPLICATION));
  LLength := Length(ATray^.Hint);
  if LLength > 127 then
    LLength := 127;
  if LLength > 0 then
    Move(ATray^.Hint[1], AData.szTip[0], LLength * SizeOf(WideChar));
end;

procedure TrayApply(ATray: PTray);
var
  LData: TTrayIconData;
begin
  TrayFill(ATray, LData);
  if ATray^.Added then
    Shell_NotifyIconW(NIM_MODIFY, @LData)
  else
    ATray^.Added := Shell_NotifyIconW(NIM_ADD, @LData);
end;

function TrayProc(AWindow: HWND; AMsg: UINT; AWParam: WPARAM; ALParam: LPARAM): LRESULT; stdcall;
var
  LTray: PTray;
begin
  LTray := PTray(GetWindowLongPtrW(AWindow, GWLP_USERDATA));
  if LTray <> nil then
  begin
    if (AMsg = TrayMessage) and Assigned(LTray^.Event) then
      LTray^.Event(LTray^.Data, LongInt(ALParam and $FFFF))
    else if (FTrayRestart <> 0) and (AMsg = FTrayRestart) then
    begin
      LTray^.Added := False;
      TrayApply(LTray);
    end;
  end;
  Result := DefWindowProcW(AWindow, AMsg, AWParam, ALParam);
end;

function Gtk4WinTrayCreate(AEvent: TGtk4WinTrayEvent; AData: Pointer): Pointer;
var
  LClass: TWndClassW;
  LTray: PTray;
begin
  if not FTrayClassDone then
  begin
    FTrayClassDone := True;
    FTrayRestart := RegisterWindowMessageW('TaskbarCreated');
    FillChar(LClass, SizeOf(LClass), 0);
    LClass.lpfnWndProc := @TrayProc;
    LClass.hInstance := HInstance;
    LClass.lpszClassName := TrayClass;
    Windows.RegisterClassW(LClass);
  end;
  New(LTray);
  LTray^.Event := AEvent;
  LTray^.Data := AData;
  LTray^.Icon := 0;
  LTray^.Hint := '';
  LTray^.Added := False;
  LTray^.Wnd := CreateWindowExW(0, TrayClass, nil, WS_POPUP, 0, 0, 0, 0, 0, 0, HInstance, nil);
  SetWindowLongPtrW(LTray^.Wnd, GWLP_USERDATA, PtrInt(LTray));
  Result := LTray;
end;

procedure Gtk4WinTrayFree(ATray: Pointer);
var
  LData: TTrayIconData;
  LTray: PTray;
begin
  LTray := PTray(ATray);
  if LTray = nil then
    Exit;
  if LTray^.Added then
  begin
    TrayFill(LTray, LData);
    Shell_NotifyIconW(NIM_DELETE, @LData);
  end;
  SetWindowLongPtrW(LTray^.Wnd, GWLP_USERDATA, 0);
  DestroyWindow(LTray^.Wnd);
  Dispose(LTray);
end;

procedure Gtk4WinTraySet(ATray: Pointer; AIcon: PtrUInt; const AHint: UnicodeString);
begin
  if ATray = nil then
    Exit;
  PTray(ATray)^.Icon := HICON(AIcon);
  PTray(ATray)^.Hint := AHint;
  TrayApply(PTray(ATray));
end;

procedure Gtk4WinTrayBalloon(ATray: Pointer; const ATitle, AText: UnicodeString; AKind: LongInt);
var
  LData: TTrayIconData;
  LLength: Integer;
begin
  if ATray = nil then
    Exit;
  TrayFill(PTray(ATray), LData);
  LData.uFlags := LData.uFlags or NIF_INFO;
  LLength := Length(AText);
  if LLength > 255 then
    LLength := 255;
  if LLength > 0 then
    Move(AText[1], LData.szInfo[0], LLength * SizeOf(WideChar));
  LLength := Length(ATitle);
  if LLength > 63 then
    LLength := 63;
  if LLength > 0 then
    Move(ATitle[1], LData.szInfoTitle[0], LLength * SizeOf(WideChar));
  LData.dwInfoFlags := DWORD(AKind);
  Shell_NotifyIconW(NIM_MODIFY, @LData);
end;
{$ENDIF}

function Gtk4TranslucentSurfaces: Boolean;
{$IFDEF MSWINDOWS}
var
  LRenderer: PAnsiChar;
{$ENDIF}
begin
  Result := True;
{$IFDEF MSWINDOWS}
  LRenderer := g_getenv('GSK_RENDERER');
  Result := (LRenderer = nil) or (LRenderer^ = #0) or (LRenderer^ = 'c');
{$ENDIF}
end;

end.
