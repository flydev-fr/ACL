unit Gtk4GLArea;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, dynlibs, Controls, gtk4, Gtk4Proc, Gtk4Widgets;

const
  GL_TRIANGLES = $0004;
  GL_COLOR_BUFFER_BIT = $4000;
  GL_BLEND = $0BE2;
  GL_DEPTH_TEST = $0B71;
  GL_VENDOR = $1F00;
  GL_RENDERER = $1F01;
  GL_VERSION = $1F02;
  GL_FRAGMENT_SHADER = $8B30;
  GL_VERTEX_SHADER = $8B31;
  GL_COMPILE_STATUS = $8B81;
  GL_LINK_STATUS = $8B82;
  GL_INFO_LOG_LENGTH = $8B84;

type
  GLenum = Cardinal;
  GLuint = Cardinal;
  GLint = LongInt;
  GLsizei = LongInt;
  GLfloat = Single;
  GLbitfield = Cardinal;
  PGLuint = ^GLuint;
  PGLint = ^GLint;
  PGLsizei = ^GLsizei;

  TGLAttachShader = procedure(AProgram, AShader: GLuint); cdecl;
  TGLBindVertexArray = procedure(AArray: GLuint); cdecl;
  TGLClear = procedure(AMask: GLbitfield); cdecl;
  TGLClearColor = procedure(ARed, AGreen, ABlue, AAlpha: GLfloat); cdecl;
  TGLCompileShader = procedure(AShader: GLuint); cdecl;
  TGLCreateProgram = function: GLuint; cdecl;
  TGLCreateShader = function(AType: GLenum): GLuint; cdecl;
  TGLDeleteProgram = procedure(AProgram: GLuint); cdecl;
  TGLDeleteShader = procedure(AShader: GLuint); cdecl;
  TGLDeleteVertexArrays = procedure(ACount: GLsizei; AArrays: PGLuint); cdecl;
  TGLDisable = procedure(ACap: GLenum); cdecl;
  TGLDrawArrays = procedure(AMode: GLenum; AFirst: GLint; ACount: GLsizei); cdecl;
  TGLGenVertexArrays = procedure(ACount: GLsizei; AArrays: PGLuint); cdecl;
  TGLGetProgramInfoLog = procedure(AProgram: GLuint; ASize: GLsizei; ALength: PGLsizei; ALog: PAnsiChar); cdecl;
  TGLGetProgramiv = procedure(AProgram: GLuint; AName: GLenum; AParams: PGLint); cdecl;
  TGLGetShaderInfoLog = procedure(AShader: GLuint; ASize: GLsizei; ALength: PGLsizei; ALog: PAnsiChar); cdecl;
  TGLGetShaderiv = procedure(AShader: GLuint; AName: GLenum; AParams: PGLint); cdecl;
  TGLGetString = function(AName: GLenum): PAnsiChar; cdecl;
  TGLGetUniformLocation = function(AProgram: GLuint; AName: PAnsiChar): GLint; cdecl;
  TGLLinkProgram = procedure(AProgram: GLuint); cdecl;
  TGLShaderSource = procedure(AShader: GLuint; ACount: GLsizei; AStrings: PPAnsiChar; ALengths: PGLint); cdecl;
  TGLUniform1f = procedure(ALocation: GLint; AX: GLfloat); cdecl;
  TGLUniform2f = procedure(ALocation: GLint; AX, AY: GLfloat); cdecl;
  TGLUniform4f = procedure(ALocation: GLint; AX, AY, AZ, AW: GLfloat); cdecl;
  TGLUseProgram = procedure(AProgram: GLuint); cdecl;
  TGLViewport = procedure(AX, AY: GLint; AWidth, AHeight: GLsizei); cdecl;

  TGtk4GL = record
    AttachShader: ^TGLAttachShader;
    BindVertexArray: ^TGLBindVertexArray;
    Clear: ^TGLClear;
    ClearColor: ^TGLClearColor;
    CompileShader: ^TGLCompileShader;
    CreateProgram: ^TGLCreateProgram;
    CreateShader: ^TGLCreateShader;
    DeleteProgram: ^TGLDeleteProgram;
    DeleteShader: ^TGLDeleteShader;
    DeleteVertexArrays: ^TGLDeleteVertexArrays;
    Disable: ^TGLDisable;
    DrawArrays: ^TGLDrawArrays;
    GenVertexArrays: ^TGLGenVertexArrays;
    GetProgramInfoLog: ^TGLGetProgramInfoLog;
    GetProgramiv: ^TGLGetProgramiv;
    GetShaderInfoLog: ^TGLGetShaderInfoLog;
    GetShaderiv: ^TGLGetShaderiv;
    GetString: ^TGLGetString;
    GetUniformLocation: ^TGLGetUniformLocation;
    LinkProgram: ^TGLLinkProgram;
    ShaderSource: ^TGLShaderSource;
    Uniform1f: ^TGLUniform1f;
    Uniform2f: ^TGLUniform2f;
    Uniform4f: ^TGLUniform4f;
    UseProgram: ^TGLUseProgram;
    Viewport: ^TGLViewport;
  end;

  TGtk4GLArea = class;
  TGtk4GLRenderEvent = procedure(ASender: TGtk4GLArea; AWidth, AHeight: Integer) of object;
  TGtk4GLFrameEvent = procedure(ASender: TGtk4GLArea; ATime: Int64) of object;
  TGtk4GLEvent = procedure(ASender: TGtk4GLArea) of object;

  TGtk4GLArea = class
  private
    FAnimated: Boolean;
    FArea: PGtkGLArea;
    FError: string;
    FES: Boolean;
    FFailed: Boolean;
    FFailIdle: guint;
    FFrameInterval: Int64;
    FHost: TGtk4Widget;
    FLastFrame: Int64;
    FOnFailed: TGtk4GLEvent;
    FOnFrame: TGtk4GLFrameEvent;
    FOnRealize: TGtk4GLEvent;
    FOnRender: TGtk4GLRenderEvent;
    FOnUnrealize: TGtk4GLEvent;
    FReady: Boolean;
    FRenderer: string;
    FScale: Single;
    FTick: guint;
    FVersion: string;
    procedure Fail(const AError: string);
    procedure Realized;
    procedure SetScale(AValue: Single);
    procedure Unrealized;
    procedure UpdateTick;
  public
    constructor Create(AControl: TWinControl; AScale: Single = 1);
    destructor Destroy; override;
    procedure MakeCurrent;
    procedure QueueRender;
    procedure SetAnimated(AValue: Boolean; AMaxFps: Integer = 60);
    property Error: string read FError;
    property ES: Boolean read FES;
    property Failed: Boolean read FFailed;
    property Ready: Boolean read FReady;
    property Renderer: string read FRenderer;
    property Scale: Single read FScale write SetScale;
    property Version: string read FVersion;
    property OnFailed: TGtk4GLEvent read FOnFailed write FOnFailed;
    property OnFrame: TGtk4GLFrameEvent read FOnFrame write FOnFrame;
    property OnRealize: TGtk4GLEvent read FOnRealize write FOnRealize;
    property OnRender: TGtk4GLRenderEvent read FOnRender write FOnRender;
    property OnUnrealize: TGtk4GLEvent read FOnUnrealize write FOnUnrealize;
  end;

