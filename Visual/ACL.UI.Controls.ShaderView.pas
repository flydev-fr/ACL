////////////////////////////////////////////////////////////////////////////////
//
//  Project:   Artem's Controls Library aka ACL
//             v7.0
//
//  Purpose:   Shader View - a rectangle filled by an animated GLSL fragment shader,
//             with other controls laid over it.
//
//             Fragment is the body of a fragment shader. The control puts the
//             "#version" line, the precision and Prelude before it, unless the
//             source starts with "#version". Prelude is "out vec4 fragColor;" by default.
//             The source, or Prelude, declares what it uses of:
//               uniform vec2 uResolution;   size of the surface in pixels (or u_resolution)
//               uniform float uTime;        seconds, runs while Active (or u_time)
//               uniform vec4 uColor1;       Color1 and Color2, straight RGBA
//               uniform vec4 uColor2;
//               in vec2 v_uv;               0..1 across the surface, origin at the bottom left
//             and any float or vec4 of its own, set through Uniforms[] and UniformColors[].
//             It writes its output with alpha 1. gl_FragCoord starts at the bottom left.
//
//             A GPU path exists on GTK 4 only (GtkGLArea). Elsewhere, and when OpenGL
//             or the shader fails, the control paints a gradient from Color1 to Color2,
//             or what OnFallbackPaint paints.
//
//  FPC:       OK
//
unit ACL.UI.Controls.ShaderView;

{$I ACL.Config.inc}

interface

uses
{$IFDEF FPC}
  LCLIntf,
  LCLType,
{$ELSE}
  {Winapi.}Windows,
{$ENDIF}
  {Winapi.}Messages,{$IFDEF ACL_FPC_WINDOWS} ACL.Utils.Messages,{$ENDIF}
  // System
  {System.}Classes,
  {System.}Math,
  {System.}SysUtils,
  {System.}Types,
  System.UITypes,
  // Vcl
  {Vcl.}Controls,
  {Vcl.}Graphics,
{$IFDEF LCLGtk4}
  Gtk4GLArea,
{$ENDIF}
  // ACL
  ACL.Graphics,
  ACL.Timers,
  ACL.UI.Controls.Base,
  ACL.Utils.Common;

