////////////////////////////////////////////////////////////////////////////////
//
//  Project:   Artem's Controls Library aka ACL
//             v7.0
//
//  Purpose:   Gtk4 Adapters and Helpers
//
//  Author:    Artem Izmaylov
//             (c) 2006-2026
//             www.aimp.ru
//
//  FPC:       OK
//
unit ACL.UI.Core.Impl.Gtk4;

{$I ACL.Config.inc}

{$SCOPEDENUMS ON}

interface

uses
  LCLIntf,
  LCLType,
  LMessages,
  Messages,{$IFDEF ACL_FPC_WINDOWS} ACL.Utils.Messages,{$ENDIF}
  // Gtk
  gtk4,
  Gtk4Int,
  Gtk4Objects,
  Gtk4Widgets,
  Gtk4WSControls,
  Gtk4WSForms,
  WSLCLClasses,
  // System
  Classes,
  Generics.Collections,
  Math,
  System.UITypes,
  SysUtils,
  Types,
  // ACL
  ACL.Classes,
  ACL.Graphics,
  ACL.Geometry,
  ACL.Geometry.Utils,
  ACL.Utils.Common,
  ACL.Utils.DPIAware,
  // VCL
  Graphics,
  Controls,
  Forms;

const
  GDK_BUTTON_PRESS = gtk4.GDK_BUTTON_PRESS;
  GDK_BUTTON_RELEASE = gtk4.GDK_BUTTON_RELEASE;
  GDK_DELETE = gtk4.GDK_DELETE;
  GDK_FOCUS_CHANGE = gtk4.GDK_FOCUS_CHANGE;
  GDK_GRAB_BROKEN = gtk4.GDK_GRAB_BROKEN;
  GDK_KEY_PRESS = gtk4.GDK_KEY_PRESS;
  GDK_KEY_RELEASE = gtk4.GDK_KEY_RELEASE;
  GDK_MOTION_NOTIFY = gtk4.GDK_MOTION_NOTIFY;
  GDK_SCROLL = gtk4.GDK_SCROLL;