var
  GL: TGtk4GL;
  Gtk4GLDisabled: Boolean = False;

function Gtk4GLLoad: Boolean;

implementation

const
  EpoxyLibrary = {$IFDEF MSWINDOWS}'libepoxy-0.dll'{$ELSE}'libepoxy.so.0'{$ENDIF};
  EpoxyNames: array[0..25] of PAnsiChar = ('epoxy_glAttachShader', 'epoxy_glBindVertexArray', 'epoxy_glClear',
    'epoxy_glClearColor', 'epoxy_glCompileShader', 'epoxy_glCreateProgram', 'epoxy_glCreateShader',
    'epoxy_glDeleteProgram', 'epoxy_glDeleteShader', 'epoxy_glDeleteVertexArrays', 'epoxy_glDisable',
    'epoxy_glDrawArrays', 'epoxy_glGenVertexArrays', 'epoxy_glGetProgramInfoLog', 'epoxy_glGetProgramiv',
    'epoxy_glGetShaderInfoLog', 'epoxy_glGetShaderiv', 'epoxy_glGetString', 'epoxy_glGetUniformLocation',
    'epoxy_glLinkProgram', 'epoxy_glShaderSource', 'epoxy_glUniform1f', 'epoxy_glUniform2f', 'epoxy_glUniform4f',
    'epoxy_glUseProgram', 'epoxy_glViewport');

var
  FEpoxy: TLibHandle;
  FLoaded: Boolean;
  FLoadTried: Boolean;

function Gtk4GLLoad: Boolean;
var
  I: Integer;
  LEntries: PPointer;