type
  TACLShaderViewBackend = (svbFallback, svbOpenGL);

  TACLShaderViewErrorEvent = procedure (Sender: TObject; const AError: string) of object;
  TACLShaderViewPaintEvent = procedure (Sender: TObject;
    ACanvas: TCanvas; const R: TRect; var AHandled: Boolean) of object;

  { TACLShaderUniform }

  TACLShaderUniform = record
    Color: TAlphaColor;
    IsColor: Boolean;
    Location: Integer;
    Name: string;
    Value: Single;
  end;

  { TACLShaderView }

  TACLShaderView = class(TACLCustomControl, IACLCompositedBackground)
  public const
    DefaultPrelude = 'out vec4 fragColor;';
    DefaultColor1 = TAlphaColor($FF22304A);
    DefaultColor2 = TAlphaColor($FF10141C);
    DefaultFrameRateLimit = 30;
  strict private
    FActive: Boolean;
    FAllowSoftwareGL: Boolean;
    FBackend: TACLShaderViewBackend;
    FColor1: TAlphaColor;
    FColor2: TAlphaColor;
    FCompileError: string;
    FFallbackAnimated: Boolean;
    FFallbackTimer: TACLTimer;
    FFragment: string;
    FFrameCount: Integer;
    FFrameCountStart: Int64;
    FFrameRateLimit: Integer;
    FFramesPerSecond: Single;
    FPrelude: string;
    FRenderScale: Single;
    FTime: Double;
    FUniforms: array of TACLShaderUniform;

    FOnCompileError: TACLShaderViewErrorEvent;
    FOnFallbackPaint: TACLShaderViewPaintEvent;
    FOnStateChanged: TNotifyEvent;

  {$IFDEF LCLGtk4}
    FArea: TGtk4GLArea;
    FLastFrameTime: Int64;
    FLocColor1: Integer;
    FLocColor2: Integer;
    FLocResolution: Integer;
    FLocTime: Integer;
    FProgram: Cardinal;
    FSoftwareRejected: Boolean;
    FVertexArray: Cardinal;

    procedure AreaFailed(ASender: TGtk4GLArea);
    procedure AreaFrame(ASender: TGtk4GLArea; ATime: Int64);
    procedure AreaRealize(ASender: TGtk4GLArea);
    procedure AreaRender(ASender: TGtk4GLArea; AWidth, AHeight: Integer);
    procedure AreaUnrealize(ASender: TGtk4GLArea);
    procedure BuildProgram;
    procedure DropProgram;
  {$ENDIF}
    procedure CountFrame;
    function FindUniform(const AName: string; ACreate: Boolean): Integer;
    function GetBackendInfo: string;
    function GetUniform(const AName: string): Single;
    function GetUniformColor(const AName: string): TAlphaColor;
    procedure HandlerFallbackTimer(Sender: TObject);
    function IsPreludeStored: Boolean;
    function IsRenderScaleStored: Boolean;
    procedure Rebuild;
    procedure SetActive(AValue: Boolean);
    procedure SetAllowSoftwareGL(AValue: Boolean);
    procedure SetColor1(AValue: TAlphaColor);
    procedure SetColor2(AValue: TAlphaColor);
    procedure SetFallbackAnimated(AValue: Boolean);
    procedure SetFragment(const AValue: string);
    procedure SetFrameRateLimit(AValue: Integer);
    procedure SetPrelude(const AValue: string);
    procedure SetRenderScale(AValue: Single);
    procedure SetTime(const AValue: Double);
    procedure SetUniform(const AName: string; AValue: Single);
    procedure SetUniformColor(const AName: string; AValue: TAlphaColor);
    procedure UniformsChanged;
    procedure UpdateState;
  protected
    procedure BoundsChanged; override;
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
    procedure Paint; override;
    procedure PaintFallback(ACanvas: TCanvas; const R: TRect); virtual;
    // IACLCompositedBackground
    function IsBackgroundComposited: Boolean;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure LoadFromFile(const AFileName: string);
    procedure SetSource(const AFragment, APrelude: string);
    //# Properties
    property Backend: TACLShaderViewBackend read FBackend;
    property BackendInfo: string read GetBackendInfo;
    property CompileError: string read FCompileError;
    property FramesPerSecond: Single read FFramesPerSecond;
    property Time: Double read FTime write SetTime;
    property UniformColors[const AName: string]: TAlphaColor read GetUniformColor write SetUniformColor;
    property Uniforms[const AName: string]: Single read GetUniform write SetUniform;
  published
    property Active: Boolean read FActive write SetActive default True;
    property AllowSoftwareGL: Boolean read FAllowSoftwareGL write SetAllowSoftwareGL default True;
    property Color1: TAlphaColor read FColor1 write SetColor1;
    property Color2: TAlphaColor read FColor2 write SetColor2;
    property FallbackAnimated: Boolean read FFallbackAnimated write SetFallbackAnimated default False;
    property Fragment: string read FFragment write SetFragment;
    property FrameRateLimit: Integer read FFrameRateLimit write SetFrameRateLimit default DefaultFrameRateLimit;
    property Padding;
    property Prelude: string read FPrelude write SetPrelude stored IsPreludeStored;
    property RenderScale: Single read FRenderScale write SetRenderScale stored IsRenderScaleStored;
    //# Events
    property OnCompileError: TACLShaderViewErrorEvent read FOnCompileError write FOnCompileError;
    property OnFallbackPaint: TACLShaderViewPaintEvent read FOnFallbackPaint write FOnFallbackPaint;
    property OnStateChanged: TNotifyEvent read FOnStateChanged write FOnStateChanged;
  end;

implementation

const
  UnresolvedLocation = -2;