type
  PGdkEvent = gtk4.PGdkEvent;
  TGdkEventType = gtk4.GdkEventType;

  { TGtkApp }

  TGtkEventCallback = procedure (AType: TGdkEventType; AEvent: PGdkEvent; var AHandled: Boolean) of object;

  TGtkApp = class
  strict private
    class var FFreeNotifier: TACLComponentFreeNotifier;
    class var FGrabbedInputControl: TWinControl;
    class var FGrabbedInputError: string;
    class var FHandlerInit: Boolean;
    class var FHooks: TList<TGtkEventCallback>;
    class var FInputTargetWnd: TWinControl;
    class var FLooseFocus: Boolean;
    class var FOldExceptionHandler: TExceptionEvent;

    class procedure HandlerActive(AWindow: TGtk4Window; AActive: Boolean);
    class function HandlerEvent(AWindow: TGtk4Window; AEvent: PGdkEvent): Boolean;
    class procedure HandlerException(Sender: TObject; Error: Exception);
    class procedure HandlerInit;
    class procedure HandlerRemoving(Sender: TComponent);
  public
    class constructor Create;
    class destructor Destroy;
    class procedure ProcessMessages;

    // Global Hooks
    class procedure CallbackForPopupWindow(
      AType: TGdkEventType; AEvent: PGdkEvent; var AHandled: Boolean);
    class procedure GrabInput(AControl: TWinControl; ACallback: TGtkEventCallback);
    class function IsGrabbedInputAborted: Boolean;
    class function IsInputEvent(AEvent: PGdkEvent): Boolean;
    class function IsLooseFocusEvent(AEvent: PGdkEvent): Boolean;
    class procedure UngrabInput(AControl: TWinControl);

    // Local Hooks
    class procedure Hook(ACallback: TGtkEventCallback);
    class procedure Unhook; overload;
    class procedure Unhook(ACallback: TGtkEventCallback); overload;
    class procedure SetInputRedirection(AControl: TWinControl);
  end;

  { TACLGtk4Popup }

  TACLGtk4Popup = class(TGtk4Popup)
  protected
    procedure Paint(ACairo: gtk4.Pcairo_t; AWidth, AHeight: Integer); override;
  end;

  { TACLWSForm }

  TACLWSForm = class(TGtk4WSCustomForm)
  protected
    class function IsTopLevel(AForm: TCustomForm): Boolean;
  published
    class function CreateHandle(const AWinControl: TWinControl;
      const AParams: TCreateParams): TLCLHandle; override;
    class procedure SetAlphaBlend(const ACustomForm: TCustomForm;
      const AlphaBlend: Boolean; const Alpha: Byte); override;
    class procedure SetFormStyle(const AForm: TCustomform;
      const AFormStyle, AOldFormStyle: TFormStyle); override;
    class procedure SetRealPopupParent(const AForm, APopupParent: TCustomForm); override;
  end;

  { TACLWSAdvancedForm }

  TACLWSAdvancedForm = class(TACLWSForm);

  { TACLWSHintWindow }

  TACLWSHintWindow = class(TACLWSAdvancedForm)
  published
    class function CreateHandle(const AWinControl: TWinControl;
      const AParams: TCreateParams): TLCLHandle; override;
    class procedure SetRealPopupParent(
      const AForm, APopupParent: TCustomForm); override;
  end;

  { TACLWSCustomControl }

  TACLWSCustomControl = class(TGtk4WSWinControl)
  published
    class function GetText(
      const AWinControl: TWinControl; var AText: String): Boolean; override;
    class procedure SetOpacity(const AWinControl: TWinControl; AOpacity: Byte);
  end;

  { TACLWSPopupControl }

  TACLWSPopupControl = class(TACLWSCustomControl)
  published
    class function CreateHandle(const AWinControl: TWinControl;
      const AParams: TCreateParams): TLCLHandle; override;
  end;

  { TACLWSPopupWindow }

  TACLWSPopupWindow = class(TACLWSAdvancedForm)
  published
    class function CreateHandle(const AWinControl: TWinControl;
      const AParams: TCreateParams): TLCLHandle; override;
  end;

  { TACLWSScrollingControl }

  TACLWSScrollingControl = class(TACLWSCustomControl)
  public
    class procedure DispatchNonClientMessage(
      AControl: TWinControl; var AMessage: TMessage); static;
  end;

  { TACLStartDragHelper }

  TACLStartDragHelper = class
  strict private type
    TDragState = (None, Started, Canceled);
  strict private
    class var FDragState: TDragState;
    class var FDragTarget: TRect;
    class procedure DoDragEvents(AType: TGdkEventType; AEvent: PGdkEvent; var AHandled: Boolean);
  public
    class function Check(AControl: TWinControl; X, Y, AThreshold: Integer): Boolean;
  end;

  { TWindowPlacement }

  TWindowPlacement = record
    Length, Flags: Integer;
    rcNormalPosition: TRect;
  end;

function FindVCLWindow(const P: TPoint): TWinControl;
function GetWindowPlacement(AHandle: TWndHandle; var APlacement: TWindowPlacement): Boolean;
function IsAlphaComposingSupports: Boolean;
function LoadDialogIcon(AOwnerWnd: TWndHandle; AType: TMsgDlgType; ASize: Integer): TACLDib;
procedure LoadSystemThemedCursors;
procedure SetDragImageListOpacity(Opacity: Byte);
procedure SetWindowStayOnTop(AWnd: TWndHandle; AValue: Boolean);

function GtkNCGetCursor(AHitCode: Integer): TCursor;
function GtkNCProcessMessage(AForm: TCustomForm; var Msg: TLMMouse): Boolean;
procedure GtkNCStartDrag(AForm: TCustomForm; ALocalX, ALocalY, AHitCode: Integer; AImmediately: Boolean = False);

function GtkLoadStockIcon(AName: PChar; ASize: Integer): TACLDib;
implementation

uses
  Gtk4Platform,
  ACL.Graphics.Ex.Cairo,
  ACL.UI.Controls.Base,
  ACL.UI.Forms.Base,
  ACL.UI.Resources;

type
  TFormAccess = class(TForm);

function FindVCLWindow(const P: TPoint): TWinControl;
begin
  Result := FindLCLWindow(P);
end;

function GetWindowPlacement(AHandle: TWndHandle; var APlacement: TWindowPlacement): Boolean;
begin
  Result := Gtk4IsHandle(AHandle) and (TObject(AHandle) is TGtk4Window) and
    (GetWindowRect(AHandle, APlacement.rcNormalPosition) <> 0);
  if Result then
    APlacement.Flags := 0;
end;

function GtkLoadStockIcon(AName: PChar; ASize: Integer): TACLDib;
var
  LFile: PGFile;
  LIcon: PGtkIconPaintable;
  LPath: PAnsiChar;
  LPixbuf: gtk4.PGdkPixbuf;