begin
  if not FLoadTried then
  begin
    FLoadTried := True;
    FEpoxy := LoadLibrary(EpoxyLibrary);
    if FEpoxy <> NilHandle then
    begin
      FLoaded := True;
      LEntries := @GL;
      for I := 0 to High(EpoxyNames) do
      begin
        LEntries[I] := GetProcedureAddress(FEpoxy, EpoxyNames[I]);
        if LEntries[I] = nil then
          FLoaded := False;
      end;
    end;
  end;
  Result := FLoaded;
end;

procedure AreaRealize(AArea: PGtkGLArea; AData: gpointer); cdecl;
begin
  try
    TGtk4GLArea(AData).Realized;
  except
    Gtk4HandleException;
  end;
end;

procedure AreaUnrealize(AArea: PGtkGLArea; AData: gpointer); cdecl;
begin
  try
    TGtk4GLArea(AData).Unrealized;
  except
    Gtk4HandleException;
  end;
end;

function AreaRender(AArea: PGtkGLArea; AContext: PGdkGLContext; AData: gpointer): gboolean; cdecl;
var
  LArea: TGtk4GLArea;
  LScale: Integer;
begin
  Result := 1;
  LArea := TGtk4GLArea(AData);
  if not LArea.FReady or not Assigned(LArea.FOnRender) then
    Exit;
  try
    LScale := gtk_widget_get_scale_factor(PGtkWidget(AArea));
    LArea.FOnRender(LArea, gtk_widget_get_width(PGtkWidget(AArea)) * LScale,
      gtk_widget_get_height(PGtkWidget(AArea)) * LScale);
  except
    Gtk4HandleException;
  end;
end;

procedure AreaMapChanged(AArea: PGtkGLArea; AData: gpointer); cdecl;
begin
  TGtk4GLArea(AData).UpdateTick;
end;

function AreaTick(AWidget: PGtkWidget; AClock: PGdkFrameClock; AData: gpointer): gboolean; cdecl;
var
  LArea: TGtk4GLArea;
  LNative: PGtkNative;
  LSurface: PGdkSurface;
  LTime: Int64;
begin
  Result := 1;
  LArea := TGtk4GLArea(AData);
  if not LArea.FReady then
    Exit;
  LNative := gtk_widget_get_native(AWidget);
  if LNative = nil then
    Exit;
  LSurface := gtk_native_get_surface(LNative);
  if (LSurface <> nil) and Gtk4IsInstanceOf(LSurface, 'GdkToplevel') and
    (Cardinal(gdk_toplevel_get_state(PGdkToplevel(LSurface))) and Cardinal(GDK_TOPLEVEL_STATE_MINIMIZED) <> 0) then
    Exit;
  LTime := gdk_frame_clock_get_frame_time(AClock);
  if LTime < LArea.FLastFrame + LArea.FFrameInterval - 1000 then
    Exit;
  if LTime > LArea.FLastFrame + 3 * LArea.FFrameInterval then
    LArea.FLastFrame := LTime
  else
    Inc(LArea.FLastFrame, LArea.FFrameInterval);
  try
    if Assigned(LArea.FOnFrame) then
      LArea.FOnFrame(LArea, LTime);
    gtk_gl_area_queue_render(LArea.FArea);
  except
    Gtk4HandleException;
  end;
end;

function AreaFailIdle(AData: gpointer): gboolean; cdecl;
var
  LArea: TGtk4GLArea;
begin
  Result := 0;
  LArea := TGtk4GLArea(AData);
  LArea.FFailIdle := 0;
  try
    gtk_widget_set_visible(PGtkWidget(LArea.FArea), 0);
    if Assigned(LArea.FOnFailed) then
      LArea.FOnFailed(LArea);
  except
    Gtk4HandleException;
  end;
end;

constructor TGtk4GLArea.Create(AControl: TWinControl; AScale: Single);
begin
  inherited Create;
  FScale := AScale;
  FFrameInterval := 16666;
  FHost := TGtk4Widget(AControl.Handle);
  if Gtk4GLDisabled or (GetEnvironmentVariable('LCLGTK4_GL') = '0') then
  begin
    FFailed := True;
    FError := 'OpenGL is switched off';
    Exit;
  end;
  if not Gtk4GLLoad then
  begin
    FFailed := True;
    FError := 'libepoxy was not found';
    Exit;
  end;
  FArea := PGtkGLArea(gtk_gl_area_new);
  g_object_ref_sink(FArea);
  gtk_gl_area_set_has_depth_buffer(FArea, 0);
  gtk_gl_area_set_has_stencil_buffer(FArea, 0);
  gtk_gl_area_set_auto_render(FArea, 0);
  Gtk4Connect(FArea, 'realize', @AreaRealize, Self);
  Gtk4Connect(FArea, 'unrealize', @AreaUnrealize, Self);
  Gtk4Connect(FArea, 'render', @AreaRender, Self);
  Gtk4Connect(FArea, 'map', @AreaMapChanged, Self);
  Gtk4Connect(FArea, 'unmap', @AreaMapChanged, Self);
  FHost.SetUnderlay(PGtkWidget(FArea), FScale);