function acShaderMix(AFrom, ATo: TAlphaColor; AAmount: Single): TAlphaColor;

  function Channel(AShift: Integer): Cardinal;
  var
    LFrom: Integer;
    LTo: Integer;
  begin
    LFrom := (Cardinal(AFrom) shr AShift) and $FF;
    LTo := (Cardinal(ATo) shr AShift) and $FF;
    Result := Cardinal(EnsureRange(Round(LFrom + (LTo - LFrom) * AAmount), 0, 255)) shl AShift;
  end;

begin
  Result := TAlphaColor(Channel(24) or Channel(16) or Channel(8) or Channel(0));
end;

procedure acShaderInvalidateTransparent(AControl: TWinControl);
var
  I: Integer;
begin
  for I := 0 to AControl.ControlCount - 1 do
    if (AControl.Controls[I] is TWinControl) and not (csOpaque in AControl.Controls[I].ControlStyle) then
    begin
      AControl.Controls[I].Invalidate;
      acShaderInvalidateTransparent(TWinControl(AControl.Controls[I]));
    end;
end;

{ TACLShaderView }

constructor TACLShaderView.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csAcceptsControls, csOpaque];
  FActive := True;
  FAllowSoftwareGL := True;
  FColor1 := DefaultColor1;
  FColor2 := DefaultColor2;
  FFrameRateLimit := DefaultFrameRateLimit;
  FPrelude := DefaultPrelude;
  FRenderScale := 1;
  FFallbackTimer := TACLTimer.CreateEx(HandlerFallbackTimer, 100);
  FFallbackTimer.Enabled := False;
end;

destructor TACLShaderView.Destroy;
begin
{$IFDEF LCLGtk4}
  FreeAndNil(FArea);
{$ENDIF}
  FreeAndNil(FFallbackTimer);
  inherited Destroy;
end;

procedure TACLShaderView.BoundsChanged;
begin
  inherited BoundsChanged;
{$IFDEF LCLGtk4}
  if FArea <> nil then
    FArea.QueueRender;
{$ENDIF}
end;

procedure TACLShaderView.CountFrame;
var
  LNow: Int64;
begin
  Inc(FFrameCount);
  LNow := GetTickCount64;
  if FFrameCountStart = 0 then
  begin
    FFrameCountStart := LNow;
    FFrameCount := 0;
  end
  else if LNow - FFrameCountStart >= 1000 then
  begin
    FFramesPerSecond := FFrameCount * 1000 / (LNow - FFrameCountStart);
    FFrameCountStart := LNow;
    FFrameCount := 0;
  end;
end;

procedure TACLShaderView.CreateWnd;
begin
  inherited CreateWnd;
{$IFDEF LCLGtk4}
  FArea := TGtk4GLArea.Create(Self, FRenderScale);
  FArea.OnFailed := AreaFailed;
  FArea.OnFrame := AreaFrame;
  FArea.OnRealize := AreaRealize;
  FArea.OnRender := AreaRender;
  FArea.OnUnrealize := AreaUnrealize;
{$ENDIF}
  UpdateState;
end;

procedure TACLShaderView.DestroyWnd;
begin
{$IFDEF LCLGtk4}
  FreeAndNil(FArea);
{$ENDIF}
  FFallbackTimer.Enabled := False;
  inherited DestroyWnd;
end;

function TACLShaderView.FindUniform(const AName: string; ACreate: Boolean): Integer;
var
  I: Integer;
begin
  for I := 0 to High(FUniforms) do
    if FUniforms[I].Name = AName then
      Exit(I);
  Result := -1;
  if ACreate then
  begin
    Result := Length(FUniforms);
    SetLength(FUniforms, Result + 1);
    FUniforms[Result].Name := AName;
    FUniforms[Result].Location := UnresolvedLocation;
  end;
end;

function TACLShaderView.GetBackendInfo: string;
begin
{$IFDEF LCLGtk4}
  if FArea = nil then
    Result := 'no window yet'
  else if FArea.Failed then
    Result := FArea.Error
  else if FSoftwareRejected then
    Result := 'software OpenGL refused: ' + FArea.Renderer
  else if FArea.Ready then
    Result := FArea.Renderer + ', ' + FArea.Version
  else
    Result := 'OpenGL context not created yet';
{$ELSE}
  Result := 'no GPU path on this platform';
{$ENDIF}
end;

