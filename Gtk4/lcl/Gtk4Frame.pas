unit Gtk4Frame;

{$mode objfpc}{$H+}

interface

uses
  SysUtils, dynlibs, gtk4, Gtk4Platform;

type
  TGtk4FrameMode = (gfmNative, gfmHeaderBar, gfmCustom);
  TGtk4FrameLook = (gflSystem, gflGtk);
  TGtk4FramePlace = (gfpStart, gfpTitle, gfpEnd);

const
  Gtk4FrameBorderSystem = -1;
  Gtk4FrameBorderWindow = -2;

var
  Gtk4FrameBorderColor: LongInt = Gtk4FrameBorderSystem;
  Gtk4FrameLook: TGtk4FrameLook = gflSystem;
  Gtk4FrameMode: TGtk4FrameMode = gfmNative;
  Gtk4FrameRadius: Integer = 15;
  Gtk4FrameUseAdwaita: Boolean = True;

function Gtk4FrameAdwaita: Boolean;
function Gtk4FrameBar(AWindow: PGtkWindow): PGtkWidget;
function Gtk4FrameCurrent: TGtk4FrameMode;
function Gtk4FrameExtraHeight(AWindow: PGtkWindow): Integer;
procedure Gtk4FrameInstall(AWindow: PGtkWindow; AContent: PGtkWidget);
function Gtk4FrameOf(AWindow: PGtkWindow): TGtk4FrameMode;
function Gtk4FramePack(AWindow: PGtkWindow; AWidget: PGtkWidget; APlace: TGtk4FramePlace): Boolean;
procedure Gtk4FrameUnpack(AWidget: PGtkWidget);
procedure Gtk4FrameSetCss(const ACss: AnsiString);
procedure Gtk4FrameSetBorderColor(AWindow: PGtkWindow; AColor: LongInt);
procedure Gtk4FrameSetDark(ADark: Boolean);
function Gtk4FrameSystem: Boolean;

implementation

const
  ModeKey = 'lcl-frame-mode';
  BarKey = 'lcl-frame-bar';
  AdwLibrary = {$IFDEF MSWINDOWS}'libadwaita-1-0.dll'{$ELSE}'libadwaita-1.so.0'{$ENDIF};
  AdwForceLight = 1;
  AdwForceDark = 4;

type
  TAdwInit = procedure; cdecl;
  TAdwStyleManagerGetDefault = function: Pointer; cdecl;
  TAdwStyleManagerSetColorScheme = procedure(AManager: Pointer; AScheme: Integer); cdecl;

var
  FAdw: TLibHandle;
  FAdwSetColorScheme: TAdwStyleManagerSetColorScheme;
  FAdwStyleManager: Pointer;
  FCss: PGtkCssProvider;
  FDark: Boolean;
  FDarkSet: Boolean;
  FEnvDone: Boolean;
  FInitDone: Boolean;
  FUserCss: PGtkCssProvider;

function DefaultCss: AnsiString;
var
  LRadius: AnsiString;
begin
  LRadius := IntToStr(Gtk4FrameRadius) + 'px';
  Result :=
    'window.lcl-frame.csd { border-radius: ' + LRadius + '; background: none; margin: 0; ' +
    'outline: 1px solid alpha(white, 0.07); outline-offset: -1px; ' +
    'box-shadow: 0 0 14px 5px alpha(black, 0.15), 0 0 5px 2px alpha(black, 0.10), 0 0 0 1px alpha(black, 0.05); }' +
    'window.lcl-frame.csd:backdrop { transition: box-shadow 200ms ease-out; ' +
    'box-shadow: 0 0 14px 5px transparent, 0 0 10px 5px alpha(black, 0.08), 0 0 0 1px alpha(black, 0.05); }' +
    'window.lcl-frame.csd .lcl-frame-content { border-radius: ' + LRadius + '; }' +
    'window.lcl-frame.lcl-frame-bar.csd .lcl-frame-content { border-radius: 0 0 ' + LRadius + ' ' + LRadius + '; }' +
    'window.lcl-frame.lcl-frame-bar.csd headerbar { border-radius: ' + LRadius + ' ' + LRadius + ' 0 0; }' +
    'window.lcl-frame.lcl-frame-bar headerbar { min-height: 38px; }' +
    'window.lcl-frame.csd.maximized, window.lcl-frame.csd.fullscreen, window.lcl-frame.csd.tiled { ' +
    'border-radius: 0; box-shadow: none; outline: none; }' +
    'window.lcl-frame.csd.maximized .lcl-frame-content, window.lcl-frame.csd.fullscreen .lcl-frame-content, ' +
    'window.lcl-frame.csd.tiled .lcl-frame-content, window.lcl-frame.csd.maximized headerbar, ' +
    'window.lcl-frame.csd.fullscreen headerbar, window.lcl-frame.csd.tiled headerbar { border-radius: 0; }';
