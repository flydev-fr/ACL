unit Gtk4WSControls;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, LCLType, Controls, Graphics, Forms, WSControls, WSLCLClasses, gtk4, Gtk4Widgets;

type
  TGtk4WSWinControl = class(TWSWinControl)
  published
    class function CanFocus(const AWinControl: TWinControl): Boolean; override;
    class procedure ConstraintsChange(const AWinControl: TWinControl); override;
    class function CreateHandle(const AWinControl: TWinControl; const AParams: TCreateParams): TLCLHandle; override;
    class procedure DestroyHandle(const AWinControl: TWinControl); override;
    class function GetCanvasScaleFactor(const AControl: TControl): Double; override;
    class function GetClientBounds(const AWinControl: TWinControl; var ARect: TRect): Boolean; override;
    class function GetClientRect(const AWinControl: TWinControl; var ARect: TRect): Boolean; override;
    class function GetDefaultClientRect(const AWinControl: TWinControl; const aLeft, aTop, aWidth, aHeight: integer;
      var aClientRect: TRect): boolean; override;
    class function GetDefaultColor(const AControl: TControl; const ADefaultColorType: TDefaultColorType): TColor; override;
    class function GetDoubleBuffered(const AWinControl: TWinControl): Boolean; override;
    class procedure GetPreferredSize(const AWinControl: TWinControl; var PreferredWidth, PreferredHeight: integer;
      WithThemeSpace: Boolean); override;
    class function GetText(const AWinControl: TWinControl; var AText: String): Boolean; override;
    class function GetTextLen(const AWinControl: TWinControl; var ALength: Integer): Boolean; override;
    class procedure Invalidate(const AWinControl: TWinControl); override;
    class procedure PaintTo(const AWinControl: TWinControl; ADC: HDC; X, Y: Integer); override;
    class procedure Repaint(const AWinControl: TWinControl); override;
    class procedure ScrollBy(const AWinControl: TWinControl; DeltaX, DeltaY: integer); override;
    class procedure SetBounds(const AWinControl: TWinControl; const ALeft, ATop, AWidth, AHeight: Integer); override;
    class procedure SetChildZPosition(const AWinControl, AChild: TWinControl; const AOldPos, ANewPos: Integer;
      const AChildren: TFPList); override;
    class procedure SetColor(const AWinControl: TWinControl); override;
    class procedure SetCursor(const AWinControl: TWinControl; const ACursor: HCursor); override;
    class procedure SetFont(const AWinControl: TWinControl; const AFont: TFont); override;
    class procedure SetPos(const AWinControl: TWinControl; const ALeft, ATop: Integer); override;
    class procedure SetSize(const AWinControl: TWinControl; const AWidth, AHeight: Integer); override;
    class procedure SetText(const AWinControl: TWinControl; const AText: String); override;
    class procedure ShowHide(const AWinControl: TWinControl); override;
  end;

function Gtk4HandleOf(AWinControl: TWinControl): TGtk4Widget;

implementation

uses
  LCLMessageGlue;

function Gtk4HandleOf(AWinControl: TWinControl): TGtk4Widget;
begin
  if (AWinControl <> nil) and AWinControl.HandleAllocated and Gtk4IsHandle(AWinControl.Handle) then
    Result := TGtk4Widget(AWinControl.Handle)
  else
    Result := nil;
end;

class function TGtk4WSWinControl.CanFocus(const AWinControl: TWinControl): Boolean;
begin
  Result := Gtk4HandleOf(AWinControl) <> nil;
end;

class procedure TGtk4WSWinControl.ConstraintsChange(const AWinControl: TWinControl);
var
  LHandle: TGtk4Widget;
begin
  LHandle := Gtk4HandleOf(AWinControl);
  if LHandle is TGtk4Window then
    TGtk4Window(LHandle).SetMinSize(AWinControl.Constraints.MinWidth, AWinControl.Constraints.MinHeight);
end;

class function TGtk4WSWinControl.CreateHandle(const AWinControl: TWinControl; const AParams: TCreateParams): TLCLHandle;
begin
  Result := TLCLHandle(TGtk4Widget.Create(AWinControl, AParams));
end;

class procedure TGtk4WSWinControl.DestroyHandle(const AWinControl: TWinControl);
begin
  Gtk4HandleOf(AWinControl).Free;
end;

class function TGtk4WSWinControl.GetCanvasScaleFactor(const AControl: TControl): Double;
var
  LHandle: TGtk4Widget;
begin
  Result := 1;
  if AControl is TWinControl then
    LHandle := Gtk4HandleOf(TWinControl(AControl))
  else
    LHandle := Gtk4HandleOf(AControl.Parent);
  if LHandle <> nil then
    Result := gtk_widget_get_scale_factor(LHandle.Widget);
end;

class function TGtk4WSWinControl.GetClientBounds(const AWinControl: TWinControl; var ARect: TRect): Boolean;
begin
  Result := GetClientRect(AWinControl, ARect);
end;

class function TGtk4WSWinControl.GetClientRect(const AWinControl: TWinControl; var ARect: TRect): Boolean;
var
  LHandle: TGtk4Widget;
  LSize: TSize;
begin
  LHandle := Gtk4HandleOf(AWinControl);
  Result := LHandle <> nil;
  if not Result then
    Exit;
  LSize := LHandle.ClientSize;
  ARect := Rect(0, 0, LSize.cx, LSize.cy);
end;