begin
  Result := nil;
  LIcon := gtk_icon_theme_lookup_icon(gtk_icon_theme_get_for_display(gdk_display_get_default),
    AName, nil, ASize, 1, GTK_TEXT_DIR_NONE, GtkIconLookupFlags(0));
  if LIcon = nil then
    Exit;
  try
    LFile := gtk_icon_paintable_get_file(LIcon);
    if LFile = nil then
      Exit;
    LPath := g_file_get_path(LFile);
    g_object_unref(LFile);
    if LPath = nil then
      Exit;
    LPixbuf := gdk_pixbuf_new_from_file_at_size(LPath, ASize, ASize, nil);
    g_free(LPath);
    if LPixbuf <> nil then
    try
      Result := TACLDib.Create;
      Result.Assign(ACL.Graphics.PGdkPixbuf(LPixbuf));
    finally
      g_object_unref(LPixbuf);
    end;
  finally
    g_object_unref(LIcon);
  end;
end;

function GtkNCGetCursor(AHitCode: Integer): TCursor;
const
  CursorMap: array [HTLEFT..HTBOTTOMRIGHT] of TCursor = (
    crSizeWE, crSizeWE, crSizeNS, crSizeNW,
    crSizeNE, crSizeNS, crSizeSW, crSizeSE
 );
begin
  case AHitCode of
    HTLEFT..HTBOTTOMRIGHT:
      Result := CursorMap[AHitCode];
  else
    Result := crArrow;
  end;
end;

function GtkNCProcessMessage(AForm: TCustomForm; var Msg: TLMMouse): Boolean;
var
  LHitCode: Integer;
begin
  Result := False;
  case Msg.Msg of
    LM_LBUTTONDBLCLK:
      begin
        LHitCode := TACLControls.NCHitTest(AForm, Msg);
        if LHitCode = HTCAPTION then
        begin
          if AForm.WindowState = wsMaximized then
            AForm.WindowState := wsNormal
          else
            AForm.WindowState := wsMaximized;
        end;
        Result := LHitCode <> HTCLIENT;
      end;

    LM_LBUTTONDOWN:
      begin
        LHitCode := TACLControls.NCHitTest(AForm, Msg);
        case LHitCode of
          HTLEFT..HTBOTTOMRIGHT:
            GtkNCStartDrag(AForm, Msg.XPos, Msg.YPos, LHitCode, True);
          HTCAPTION:
            GtkNCStartDrag(AForm, Msg.XPos, Msg.YPos, LHitCode, False);
        end;
        Result := LHitCode <> HTCLIENT;
      end
  end;
end;

procedure GtkNCStartDrag(AForm: TCustomForm; ALocalX, ALocalY, AHitCode: Integer; AImmediately: Boolean);
const
  BorderMap: array[HTLEFT..HTBOTTOMRIGHT] of GdkSurfaceEdge = (
    GDK_SURFACE_EDGE_WEST, GDK_SURFACE_EDGE_EAST,
    GDK_SURFACE_EDGE_NORTH, GDK_SURFACE_EDGE_NORTH_WEST, GDK_SURFACE_EDGE_NORTH_EAST,
    GDK_SURFACE_EDGE_SOUTH, GDK_SURFACE_EDGE_SOUTH_WEST, GDK_SURFACE_EDGE_SOUTH_EAST
  );
var
  LDevice: PGdkDevice;
  LDragThreshold: Integer;
  LNativeX, LNativeY: Double;
  LSurface: PGdkSurface;
  LWindow: TGtk4Window;
  LX, LY: Double;
begin
  if not (Gtk4IsHandle(AForm.Handle) and (TObject(AForm.Handle) is TGtk4Window)) then
    Exit;
  LWindow := TGtk4Window(AForm.Handle);
  if LWindow.Window = nil then
    Exit;
  LDragThreshold := dpiApply(Mouse.DragThreshold, acGetCurrentDpi(AForm));
  if AImmediately or TACLStartDragHelper.Check(AForm, ALocalX, ALocalY, LDragThreshold) then
  begin
    TFormAccess(AForm).MouseCapture := False;
    Gtk4MouseDown := nil;
    LSurface := gtk_native_get_surface(PGtkNative(LWindow.Window));
    if LSurface = nil then
      Exit;
    LDevice := gdk_seat_get_pointer(gdk_display_get_default_seat(gdk_display_get_default));
    gtk_widget_translate_coordinates(LWindow.Widget, PGtkWidget(LWindow.Window), ALocalX, ALocalY, @LX, @LY);
    gtk_native_get_surface_transform(PGtkNative(LWindow.Window), @LNativeX, @LNativeY);
    LX := LX + LNativeX;
    LY := LY + LNativeY;
    case AHitCode of
      HTLEFT..HTBOTTOMRIGHT:
        gdk_toplevel_begin_resize(PGdkToplevel(LSurface), BorderMap[AHitCode], LDevice, 1, LX, LY, 0);
    else
      gdk_toplevel_begin_move(PGdkToplevel(LSurface), LDevice, 1, LX, LY, 0);
    end;
  end;
