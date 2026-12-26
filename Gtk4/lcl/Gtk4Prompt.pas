unit Gtk4Prompt;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, LCLType, gtk4, Gtk4Widgets;

function Gtk4PromptUser(const ACaption, AMessage: string; AButtons: PLongint;
  AButtonCount, ADefaultIndex, AEscapeResult: Longint): Longint;

implementation

type
  TPromptRun = record
    Choice: Integer;
    Done: Boolean;
  end;
  PPromptRun = ^TPromptRun;

const
  ButtonNames: array[idButtonOk..idButtonTryAgain] of string = ('OK', 'Cancel', 'Help', 'Yes', 'No', 'Close', 'Abort',
    'Retry', 'Ignore', 'All', 'Yes to all', 'No to all', 'Open', 'Save', 'Continue', 'Continue', 'Try again');

procedure PromptDone(ASource: PGObject; AResult: PGAsyncResult; AData: gpointer); cdecl;
begin
  PPromptRun(AData)^.Choice := gtk_alert_dialog_choose_finish(PGtkAlertDialog(ASource), AResult, nil);
  PPromptRun(AData)^.Done := True;
end;

function Gtk4PromptUser(const ACaption, AMessage: string; AButtons: PLongint;
  AButtonCount, ADefaultIndex, AEscapeResult: Longint): Longint;
var
  I: Integer;
  LDialog: PGtkAlertDialog;
  LLabels: array of PAnsiChar;
  LNames: array of AnsiString;
  LParent: PGtkWindow;
  LRun: TPromptRun;
begin
  Result := AEscapeResult;
  if AButtonCount <= 0 then
    Exit;
  LDialog := gtk_alert_dialog_new('%s', PAnsiChar(AnsiString(ACaption)));
  gtk_alert_dialog_set_detail(LDialog, PAnsiChar(AnsiString(AMessage)));
  gtk_alert_dialog_set_modal(LDialog, 1);
  SetLength(LNames, AButtonCount);
  SetLength(LLabels, AButtonCount + 1);
  for I := 0 to AButtonCount - 1 do
  begin
    if (AButtons[I] >= Low(ButtonNames)) and (AButtons[I] <= High(ButtonNames)) then
      LNames[I] := ButtonNames[AButtons[I]]
    else
      LNames[I] := IntToStr(AButtons[I]);
    LLabels[I] := PAnsiChar(LNames[I]);
    if AButtons[I] = AEscapeResult then
      gtk_alert_dialog_set_cancel_button(LDialog, I);
  end;
  LLabels[AButtonCount] := nil;
  gtk_alert_dialog_set_buttons(LDialog, @LLabels[0]);
  if (ADefaultIndex >= 0) and (ADefaultIndex < AButtonCount) then
    gtk_alert_dialog_set_default_button(LDialog, ADefaultIndex);
  LParent := nil;
  if Gtk4ActiveWindow <> nil then
    LParent := Gtk4ActiveWindow.Window
  else if (Application.MainForm <> nil) and Application.MainForm.HandleAllocated and
    (TObject(Application.MainForm.Handle) is TGtk4Window) then
    LParent := TGtk4Window(Application.MainForm.Handle).Window;
  LRun.Choice := -1;
  LRun.Done := False;
  gtk_alert_dialog_choose(LDialog, LParent, nil, @PromptDone, @LRun);
  while not LRun.Done do
    g_main_context_iteration(nil, 1);
  g_object_unref(LDialog);
  if (LRun.Choice >= 0) and (LRun.Choice < AButtonCount) then
    Result := AButtons[LRun.Choice];
end;

end.