end;

destructor TGtk4GLArea.Destroy;
begin
  if FFailIdle <> 0 then
    g_source_remove(FFailIdle);
  if FArea <> nil then
  begin
    if FTick <> 0 then
      gtk_widget_remove_tick_callback(PGtkWidget(FArea), FTick);
    FTick := 0;
    if Gtk4IsHandle(PtrUInt(FHost)) and (FHost.Underlay = PGtkWidget(FArea)) then
      FHost.SetUnderlay(nil)
    else if gtk_widget_get_parent(PGtkWidget(FArea)) <> nil then
      gtk_widget_unparent(PGtkWidget(FArea));
    g_signal_handlers_disconnect_matched(FArea, G_SIGNAL_MATCH_DATA, 0, 0, nil, nil, Self);
    g_object_unref(FArea);
    FArea := nil;
  end;
  inherited Destroy;
end;

procedure TGtk4GLArea.Fail(const AError: string);
begin
  FReady := False;
  FFailed := True;
  FError := AError;
  if FFailIdle = 0 then
    FFailIdle := g_idle_add(@AreaFailIdle, Self);
end;

procedure TGtk4GLArea.Realized;
var
  LError: PGError;
  LText: PAnsiChar;
begin
  gtk_gl_area_make_current(FArea);
  LError := gtk_gl_area_get_error(FArea);
  if LError <> nil then
  begin
    Fail(LError^.message);
    Exit;
  end;
  if gtk_gl_area_get_context(FArea) = nil then
  begin
    Fail('no OpenGL context');
    Exit;
  end;
  FES := gtk_gl_area_get_api(FArea) = GDK_GL_API_GLES;
  LText := GL.GetString^(GL_RENDERER);
  if LText <> nil then
    FRenderer := LText;
  LText := GL.GetString^(GL_VERSION);
  if LText <> nil then
    FVersion := LText;
  FReady := True;
  if Assigned(FOnRealize) then
    FOnRealize(Self);
  UpdateTick;
end;

procedure TGtk4GLArea.Unrealized;
begin
  if FReady then
  begin
    gtk_gl_area_make_current(FArea);
    if (gtk_gl_area_get_error(FArea) = nil) and Assigned(FOnUnrealize) then
      FOnUnrealize(Self);
  end;
  FReady := False;
  UpdateTick;
end;

procedure TGtk4GLArea.MakeCurrent;
begin
  if FReady then
    gtk_gl_area_make_current(FArea);
end;

procedure TGtk4GLArea.QueueRender;
begin
  if FReady then
    gtk_gl_area_queue_render(FArea);
end;

procedure TGtk4GLArea.SetAnimated(AValue: Boolean; AMaxFps: Integer);
begin
  FAnimated := AValue;
  if AMaxFps < 1 then
    AMaxFps := 1;
  FFrameInterval := 1000000 div AMaxFps;
  UpdateTick;
end;

procedure TGtk4GLArea.SetScale(AValue: Single);
begin
  if (AValue <= 0) or (AValue > 1) then
    AValue := 1;
  if FScale = AValue then
    Exit;
  FScale := AValue;
  if (FArea <> nil) and Gtk4IsHandle(PtrUInt(FHost)) then
  begin
    FHost.SetUnderlay(PGtkWidget(FArea), FScale);
    QueueRender;
  end;
end;

procedure TGtk4GLArea.UpdateTick;
var
  LWanted: Boolean;
begin
  if FArea = nil then
    Exit;
  LWanted := FAnimated and FReady and (gtk_widget_get_mapped(PGtkWidget(FArea)) <> 0);
  if LWanted and (FTick = 0) then
    FTick := gtk_widget_add_tick_callback(PGtkWidget(FArea), @AreaTick, Self, nil)
  else if not LWanted and (FTick <> 0) then
  begin
    gtk_widget_remove_tick_callback(PGtkWidget(FArea), FTick);
    FTick := 0;
  end;
end;

end.