end;

function IsAlphaComposingSupports: Boolean;
begin
  Result := (gdk_display_is_composited(gdk_display_get_default) <> 0) and Gtk4TranslucentSurfaces;
end;

function LoadDialogIcon(AOwnerWnd: TWndHandle; AType: TMsgDlgType; ASize: Integer): TACLDib;
const
  Map: array[TMsgDlgType] of PChar = (
    'dialog-warning', 'dialog-error', 'dialog-information', 'dialog-question', ''
  );
begin
  if Map[AType] = '' then
    Result := nil
  else
    Result := GtkLoadStockIcon(Map[AType], ASize);
end;

procedure LoadSystemThemedCursors;
begin
  Screen.Cursors[crDrag]       := HCURSOR(gdk_cursor_new_from_name('default', nil));
  Screen.Cursors[crNoDrop]     := HCURSOR(gdk_cursor_new_from_name('not-allowed', nil));
  Screen.Cursors[crDragRemove] := HCURSOR(gdk_cursor_new_from_name('not-allowed', nil));
end;

procedure SetDragImageListOpacity(Opacity: Byte);
begin
end;

procedure SetWindowStayOnTop(AWnd: TWndHandle; AValue: Boolean);
begin
end;

{ TACLStartDragHelper }

class function TACLStartDragHelper.Check(AControl: TWinControl; X, Y, AThreshold: Integer): Boolean;
begin
  FDragState := TDragState.None;
  FDragTarget := TRect.Create(AControl.ClientToScreen(Point(X, Y)));
  FDragTarget.Inflate(AThreshold);

  TGtkApp.Hook(DoDragEvents);
  try
    repeat
      try
        TGtkApp.ProcessMessages;
      except
        if Application.CaptureExceptions then
          Application.HandleException(AControl)
        else
          raise;
      end;
      if Application.Terminated or not AControl.Visible then
        Break;
      Application.Idle(True);
    until FDragState <> TDragState.None;
    Result := FDragState = TDragState.Started;
  finally
    TGtkApp.Unhook;
  end;
end;

class procedure TACLStartDragHelper.DoDragEvents(
  AType: TGdkEventType; AEvent: PGdkEvent; var AHandled: Boolean);
begin
  if FDragState = TDragState.None then
    case AType of
      GDK_MOTION_NOTIFY:
        if not FDragTarget.Contains(Mouse.CursorPos) then
          FDragState := TDragState.Started;
      GDK_BUTTON_RELEASE,
      GDK_TOUCH_END:
        FDragState := TDragState.Canceled;
    end;
end;

{ TGtkApp }

class constructor TGtkApp.Create;
begin
  FHooks := TList<TGtkEventCallback>.Create;
  FFreeNotifier := TACLComponentFreeNotifier.Create(nil);
  FFreeNotifier.OnFreeNotify := HandlerRemoving;
end;

class destructor TGtkApp.Destroy;
begin
  if FHandlerInit then
  begin
    FHandlerInit := False;
    Gtk4RemoveEventHook(HandlerEvent);
    Gtk4ActiveHook := nil;
  end;
  FreeAndNil(FFreeNotifier);
  FreeAndNil(FHooks);
end;

class procedure TGtkApp.CallbackForPopupWindow(
  AType: TGdkEventType; AEvent: PGdkEvent; var AHandled: Boolean);
begin
  if IsLooseFocusEvent(AEvent) and (FGrabbedInputControl <> nil) then
  begin
    if Screen.ActiveCustomForm <> FGrabbedInputControl then
      FGrabbedInputControl.Perform(CM_CANCELMODE, 0, 0);
  end;
end;

class procedure TGtkApp.GrabInput(
  AControl: TWinControl; ACallback: TGtkEventCallback);
