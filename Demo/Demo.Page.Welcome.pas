unit Demo.Page.Welcome;

interface

uses
  {System.}Classes,
  {System.}Math,
  {System.}SysUtils,
  {System.}Types,
  System.UITypes,
  {Vcl.}Controls,
  {Vcl.}Graphics,
  ACL.Graphics,
  ACL.Timers,
  ACL.UI.Application,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.Buttons,
  ACL.UI.Controls.ComboBox,
  ACL.UI.Controls.Labels,
  ACL.UI.Controls.Panel,
  ACL.UI.Controls.ShaderView,
  ACL.UI.Controls.Slider,
  ACL.UI.Controls.TextEdit,
  ACL.Utils.Common,
  Demo.Pages;

type

  { TWelcomePage }

  TWelcomePage = class(TDemoPage)
  strict private
    FAnimate: TACLCheckBox;
    FCard: TACLPanel;
    FCardTitle: TACLLabel;
    FEnergy: TACLSlider;
    FEnergyLabel: TACLLabel;
    FGreeting: TACLLabel;
    FName: TACLEdit;
    FPulse: Single;
    FPulseTimer: TACLTimer;
    FShader: TACLComboBox;
    FStatus: TACLLabel;
    FSubmit: TACLButton;
    FText: TACLLabel;
    FTimer: TACLTimer;
    FTitle: TACLLabel;
    FTools: TACLPanel;
    FView: TACLShaderView;

    procedure ApplyTheme;
    procedure Layout;
    //# Handlers
    procedure HandlerAnimate(Sender: TObject);
    procedure HandlerCardPaint(Sender: TObject);
    procedure HandlerCompileError(Sender: TObject; const AError: string);
    procedure HandlerEnergy(Sender: TObject);
    procedure HandlerPulse(Sender: TObject);
    procedure HandlerResize(Sender: TObject);
    procedure HandlerShader(Sender: TObject);
    procedure HandlerStateChanged(Sender: TObject);
    procedure HandlerSubmit(Sender: TObject);
    procedure HandlerTimer(Sender: TObject);
  protected
    procedure AppChanged(AChanges: TACLApplicationChanges); override;
    procedure Build; override;
  public
    destructor Destroy; override;
    class function Title: string; override;
  end;

implementation

