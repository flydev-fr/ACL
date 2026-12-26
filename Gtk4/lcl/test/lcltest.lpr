program lcltest;

{$mode objfpc}{$H+}

uses
  Interfaces, Forms, Controls, Graphics, ExtCtrls, Classes, SysUtils, Types, Math, LCLType, LCLIntf, Clipbrd;

type
  TTestForm = class;

  TTopPanel = class(TCustomControl)
  protected
    procedure Paint; override;
  end;

  TShapeArea = class(TCustomControl)
  protected
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure Paint; override;
  end;

  TKeyBox = class(TCustomControl)
  private
    FClicked: Boolean;
    FHot: Boolean;
    FText: string;
  protected
    procedure DblClick; override;
    procedure DoEnter; override;
    procedure DoExit; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseEnter; override;
    procedure MouseLeave; override;
    procedure Paint; override;
    procedure UTF8KeyPress(var UTF8Key: TUTF8Char); override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  TTestForm = class(TForm)
  private
    FArea: TShapeArea;
    FAsyncCalls: Integer;
    FBoxA: TKeyBox;
    FBoxB: TKeyBox;
    FBoxC: TKeyBox;
    FClicks: Integer;
    FDoubleClicks: Integer;
    FLastKey: string;
    FLog: Boolean;
    FPaints: Integer;
    FPointer: TPoint;
    FTicks: Integer;
    FTimer: TTimer;
    FTop: TTopPanel;
    FWheel: Integer;
    procedure AsyncCall(AData: PtrInt);
    procedure FormActivate(Sender: TObject);
    procedure FormDeactivate(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    procedure FormMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint; var Handled: Boolean);
    procedure TimerTick(Sender: TObject);
  protected
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Command(AKey: Word);
    procedure Log(const AText: string);
    procedure StatusChanged;
  end;

var
  TestForm: TTestForm;

function ShiftText(AShift: TShiftState): string;
begin
  Result := '';
  if ssShift in AShift then Result := Result + 'Shift+';
  if ssCtrl in AShift then Result := Result + 'Ctrl+';
  if ssAlt in AShift then Result := Result + 'Alt+';
end;

procedure TTopPanel.Paint;
var
  LText: string;
  LWidth: Integer;
begin
  Canvas.Brush.Color := RGBToColor(34, 40, 49);
  Canvas.FillRect(ClientRect);
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Name := 'default';
  Canvas.Font.Size := 16;
  Canvas.Font.Style := [fsBold];
  Canvas.Font.Color := clWhite;
  LText := 'LCL on GTK 4';
  Canvas.TextOut(12, 6, LText);
  LWidth := Canvas.TextWidth(LText);
  Canvas.Font.Name := 'DejaVu Serif';
  Canvas.Font.Size := 11;
  Canvas.Font.Style := [fsItalic];
  Canvas.Font.Color := RGBToColor(255, 200, 87);
  Canvas.TextOut(12 + LWidth + 14, 13, 'self-drawn controls, Cairo + Pango');
  Canvas.Font.Name := 'default';
  Canvas.Font.Size := 0;
  Canvas.Font.Style := [];
  Canvas.Font.Color := RGBToColor(200, 210, 220);
  Canvas.TextOut(12, 40, Format('paints %d  clicks %d  dbl %d  key %s  pointer %d,%d  ticks %d  wheel %d  client %dx%d',
    [TestForm.FPaints, TestForm.FClicks, TestForm.FDoubleClicks, TestForm.FLastKey, TestForm.FPointer.X,
     TestForm.FPointer.Y, TestForm.FTicks, TestForm.FWheel, TestForm.ClientWidth, TestForm.ClientHeight]));
  Canvas.Brush.Style := bsSolid;
end;

procedure TShapeArea.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  Inc(TestForm.FClicks);
  TestForm.Log(Format('area down %d,%d %s', [X, Y, ShiftText(Shift)]));
  TestForm.StatusChanged;
end;

procedure TShapeArea.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseMove(Shift, X, Y);
  TestForm.FPointer := Point(X, Y);
  TestForm.FTop.Invalidate;
end;

procedure TShapeArea.Paint;
var
  I: Integer;
  LBitmap: TBitmap;
  LHeight: Integer;
  LPoints: array[0..4] of TPoint;
  LSaved: Integer;
  LText: string;
  LWidth: Integer;
  LX: Integer;