begin
  if FGrabbedInputControl <> nil then
    raise EInvalidOperation.Create('Gtk4: input is already grabbed');
  FGrabbedInputControl := AControl;
  FGrabbedInputError := '';
  Gtk4MouseDown := nil;
  Gtk4Grab := TGtk4Widget(AControl.Handle);
  try
    FOldExceptionHandler := Application.OnException;
    Application.OnException := HandlerException;
    Hook(ACallback);
  except
    UngrabInput(FGrabbedInputControl);
    raise;
  end;
end;

class procedure TGtkApp.UngrabInput(AControl: TWinControl);
begin
  if FGrabbedInputControl <> AControl then Exit;

  Unhook;
  FGrabbedInputControl := nil;
  Gtk4Grab := nil;
  SetInputRedirection(nil);
  Application.OnException := FOldExceptionHandler;

  if FGrabbedInputError <> '' then
    raise Exception.Create(FGrabbedInputError);
end;

class function TGtkApp.IsGrabbedInputAborted: Boolean;
begin
  Result := FGrabbedInputError <> '';
end;

class function TGtkApp.IsInputEvent(AEvent: PGdkEvent): Boolean;
begin
  Result := False;
  if AEvent <> nil then
    case gdk_event_get_event_type(AEvent) of
      GDK_MOTION_NOTIFY,
      GDK_BUTTON_RELEASE,
      GDK_BUTTON_PRESS,
      GDK_KEY_PRESS,
      GDK_KEY_RELEASE,
      GDK_SCROLL:
        Result := True;
    end;
end;

class function TGtkApp.IsLooseFocusEvent(AEvent: PGdkEvent): Boolean;
begin
  Result := FLooseFocus;
end;

class procedure TGtkApp.HandlerActive(AWindow: TGtk4Window; AActive: Boolean);
var
  LCallback: TGtkEventCallback;
  LHandled: Boolean;
begin
  if AActive or (FHooks = nil) or (FHooks.Count = 0) then
    Exit;
  LCallback := FHooks.Last;
  if Assigned(LCallback) then
  begin
    FLooseFocus := True;
    try
      LHandled := False;
      LCallback(GDK_FOCUS_CHANGE, nil, LHandled);
    finally
      FLooseFocus := False;
    end;
  end;
end;

class function TGtkApp.HandlerEvent(AWindow: TGtk4Window; AEvent: PGdkEvent): Boolean;
var
  LCallback: TGtkEventCallback;
begin
  Result := False;
  if (FHooks <> nil) and (FHooks.Count > 0) then
  begin
    LCallback := FHooks.Last;
    if Assigned(LCallback) then
      LCallback(gdk_event_get_event_type(AEvent), AEvent, Result);
  end;
end;

class procedure TGtkApp.HandlerException(Sender: TObject; Error: Exception);
begin
  FGrabbedInputError := Error.ToString;
end;

class procedure TGtkApp.HandlerInit;
begin
  if not FHandlerInit then
  begin
    FHandlerInit := True;
    Gtk4AddEventHook(HandlerEvent);
    Gtk4ActiveHook := HandlerActive;
  end;
end;

class procedure TGtkApp.HandlerRemoving(Sender: TComponent);
begin
  if FInputTargetWnd = Sender then
    SetInputRedirection(nil);
end;

class procedure TGtkApp.Hook(ACallback: TGtkEventCallback);
begin
  FHooks.Add(ACallback);
  HandlerInit;
end;

class procedure TGtkApp.Unhook;
begin
  FHooks.Delete(FHooks.Count - 1);
end;

class procedure TGtkApp.Unhook(ACallback: TGtkEventCallback);
begin
  FHooks.Remove(ACallback);
end;

class procedure TGtkApp.ProcessMessages;
begin
  Gtk4WidgetSet.AppProcessMessages;
end;

class procedure TGtkApp.SetInputRedirection(AControl: TWinControl);
begin
  if FInputTargetWnd <> nil then
  begin
    Gtk4KeyTarget := nil;
    FInputTargetWnd.RemoveFreeNotification(FFreeNotifier);
    FInputTargetWnd := nil;
  end;
  if AControl <> nil then
  begin
    FInputTargetWnd := AControl;
    FInputTargetWnd.FreeNotification(FFreeNotifier);
    Gtk4KeyTarget := TGtk4Widget(AControl.Handle);
  end;
  HandlerInit;
end;

{ TACLGtk4Popup }