const
  ShaderNames: array[0..5] of string = ('Drift', 'Silk', 'Ripples', 'Welcome backdrop (Luma, MIT)',
    'Event field (Luma, MIT)', 'Broken');
  LumaFiles: array[3..4] of string = ('welcome-backdrop.frag.glsl', 'event-field.frag.glsl');
  LumaFolders: array[0..2] of string = ('Shaders', '..' + PathDelim + 'Shaders',
    '..' + PathDelim + '..' + PathDelim + 'Shaders');
  LumaPrelude =
    'in vec2 v_uv;'#10 +
    'out vec4 frag_color;'#10 +
    'uniform vec2 u_resolution;'#10 +
    'uniform float u_time;'#10 +
    'uniform float u_scheme;'#10 +
    'uniform float u_activity;'#10 +
    'uniform float u_pulse;';

  ShaderHead =
    'uniform vec2 uResolution;'#10 +
    'uniform float uTime;'#10 +
    'uniform vec4 uColor1;'#10 +
    'uniform vec4 uColor2;'#10 +
    'uniform vec4 uAccent;'#10 +
    'uniform float uEnergy;'#10 +
    'uniform float uPulse;'#10 +
    'vec3 grain(vec3 c) {'#10 +
    '  float n = fract(sin(dot(gl_FragCoord.xy, vec2(12.9898, 78.233))) * 43758.5453);'#10 +
    '  return c + (n - 0.5) / 128.0;'#10 +
    '}'#10;

  ShaderDrift = ShaderHead +
    'float blob(vec2 p, vec2 c, float r) {'#10 +
    '  vec2 d = p - c;'#10 +
    '  return exp(-dot(d, d) / (r * r));'#10 +
    '}'#10 +
    'void main() {'#10 +
    '  vec2 uv = gl_FragCoord.xy / uResolution;'#10 +
    '  float a = uResolution.x / uResolution.y;'#10 +
    '  vec2 p = vec2(uv.x * a, uv.y);'#10 +
    '  float t = uTime * (0.10 + 0.45 * uEnergy);'#10 +
    '  p += 0.07 * vec2(sin(p.y * 2.3 + t * 0.9), cos(p.x * 1.9 - t * 0.7));'#10 +
    '  p += 0.03 * vec2(sin(p.y * 5.1 - t * 1.3), cos(p.x * 4.3 + t * 1.1));'#10 +
    '  float k = 0.34 + 0.40 * uEnergy + 0.30 * uPulse;'#10 +
    '  vec3 warm = mix(uAccent.rgb, vec3(1.0, 0.52, 0.36), 0.60);'#10 +
    '  vec3 cool = mix(uAccent.rgb, vec3(0.25, 0.80, 0.92), 0.65);'#10 +
    '  vec3 rose = mix(uAccent.rgb, vec3(0.85, 0.35, 0.80), 0.55);'#10 +
    '  vec3 c = mix(uColor2.rgb, uColor1.rgb, uv.y);'#10 +
    '  c = mix(c, uAccent.rgb, k * blob(p, vec2(a * (0.28 + 0.20 * sin(t * 1.3)), 0.70 + 0.18 * cos(t * 0.9)), 0.46));'#10 +
    '  c = mix(c, cool, k * blob(p, vec2(a * (0.74 + 0.18 * cos(t * 0.7 + 1.0)), 0.40 + 0.24 * sin(t * 1.1 + 2.0)), 0.50));'#10 +
    '  c = mix(c, rose, 0.7 * k * blob(p, vec2(a * (0.12 + 0.14 * cos(t * 0.6 + 3.0)), 0.22 + 0.16 * sin(t * 0.5 + 1.0)), 0.36));'#10 +
    '  c = mix(c, warm, 0.8 * k * blob(p, vec2(a * (0.56 + 0.28 * sin(t * 0.5 + 4.0)), 0.10 + 0.14 * sin(t * 0.8)), 0.38));'#10 +
    '  c = mix(c, uColor2.rgb, 0.30 * smoothstep(0.35, 0.95, length(uv - 0.5)));'#10 +
    '  fragColor = vec4(grain(c), 1.0);'#10 +
    '}'#10;

  ShaderSilk = ShaderHead +
    'void main() {'#10 +
    '  vec2 uv = gl_FragCoord.xy / uResolution;'#10 +
    '  vec2 q = (uv - 0.5) * vec2(uResolution.x / uResolution.y, 1.0) * 1.6;'#10 +
    '  float t = uTime * (0.12 + 0.40 * uEnergy);'#10 +
    '  float w = 0.0;'#10 +
    '  for (int i = 0; i < 4; i++) {'#10 +
    '    float f = float(i);'#10 +
    '    q += 0.45 * vec2(sin(q.y * 1.7 + t + f), cos(q.x * 1.3 - t * 0.8 + f * 1.7));'#10 +
    '    w += sin(q.x + q.y);'#10 +
    '  }'#10 +
    '  w = 0.5 + 0.5 * sin(w * 0.9);'#10 +
    '  vec3 c = mix(uColor2.rgb, uColor1.rgb, smoothstep(0.0, 1.0, w));'#10 +
    '  c = mix(c, uAccent.rgb, (0.12 + 0.40 * uEnergy) * smoothstep(0.55, 1.0, w));'#10 +
    '  fragColor = vec4(grain(c), 1.0);'#10 +
    '}'#10;

  ShaderBroken = ShaderHead +
    'void main() {'#10 +
    '  fragColor = vec4(missing(uTime), 1.0);'#10 +
    '}'#10;

  ShaderRipples = ShaderHead +
    'void main() {'#10 +
    '  vec2 uv = gl_FragCoord.xy / uResolution;'#10 +
    '  vec2 p = (uv - 0.5) * vec2(uResolution.x / uResolution.y, 1.0);'#10 +
    '  float t = uTime * (0.25 + 0.75 * uEnergy);'#10 +
    '  vec3 c = mix(uColor2.rgb, uColor1.rgb, uv.y);'#10 +
    '  float d1 = length(p - vec2(0.30 * sin(t * 0.31), 0.22 * cos(t * 0.27)));'#10 +
    '  float d2 = length(p - vec2(0.45 * cos(t * 0.19 + 2.0), 0.30 * sin(t * 0.23 + 1.0)));'#10 +
    '  float r = sin(d1 * (9.0 + 9.0 * uEnergy) - t * 1.6) * exp(-d1 * 2.2);'#10 +
    '  r += sin(d2 * (7.0 + 9.0 * uEnergy) - t * 1.3) * exp(-d2 * 2.6);'#10 +
    '  c = mix(c, uAccent.rgb, clamp(0.30 * r + 0.12, 0.0, 1.0));'#10 +
    '  fragColor = vec4(grain(c), 1.0);'#10 +
    '}'#10;

