unit Gtk4WSDialogs;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Controls, Forms, Dialogs, LCLType, WSDialogs, WSLCLClasses, gtk4, Gtk4Widgets;

type
  TGtk4WSFileDialog = class(TWSFileDialog)
  published
    class function CreateHandle(const ACommonDialog: TCommonDialog): TLCLHandle; override;
    class procedure DestroyHandle(const ACommonDialog: TCommonDialog); override;
    class procedure ShowModal(const ACommonDialog: TCommonDialog); override;
  end;

  TGtk4WSOpenDialog = class(TWSOpenDialog)
  published
    class function CreateHandle(const ACommonDialog: TCommonDialog): TLCLHandle; override;
    class procedure DestroyHandle(const ACommonDialog: TCommonDialog); override;
    class procedure ShowModal(const ACommonDialog: TCommonDialog); override;
  end;

  TGtk4WSSaveDialog = class(TWSSaveDialog)
  published
    class function CreateHandle(const ACommonDialog: TCommonDialog): TLCLHandle; override;
    class procedure DestroyHandle(const ACommonDialog: TCommonDialog); override;
    class procedure ShowModal(const ACommonDialog: TCommonDialog); override;
  end;

  TGtk4WSSelectDirectoryDialog = class(TWSSelectDirectoryDialog)
  published
    class function CreateHandle(const ACommonDialog: TCommonDialog): TLCLHandle; override;
    class procedure DestroyHandle(const ACommonDialog: TCommonDialog); override;
    class procedure ShowModal(const ACommonDialog: TCommonDialog); override;
  end;

implementation

type
  TFileDialogKind = (fkOpen, fkOpenMultiple, fkSave, fkFolder);

  PFileDialogRun = ^TFileDialogRun;
  TFileDialogRun = record
    Dialog: TFileDialog;
    Done: Boolean;
    Kind: TFileDialogKind;
    Names: TStringList;
  end;

procedure AddFile(ARun: PFileDialogRun; AFile: PGFile);
var
  LPath: PAnsiChar;
begin
  if AFile = nil then
    Exit;
  LPath := g_file_get_path(AFile);
  if LPath <> nil then
  begin
    ARun^.Names.Add(LPath);
    g_free(LPath);
  end;
  g_object_unref(AFile);
end;

procedure FileDialogDone(ASource: PGObject; AResult: PGAsyncResult; AData: gpointer); cdecl;
var
  I: Cardinal;
  LCount: Cardinal;
  LList: PGListModel;
  LRun: PFileDialogRun;
begin
  LRun := PFileDialogRun(AData);
  try
    try
      case LRun^.Kind of
        fkOpen:
          AddFile(LRun, gtk_file_dialog_open_finish(PGtkFileDialog(ASource), AResult, nil));
        fkSave:
          AddFile(LRun, gtk_file_dialog_save_finish(PGtkFileDialog(ASource), AResult, nil));
        fkFolder:
          AddFile(LRun, gtk_file_dialog_select_folder_finish(PGtkFileDialog(ASource), AResult, nil));
        fkOpenMultiple:
          begin
            LList := gtk_file_dialog_open_multiple_finish(PGtkFileDialog(ASource), AResult, nil);
            if LList <> nil then
            begin
              LCount := g_list_model_get_n_items(LList);
              I := 0;
              while I < LCount do
              begin
                AddFile(LRun, PGFile(g_list_model_get_item(LList, I)));
                Inc(I);
              end;
              g_object_unref(LList);
            end;
          end;
      end;
    except
      Gtk4HandleException;
    end;
  finally
    LRun^.Done := True;
  end;
end;

procedure ApplyFilters(ADialog: PGtkFileDialog; const AFilter: string; AIndex: Integer);
var
  I: Integer;
  LFilter: PGtkFileFilter;
  LIndex: Integer;
  LMask: string;
  LMasks: TStringList;
  LParts: TStringList;
  LStore: PGListStore;
begin
  if AFilter = '' then
    Exit;
  LParts := TStringList.Create;
  LMasks := TStringList.Create;
  try
    LParts.StrictDelimiter := True;
    LParts.Delimiter := '|';
    LParts.DelimitedText := AFilter;
    LMasks.StrictDelimiter := True;
    LMasks.Delimiter := ';';
    LStore := g_list_store_new(gtk_file_filter_get_type);
    LIndex := 0;
    while LIndex * 2 + 1 < LParts.Count do
    begin
      LFilter := gtk_file_filter_new;
      gtk_file_filter_set_name(LFilter, PAnsiChar(LParts[LIndex * 2]));
      LMasks.DelimitedText := LParts[LIndex * 2 + 1];
      for I := 0 to LMasks.Count - 1 do
      begin
        LMask := Trim(LMasks[I]);
        if LMask = '*.*' then
          LMask := '*';
        if LMask <> '' then
          gtk_file_filter_add_pattern(LFilter, PAnsiChar(LMask));
      end;
      g_list_store_append(LStore, LFilter);
      if LIndex + 1 = AIndex then
        gtk_file_dialog_set_default_filter(ADialog, LFilter);
      g_object_unref(LFilter);
      Inc(LIndex);
    end;
    gtk_file_dialog_set_filters(ADialog, PGListModel(LStore));
    g_object_unref(LStore);
  finally
    LMasks.Free;
    LParts.Free;
  end;
end;

function CreateFileDialog: TLCLHandle;
begin
  Result := TLCLHandle(gtk_file_dialog_new);
end;