class function TGtk4WSWinControl.GetDefaultClientRect(const AWinControl: TWinControl; const aLeft, aTop, aWidth,
  aHeight: integer; var aClientRect: TRect): boolean;
begin
  aClientRect := Rect(0, 0, aWidth, aHeight);
  Result := True;
end;

class function TGtk4WSWinControl.GetDefaultColor(const AControl: TControl; const ADefaultColorType: TDefaultColorType): TColor;
const
  DefaultColors: array[TDefaultColorType] of TColor = (clBtnFace, clBtnText);
begin
  Result := DefaultColors[ADefaultColorType];
end;

class function TGtk4WSWinControl.GetDoubleBuffered(const AWinControl: TWinControl): Boolean;
begin
  Result := True;
end;

class procedure TGtk4WSWinControl.GetPreferredSize(const AWinControl: TWinControl; var PreferredWidth,
  PreferredHeight: integer; WithThemeSpace: Boolean);
begin
  PreferredWidth := 0;
  PreferredHeight := 0;
end;

class function TGtk4WSWinControl.GetText(const AWinControl: TWinControl; var AText: String): Boolean;
begin
  Result := False;
end;

class function TGtk4WSWinControl.GetTextLen(const AWinControl: TWinControl; var ALength: Integer): Boolean;
begin
  Result := False;
end;

class procedure TGtk4WSWinControl.Invalidate(const AWinControl: TWinControl);
var
  LHandle: TGtk4Widget;
begin
  LHandle := Gtk4HandleOf(AWinControl);
  if LHandle <> nil then
    LHandle.Invalidate;
end;

class procedure TGtk4WSWinControl.PaintTo(const AWinControl: TWinControl; ADC: HDC; X, Y: Integer);
begin
end;

class procedure TGtk4WSWinControl.Repaint(const AWinControl: TWinControl);
begin
  Invalidate(AWinControl);
end;

class procedure TGtk4WSWinControl.ScrollBy(const AWinControl: TWinControl; DeltaX, DeltaY: integer);
begin
  Invalidate(AWinControl);
end;

class procedure TGtk4WSWinControl.SetBounds(const AWinControl: TWinControl; const ALeft, ATop, AWidth, AHeight: Integer);
var
  LHandle: TGtk4Widget;
begin
  LHandle := Gtk4HandleOf(AWinControl);
  if LHandle <> nil then
    LHandle.SetBounds(Bounds(ALeft, ATop, AWidth, AHeight));
end;

class procedure TGtk4WSWinControl.SetChildZPosition(const AWinControl, AChild: TWinControl; const AOldPos, ANewPos: Integer;
  const AChildren: TFPList);
var
  I: Integer;
  LChild: TGtk4Widget;
  LParent: TGtk4Widget;
  LSibling: TGtk4Widget;
begin
  LParent := Gtk4HandleOf(AWinControl);
  LChild := Gtk4HandleOf(AChild);
  if (LParent = nil) or (LChild = nil) or (LChild is TGtk4Window) then
    Exit;
  LSibling := nil;
  for I := ANewPos - 1 downto 0 do
    if (I < AChildren.Count) and (TObject(AChildren[I]) <> AChild) then
    begin
      LSibling := Gtk4HandleOf(TWinControl(AChildren[I]));
      if LSibling <> nil then
        Break;
    end;
  if LSibling <> nil then
    gtk_widget_insert_after(LChild.Widget, LParent.Widget, LSibling.Widget)
  else
    gtk_widget_insert_after(LChild.Widget, LParent.Widget, nil);
  gtk_widget_queue_draw(LParent.Widget);
end;

class procedure TGtk4WSWinControl.SetColor(const AWinControl: TWinControl);
begin
  Invalidate(AWinControl);
end;

class procedure TGtk4WSWinControl.SetCursor(const AWinControl: TWinControl; const ACursor: HCursor);
var
  LHandle: TGtk4Widget;
begin
  LHandle := Gtk4HandleOf(AWinControl);
  if LHandle <> nil then
    LHandle.SetCursor(PGdkCursor(ACursor));
end;

class procedure TGtk4WSWinControl.SetFont(const AWinControl: TWinControl; const AFont: TFont);
begin
  Invalidate(AWinControl);
end;

class procedure TGtk4WSWinControl.SetPos(const AWinControl: TWinControl; const ALeft, ATop: Integer);
begin
  SetBounds(AWinControl, ALeft, ATop, AWinControl.Width, AWinControl.Height);
end;

class procedure TGtk4WSWinControl.SetSize(const AWinControl: TWinControl; const AWidth, AHeight: Integer);
begin
  SetBounds(AWinControl, AWinControl.Left, AWinControl.Top, AWidth, AHeight);
end;

class procedure TGtk4WSWinControl.SetText(const AWinControl: TWinControl; const AText: String);
var
  LHandle: TGtk4Widget;
begin
  LHandle := Gtk4HandleOf(AWinControl);
  if LHandle is TGtk4Window then
    TGtk4Window(LHandle).SetTitle(AText);
end;

class procedure TGtk4WSWinControl.ShowHide(const AWinControl: TWinControl);
var
  LHandle: TGtk4Widget;
  LVisible: Boolean;
begin
  LHandle := Gtk4HandleOf(AWinControl);
  if LHandle = nil then
    Exit;
  LVisible := AWinControl.HandleObjectShouldBeVisible;
  LHandle.SetVisible(LVisible);
  if LHandle is TGtk4Window then
    LCLSendShowWindowMsg(AWinControl, LVisible);
end;

end.