begin
  Inc(TestForm.FPaints);
  Canvas.Brush.Color := clWhite;
  Canvas.FillRect(ClientRect);

  Canvas.Pen.Color := clNavy;
  Canvas.Pen.Width := 1;
  Canvas.Brush.Color := RGBToColor(135, 206, 250);
  Canvas.Rectangle(16, 16, 116, 76);

  Canvas.Brush.Style := bsClear;
  Canvas.Pen.Color := clRed;
  Canvas.Pen.Width := 3;
  Canvas.Rectangle(130, 16, 230, 76);

  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := RGBToColor(152, 251, 152);
  Canvas.Pen.Color := clGreen;
  Canvas.Pen.Width := 2;
  Canvas.Ellipse(244, 16, 344, 76);

  LPoints[0] := Point(408, 14);
  LPoints[1] := Point(456, 76);
  LPoints[2] := Point(360, 38);
  LPoints[3] := Point(456, 38);
  LPoints[4] := Point(360, 76);
  Canvas.Brush.Color := RGBToColor(255, 215, 0);
  Canvas.Pen.Color := RGBToColor(184, 134, 11);
  Canvas.Pen.Width := 1;
  Canvas.Polygon(LPoints);

  Canvas.Pen.Color := clBlack;
  for I := 1 to 5 do
  begin
    Canvas.Pen.Width := I;
    Canvas.MoveTo(16, 84 + I * 10);
    Canvas.LineTo(116, 84 + I * 10);
    Canvas.MoveTo(130 + I * 16, 92);
    Canvas.LineTo(146 + I * 16, 140);
  end;
  Canvas.Pen.Width := 1;

  LSaved := SaveDC(Canvas.Handle);
  IntersectClipRect(Canvas.Handle, 244, 90, 344, 140);
  Canvas.Brush.Color := RGBToColor(221, 160, 221);
  Canvas.Pen.Color := clPurple;
  Canvas.Ellipse(224, 70, 364, 160);
  Canvas.Brush.Style := bsClear;
  Canvas.Font.Color := clPurple;
  Canvas.TextOut(250, 106, 'clipped text runs out');
  RestoreDC(Canvas.Handle, LSaved);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Style := bsClear;
  Canvas.Pen.Color := clSilver;
  Canvas.Rectangle(244, 90, 344, 140);

  LBitmap := TBitmap.Create;
  try
    LBitmap.SetSize(96, 48);
    LBitmap.Canvas.Brush.Color := RGBToColor(40, 44, 52);
    LBitmap.Canvas.FillRect(0, 0, 96, 48);
    for I := 0 to 11 do
    begin
      LBitmap.Canvas.Pen.Color := RGBToColor(I * 20, 255 - I * 20, 160);
      LBitmap.Canvas.MoveTo(I * 8, 47);
      LBitmap.Canvas.LineTo(95, 47 - I * 4);
    end;
    LBitmap.Canvas.Brush.Style := bsClear;
    LBitmap.Canvas.Font.Color := clWhite;
    LBitmap.Canvas.TextOut(6, 4, 'TBitmap');
    Canvas.Draw(360, 90, LBitmap);
    Canvas.StretchDraw(Rect(468, 16, 468 + 144, 16 + 72), LBitmap);
  finally
    LBitmap.Free;
  end;

  Canvas.Font.Color := clBlack;
  Canvas.Font.Size := 12;
  Canvas.Font.Style := [];
  LText := 'Measured: fjord Wg 123';
  LWidth := Canvas.TextWidth(LText);
  LHeight := Canvas.TextHeight(LText);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := RGBToColor(255, 250, 205);
  Canvas.TextOut(16, 156, LText);
  Canvas.Brush.Style := bsClear;
  Canvas.Pen.Color := clRed;
  Canvas.Rectangle(16, 156, 16 + LWidth, 156 + LHeight);
  Canvas.Font.Size := 0;
  Canvas.TextOut(16 + LWidth + 10, 160, Format('%dx%d', [LWidth, LHeight]));

  Canvas.Pen.Color := clGray;
  Canvas.MoveTo(16, 200);
  Canvas.LineTo(ClientWidth - 16, 200);
  LX := 16 + (TestForm.FTicks * 4) mod Max(1, ClientWidth - 52);
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := RGBToColor(220, 60, 60);
  Canvas.Pen.Color := clMaroon;
  Canvas.Ellipse(LX, 190, LX + 20, 210);
  Canvas.Brush.Style := bsClear;
  Canvas.Pen.Color := clBlue;
  Canvas.Rectangle(0, 0, ClientWidth, ClientHeight);
end;

constructor TKeyBox.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  TabStop := True;
  Cursor := crHandPoint;