end;

procedure ApplyDark;
var
  LItem: PGList;
  LList: PGList;
begin
  if FAdwStyleManager <> nil then
  begin
    if FDark then
      FAdwSetColorScheme(FAdwStyleManager, AdwForceDark)
    else
      FAdwSetColorScheme(FAdwStyleManager, AdwForceLight);
  end
  else
    g_object_set(gtk_settings_get_default, 'gtk-application-prefer-dark-theme', Integer(Ord(FDark)), nil);
  LList := gtk_window_list_toplevels;
  LItem := LList;
  while LItem <> nil do
  begin
    if g_object_get_data(PGObject(LItem^.data), ModeKey) <> nil then
    begin
      if FDark then
        gtk_widget_add_css_class(PGtkWidget(LItem^.data), 'lcl-dark')
      else
        gtk_widget_remove_css_class(PGtkWidget(LItem^.data), 'lcl-dark');
    end;
    LItem := LItem^.next;
  end;
  g_list_free(LList);
end;

function Gtk4FrameCurrent: TGtk4FrameMode;
var
  LEnv: AnsiString;
begin
  if not FEnvDone then
  begin
    FEnvDone := True;
    LEnv := LowerCase(GetEnvironmentVariable('LCLGTK4_FRAME'));
    if LEnv = 'native' then
      Gtk4FrameMode := gfmNative
    else if LEnv = 'headerbar' then
      Gtk4FrameMode := gfmHeaderBar
    else if LEnv = 'custom' then
      Gtk4FrameMode := gfmCustom
    else if LEnv = 'custom-gtk' then
    begin
      Gtk4FrameMode := gfmCustom;
      Gtk4FrameLook := gflGtk;
    end
    else if LEnv = 'headerbar-gtk' then
    begin
      Gtk4FrameMode := gfmHeaderBar;
      Gtk4FrameLook := gflGtk;
    end;
    LEnv := LowerCase(GetEnvironmentVariable('LCLGTK4_FRAME_LOOK'));
    if LEnv = 'gtk' then
      Gtk4FrameLook := gflGtk
    else if LEnv = 'system' then
      Gtk4FrameLook := gflSystem;
    LEnv := LowerCase(GetEnvironmentVariable('LCLGTK4_FRAME_BORDER'));
    if LEnv = 'system' then
      Gtk4FrameBorderColor := Gtk4FrameBorderSystem
    else if LEnv = 'window' then
      Gtk4FrameBorderColor := Gtk4FrameBorderWindow
    else if Length(LEnv) = 6 then
      Gtk4FrameBorderColor := StrToIntDef('$' + Copy(LEnv, 5, 2) + Copy(LEnv, 3, 2) + Copy(LEnv, 1, 2), Gtk4FrameBorderSystem);
  end;
  Result := Gtk4FrameMode;
end;

procedure EnsureInit;
var
  LInit: TAdwInit;
  LGetDefault: TAdwStyleManagerGetDefault;
