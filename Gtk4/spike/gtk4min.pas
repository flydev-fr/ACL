unit gtk4min;

{$mode objfpc}{$H+}
{$packrecords C}

interface

uses
  ctypes;

const
{$IFDEF MSWINDOWS}
  LibGtk = 'libgtk-4-1.dll';
  LibGObject = 'libgobject-2.0-0.dll';
  LibGLib = 'libglib-2.0-0.dll';
  LibGio = 'libgio-2.0-0.dll';
  LibCairo = 'libcairo-2.dll';
{$ELSE}
  LibGtk = 'gtk-4';
  LibGObject = 'gobject-2.0';
  LibGLib = 'glib-2.0';
  LibGio = 'gio-2.0';
  LibCairo = 'cairo';
{$ENDIF}

type
  gboolean = cint;
  gpointer = Pointer;
  gulong = culong;
  guint = cuint;

  PGtkApplication = Pointer;
  PGtkWidget = Pointer;
  PGtkWindow = Pointer;
  PGtkEventController = Pointer;
  Pcairo_t = Pointer;
  Pcairo_pattern_t = Pointer;

  TGtkDrawingAreaDrawFunc = procedure(AArea: PGtkWidget; ACairo: Pcairo_t;
    AWidth, AHeight: cint; AData: gpointer); cdecl;
  TGSourceFunc = function(AData: gpointer): gboolean; cdecl;

function gtk_get_major_version: guint; cdecl; external LibGtk;
function gtk_get_minor_version: guint; cdecl; external LibGtk;
function gtk_get_micro_version: guint; cdecl; external LibGtk;

function gtk_application_new(AId: PAnsiChar; AFlags: cint): PGtkApplication; cdecl; external LibGtk;
function gtk_application_window_new(AApp: PGtkApplication): PGtkWidget; cdecl; external LibGtk;
procedure gtk_window_set_title(AWindow: PGtkWindow; ATitle: PAnsiChar); cdecl; external LibGtk;
procedure gtk_window_set_default_size(AWindow: PGtkWindow; AWidth, AHeight: cint); cdecl; external LibGtk;
procedure gtk_window_set_child(AWindow: PGtkWindow; AChild: PGtkWidget); cdecl; external LibGtk;
procedure gtk_window_present(AWindow: PGtkWindow); cdecl; external LibGtk;

function gtk_drawing_area_new: PGtkWidget; cdecl; external LibGtk;
procedure gtk_drawing_area_set_draw_func(AArea: PGtkWidget; AFunc: TGtkDrawingAreaDrawFunc;
  AData: gpointer; ADestroy: Pointer); cdecl; external LibGtk;

procedure gtk_widget_queue_draw(AWidget: PGtkWidget); cdecl; external LibGtk;
procedure gtk_widget_add_controller(AWidget: PGtkWidget; AController: PGtkEventController); cdecl; external LibGtk;
procedure gtk_widget_set_focusable(AWidget: PGtkWidget; AValue: gboolean); cdecl; external LibGtk;
function gtk_widget_grab_focus(AWidget: PGtkWidget): gboolean; cdecl; external LibGtk;
function gtk_widget_get_scale_factor(AWidget: PGtkWidget): cint; cdecl; external LibGtk;

function gtk_event_controller_motion_new: PGtkEventController; cdecl; external LibGtk;
function gtk_event_controller_key_new: PGtkEventController; cdecl; external LibGtk;
function gtk_gesture_click_new: PGtkEventController; cdecl; external LibGtk;

function g_application_run(AApp: PGtkApplication; AArgc: cint; AArgv: PPAnsiChar): cint; cdecl; external LibGio;
function g_signal_connect_data(AInstance: gpointer; ASignal: PAnsiChar; AHandler: Pointer;
  AData: gpointer; ADestroy: Pointer; AFlags: cint): gulong; cdecl; external LibGObject;
procedure g_object_unref(AObject: gpointer); cdecl; external LibGObject;
function g_timeout_add(AInterval: guint; AFunc: TGSourceFunc; AData: gpointer): guint; cdecl; external LibGLib;

procedure cairo_set_source_rgb(ACairo: Pcairo_t; R, G, B: cdouble); cdecl; external LibCairo;
procedure cairo_set_source_rgba(ACairo: Pcairo_t; R, G, B, A: cdouble); cdecl; external LibCairo;
procedure cairo_set_source(ACairo: Pcairo_t; APattern: Pcairo_pattern_t); cdecl; external LibCairo;
procedure cairo_paint(ACairo: Pcairo_t); cdecl; external LibCairo;
procedure cairo_fill(ACairo: Pcairo_t); cdecl; external LibCairo;
procedure cairo_stroke(ACairo: Pcairo_t); cdecl; external LibCairo;
procedure cairo_new_path(ACairo: Pcairo_t); cdecl; external LibCairo;
procedure cairo_close_path(ACairo: Pcairo_t); cdecl; external LibCairo;
procedure cairo_set_line_width(ACairo: Pcairo_t; AWidth: cdouble); cdecl; external LibCairo;
procedure cairo_rectangle(ACairo: Pcairo_t; X, Y, W, H: cdouble); cdecl; external LibCairo;
procedure cairo_arc(ACairo: Pcairo_t; XC, YC, ARadius, AAngle1, AAngle2: cdouble); cdecl; external LibCairo;
procedure cairo_move_to(ACairo: Pcairo_t; X, Y: cdouble); cdecl; external LibCairo;
procedure cairo_curve_to(ACairo: Pcairo_t; X1, Y1, X2, Y2, X3, Y3: cdouble); cdecl; external LibCairo;
procedure cairo_select_font_face(ACairo: Pcairo_t; AFamily: PAnsiChar; ASlant, AWeight: cint); cdecl; external LibCairo;
procedure cairo_set_font_size(ACairo: Pcairo_t; ASize: cdouble); cdecl; external LibCairo;
procedure cairo_show_text(ACairo: Pcairo_t; AText: PAnsiChar); cdecl; external LibCairo;
function cairo_pattern_create_linear(X0, Y0, X1, Y1: cdouble): Pcairo_pattern_t; cdecl; external LibCairo;
procedure cairo_pattern_add_color_stop_rgb(APattern: Pcairo_pattern_t; AOffset, R, G, B: cdouble); cdecl; external LibCairo;
procedure cairo_pattern_destroy(APattern: Pcairo_pattern_t); cdecl; external LibCairo;

function g_signal_connect(AInstance: gpointer; ASignal: PAnsiChar; AHandler: Pointer; AData: gpointer): gulong;

implementation

function g_signal_connect(AInstance: gpointer; ASignal: PAnsiChar; AHandler: Pointer; AData: gpointer): gulong;
begin
  Result := g_signal_connect_data(AInstance, ASignal, AHandler, AData, nil, 0);
end;

end.