function TACLShaderView.GetUniform(const AName: string): Single;
var
  LIndex: Integer;
begin
  LIndex := FindUniform(AName, False);
  if LIndex >= 0 then
    Result := FUniforms[LIndex].Value
  else
    Result := 0;
end;

function TACLShaderView.GetUniformColor(const AName: string): TAlphaColor;
var
  LIndex: Integer;
begin
  LIndex := FindUniform(AName, False);
  if LIndex >= 0 then
    Result := FUniforms[LIndex].Color
  else
    Result := TAlphaColor(0);
end;

procedure TACLShaderView.HandlerFallbackTimer(Sender: TObject);
begin
  if not HandleAllocated or not IsWindowVisible(Handle) then
    Exit;
  FTime := FTime + FFallbackTimer.Interval / 1000;
  CountFrame;
  Invalidate;
  if not IsBackgroundComposited then
    acShaderInvalidateTransparent(Self);
end;

function TACLShaderView.IsBackgroundComposited: Boolean;
begin
  Result := {$IFDEF LCLGtk4}True{$ELSE}False{$ENDIF};
end;

function TACLShaderView.IsPreludeStored: Boolean;
begin
  Result := FPrelude <> DefaultPrelude;
end;

procedure TACLShaderView.Rebuild;
begin
{$IFDEF LCLGtk4}
  if (FArea <> nil) and FArea.Ready then
  begin
    FArea.MakeCurrent;
    BuildProgram;
    FArea.QueueRender;
  end;
{$ENDIF}
  UpdateState;
end;

function TACLShaderView.IsRenderScaleStored: Boolean;
begin
  Result := not SameValue(FRenderScale, 1);
end;

procedure TACLShaderView.LoadFromFile(const AFileName: string);
var
  LText: TStringList;
begin
  LText := TStringList.Create;
  try
    LText.LoadFromFile(AFileName);
    Fragment := LText.Text;
  finally
    LText.Free;
  end;
end;

procedure TACLShaderView.Paint;
begin
  if FBackend = svbFallback then
    PaintFallback(Canvas, ClientRect);
end;

procedure TACLShaderView.PaintFallback(ACanvas: TCanvas; const R: TRect);
var
  LHandled: Boolean;
  LPhase: Single;
begin
  LHandled := False;
  if Assigned(OnFallbackPaint) then
    OnFallbackPaint(Self, ACanvas, R, LHandled);
  if LHandled then
    Exit;
  if FFallbackAnimated then
    LPhase := 0.5 + 0.5 * Sin(FTime * 0.6)
  else
    LPhase := 0;
  acDrawGradient(ACanvas, R, acShaderMix(FColor1, FColor2, 0.45 * LPhase),
    acShaderMix(FColor2, FColor1, 0.45 * LPhase), True);
end;

procedure TACLShaderView.SetActive(AValue: Boolean);
begin
  if FActive <> AValue then
  begin
    FActive := AValue;
    UpdateState;
  end;
end;

procedure TACLShaderView.SetAllowSoftwareGL(AValue: Boolean);
begin
  if FAllowSoftwareGL <> AValue then
  begin
    FAllowSoftwareGL := AValue;
    Rebuild;
  end;
end;

procedure TACLShaderView.SetColor1(AValue: TAlphaColor);
begin
  if FColor1 <> AValue then
  begin
    FColor1 := AValue;
    UniformsChanged;
  end;
end;

procedure TACLShaderView.SetColor2(AValue: TAlphaColor);
begin
  if FColor2 <> AValue then
  begin
    FColor2 := AValue;
    UniformsChanged;
  end;
end;

procedure TACLShaderView.SetFallbackAnimated(AValue: Boolean);
begin
  if FFallbackAnimated <> AValue then
  begin
    FFallbackAnimated := AValue;
    UpdateState;
    if FBackend = svbFallback then
      Invalidate;
  end;
end;

