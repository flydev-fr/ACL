unit Gtk4WSForms;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, LCLType, Controls, Graphics, Forms, WSControls, WSForms, WSLCLClasses, gtk4, Gtk4Frame, Gtk4Platform, Gtk4Widgets,
  Gtk4WSControls;

type
  TGtk4WSCustomForm = class(TWSCustomForm)
  published
    class procedure CloseModal(const ACustomForm: TCustomForm); override;
    class function CreateHandle(const AWinControl: TWinControl; const AParams: TCreateParams): TLCLHandle; override;
    class procedure SetAllowDropFiles(const AForm: TCustomForm; AValue: Boolean); override;
    class procedure SetAlphaBlend(const ACustomForm: TCustomForm; const AlphaBlend: Boolean; const Alpha: Byte); override;
    class procedure SetBorderIcons(const AForm: TCustomForm; const ABorderIcons: TBorderIcons); override;
    class procedure SetFormBorderStyle(const AForm: TCustomForm; const AFormBorderStyle: TFormBorderStyle); override;
    class procedure SetFormStyle(const AForm: TCustomform; const AFormStyle, AOldFormStyle: TFormStyle); override;
    class procedure SetIcon(const AForm: TCustomForm; const Small, Big: HICON); override;
    class procedure SetModalResult(const ACustomForm: TCustomForm; ANewValue: TModalResult); override;
    class procedure SetRealPopupParent(const ACustomForm: TCustomForm; const APopupParent: TCustomForm); override;
    class procedure SetShowInTaskbar(const AForm: TCustomForm; const AValue: TShowInTaskbar); override;
    class procedure SetZPosition(const AWinControl: TWinControl; const APosition: TWSZPosition); override;
    class procedure ShowModal(const ACustomForm: TCustomForm); override;
  end;

implementation

function WindowOf(AForm: TWinControl): TGtk4Window;
var
  LHandle: TGtk4Widget;
begin
  LHandle := Gtk4HandleOf(AForm);
  if (LHandle is TGtk4Window) and (TGtk4Window(LHandle).Window <> nil) then
    Result := TGtk4Window(LHandle)
  else
    Result := nil;
end;

procedure ApplyBorderStyle(AWindow: TGtk4Window; AStyle: TFormBorderStyle);
begin
  gtk_window_set_decorated(AWindow.Window, Ord((AStyle <> bsNone) and not Gtk4FrameSystem));
  gtk_window_set_resizable(AWindow.Window, Ord(AStyle in [bsSizeable, bsSizeToolWin, bsNone]));
end;

class procedure TGtk4WSCustomForm.CloseModal(const ACustomForm: TCustomForm);
begin
  if WindowOf(ACustomForm) <> nil then
    gtk_window_set_modal(WindowOf(ACustomForm).Window, 0);
end;

class function TGtk4WSCustomForm.CreateHandle(const AWinControl: TWinControl; const AParams: TCreateParams): TLCLHandle;
var
  LWindow: TGtk4Window;
begin
  if (AParams.WndParent <> 0) and (AParams.Style and WS_CHILD <> 0) and Gtk4IsHandle(AParams.WndParent) then
    Exit(TLCLHandle(TGtk4Widget.Create(AWinControl, AParams)));
  LWindow := TGtk4Window.Create(AWinControl, AParams);
  ApplyBorderStyle(LWindow, TCustomForm(AWinControl).BorderStyle);
  LWindow.SetMinSize(AWinControl.Constraints.MinWidth, AWinControl.Constraints.MinHeight);
  Result := TLCLHandle(LWindow);
end;

class procedure TGtk4WSCustomForm.SetAllowDropFiles(const AForm: TCustomForm; AValue: Boolean);
begin
end;

class procedure TGtk4WSCustomForm.SetAlphaBlend(const ACustomForm: TCustomForm; const AlphaBlend: Boolean; const Alpha: Byte);
begin
  if WindowOf(ACustomForm) = nil then
    Exit;
  {$IFDEF MSWINDOWS}
  if not Gtk4TranslucentSurfaces then
  begin
    if AlphaBlend then
      WindowOf(ACustomForm).SetWinAlpha(Alpha)
    else
      WindowOf(ACustomForm).SetWinAlpha(255);
    Exit;
  end;
  {$ENDIF}
  if AlphaBlend then
    gtk_widget_set_opacity(PGtkWidget(WindowOf(ACustomForm).Window), Alpha / 255)
  else
    gtk_widget_set_opacity(PGtkWidget(WindowOf(ACustomForm).Window), 1);
end;

class procedure TGtk4WSCustomForm.SetBorderIcons(const AForm: TCustomForm; const ABorderIcons: TBorderIcons);
begin
  if WindowOf(AForm) <> nil then
    gtk_window_set_deletable(WindowOf(AForm).Window, Ord(biSystemMenu in ABorderIcons));
end;

class procedure TGtk4WSCustomForm.SetFormBorderStyle(const AForm: TCustomForm; const AFormBorderStyle: TFormBorderStyle);
begin
  if WindowOf(AForm) <> nil then
    ApplyBorderStyle(WindowOf(AForm), AFormBorderStyle);
end;

class procedure TGtk4WSCustomForm.SetFormStyle(const AForm: TCustomform; const AFormStyle, AOldFormStyle: TFormStyle);
begin
end;

class procedure TGtk4WSCustomForm.SetIcon(const AForm: TCustomForm; const Small, Big: HICON);
begin
  {$IFDEF MSWINDOWS}
  if WindowOf(AForm) <> nil then
  begin
    WindowOf(AForm).UpdateIcon;
    AForm.Invalidate;
  end;
  {$ENDIF}
end;

class procedure TGtk4WSCustomForm.SetModalResult(const ACustomForm: TCustomForm; ANewValue: TModalResult);
begin
end;

class procedure TGtk4WSCustomForm.SetRealPopupParent(const ACustomForm: TCustomForm; const APopupParent: TCustomForm);
begin
  if WindowOf(ACustomForm) = nil then
    Exit;
  if WindowOf(APopupParent) <> nil then
    gtk_window_set_transient_for(WindowOf(ACustomForm).Window, WindowOf(APopupParent).Window)
  else
    gtk_window_set_transient_for(WindowOf(ACustomForm).Window, nil);
end;

class procedure TGtk4WSCustomForm.SetShowInTaskbar(const AForm: TCustomForm; const AValue: TShowInTaskbar);
begin
end;

class procedure TGtk4WSCustomForm.SetZPosition(const AWinControl: TWinControl; const APosition: TWSZPosition);
begin
  if (WindowOf(AWinControl) <> nil) and (APosition = wszpFront) then
    WindowOf(AWinControl).Activate;
end;

class procedure TGtk4WSCustomForm.ShowModal(const ACustomForm: TCustomForm);
begin
  if WindowOf(ACustomForm) = nil then
    Exit;
  gtk_window_set_modal(WindowOf(ACustomForm).Window, 1);
  WindowOf(ACustomForm).Activate;
end;

end.