{ TWelcomePage }

destructor TWelcomePage.Destroy;
begin
  FreeAndNil(FTimer);
  FreeAndNil(FPulseTimer);
  inherited;
end;

class function TWelcomePage.Title: string;
begin
  Result := 'Welcome';
end;

procedure TWelcomePage.AppChanged(AChanges: TACLApplicationChanges);
begin
  if acDarkMode in AChanges then
    ApplyTheme;
end;

procedure TWelcomePage.ApplyTheme;
begin
  if TACLApplication.IsDarkMode then
  begin
    FView.Color1 := TAlphaColor($FF27344F);
    FView.Color2 := TAlphaColor($FF0D1017);
    FView.UniformColors['uAccent'] := TAlphaColor($FF5B6CFA);
    FView.Uniforms['u_scheme'] := 0;
  end
  else
  begin
    FView.Color1 := TAlphaColor($FFF7F9FC);
    FView.Color2 := TAlphaColor($FFD5E2F6);
    FView.UniformColors['uAccent'] := TAlphaColor($FF8FA8FF);
    FView.Uniforms['u_scheme'] := 1;
  end;
  FTools.Style.ColorContent1.Value := TACLApplication.GetActualColor(
    TAlphaColor($50FFFFFF), TAlphaColor($50000000));
  FTools.Style.ColorContent2.Value := FTools.Style.ColorContent1.Value;
  FCard.Invalidate;
end;

procedure TWelcomePage.Build;

  function AddLabel(AParent: TWinControl; const ACaption: string; ASize: Integer; ABold: Boolean): TACLLabel;
  begin
    Result := TACLLabel.Create(Self);
    Result.Parent := AParent;
    Result.Caption := ACaption;
    Result.Transparent := True;
    Result.AutoSize := False;
    if ASize > 0 then
    begin
      Result.Font.Size := ASize;
      if ABold then
        Result.Font.Style := [fsBold];
    end;
  end;

var
  S: string;