procedure TACLShaderView.SetFragment(const AValue: string);
begin
  if FFragment <> AValue then
  begin
    FFragment := AValue;
    Rebuild;
  end;
end;

procedure TACLShaderView.SetFrameRateLimit(AValue: Integer);
begin
  AValue := EnsureRange(AValue, 1, 240);
  if FFrameRateLimit <> AValue then
  begin
    FFrameRateLimit := AValue;
    UpdateState;
  end;
end;

procedure TACLShaderView.SetPrelude(const AValue: string);
begin
  if FPrelude <> AValue then
  begin
    FPrelude := AValue;
    Rebuild;
  end;
end;

procedure TACLShaderView.SetRenderScale(AValue: Single);
begin
  AValue := EnsureRange(AValue, 0.1, 1);
  if not SameValue(FRenderScale, AValue) then
  begin
    FRenderScale := AValue;
  {$IFDEF LCLGtk4}
    if FArea <> nil then
      FArea.Scale := FRenderScale;
  {$ENDIF}
  end;
end;

procedure TACLShaderView.SetSource(const AFragment, APrelude: string);
begin
  if (FFragment <> AFragment) or (FPrelude <> APrelude) then
  begin
    FFragment := AFragment;
    FPrelude := APrelude;
    Rebuild;
  end;
end;

procedure TACLShaderView.SetTime(const AValue: Double);
begin
  FTime := AValue;
  UniformsChanged;
end;

procedure TACLShaderView.SetUniform(const AName: string; AValue: Single);
var
  LIndex: Integer;
begin
  LIndex := FindUniform(AName, True);
  if FUniforms[LIndex].IsColor or (FUniforms[LIndex].Value <> AValue) then
  begin
    FUniforms[LIndex].IsColor := False;
    FUniforms[LIndex].Value := AValue;
    UniformsChanged;
  end;
end;

procedure TACLShaderView.SetUniformColor(const AName: string; AValue: TAlphaColor);
var
  LIndex: Integer;
begin
  LIndex := FindUniform(AName, True);
  if not FUniforms[LIndex].IsColor or (FUniforms[LIndex].Color <> AValue) then
  begin
    FUniforms[LIndex].IsColor := True;
    FUniforms[LIndex].Color := AValue;
    UniformsChanged;
  end;
end;

procedure TACLShaderView.UniformsChanged;
begin
  if not HandleAllocated then
    Exit;
{$IFDEF LCLGtk4}
  if FBackend = svbOpenGL then
  begin
    if not FActive then
      FArea.QueueRender;
    Exit;
  end;
{$ENDIF}
  Invalidate;
  if not IsBackgroundComposited then
    acShaderInvalidateTransparent(Self);
end;

procedure TACLShaderView.UpdateState;
var
  LBackend: TACLShaderViewBackend;
begin
  LBackend := svbFallback;
{$IFDEF LCLGtk4}
  if (FArea <> nil) and FArea.Ready and (FProgram <> 0) then
    LBackend := svbOpenGL;
  if FArea <> nil then
  begin
    FArea.SetAnimated(FActive and (LBackend = svbOpenGL), FFrameRateLimit);
    if not (FActive and (LBackend = svbOpenGL)) then
      FLastFrameTime := 0;
  end;
{$ENDIF}
  FFallbackTimer.Enabled := FActive and FFallbackAnimated and (LBackend = svbFallback) and HandleAllocated;
  if FFallbackTimer.Enabled then
    FFallbackTimer.Interval := Max(33, 1000 div Min(FFrameRateLimit, 15));
  if not FActive then
    FFramesPerSecond := 0;
  if LBackend <> FBackend then
  begin
    FBackend := LBackend;
    FFrameCountStart := 0;
    FFramesPerSecond := 0;
    if HandleAllocated then
      Invalidate;
    if Assigned(OnStateChanged) then
      OnStateChanged(Self);
  end;
end;

{$IFDEF LCLGtk4}

procedure TACLShaderView.AreaFailed(ASender: TGtk4GLArea);
begin
  UpdateState;
  if Assigned(OnStateChanged) then
    OnStateChanged(Self);