begin
  if FInitDone then
    Exit;
  if Gtk4FrameCurrent = gfmNative then
    Exit;
  FInitDone := True;
  if Gtk4FrameUseAdwaita and (GetEnvironmentVariable('LCLGTK4_ADWAITA') <> '0') then
  begin
    FAdw := LoadLibrary(AdwLibrary);
    if FAdw <> NilHandle then
    begin
      Pointer(LInit) := GetProcedureAddress(FAdw, 'adw_init');
      Pointer(LGetDefault) := GetProcedureAddress(FAdw, 'adw_style_manager_get_default');
      Pointer(FAdwSetColorScheme) := GetProcedureAddress(FAdw, 'adw_style_manager_set_color_scheme');
      if Assigned(LInit) and Assigned(LGetDefault) and Assigned(FAdwSetColorScheme) then
      begin
        LInit();
        FAdwStyleManager := LGetDefault();
      end;
    end;
  end;
  FCss := gtk_css_provider_new;
  gtk_css_provider_load_from_data(FCss, PAnsiChar(DefaultCss), -1);
  gtk_style_context_add_provider_for_display(gdk_display_get_default, PGtkStyleProvider(FCss), 600);
  if FDarkSet then
    ApplyDark;
end;

function Gtk4FrameSystem: Boolean;
begin
  Result := {$IFDEF MSWINDOWS}(Gtk4FrameCurrent <> gfmNative) and (Gtk4FrameLook = gflSystem){$ELSE}False{$ENDIF};
end;

function Gtk4FrameAdwaita: Boolean;
begin
  Result := FAdwStyleManager <> nil;
end;

function Gtk4FrameOf(AWindow: PGtkWindow): TGtk4FrameMode;
var
  LData: PtrUInt;
begin
  Result := gfmNative;
  if AWindow = nil then
    Exit;
  LData := PtrUInt(g_object_get_data(PGObject(AWindow), ModeKey));
  if LData > 0 then
    Result := TGtk4FrameMode(LData - 1);
end;

function Gtk4FrameExtraHeight(AWindow: PGtkWindow): Integer;
var
  LBar: PGtkWidget;
  LMinimum: Integer;
begin
  Result := 0;
  LBar := Gtk4FrameBar(AWindow);
  if (LBar = nil) or (gtk_widget_get_visible(LBar) = 0) then
    Exit;
  LMinimum := 0;
  gtk_widget_measure(LBar, GTK_ORIENTATION_VERTICAL, -1, @LMinimum, @Result, nil, nil);
end;

function Gtk4FrameBar(AWindow: PGtkWindow): PGtkWidget;
begin
  if AWindow = nil then
    Result := nil
  else
    Result := PGtkWidget(g_object_get_data(PGObject(AWindow), BarKey));
end;

function Gtk4FramePack(AWindow: PGtkWindow; AWidget: PGtkWidget; APlace: TGtk4FramePlace): Boolean;
var
  LBar: PGtkWidget;
begin
  LBar := Gtk4FrameBar(AWindow);
  Result := (LBar <> nil) and (AWidget <> nil);
  if not Result then
    Exit;
  g_object_ref(AWidget);
  if gtk_widget_get_parent(AWidget) <> nil then
    gtk_widget_unparent(AWidget);
  case APlace of
    gfpStart: gtk_header_bar_pack_start(PGtkHeaderBar(LBar), AWidget);
    gfpEnd: gtk_header_bar_pack_end(PGtkHeaderBar(LBar), AWidget);
  else
    gtk_header_bar_set_title_widget(PGtkHeaderBar(LBar), AWidget);
  end;
  g_object_unref(AWidget);
end;

procedure Gtk4FrameUnpack(AWidget: PGtkWidget);
var
  LBar: PGtkWidget;
begin
  if AWidget = nil then
    Exit;
  LBar := gtk_widget_get_ancestor(AWidget, gtk_header_bar_get_type);
  if LBar = nil then
    Exit;
  if gtk_header_bar_get_title_widget(PGtkHeaderBar(LBar)) = AWidget then
    gtk_header_bar_set_title_widget(PGtkHeaderBar(LBar), nil)
  else
    gtk_header_bar_remove(PGtkHeaderBar(LBar), AWidget);
end;

procedure Gtk4FrameInstall(AWindow: PGtkWindow; AContent: PGtkWidget);
var
  LBar: PGtkWidget;
  LBox: PGtkWidget;