end;

procedure TKeyBox.DblClick;
begin
  inherited DblClick;
  Inc(TestForm.FDoubleClicks);
  TestForm.StatusChanged;
end;

procedure TKeyBox.DoEnter;
begin
  inherited DoEnter;
  TestForm.Log(Name + ' enter');
  Invalidate;
end;

procedure TKeyBox.DoExit;
begin
  inherited DoExit;
  TestForm.Log(Name + ' exit');
  Invalidate;
end;

procedure TKeyBox.KeyDown(var Key: Word; Shift: TShiftState);
begin
  inherited KeyDown(Key, Shift);
  TestForm.FLastKey := ShiftText(Shift) + IntToStr(Key);
  TestForm.Log(Format('%s keydown %s', [Name, TestForm.FLastKey]));
  if Key = VK_BACK then
    Delete(FText, Length(FText), 1);
  if (Key = VK_C) and (ssCtrl in Shift) then
    Clipboard.AsText := FText;
  if (Key = VK_V) and (ssCtrl in Shift) then
    FText := FText + Clipboard.AsText;
  TestForm.Command(Key);
  Invalidate;
  TestForm.StatusChanged;
end;

procedure TKeyBox.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited MouseDown(Button, Shift, X, Y);
  FClicked := not FClicked;
  Inc(TestForm.FClicks);
  TestForm.Log(Format('%s down %d,%d %s', [Name, X, Y, ShiftText(Shift)]));
  Invalidate;
  TestForm.StatusChanged;
end;

procedure TKeyBox.MouseEnter;
begin
  inherited MouseEnter;
  FHot := True;
  TestForm.Log(Name + ' mouse enter');
  Invalidate;
end;

procedure TKeyBox.MouseLeave;
begin
  inherited MouseLeave;
  FHot := False;
  TestForm.Log(Name + ' mouse leave');
  Invalidate;
end;

procedure TKeyBox.Paint;
var
  LRect: TRect;
begin
  if FClicked then
    Canvas.Brush.Color := RGBToColor(255, 179, 71)
  else if FHot then
    Canvas.Brush.Color := RGBToColor(198, 239, 206)
  else
    Canvas.Brush.Color := RGBToColor(255, 253, 208);
  Canvas.FillRect(ClientRect);
  Canvas.Brush.Style := bsClear;
  if Focused then
  begin
    Canvas.Pen.Color := RGBToColor(0, 102, 204);
    Canvas.Pen.Width := 3;
  end
  else
  begin
    Canvas.Pen.Color := clGray;
    Canvas.Pen.Width := 1;
  end;
  Canvas.Rectangle(0, 0, ClientWidth, ClientHeight);
  Canvas.Pen.Width := 1;
  Canvas.Font.Color := clBlack;
  Canvas.Font.Style := [fsBold];
  Canvas.TextOut(8, 6, Name);
  Canvas.Font.Style := [];
  LRect := Rect(8, 28, ClientWidth - 8, ClientHeight - 6);
  DrawText(Canvas.Handle, PChar('typed: ' + FText), -1, LRect, DT_WORDBREAK or DT_NOPREFIX);
  Canvas.Brush.Style := bsSolid;
end;

procedure TKeyBox.UTF8KeyPress(var UTF8Key: TUTF8Char);
begin
  inherited UTF8KeyPress(UTF8Key);
  if UTF8Key >= ' ' then
    FText := FText + UTF8Key;
  TestForm.Log(Format('%s utf8 "%s"', [Name, UTF8Key]));
  Invalidate;
end;

constructor TTestForm.Create(AOwner: TComponent);
begin
  inherited CreateNew(AOwner);
  TestForm := Self;
  FLog := GetEnvironmentVariable('LCLTEST_LOG') <> '';
  FLastKey := '-';
  Caption := 'LCL Gtk4 test';
  SetBounds(120, 90, 640, 440);
  OnActivate := @FormActivate;
  OnDeactivate := @FormDeactivate;
  OnCloseQuery := @FormCloseQuery;
  OnMouseWheel := @FormMouseWheel;

  FTop := TTopPanel.Create(Self);
  FTop.Height := 64;
  FTop.Align := alTop;
  FTop.Parent := Self;

  FArea := TShapeArea.Create(Self);
  FArea.SetBounds(0, 64, 640, 376);
  FArea.Parent := Self;
  FArea.Align := alClient;

  FBoxA := TKeyBox.Create(Self);
  FBoxA.Name := 'BoxA';
  FBoxA.Parent := FArea;
  FBoxA.SetBounds(640 - 412, 376 - 104, 190, 92);
  FBoxA.Anchors := [akRight, akBottom];

  FBoxB := TKeyBox.Create(Self);
  FBoxB.Name := 'BoxB';
  FBoxB.Parent := FArea;
  FBoxB.SetBounds(640 - 206, 376 - 104, 190, 92);
  FBoxB.Anchors := [akRight, akBottom];

  FTimer := TTimer.Create(Self);
  FTimer.Interval := 100;
  FTimer.OnTimer := @TimerTick;
  FTimer.Enabled := True;