end;

procedure TACLShaderView.AreaFrame(ASender: TGtk4GLArea; ATime: Int64);
begin
  if FLastFrameTime <> 0 then
    FTime := FTime + Min(0.25, (ATime - FLastFrameTime) / 1000000);
  FLastFrameTime := ATime;
end;

procedure TACLShaderView.AreaRealize(ASender: TGtk4GLArea);
begin
  BuildProgram;
  UpdateState;
  ASender.QueueRender;
end;

procedure TACLShaderView.AreaRender(ASender: TGtk4GLArea; AWidth, AHeight: Integer);

  procedure SendColor(ALocation: Integer; AColor: TAlphaColor);
  begin
    if ALocation >= 0 then
      GL.Uniform4f^(ALocation, ((Cardinal(AColor) shr 16) and $FF) / 255, ((Cardinal(AColor) shr 8) and $FF) / 255,
        (Cardinal(AColor) and $FF) / 255, (Cardinal(AColor) shr 24) / 255);
  end;

var
  I: Integer;
begin
  GL.Viewport^(0, 0, AWidth, AHeight);
  if FProgram = 0 then
  begin
    GL.ClearColor^(0, 0, 0, 0);
    GL.Clear^(GL_COLOR_BUFFER_BIT);
    Exit;
  end;
  GL.Disable^(GL_BLEND);
  GL.Disable^(GL_DEPTH_TEST);
  GL.UseProgram^(FProgram);
  if FLocResolution >= 0 then
    GL.Uniform2f^(FLocResolution, AWidth, AHeight);
  if FLocTime >= 0 then
    GL.Uniform1f^(FLocTime, FTime);
  SendColor(FLocColor1, FColor1);
  SendColor(FLocColor2, FColor2);
  for I := 0 to High(FUniforms) do
  begin
    if FUniforms[I].Location = UnresolvedLocation then
      FUniforms[I].Location := GL.GetUniformLocation^(FProgram, PAnsiChar(AnsiString(FUniforms[I].Name)));
    if FUniforms[I].Location < 0 then
      Continue;
    if FUniforms[I].IsColor then
      SendColor(FUniforms[I].Location, FUniforms[I].Color)
    else
      GL.Uniform1f^(FUniforms[I].Location, FUniforms[I].Value);
  end;
  GL.BindVertexArray^(FVertexArray);
  GL.DrawArrays^(GL_TRIANGLES, 0, 3);
  GL.BindVertexArray^(0);
  GL.UseProgram^(0);
  CountFrame;
end;

procedure TACLShaderView.AreaUnrealize(ASender: TGtk4GLArea);
begin
  DropProgram;
end;

procedure TACLShaderView.BuildProgram;
const
  VertexBody =
    'out vec2 v_uv;'#10 +
    'void main() {'#10 +
    '  vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));'#10 +
    '  v_uv = p;'#10 +
    '  gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);'#10 +
    '}'#10;

  function Compile(AType: Cardinal; const ASource: AnsiString; out AShader: Cardinal; out ALog: string): Boolean;
  var
    LLength: Integer;
    LLog: AnsiString;
    LSource: PAnsiChar;
    LStatus: Integer;
  begin
    ALog := '';
    AShader := GL.CreateShader^(AType);
    LSource := PAnsiChar(ASource);
    GL.ShaderSource^(AShader, 1, @LSource, nil);
    GL.CompileShader^(AShader);
    LStatus := 0;
    GL.GetShaderiv^(AShader, GL_COMPILE_STATUS, @LStatus);
    Result := LStatus <> 0;
    if not Result then
    begin
      LLength := 0;
      GL.GetShaderiv^(AShader, GL_INFO_LOG_LENGTH, @LLength);
      SetLength(LLog, Max(LLength, 1));
      GL.GetShaderInfoLog^(AShader, Length(LLog), @LLength, PAnsiChar(LLog));
      SetLength(LLog, EnsureRange(LLength, 0, Length(LLog)));
      ALog := Trim(string(LLog));
      if ALog = '' then
        ALog := 'the shader does not compile';
      GL.DeleteShader^(AShader);
      AShader := 0;
    end;
  end;