begin
  FView := TACLShaderView.Create(Self);
  FView.Parent := Host;
  FView.Align := alClient;
  FView.FrameRateLimit := 30;
  FView.RenderScale := 0.5;
  FView.FallbackAnimated := True;
  FView.Uniforms['uEnergy'] := 0.4;
  FView.Uniforms['u_activity'] := 0.4;
  FView.Uniforms['u_pulse'] := 0;
  FView.OnCompileError := HandlerCompileError;
  FView.OnStateChanged := HandlerStateChanged;
  FView.OnResize := HandlerResize;

  FTitle := AddLabel(FView, 'Shader view', 22, True);
  FText := AddLabel(FView, 'The backdrop is a fragment shader where the platform has a GPU path (GTK 4), ' +
    'and a gradient elsewhere. The labels, the card, the edit box and the button are ordinary ACL controls laid over it.',
    0, False);
  FText.Style.WordWrap := True;
  FStatus := AddLabel(FView, '', 0, False);

  FCard := TACLPanel.Create(Self);
  FCard.Parent := FView;
  FCard.Transparent := True;
  FCard.Borders := [];
  FCard.OnPaint := HandlerCardPaint;

  FCardTitle := AddLabel(FCard, 'Say hello', 13, True);
  FName := TACLEdit.Create(Self);
  FName.Parent := FCard;
  FName.TextHint := 'Your name';
  FSubmit := TACLButton.Create(Self);
  FSubmit.Parent := FCard;
  FSubmit.Caption := 'Continue';
  FSubmit.OnClick := HandlerSubmit;
  FGreeting := AddLabel(FCard, 'Type a name and press Continue.', 0, False);

  FTools := TACLPanel.Create(Self);
  FTools.Parent := FView;
  FTools.Borders := [];

  FShader := TACLComboBox.Create(Self);
  FShader.Parent := FTools;
  FShader.Mode := cbmList;
  for S in ShaderNames do
    FShader.Items.Add(S);
  FShader.ItemIndex := 0;
  FShader.OnSelect := HandlerShader;

  FEnergyLabel := AddLabel(FTools, 'Energy', 0, False);
  FEnergy := TACLSlider.Create(Self);
  FEnergy.Parent := FTools;
  FEnergy.Orientation := oHorizontal;
  FEnergy.Transparent := True;
  FEnergy.OptionsValue.Min := 0;
  FEnergy.OptionsValue.Max := 100;
  FEnergy.Position := 40;
  FEnergy.OnChange := HandlerEnergy;

  FAnimate := TACLCheckBox.Create(Self);
  FAnimate.Parent := FTools;
  FAnimate.Caption := 'Animate';
  FAnimate.Checked := True;
  FAnimate.Transparent := True;
  FAnimate.OnClick := HandlerAnimate;

  ApplyTheme;
  HandlerShader(nil);
  Layout;

  FTimer := TACLTimer.CreateEx(HandlerTimer, 1000);
  FTimer.Enabled := True;
  FPulseTimer := TACLTimer.CreateEx(HandlerPulse, 40);
  FPulseTimer.Enabled := False;
end;

procedure TWelcomePage.HandlerAnimate(Sender: TObject);
begin
  FView.Active := FAnimate.Checked;
  FView.FallbackAnimated := FAnimate.Checked;
  HandlerTimer(nil);
end;

procedure TWelcomePage.HandlerCardPaint(Sender: TObject);
var
  LRect: TRect;
begin
  LRect := FCard.ClientRect;
  if TACLApplication.IsDarkMode then
  begin
    acFillRect(FCard.Canvas, LRect, TAlphaColor($40FFFFFF), Scale(14));
    LRect.Inflate(-1, -1);
    acFillRect(FCard.Canvas, LRect, TAlphaColor($A0141A26), Scale(13));
  end
  else
  begin
    acFillRect(FCard.Canvas, LRect, TAlphaColor($30000000), Scale(14));
    LRect.Inflate(-1, -1);
    acFillRect(FCard.Canvas, LRect, TAlphaColor($B0FFFFFF), Scale(13));
  end;
end;

procedure TWelcomePage.HandlerCompileError(Sender: TObject; const AError: string);
begin
  Log('Shader: ' + AError);
  HandlerTimer(nil);
end;

procedure TWelcomePage.HandlerEnergy(Sender: TObject);
begin
  FView.Uniforms['uEnergy'] := FEnergy.Position / 100;
  FView.Uniforms['u_activity'] := FEnergy.Position / 100;
end;

procedure TWelcomePage.HandlerPulse(Sender: TObject);
begin
  FPulse := Max(0, FPulse - 0.03);
  FView.Uniforms['u_pulse'] := FPulse;
  FView.Uniforms['uPulse'] := FPulse;
  if FPulse <= 0 then
    FPulseTimer.Enabled := False;
end;

procedure TWelcomePage.HandlerResize(Sender: TObject);
begin
  Layout;
end;

procedure TWelcomePage.HandlerShader(Sender: TObject);
var
  LFile: string;
  LFolder: string;
  LText: TStringList;