end;

procedure TTestForm.AsyncCall(AData: PtrInt);
begin
  Inc(FAsyncCalls);
  Log('async call ' + IntToStr(FAsyncCalls));
end;

procedure TTestForm.Command(AKey: Word);
begin
  case AKey of
    VK_F2: FBoxB.Visible := not FBoxB.Visible;
    VK_F3: FBoxB.Enabled := not FBoxB.Enabled;
    VK_F5: Application.QueueAsyncCall(@AsyncCall, 1);
    VK_F4: SetBounds(Left + 50, Top + 30, Width, Height);
    VK_F9: Log(Format('pos %d,%d cursor %d,%d ppi %d', [Left, Top, Mouse.CursorPos.X, Mouse.CursorPos.Y,
      Screen.PixelsPerInch]));
    VK_F6:
      if FBoxC = nil then
      begin
        FBoxC := TKeyBox.Create(Self);
        FBoxC.Name := 'BoxC';
        FBoxC.SetBounds(FBoxA.Left + 120, FBoxA.Top - 40, 150, 80);
        FBoxC.Anchors := [akRight, akBottom];
        FBoxC.Parent := FArea;
      end
      else
        FreeAndNil(FBoxC);
    VK_F7:
      if FBoxC <> nil then
        FBoxC.SendToBack;
    VK_F8:
      if FBoxC <> nil then
        FBoxC.BringToFront;
    VK_F11: Log('answer ' + IntToStr(Application.MessageBox('Keep going?', 'LCL Gtk4 test', MB_YESNO)));
    VK_F12: raise Exception.Create('Test exception');
  end;
end;

procedure TTestForm.FormActivate(Sender: TObject);
begin
  Log('form activate');
end;

procedure TTestForm.FormDeactivate(Sender: TObject);
begin
  Log('form deactivate');
end;

procedure TTestForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  Log('close query');
  CanClose := True;
end;

procedure TTestForm.FormMouseWheel(Sender: TObject; Shift: TShiftState; WheelDelta: Integer; MousePos: TPoint;
  var Handled: Boolean);
begin
  Inc(FWheel, WheelDelta div 120);
  Handled := True;
  StatusChanged;
end;

procedure TTestForm.Log(const AText: string);
begin
  if FLog then
  begin
    WriteLn(AText);
    Flush(Output);
  end;
end;

procedure TTestForm.Resize;
begin
  inherited Resize;
  if FBoxA <> nil then
    Log(Format('resize %dx%d area %dx%d client %dx%d boxA %d,%d', [ClientWidth, ClientHeight, FArea.Width, FArea.Height,
      FArea.ClientWidth, FArea.ClientHeight, FBoxA.Left, FBoxA.Top]));
end;

procedure TTestForm.StatusChanged;
begin
  FTop.Invalidate;
end;

procedure TTestForm.TimerTick(Sender: TObject);
begin
  Inc(FTicks);
  FArea.Invalidate;
  FTop.Invalidate;
end;

var
  LSize: TSize;
  LWorkArea: TRect;
begin
  Application.Initialize;
  Application.CreateForm(TTestForm, TestForm);
  if GetEnvironmentVariable('LCLTEST_LOG') <> '' then
  begin
    LWorkArea := Screen.WorkAreaRect;
    WriteLn(Format('screen %dx%d ppi %d monitors %d workarea %d,%d,%d,%d', [Screen.Width, Screen.Height,
      Screen.PixelsPerInch, Screen.MonitorCount, LWorkArea.Left, LWorkArea.Top, LWorkArea.Right, LWorkArea.Bottom]));
    LSize := TestForm.Canvas.TextExtent('Measured outside paint');
    WriteLn(Format('text outside paint %dx%d  vscroll %d  btnface %x', [LSize.cx, LSize.cy,
      GetSystemMetrics(SM_CXVSCROLL), GetSysColor(COLOR_BTNFACE)]));
    Flush(Output);
  end;
  Application.Run;
end.