begin
  EnsureInit;
  if Gtk4FrameMode = gfmNative then
    Exit;
  g_object_set_data(PGObject(AWindow), ModeKey, Pointer(PtrUInt(Ord(Gtk4FrameMode) + 1)));
  if Gtk4FrameMode = gfmHeaderBar then
  begin
    LBar := gtk_header_bar_new;
    gtk_header_bar_set_decoration_layout(PGtkHeaderBar(LBar), 'icon:minimize,maximize,close');
    gtk_widget_add_css_class(PGtkWidget(AWindow), 'lcl-frame-bar');
    g_object_set_data(PGObject(AWindow), BarKey, LBar);
  end
  else
    LBar := nil;
  if Gtk4FrameSystem then
  begin
    gtk_window_set_decorated(AWindow, 0);
    if LBar <> nil then
    begin
      gtk_widget_add_css_class(PGtkWidget(AWindow), 'lcl-frame');
      LBox := gtk_box_new(GTK_ORIENTATION_VERTICAL, 0);
      g_object_ref(AContent);
      gtk_window_set_child(AWindow, LBox);
      gtk_box_append(PGtkBox(LBox), LBar);
      gtk_widget_set_vexpand(AContent, 1);
      gtk_box_append(PGtkBox(LBox), AContent);
      g_object_unref(AContent);
    end;
    Exit;
  end;
  gtk_widget_add_css_class(PGtkWidget(AWindow), 'lcl-frame');
  gtk_widget_add_css_class(AContent, 'lcl-frame-content');
  gtk_widget_set_overflow(AContent, GTK_OVERFLOW_HIDDEN);
  if LBar = nil then
  begin
    LBar := gtk_box_new(GTK_ORIENTATION_HORIZONTAL, 0);
    gtk_widget_set_visible(LBar, 0);
  end;
  gtk_window_set_titlebar(AWindow, LBar);
  if FDark then
    gtk_widget_add_css_class(PGtkWidget(AWindow), 'lcl-dark');
end;

procedure Gtk4FrameSetCss(const ACss: AnsiString);
begin
  if FUserCss = nil then
  begin
    FUserCss := gtk_css_provider_new;
    gtk_style_context_add_provider_for_display(gdk_display_get_default, PGtkStyleProvider(FUserCss), 700);
  end;
  gtk_css_provider_load_from_data(FUserCss, PAnsiChar(ACss), -1);
end;

procedure Gtk4FrameSetBorderColor(AWindow: PGtkWindow; AColor: LongInt);
{$IFDEF MSWINDOWS}
const
  ColorKey = 'lclgtk4-frame-border';
var
  LColor: LongInt;
  LSurface: PGdkSurface;
{$ENDIF}
begin
  {$IFDEF MSWINDOWS}
  if Gtk4FrameBorderColor = Gtk4FrameBorderWindow then
    LColor := AColor and $FFFFFF
  else if Gtk4FrameBorderColor = Gtk4FrameBorderSystem then
    LColor := -1
  else
    LColor := Gtk4FrameBorderColor and $FFFFFF;
  if (AWindow = nil) or (gtk_widget_get_realized(PGtkWidget(AWindow)) = 0) or
    (PtrUInt(g_object_get_data(PGObject(AWindow), ColorKey)) = PtrUInt(Cardinal(LColor)) + 1) then
    Exit;
  LSurface := gtk_native_get_surface(PGtkNative(AWindow));
  if LSurface = nil then
    Exit;
  g_object_set_data(PGObject(AWindow), ColorKey, Pointer(PtrUInt(Cardinal(LColor)) + 1));
  Gtk4WinSetBorderColor(Gtk4WinSurfaceHandle(LSurface), LColor);
  {$ENDIF}
end;

procedure Gtk4FrameSetDark(ADark: Boolean);
begin
  if FDarkSet and (FDark = ADark) then
    Exit;
  FDark := ADark;
  FDarkSet := True;
  {$IFDEF MSWINDOWS}Gtk4WinSetDark(ADark);{$ENDIF}
  if FInitDone then
    ApplyDark;
end;

end.
