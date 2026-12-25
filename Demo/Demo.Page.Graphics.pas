unit Demo.Page.Graphics;

interface

uses
  {System.}Classes,
  {System.}Math,
  {System.}SysUtils,
  {System.}Types,
  System.UITypes,
  {Vcl.}Controls,
  {Vcl.}Graphics,
  ACL.Graphics.Ex,
  ACL.Timers,
  ACL.UI.Application,
  ACL.UI.Controls.ActivityIndicator,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.Bevel,
  ACL.UI.Controls.Buttons,
  ACL.UI.Controls.Images,
  ACL.UI.Controls.Labels,
  ACL.UI.Controls.MagnifierGlass,
  ACL.UI.Controls.Panel,
  ACL.UI.Controls.ProgressBar,
  ACL.UI.Controls.Scene2D,
  ACL.UI.Controls.Splitter,
  ACL.UI.ImageList,
  ACL.Utils.Common,
  Demo.Pages;

type

  { TGraphicsPage }

  TGraphicsPage = class(TDemoPage)
  strict private const
    BarCount = 48;
    PreviewHeight = 72;
    PreviewWidth = 96;
    SourceHeight = 200;
    SourceWidth = 320;
  strict private
    FActivity: TACLActivityIndicator;
    FAnimate: TACLCheckBox;
    FColor: TACLLabel;
    FFont: TFont;
    FFrames: Integer;
    FFramesPerSecond: Integer;
    FFramesSince: TDateTime;
    FImages: TACLImageList;
    FMagnifier: TACLMagnifierGlass;
    FPhase: Double;
    FPreview: TACLImageBox;
    FProgress: TACLProgressBar;
    FRenderer: TACLButton;
    FScene: TACLPaintBox2D;
    FSelector: TACLSubImageSelector;
    FSource: TBitmap;
    FTimer: TACLTimer;

    procedure BuildImageTools;
    procedure BuildScene;
    procedure BuildSource;
    procedure UpdatePreview;
    //# Handlers
    procedure HandlerAnimate(Sender: TObject);
    procedure HandlerMagnifierUpdate(Sender: TObject);
    procedure HandlerRenderer(Sender: TObject);
    procedure HandlerScenePaint(Sender: TObject; Render: TACL2DRender);
    procedure HandlerSelectorChanged(Sender: TObject);
    procedure HandlerSelectorPaint(Sender: TObject; Canvas: TCanvas; const ImageRect: TRect);
    procedure HandlerTimer(Sender: TObject);
  protected
    procedure Build; override;
  public
    destructor Destroy; override;
    class function Title: string; override;
  end;

implementation

// Hue 0..1 at full saturation and value, as an opaque ARGB color.
function HueToColor(AHue: Double; AAlpha: Byte = 255): TAlphaColor;
var
  LSector: Integer;
  LFraction: Double;
  R, G, B: Byte;
begin
  AHue := Frac(AHue) * 6;
  LSector := Trunc(AHue);
  LFraction := AHue - LSector;
  R := 0; G := 0; B := 0;
  case LSector of
    0: begin R := 255; G := Round(255 * LFraction); end;
    1: begin R := Round(255 * (1 - LFraction)); G := 255; end;
    2: begin G := 255; B := Round(255 * LFraction); end;
    3: begin G := Round(255 * (1 - LFraction)); B := 255; end;
    4: begin R := Round(255 * LFraction); B := 255; end;
  else
    R := 255; B := Round(255 * (1 - LFraction));
  end;
  Result := (TAlphaColor(AAlpha) shl 24) or (R shl 16) or (G shl 8) or B;
end;

{ TGraphicsPage }

destructor TGraphicsPage.Destroy;
begin
  FreeAndNil(FTimer);
  inherited;
  FreeAndNil(FSource);
  FreeAndNil(FFont);
end;

class function TGraphicsPage.Title: string;
begin
  Result := 'Graphics';
end;

procedure TGraphicsPage.Build;
var
  LBevel: TACLBevel;
begin
  FFont := TFont.Create;
  FFont.Name := 'Segoe UI';
  FFont.Size := 9;
  BuildSource;
  BuildScene;

  LBevel := TACLBevel.Create(Self);
  LBevel.Height := Scale(6);
  AlignTop(LBevel, Host);

  BuildImageTools;
  UpdatePreview;

  FFramesSince := Now;
  FTimer := TACLTimer.Create(nil);
  FTimer.HighResolution := True; // the standard timer cannot tick faster than about 15 ms
  FTimer.Interval := 16;
  FTimer.OnTimer := HandlerTimer;
  FTimer.Enabled := True;
end;

procedure TGraphicsPage.BuildImageTools;
var
  LPicture: TACLImagePictureImageList;
  LSide: TACLPanel;
  LSplitter: TACLSplitter;