procedure TACLGtk4Popup.Paint(ACairo: gtk4.Pcairo_t; AWidth, AHeight: Integer);
var
  LPainter: ICairoPainter;
begin
  if Supports(LCLObject, ICairoPainter, LPainter) then
    LPainter.PaintTo(Pointer(ACairo))
  else
    inherited;
end;

{ TACLWSHintWindow }

class function TACLWSHintWindow.CreateHandle(
  const AWinControl: TWinControl; const AParams: TCreateParams): TLCLHandle;
begin
  Result := TLCLHandle(TACLGtk4Popup.Create(AWinControl, AParams));
end;

class procedure TACLWSHintWindow.SetRealPopupParent(
  const AForm, APopupParent: TCustomForm);
begin
end;

{ TACLWSCustomControl }

class function TACLWSCustomControl.GetText(
  const AWinControl: TWinControl; var AText: String): Boolean;
begin
  Result := False;
end;

class procedure TACLWSCustomControl.SetOpacity(
  const AWinControl: TWinControl; AOpacity: Byte);
var
  LHandle: TGtk4Widget;
begin
  LHandle := Gtk4HandleOf(AWinControl);
{$IFDEF ACL_FPC_WINDOWS}
  if (LHandle is TGtk4Window) and not Gtk4TranslucentSurfaces then
    TGtk4Window(LHandle).SetWinAlpha(AOpacity)
  else
{$ENDIF}
  if LHandle is TGtk4Window then
    gtk_widget_set_opacity(TGtk4Window(LHandle).NativeWidget, AOpacity / 255)
  else if LHandle <> nil then
    gtk_widget_set_opacity(LHandle.Widget, AOpacity / 255);
end;

{ TACLWSPopupControl }

class function TACLWSPopupControl.CreateHandle(
  const AWinControl: TWinControl;
  const AParams: TCreateParams): TLCLHandle;
begin
  if (AParams.Style and WS_POPUP) = 0 then
    Exit(inherited);
  Result := TLCLHandle(TACLGtk4Popup.Create(AWinControl, AParams));
end;

{ TACLWSPopupWindow }

class function TACLWSPopupWindow.CreateHandle(
  const AWinControl: TWinControl;
  const AParams: TCreateParams): TLCLHandle;
begin
  if (csDesigning in AWinControl.ComponentState) or ((AParams.Style and WS_CHILD) <> 0) then
    Exit(inherited);
  Result := TLCLHandle(TACLGtk4Popup.Create(AWinControl, AParams));
end;

{ TACLWSForm }

class function TACLWSForm.CreateHandle(
  const AWinControl: TWinControl;
  const AParams: TCreateParams): TLCLHandle;
begin
  if (csDesigning in AWinControl.ComponentState) then
    Exit(inherited);
  if (AParams.Style and WS_CHILD) <> 0 then
    Exit(TACLWSCustomControl.CreateHandle(AWinControl, AParams));
  if (AParams.ExStyle and WS_EX_NOACTIVATE) <> 0 then
    Exit(TLCLHandle(TACLGtk4Popup.Create(AWinControl, AParams)));
  Result := inherited;
end;

class function TACLWSForm.IsTopLevel(AForm: TCustomForm): Boolean;
var
  LHandle: TGtk4Widget;
begin
  LHandle := Gtk4HandleOf(AForm);
  Result := (LHandle is TGtk4Window) and (TGtk4Window(LHandle).Window <> nil);
end;

class procedure TACLWSForm.SetAlphaBlend(
  const ACustomForm: TCustomForm; const AlphaBlend: Boolean; const Alpha: Byte);
begin
  TACLWSCustomControl.SetOpacity(ACustomForm, IfThen(AlphaBlend, Alpha, 255));
end;

class procedure TACLWSForm.SetFormStyle(
  const AForm: TCustomform; const AFormStyle, AOldFormStyle: TFormStyle);
var
  LForm: TACLCustomForm;
begin
  if Safe.Cast(AForm, TACLCustomForm, LForm) then
    TACLStayOnTopHelper.Refresh(LForm)
  else
    inherited;
end;

class procedure TACLWSForm.SetRealPopupParent(const AForm, APopupParent: TCustomForm);
begin
  if IsTopLevel(AForm) then
    inherited SetRealPopupParent(AForm, GetParentForm(APopupParent));
end;

{ TACLWSScrollingControl }

class procedure TACLWSScrollingControl.DispatchNonClientMessage(
  AControl: TWinControl; var AMessage: TMessage);
begin
end;

end.
