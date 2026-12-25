program hello;

{$mode delphi}{$H+}

uses
  SysUtils, Math, gtk4;

var
  FArea: PGtkWidget;
  FClicks: Integer;
  FKey: Cardinal;
  FPointerX, FPointerY: Double;
  FTicks: Integer;

procedure Node(ACairo: Pcairo_t; X, Y, W, H: Double; R, G, B: Double; const ATitle: AnsiString);
begin
  cairo_set_source_rgb(ACairo, 0.13, 0.14, 0.17);
  cairo_rectangle(ACairo, X, Y, W, H);
  cairo_fill(ACairo);
  cairo_set_source_rgb(ACairo, R, G, B);
  cairo_rectangle(ACairo, X, Y, W, 6);
  cairo_fill(ACairo);
  cairo_set_source_rgb(ACairo, 0.92, 0.93, 0.95);
  cairo_set_font_size(ACairo, 14);
  cairo_move_to(ACairo, X + 12, Y + 30);
  cairo_show_text(ACairo, PAnsiChar(ATitle));
end;

procedure Draw(AArea: PGtkDrawingArea; ACairo: Pcairo_t; AWidth, AHeight: Integer; AData: gpointer); cdecl;
var
  LPattern: Pcairo_pattern_t;
  LText: AnsiString;
  LPhase: Double;
begin
  cairo_set_source_rgb(ACairo, 0.07, 0.08, 0.10);
  cairo_paint(ACairo);
  cairo_select_font_face(ACairo, 'Segoe UI', CAIRO_FONT_SLANT_NORMAL, CAIRO_FONT_WEIGHT_NORMAL);

  Node(ACairo, 60, 120, 180, 80, 0.95, 0.65, 0.20, 'Trigger');
  Node(ACairo, 380, 220, 180, 80, 0.30, 0.60, 0.95, 'Agent');

  LPattern := cairo_pattern_create_linear(240, 160, 380, 260);
  cairo_pattern_add_color_stop_rgb(LPattern, 0, 0.95, 0.65, 0.20);
  cairo_pattern_add_color_stop_rgb(LPattern, 1, 0.30, 0.60, 0.95);
  cairo_set_source(ACairo, LPattern);
  cairo_set_line_width(ACairo, 3);
  cairo_move_to(ACairo, 240, 160);
  cairo_curve_to(ACairo, 310, 160, 310, 260, 380, 260);
  cairo_stroke(ACairo);
  cairo_pattern_destroy(LPattern);

  LPhase := (FTicks mod 60) / 60;
  cairo_set_source_rgb(ACairo, 1, 1, 1);
  cairo_arc(ACairo, 240 + 140 * LPhase, 160 + 100 * (3 * LPhase * LPhase - 2 * LPhase * LPhase * LPhase), 5, 0, 2 * Pi);
  cairo_fill(ACairo);

  cairo_set_source_rgba(ACairo, 1, 0.3, 0.3, 0.8);
  cairo_arc(ACairo, FPointerX, FPointerY, 8, 0, 2 * Pi);
  cairo_stroke(ACairo);

  cairo_set_source_rgb(ACairo, 0.80, 0.82, 0.86);
  cairo_set_font_size(ACairo, 15);
  LText := Format('GTK %d.%d.%d  FPC %s  %s  area %dx%d  scale %d',
    [gtk_get_major_version, gtk_get_minor_version, gtk_get_micro_version,
     {$I %FPCVERSION%}, {$I %FPCTARGETOS%}, AWidth, AHeight, gtk_widget_get_scale_factor(PGtkWidget(AArea))]);
  cairo_move_to(ACairo, 20, 30);
  cairo_show_text(ACairo, PAnsiChar(LText));
  LText := Format('clicks %d   last key %d   pointer %.0f,%.0f   ticks %d',
    [FClicks, FKey, FPointerX, FPointerY, FTicks]);
  cairo_move_to(ACairo, 20, 56);
  cairo_show_text(ACairo, PAnsiChar(LText));
end;

procedure OnMotion(AController: PGtkEventController; X, Y: Double; AData: gpointer); cdecl;
begin
  FPointerX := X;
  FPointerY := Y;
  gtk_widget_queue_draw(FArea);
end;

procedure OnPressed(AGesture: PGtkGesture; ACount: Integer; X, Y: Double; AData: gpointer); cdecl;
begin
  Inc(FClicks);
  FPointerX := X;
  FPointerY := Y;
  WriteLn('pressed ', X:0:0, ',', Y:0:0);
  gtk_widget_grab_focus(FArea);
  gtk_widget_queue_draw(FArea);
end;

function OnKey(AController: PGtkEventController; AKeyVal, AKeyCode: guint; AState: Integer; AData: gpointer): gboolean; cdecl;
begin
  FKey := AKeyVal;
  WriteLn('key ', AKeyVal);
  gtk_widget_queue_draw(FArea);
  Result := 1;
end;

function OnTick(AData: gpointer): gboolean; cdecl;
begin
  Inc(FTicks);
  gtk_widget_queue_draw(FArea);
  Result := 1;
end;

procedure OnActivate(AApp: PGtkApplication; AData: gpointer); cdecl;
var
  LWindow: PGtkWidget;
  LController: PGtkEventController;
  LSignal: gulong;
begin
  LWindow := gtk_application_window_new(AApp);
  gtk_window_set_title(PGtkWindow(LWindow), 'ACL Gtk4 spike (generated bindings)');
  gtk_window_set_default_size(PGtkWindow(LWindow), 640, 400);

  FArea := gtk_drawing_area_new;
  gtk_drawing_area_set_draw_func(PGtkDrawingArea(FArea), Draw, nil, nil);
  gtk_widget_set_focusable(FArea, 1);
  gtk_window_set_child(PGtkWindow(LWindow), FArea);

  LController := gtk_event_controller_motion_new;
  g_signal_connect_data(LController, 'motion', GCallback(@OnMotion), nil, nil, GConnectFlags(0));
  gtk_widget_add_controller(FArea, LController);

  LController := PGtkEventController(gtk_gesture_click_new);
  g_signal_connect_data(LController, 'pressed', GCallback(@OnPressed), nil, nil, GConnectFlags(0));
  gtk_widget_add_controller(FArea, LController);

  LController := gtk_event_controller_key_new;
  g_signal_connect_data(LController, 'key-pressed', GCallback(@OnKey), nil, nil, GConnectFlags(0));
  gtk_widget_add_controller(FArea, LController);

  g_timeout_add(33, OnTick, nil);
  gtk_window_present(PGtkWindow(LWindow));
  gtk_widget_grab_focus(FArea);
  WriteLn('activated');
end;

var
  LApp: PGtkApplication;
begin
  SetExceptionMask([exInvalidOp, exDenormalized, exZeroDivide, exOverflow, exUnderflow, exPrecision]);
  LApp := gtk_application_new('fr.flydev.acl.gtk4spike', G_APPLICATION_DEFAULT_FLAGS);
  g_signal_connect_data(LApp, 'activate', GCallback(@OnActivate), nil, nil, GConnectFlags(0));
  ExitCode := g_application_run(PGApplication(LApp), 0, nil);
  g_object_unref(LApp);
end.