begin
  // Right column: the cropped preview and the magnifier.
  LSide := TACLPanel.Create(Self);
  LSide.Left := 20000; // keeps the panel to the right of the splitter
  LSide.Width := Scale(190);
  LSide.Parent := Host;
  LSide.Align := alRight;
  LSide.Borders := [];

  LSplitter := TACLSplitter.Create(Self);
  LSplitter.Left := 10000;
  LSplitter.Parent := Host;
  LSplitter.Align := alRight;
  LSplitter.Control := LSide;
  LSplitter.CanToggle := True;

  FImages := TACLImageList.Create(Self);
  FImages.SetSize(PreviewWidth, PreviewHeight);
  FImages.SourceDPI := 96;
  FImages.Scalable := True;

  FPreview := TACLImageBox.Create(Self);
  FPreview.Height := Scale(PreviewHeight + 8);
  AlignTop(FPreview, LSide);
  FPreview.PictureClass := TACLImagePictureImageList;
  LPicture := FPreview.Picture as TACLImagePictureImageList;
  LPicture.Images := FImages;

  FColor := TACLLabel.Create(Self);
  FColor.Caption := 'Move the mouse: the glass follows it.';
  AlignTop(FColor, LSide);

  FMagnifier := TACLMagnifierGlass.Create(Self);
  FMagnifier.Parent := LSide;
  FMagnifier.Align := alClient;
  FMagnifier.Zoom := 6;
  FMagnifier.ShowGridLines := True;
  FMagnifier.OnUpdate := HandlerMagnifierUpdate;

  // The rest of the page: drag the frame to choose the part shown in the preview.
  FSelector := TACLSubImageSelector.Create(Self);
  FSelector.Parent := Host;
  FSelector.Align := alClient;
  FSelector.ImageSize := TSize.Create(SourceWidth, SourceHeight);
  FSelector.ImageCrop := Rect(60, 40, 220, 160);
  FSelector.OnPaint := HandlerSelectorPaint;
  FSelector.OnChanged := HandlerSelectorChanged;
end;

procedure TGraphicsPage.BuildScene;
var
  LBar: TACLPanel;
begin
  FScene := TACLPaintBox2D.Create(Self);
  FScene.Height := Scale(150);
  AlignTop(FScene, Host);
  FScene.OnPaint := HandlerScenePaint;
  if TACLRenderMode.Direct2D.IsAvailable then
    FScene.RenderMode := TACLRenderMode.Direct2D;

  LBar := TACLPanel.Create(Self);
  LBar.Height := Scale(32);
  LBar.Borders := [];
  AlignTop(LBar, Host);

  FAnimate := TACLCheckBox.Create(Self);
  FAnimate.Left := 0;
  FAnimate.Width := Scale(90);
  FAnimate.Parent := LBar;
  FAnimate.Align := alLeft;
  FAnimate.AlignWithMargins := True;
  FAnimate.Caption := 'Animate';
  FAnimate.Checked := True;
  FAnimate.OnClick := HandlerAnimate;

  FRenderer := TACLButton.Create(Self);
  FRenderer.Left := 10000;
  FRenderer.Width := Scale(130);
  FRenderer.Parent := LBar;
  FRenderer.Align := alLeft;
  FRenderer.AlignWithMargins := True;
  FRenderer.Caption := 'Next renderer';
  FRenderer.OnClick := HandlerRenderer;

  FActivity := TACLActivityIndicator.Create(Self);
  FActivity.Left := 20000;
  FActivity.Width := Scale(90);
  FActivity.Parent := LBar;
  FActivity.Align := alLeft;
  FActivity.AlignWithMargins := True;
  FActivity.Caption := 'Running';
  FActivity.Active := True;

  FProgress := TACLProgressBar.Create(Self);
  FProgress.Parent := LBar;
  FProgress.Align := alClient;
  FProgress.AlignWithMargins := True;
  FProgress.Max := 100;
end;

procedure TGraphicsPage.BuildSource;
var
  X: Integer;
begin
  // A picture made in code, so the demo ships no image file.
  FSource := TBitmap.Create;
  FSource.PixelFormat := pf32bit;
  FSource.SetSize(SourceWidth, SourceHeight);
  for X := 0 to SourceWidth - 1 do
  begin
    FSource.Canvas.Pen.Color := TColor(HueToColor(X / SourceWidth) and $FFFFFF);
    FSource.Canvas.MoveTo(X, 0);
    FSource.Canvas.LineTo(X, SourceHeight);
  end;
  FSource.Canvas.Brush.Color := clWhite;
  FSource.Canvas.Pen.Color := clBlack;
  FSource.Canvas.Ellipse(90, 50, 190, 150);
  FSource.Canvas.Brush.Color := clBlack;
  FSource.Canvas.Rectangle(215, 30, 285, 100);
  FSource.Canvas.Brush.Style := bsClear;
  FSource.Canvas.Font.Color := clBlack;
  FSource.Canvas.Font.Size := 14;
  FSource.Canvas.TextOut(104, 88, 'ACL');
end;

procedure TGraphicsPage.UpdatePreview;
var
  LBitmap: TBitmap;