begin
  case FShader.ItemIndex of
    1: FView.SetSource(ShaderSilk, TACLShaderView.DefaultPrelude);
    2: FView.SetSource(ShaderRipples, TACLShaderView.DefaultPrelude);
    3, 4:
      begin
        LFile := '';
        for LFolder in LumaFolders do
          if (LFile = '') and FileExists(ExtractFilePath(ParamStr(0)) + LFolder + PathDelim + 'luma' + PathDelim +
            LumaFiles[FShader.ItemIndex]) then
            LFile := ExtractFilePath(ParamStr(0)) + LFolder + PathDelim + 'luma' + PathDelim +
              LumaFiles[FShader.ItemIndex];
        if LFile <> '' then
        begin
          LText := TStringList.Create;
          try
            LText.LoadFromFile(LFile);
            FView.SetSource(LText.Text, LumaPrelude);
          finally
            LText.Free;
          end;
        end
        else
        begin
          Log('Shader: ' + LumaFiles[FShader.ItemIndex] + ' was not found, Drift is shown instead.');
          FView.SetSource(ShaderDrift, TACLShaderView.DefaultPrelude);
        end;
      end;
    5: FView.SetSource(ShaderBroken, TACLShaderView.DefaultPrelude);
  else
    FView.SetSource(ShaderDrift, TACLShaderView.DefaultPrelude);
  end;
  HandlerTimer(nil);
end;

procedure TWelcomePage.HandlerStateChanged(Sender: TObject);
begin
  HandlerTimer(nil);
end;

procedure TWelcomePage.HandlerSubmit(Sender: TObject);
begin
  if Trim(FName.Text) = '' then
    FGreeting.Caption := 'Type a name and press Continue.'
  else
    FGreeting.Caption := 'Hello, ' + Trim(FName.Text) + '.';
  FPulse := 1;
  FPulseTimer.Enabled := True;
end;

procedure TWelcomePage.HandlerTimer(Sender: TObject);
var
  LText: string;
begin
  if (FStatus = nil) or (FView = nil) then
    Exit;
  if FView.Backend = svbOpenGL then
    LText := 'OpenGL: ' + FView.BackendInfo
  else if FView.CompileError <> '' then
  begin
    LText := FView.CompileError;
    if Pos(#10, LText) > 0 then
      LText := Trim(Copy(LText, 1, Pos(#10, LText) - 1));
    LText := 'Gradient: ' + LText;
  end
  else
    LText := 'Gradient: ' + FView.BackendInfo;
  if FView.FramesPerSecond > 0 then
    LText := Format('%.0f frames a second. ', [FView.FramesPerSecond]) + LText;
  FStatus.Caption := LText;
end;

procedure TWelcomePage.Layout;
var
  LCard: TRect;
  LMargin: Integer;
  LWidth: Integer;
begin
  if FTools = nil then
    Exit;
  LMargin := Scale(32);
  LWidth := FView.ClientWidth;
  FTitle.SetBounds(LMargin, LMargin, Max(LWidth - 2 * LMargin, 0), Scale(44));
  FText.SetBounds(LMargin, FTitle.BoundsRect.Bottom + Scale(4), Min(Scale(560), Max(LWidth - 2 * LMargin, 0)), Scale(60));

  LCard := Bounds(0, 0, Scale(340), Scale(196));
  LCard.Offset((LWidth - LCard.Width) div 2,
    Max(FText.BoundsRect.Bottom + Scale(16), (FView.ClientHeight - LCard.Height) div 2));
  FCard.BoundsRect := LCard;
  FCardTitle.SetBounds(Scale(24), Scale(20), Scale(292), Scale(28));
  FName.SetBounds(Scale(24), Scale(60), Scale(292), Scale(28));
  FSubmit.SetBounds(Scale(24), Scale(100), Scale(120), Scale(30));
  FGreeting.SetBounds(Scale(24), Scale(146), Scale(292), Scale(24));

  FTools.SetBounds(LMargin, FView.ClientHeight - LMargin - Scale(66), Min(Scale(526), Max(LWidth - 2 * LMargin, 0)), Scale(40));
  FShader.SetBounds(Scale(6), Scale(6), Scale(200), Scale(28));
  FEnergyLabel.SetBounds(Scale(218), Scale(5), Scale(54), Scale(30));
  FEnergyLabel.AlignmentVert := taVerticalCenter;
  FEnergy.SetBounds(Scale(268), Scale(5), Scale(150), Scale(30));
  FAnimate.SetBounds(Scale(430), Scale(9), Scale(90), Scale(22));
  FStatus.SetBounds(LMargin, FTools.BoundsRect.Bottom + Scale(6), Max(LWidth - 2 * LMargin, 0), Scale(20));
end;

initialization
  TDemoPages.Register(TWelcomePage);
end.
