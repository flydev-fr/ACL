unit Gtk4Platform;

{$mode objfpc}{$H+}

interface

uses
  {$IFDEF MSWINDOWS}Windows, MultiMon,{$ENDIF}
  Types, gtk4;

{$IFDEF MSWINDOWS}
procedure Gtk4WinBeforeInit(AGpuAllowed: Boolean);
function Gtk4WinClientOrigin(AWindow: PtrUInt; out AX, AY: LongInt): Boolean;
function Gtk4WinCursorPos(out APoint: TPoint): Boolean;
function Gtk4WinLogicalDpi: Integer;
procedure Gtk4WinMoveClient(AWindow: PtrUInt; AX, AY: LongInt);
procedure Gtk4WinNoActivate(AWindow: PtrUInt);
function Gtk4WinPrimaryScale: Integer;
procedure Gtk4WinSetTopMost(AWindow: PtrUInt; AValue: Boolean);
function Gtk4WinSurfaceHandle(ASurface: PGdkSurface): PtrUInt;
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

function Gtk4WinZoomed(AWindow: PtrUInt): Boolean;
begin
  Result := IsZoomed(HWND(AWindow));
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