begin
  if (FSelector = nil) or FSelector.ImageCrop.IsEmpty then
    Exit;
  LBitmap := TBitmap.Create;
  try
    // 24 bits: a 32-bit bitmap drawn with GDI has a zero alpha channel, so the image list shows nothing.
    LBitmap.PixelFormat := pf24bit;
    LBitmap.SetSize(PreviewWidth, PreviewHeight);
    LBitmap.Canvas.CopyRect(Rect(0, 0, PreviewWidth, PreviewHeight),
      FSource.Canvas, FSelector.ImageCrop);
    if FImages.Count = 0 then
    begin
      FImages.AddBitmap(LBitmap);
      (FPreview.Picture as TACLImagePictureImageList).ImageIndex := 0;
    end
    else
      FImages.ReplaceBitmap(0, LBitmap);
    FPreview.Invalidate;
  finally
    LBitmap.Free;
  end;
end;

procedure TGraphicsPage.HandlerAnimate(Sender: TObject);
begin
  FTimer.Enabled := FAnimate.Checked;
  FActivity.Active := FAnimate.Checked;
  if FAnimate.Checked then
    FActivity.Caption := 'Running'
  else
    FActivity.Caption := 'Paused';
end;

procedure TGraphicsPage.HandlerMagnifierUpdate(Sender: TObject);
var
  LColor: Integer;
begin
  // A TColor is stored as BGR.
  LColor := ColorToRGB(FMagnifier.ColorAtPoint);
  FColor.Caption := Format('Under the cursor: #%.2x%.2x%.2x',
    [LColor and $FF, (LColor shr 8) and $FF, (LColor shr 16) and $FF]);
end;

procedure TGraphicsPage.HandlerRenderer(Sender: TObject);
begin
  // Direct2D, GDI+ or Cairo, whichever this system offers next.
  FScene.RenderMode := FScene.RenderMode.NextAvailable;
  // Default is only an alias of one of the real renderers.
  if FScene.RenderMode = TACLRenderMode.Default then
    FScene.RenderMode := FScene.RenderMode.NextAvailable;
  FScene.Invalidate;
end;

procedure TGraphicsPage.HandlerScenePaint(Sender: TObject; Render: TACL2DRender);
const
  CurvePoints = 24;
var
  LBar, LBounds: TRect;
  LCurve: array[0..CurvePoints - 1] of TPoint;
  LLevel, LStep: Double;
  LText: TAlphaColor;
  I: Integer;
begin
  LBounds := FScene.ClientRect;
  if TACLApplication.IsDarkMode then
  begin
    Render.FillRectangleByGradient(LBounds, $FF101820, $FF1E2A38, True);
    LText := $FFE0E0E0;
  end
  else
  begin
    Render.FillRectangleByGradient(LBounds, $FFFFFFFF, $FFDDE6F0, True);
    LText := $FF202020;
  end;

  // Spectrum bars
  LStep := LBounds.Width / BarCount;
  for I := 0 to BarCount - 1 do
  begin
    LLevel := 0.15 + 0.8 * Abs(Sin(FPhase * 2 + I * 0.31) * Cos(FPhase * 0.7 + I * 0.11));
    LBar.Left := Round(I * LStep) + 1;
    LBar.Right := Round((I + 1) * LStep) - 1;
    LBar.Bottom := LBounds.Bottom;
    LBar.Top := LBounds.Bottom - Round(LLevel * (LBounds.Height - 24));
    Render.FillRectangle(LBar, HueToColor(I / BarCount * 0.8, 210));
  end;

  // Smooth curve over the bars
  for I := 0 to CurvePoints - 1 do
  begin
    LCurve[I].X := Round(I * LBounds.Width / (CurvePoints - 1));
    LCurve[I].Y := LBounds.Height div 2 +
      Round(Sin(FPhase * 3 + I * 0.6) * (LBounds.Height / 4));
  end;
  Render.DrawCurve(LText, LCurve, 0.5, 2);

  LBounds.Inflate(-8, -4);
  LBounds.Height := 20;
  Render.DrawText(Format('%s, %d frames per second', [Render.FriendlyName, FFramesPerSecond]),
    LBounds, LText, FFont);
end;

procedure TGraphicsPage.HandlerSelectorChanged(Sender: TObject);
begin
  UpdatePreview;
end;

procedure TGraphicsPage.HandlerSelectorPaint(Sender: TObject;
  Canvas: TCanvas; const ImageRect: TRect);
begin
  Canvas.StretchDraw(ImageRect, FSource);
end;

procedure TGraphicsPage.HandlerTimer(Sender: TObject);
var
  LElapsed: Double;
begin
  FPhase := FPhase + 0.02;
  Inc(FFrames);
  LElapsed := (Now - FFramesSince) * SecsPerDay;
  if LElapsed >= 1 then
  begin
    FFramesPerSecond := Round(FFrames / LElapsed);
    FFrames := 0;
    FFramesSince := Now;
  end;
  // Nothing to draw while another tab is in front.
  if FScene.Showing then
  begin
    FProgress.Progress := Frac(FPhase / 4) * 100;
    FScene.Invalidate;
  end;
end;

initialization
  TDemoPages.Register(TGraphicsPage);
end.