procedure DestroyFileDialog(const ACommonDialog: TCommonDialog);
begin
  if ACommonDialog.Handle <> 0 then
    g_object_unref(gpointer(ACommonDialog.Handle));
end;

procedure RunFileDialog(const ACommonDialog: TCommonDialog);
var
  LDialog: PGtkFileDialog;
  LFile: PGFile;
  LFolder: string;
  LParent: PGtkWindow;
  LRun: TFileDialogRun;
  LSource: TFileDialog;
begin
  LSource := ACommonDialog as TFileDialog;
  LDialog := PGtkFileDialog(ACommonDialog.Handle);
  if LDialog = nil then
    Exit;
  LRun.Dialog := LSource;
  LRun.Done := False;
  LRun.Names := TStringList.Create;
  try
    if LSource is TSelectDirectoryDialog then
      LRun.Kind := fkFolder
    else if LSource is TSaveDialog then
      LRun.Kind := fkSave
    else if (LSource is TOpenDialog) and (ofAllowMultiSelect in TOpenDialog(LSource).Options) then
      LRun.Kind := fkOpenMultiple
    else
      LRun.Kind := fkOpen;
    if LSource.Title <> '' then
      gtk_file_dialog_set_title(LDialog, PAnsiChar(LSource.Title));
    gtk_file_dialog_set_modal(LDialog, 1);
    LFolder := LSource.InitialDir;
    if (LFolder = '') and (LSource.FileName <> '') then
      LFolder := ExtractFileDir(LSource.FileName);
    if (LFolder <> '') and DirectoryExists(LFolder) then
    begin
      LFile := g_file_new_for_path(PAnsiChar(LFolder));
      gtk_file_dialog_set_initial_folder(LDialog, LFile);
      g_object_unref(LFile);
    end;
    if (LRun.Kind = fkSave) and (ExtractFileName(LSource.FileName) <> '') then
      gtk_file_dialog_set_initial_name(LDialog, PAnsiChar(ExtractFileName(LSource.FileName)));
    if LRun.Kind <> fkFolder then
      ApplyFilters(LDialog, LSource.Filter, LSource.FilterIndex);
    LParent := nil;
    if Gtk4ActiveWindow <> nil then
      LParent := Gtk4ActiveWindow.Window
    else if (Application.MainForm <> nil) and Application.MainForm.HandleAllocated and
      (TObject(Application.MainForm.Handle) is TGtk4Window) then
      LParent := TGtk4Window(Application.MainForm.Handle).Window;
    case LRun.Kind of
      fkOpen: gtk_file_dialog_open(LDialog, LParent, nil, @FileDialogDone, @LRun);
      fkOpenMultiple: gtk_file_dialog_open_multiple(LDialog, LParent, nil, @FileDialogDone, @LRun);
      fkSave: gtk_file_dialog_save(LDialog, LParent, nil, @FileDialogDone, @LRun);
      fkFolder: gtk_file_dialog_select_folder(LDialog, LParent, nil, @FileDialogDone, @LRun);
    end;
    while not LRun.Done do
      g_main_context_iteration(nil, 1);
    if LRun.Names.Count > 0 then
    begin
      LSource.FileName := LRun.Names[0];
      LSource.Files.Assign(LRun.Names);
      LSource.UserChoice := mrOk;
    end
    else
      LSource.UserChoice := mrCancel;
  finally
    LRun.Names.Free;
  end;
end;

class function TGtk4WSFileDialog.CreateHandle(const ACommonDialog: TCommonDialog): TLCLHandle;
begin
  Result := CreateFileDialog;
end;

class procedure TGtk4WSFileDialog.DestroyHandle(const ACommonDialog: TCommonDialog);
begin
  DestroyFileDialog(ACommonDialog);
end;

class procedure TGtk4WSFileDialog.ShowModal(const ACommonDialog: TCommonDialog);
begin
  RunFileDialog(ACommonDialog);
end;

class function TGtk4WSOpenDialog.CreateHandle(const ACommonDialog: TCommonDialog): TLCLHandle;
begin
  Result := CreateFileDialog;
end;

class procedure TGtk4WSOpenDialog.DestroyHandle(const ACommonDialog: TCommonDialog);
begin
  DestroyFileDialog(ACommonDialog);
end;

class procedure TGtk4WSOpenDialog.ShowModal(const ACommonDialog: TCommonDialog);
begin
  RunFileDialog(ACommonDialog);
end;

class function TGtk4WSSaveDialog.CreateHandle(const ACommonDialog: TCommonDialog): TLCLHandle;
begin
  Result := CreateFileDialog;
end;

class procedure TGtk4WSSaveDialog.DestroyHandle(const ACommonDialog: TCommonDialog);
begin
  DestroyFileDialog(ACommonDialog);
end;

class procedure TGtk4WSSaveDialog.ShowModal(const ACommonDialog: TCommonDialog);
begin
  RunFileDialog(ACommonDialog);
end;

class function TGtk4WSSelectDirectoryDialog.CreateHandle(const ACommonDialog: TCommonDialog): TLCLHandle;
begin
  Result := CreateFileDialog;
end;

class procedure TGtk4WSSelectDirectoryDialog.DestroyHandle(const ACommonDialog: TCommonDialog);
begin
  DestroyFileDialog(ACommonDialog);
end;

class procedure TGtk4WSSelectDirectoryDialog.ShowModal(const ACommonDialog: TCommonDialog);
begin
  RunFileDialog(ACommonDialog);
end;

end.