var
  I: Integer;
  LError: string;
  LFragment: Cardinal;
  LHeader: AnsiString;
  LLength: Integer;
  LLog: AnsiString;
  LName: string;
  LSource: AnsiString;
  LStatus: Integer;
  LVertex: Cardinal;
begin
  DropProgram;
  LError := '';
  FSoftwareRejected := False;
  if not FAllowSoftwareGL then
  begin
    LName := LowerCase(FArea.Renderer);
    FSoftwareRejected := (Pos('llvmpipe', LName) > 0) or (Pos('softpipe', LName) > 0) or
      (Pos('swiftshader', LName) > 0) or (Pos('gdi generic', LName) > 0);
  end;
  if (Trim(FFragment) <> '') and not FSoftwareRejected then
  begin
    if FArea.ES then
      LHeader := '#version 300 es'#10'precision highp float;'#10
    else
      LHeader := '#version 150 core'#10;
    if Copy(TrimLeft(FFragment), 1, 8) = '#version' then
      LSource := AnsiString(FFragment)
    else if FArea.ES then
      LSource := LHeader + AnsiString(FPrelude) + #10'#line 1'#10 + AnsiString(FFragment)
    else
      LSource := LHeader + AnsiString(FPrelude) + #10'#line 0'#10 + AnsiString(FFragment);
    if not Compile(GL_VERTEX_SHADER, LHeader + VertexBody, LVertex, LError) then
      LError := 'vertex shader: ' + LError
    else if Compile(GL_FRAGMENT_SHADER, LSource, LFragment, LError) then
    begin
      FProgram := GL.CreateProgram^();
      GL.AttachShader^(FProgram, LVertex);
      GL.AttachShader^(FProgram, LFragment);
      GL.LinkProgram^(FProgram);
      GL.DeleteShader^(LVertex);
      GL.DeleteShader^(LFragment);
      LStatus := 0;
      GL.GetProgramiv^(FProgram, GL_LINK_STATUS, @LStatus);
      if LStatus = 0 then
      begin
        LLength := 0;
        GL.GetProgramiv^(FProgram, GL_INFO_LOG_LENGTH, @LLength);
        SetLength(LLog, Max(LLength, 1));
        GL.GetProgramInfoLog^(FProgram, Length(LLog), @LLength, PAnsiChar(LLog));
        SetLength(LLog, EnsureRange(LLength, 0, Length(LLog)));
        LError := 'link: ' + Trim(string(LLog));
        GL.DeleteProgram^(FProgram);
        FProgram := 0;
      end;
    end
    else
      GL.DeleteShader^(LVertex);
  end;
  if FProgram <> 0 then
  begin
    GL.GenVertexArrays^(1, @FVertexArray);
    FLocResolution := GL.GetUniformLocation^(FProgram, 'uResolution');
    if FLocResolution < 0 then
      FLocResolution := GL.GetUniformLocation^(FProgram, 'u_resolution');
    FLocTime := GL.GetUniformLocation^(FProgram, 'uTime');
    if FLocTime < 0 then
      FLocTime := GL.GetUniformLocation^(FProgram, 'u_time');
    FLocColor1 := GL.GetUniformLocation^(FProgram, 'uColor1');
    FLocColor2 := GL.GetUniformLocation^(FProgram, 'uColor2');
  end;
  for I := 0 to High(FUniforms) do
    FUniforms[I].Location := UnresolvedLocation;
  if LError <> FCompileError then
  begin
    FCompileError := LError;
    if (LError <> '') and Assigned(OnCompileError) then
      OnCompileError(Self, LError);
  end;
end;

procedure TACLShaderView.DropProgram;
begin
  if FVertexArray <> 0 then
    GL.DeleteVertexArrays^(1, @FVertexArray);
  FVertexArray := 0;
  if FProgram <> 0 then
    GL.DeleteProgram^(FProgram);
  FProgram := 0;
end;

{$ENDIF}

end.
