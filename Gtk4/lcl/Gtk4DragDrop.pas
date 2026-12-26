unit Gtk4DragDrop;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, gtk4, Gtk4Proc, Gtk4Widgets;

const
  Gtk4DropOver = 0;
  Gtk4DropLeave = 1;
  Gtk4DropDone = 2;
  Gtk4DropHasFiles = 1;
  Gtk4DropHasText = 2;
  Gtk4DragCopy = 1;
  Gtk4DragMove = 2;
  Gtk4DragLink = 4;

type
  TGtk4DropNotify = function(AData: Pointer; AEvent: Integer; const APoint: TPoint; AShift: TShiftState;
    AFormats: Integer; const AFiles, AText: string; var AAction: Integer): Boolean;

function Gtk4DropRegister(AHandle: PtrUInt; ANotify: TGtk4DropNotify; AData: Pointer): Pointer;
procedure Gtk4DropUnregister(ATarget: Pointer);
function Gtk4DragRun(AHandle: PtrUInt; const AMimes: array of string; const AData: array of TBytes;
  AActions: Integer; out AResult: Integer): Boolean;
procedure Gtk4DragCancel;
function Gtk4DragLocalGet(const AMime: string; out AData: TBytes): Boolean;

implementation

const
  TypeString = GType(16 shl 2);
  MimeFiles = 'text/uri-list';
  MimeText = 'text/plain;charset=utf-8';
  MimeWinFiles = 'application/x.windows.CF_HDROP';
  MimeWinText = 'application/x.windows.CF_UNICODETEXT';
  MimeWinIdList = 'application/x.windows.Shell IDList Array';

type
  PDropTarget = ^TDropTarget;
  TDropTarget = record
    Controller: PGtkDropTargetAsync;
    Notify: TGtk4DropNotify;
    Data: Pointer;
    Handle: TGtk4Widget;
    Point: TPoint;
    Shift: TShiftState;
    Action: Integer;
  end;

var
  FDragDone: Boolean;
  FDragActive: Boolean;
  FDragSuccess: Boolean;
  FLocalMimes: array of string;
  FLocalData: array of TBytes;
  FTargets: TFPList;

function Gtk4DragLocalGet(const AMime: string; out AData: TBytes): Boolean;
var
  I: Integer;
begin
  AData := nil;
  if FDragActive then
    for I := 0 to High(FLocalMimes) do
      if SameText(FLocalMimes[I], AMime) then
      begin
        AData := FLocalData[I];
        Exit(Length(AData) > 0);
      end;
  Result := False;
end;

function BytesToText(const AData: TBytes): string;
begin
  SetString(Result, PAnsiChar(@AData[0]), Length(AData));
end;

function DropPoint(ATarget: PDropTarget; AX, AY: Double): TPoint;
begin
  Result := Point(Round(AX), Round(AY));
  if Gtk4IsHandle(PtrUInt(ATarget^.Handle)) then
    Result := Result + ATarget^.Handle.ScreenOrigin;
end;

function DropState(ADrop: PGdkDrop; out AFormats: Integer; out AAction: Integer): TShiftState;
var
  LActions: Integer;
  LData: TBytes;
  LDevice: PGdkDevice;
  LFormats: PGdkContentFormats;
begin
  Result := [];
  AFormats := 0;
  AAction := Gtk4DragCopy;
  if ADrop = nil then
    Exit;
  if FDragActive then
  begin
    if Gtk4DragLocalGet(MimeFiles, LData) then
      AFormats := AFormats or Gtk4DropHasFiles;
    if Gtk4DragLocalGet(MimeText, LData) then
      AFormats := AFormats or Gtk4DropHasText;
  end
  else
  begin
    LFormats := gdk_drop_get_formats(ADrop);
    if LFormats <> nil then
    begin
      if (gdk_content_formats_contain_gtype(LFormats, gdk_file_list_get_type) <> 0) or
        (gdk_content_formats_contain_mime_type(LFormats, MimeFiles) <> 0) or
        (gdk_content_formats_contain_mime_type(LFormats, MimeWinFiles) <> 0) then
        AFormats := AFormats or Gtk4DropHasFiles;
      if (gdk_content_formats_contain_gtype(LFormats, TypeString) <> 0) or
        (gdk_content_formats_contain_mime_type(LFormats, MimeText) <> 0) or
        (gdk_content_formats_contain_mime_type(LFormats, MimeWinText) <> 0) or
        (gdk_content_formats_contain_mime_type(LFormats, 'text/plain') <> 0) then
        AFormats := AFormats or Gtk4DropHasText;
    end;
  end;
  LActions := Integer(gdk_drop_get_actions(ADrop));
  if LActions and Gtk4DragCopy = 0 then
  begin
    if LActions and Gtk4DragMove <> 0 then
      AAction := Gtk4DragMove
    else if LActions and Gtk4DragLink <> 0 then
      AAction := Gtk4DragLink;
  end;
  LDevice := gdk_drop_get_device(ADrop);
  if LDevice <> nil then
    Result := Gtk4ModifiersToShiftState(Cardinal(gdk_device_get_modifier_state(LDevice))) * [ssShift, ssCtrl, ssAlt];
end;

function DropMotion(AController: PGtkDropTargetAsync; ADrop: PGdkDrop; AX, AY: Double;
  ATarget: PDropTarget): GdkDragAction; cdecl;
var
  LAction: Integer;
  LFormats: Integer;
  LShift: TShiftState;
begin
  Result := GdkDragAction(0);
  try
    LShift := DropState(ADrop, LFormats, LAction);
    if ATarget^.Notify(ATarget^.Data, Gtk4DropOver, DropPoint(ATarget, AX, AY), LShift, LFormats, '', '', LAction) then
      Result := GdkDragAction(LAction);
  except
  end;
end;

procedure DropLeave(AController: PGtkDropTargetAsync; ADrop: PGdkDrop; ATarget: PDropTarget); cdecl;
var
  LAction: Integer;
begin
  LAction := 0;
  try
    ATarget^.Notify(ATarget^.Data, Gtk4DropLeave, Point(0, 0), [], 0, '', '', LAction);
  except
  end;
end;

function DropFinish(ATarget: PDropTarget; ADrop: PGdkDrop; AFormats: Integer; const AFiles, AText: string): Boolean;
var
  LAction: Integer;
begin
  Result := False;
  LAction := ATarget^.Action;
  try
    if (FTargets <> nil) and (FTargets.IndexOf(ATarget) >= 0) then
      Result := ATarget^.Notify(ATarget^.Data, Gtk4DropDone, ATarget^.Point, ATarget^.Shift, AFormats,
        AFiles, AText, LAction);
  except
    Result := False;
  end;
  if Result then
    gdk_drop_finish(ADrop, GdkDragAction(LAction))
  else
    gdk_drop_finish(ADrop, GdkDragAction(0));
end;

procedure DropRead(ASource: PGObject; AResult: PGAsyncResult; AData: gpointer); cdecl;
var
  LDrop: PGdkDrop;
  LFiles: string;
  LFormats: Integer;
  LItem: PPointer;
  LPath: PAnsiChar;
  LText: string;
  LValue: PGValue;
begin
  LDrop := PGdkDrop(ASource);
  LFiles := '';
  LText := '';
  LFormats := 0;
  LValue := gdk_drop_read_value_finish(LDrop, AResult, nil);
  if LValue <> nil then
  begin
    if PGType(LValue)^ = gdk_file_list_get_type then
    begin
      LItem := PPointer(gdk_file_list_get_files(g_value_get_boxed(LValue)));
      while LItem <> nil do
      begin
        if LItem^ <> nil then
        begin
          LPath := g_file_get_path(LItem^);
          if LPath <> nil then
          begin
            LFiles := LFiles + LPath + #10;
            g_free(LPath);
          end;
        end;
        LItem := PPointer(LItem[1]);
      end;
      if LFiles <> '' then
        LFormats := Gtk4DropHasFiles;
    end
    else if PGType(LValue)^ = TypeString then
    begin
      LText := g_value_get_string(LValue);
      if LText <> '' then
        LFormats := Gtk4DropHasText;
    end;
  end;
  DropFinish(PDropTarget(AData), LDrop, LFormats, LFiles, LText);
  g_object_unref(LDrop);
end;

function ParseWinFiles(const AData: TBytes): string;
var
  LName: UnicodeString;
  LOffset: Integer;
  LStart: Integer;
  LWide: Boolean;
begin
  Result := '';
  if Length(AData) < 20 then
    Exit;
  LOffset := PLongInt(@AData[0])^;
  LWide := PLongInt(@AData[16])^ <> 0;
  while (LOffset > 0) and (LOffset < Length(AData)) do
  begin
    LStart := LOffset;
    if LWide then
    begin
      while (LOffset + 1 < Length(AData)) and (PWord(@AData[LOffset])^ <> 0) do
        Inc(LOffset, 2);
      if LOffset = LStart then
        Break;
      SetString(LName, PWideChar(@AData[LStart]), (LOffset - LStart) div 2);
      Result := Result + UTF8Encode(LName) + #10;
      Inc(LOffset, 2);
    end
    else
    begin
      while (LOffset < Length(AData)) and (AData[LOffset] <> 0) do
        Inc(LOffset);
      if LOffset = LStart then
        Break;
      Result := Result + AnsiToUtf8(BytesToText(Copy(AData, LStart, LOffset - LStart))) + #10;
      Inc(LOffset);
    end;
  end;
end;

{$IFDEF MSWINDOWS}
function ILCreateFromPathW(APath: PWideChar): Pointer; stdcall; external 'shell32.dll' name 'ILCreateFromPathW';
procedure ILFree(AList: Pointer); stdcall; external 'shell32.dll' name 'ILFree';
function ILGetSize(AList: Pointer): Cardinal; stdcall; external 'shell32.dll' name 'ILGetSize';

function BuildWinIdList(const AData: TBytes): TBytes;
var
  LCount: Integer;
  LItems: array of Pointer;
  LList: TStringList;
  LOffset: Cardinal;
  LSize: Cardinal;
  I: Integer;
begin
  Result := nil;
  LItems := nil;
  LCount := 0;
  LList := TStringList.Create;
  try
    LList.Text := BytesToText(AData);
    SetLength(LItems, LList.Count);
    for I := 0 to LList.Count - 1 do
      if (LList[I] <> '') and (Pos('://', LList[I]) = 0) then
      begin
        LItems[LCount] := ILCreateFromPathW(PWideChar(UTF8Decode(LList[I])));
        if LItems[LCount] <> nil then
          Inc(LCount);
      end;
  finally
    LList.Free;
  end;
  if LCount = 0 then
    Exit;
  LSize := Cardinal(LCount + 2) * 4 + 2;
  for I := 0 to LCount - 1 do
    Inc(LSize, ILGetSize(LItems[I]));
  SetLength(Result, LSize);
  FillChar(Result[0], LSize, 0);
  PCardinal(@Result[0])^ := LCount;
  LOffset := Cardinal(LCount + 2) * 4;
  PCardinal(@Result[4])^ := LOffset;
  Inc(LOffset, 2);
  for I := 0 to LCount - 1 do
  begin
    PCardinal(@Result[8 + I * 4])^ := LOffset;
    LSize := ILGetSize(LItems[I]);
    Move(LItems[I]^, Result[LOffset], LSize);
    Inc(LOffset, LSize);
    ILFree(LItems[I]);
  end;
end;
{$ENDIF}

procedure DropReadRaw(ASource: PGObject; AResult: PGAsyncResult; AData: gpointer); cdecl;
var
  LBuffer: array[0..4095] of Byte;
  LBytes: TBytes;
  LCount: PtrInt;
  LDrop: PGdkDrop;
  LFiles: string;
  LFormats: Integer;
  LMime: PAnsiChar;
  LStream: PGInputStream;
  LText: string;
  LWide: UnicodeString;
begin
  LDrop := PGdkDrop(ASource);
  LFiles := '';
  LText := '';
  LFormats := 0;
  LBytes := nil;
  LMime := nil;
  LStream := gdk_drop_read_finish(LDrop, AResult, @LMime, nil);
  if LStream <> nil then
  begin
    repeat
      LCount := g_input_stream_read(LStream, @LBuffer[0], SizeOf(LBuffer), nil, nil);
      if LCount > 0 then
      begin
        SetLength(LBytes, Length(LBytes) + LCount);
        Move(LBuffer[0], LBytes[Length(LBytes) - LCount], LCount);
      end;
    until LCount <= 0;
    g_input_stream_close(LStream, nil, nil);
    g_object_unref(LStream);
    if (LMime <> nil) and (StrComp(LMime, MimeWinText) = 0) then
    begin
      SetString(LWide, PWideChar(@LBytes[0]), Length(LBytes) div 2);
      if Pos(#0, LWide) > 0 then
        SetLength(LWide, Pos(#0, LWide) - 1);
      LText := UTF8Encode(LWide);
      if LText <> '' then
        LFormats := Gtk4DropHasText;
    end
    else
    begin
      LFiles := ParseWinFiles(LBytes);
      if LFiles <> '' then
        LFormats := Gtk4DropHasFiles;
    end;
  end;
  DropFinish(PDropTarget(AData), LDrop, LFormats, LFiles, LText);
  g_object_unref(LDrop);
end;

function DropDone(AController: PGtkDropTargetAsync; ADrop: PGdkDrop; AX, AY: Double;
  ATarget: PDropTarget): gboolean; cdecl;
var
  LData: TBytes;
  LFiles: string;
  LFormats: Integer;
  LMimes: array[0..1] of PAnsiChar;
  LText: string;
begin
  Result := 1;
  ATarget^.Point := DropPoint(ATarget, AX, AY);
  ATarget^.Shift := DropState(ADrop, LFormats, ATarget^.Action);
  if FDragActive then
  begin
    LFiles := '';
    LText := '';
    if Gtk4DragLocalGet(MimeFiles, LData) then
      LFiles := BytesToText(LData);
    if Gtk4DragLocalGet(MimeText, LData) then
      LText := BytesToText(LData);
    DropFinish(ATarget, ADrop, LFormats, LFiles, LText);
  end
  else if gdk_content_formats_contain_mime_type(gdk_drop_get_formats(ADrop), MimeWinFiles) <> 0 then
  begin
    LMimes[0] := MimeWinFiles;
    LMimes[1] := nil;
    g_object_ref(ADrop);
    gdk_drop_read_async(ADrop, @LMimes[0], G_PRIORITY_DEFAULT, nil, @DropReadRaw, ATarget);
  end
  else if gdk_content_formats_contain_mime_type(gdk_drop_get_formats(ADrop), MimeWinText) <> 0 then
  begin
    LMimes[0] := MimeWinText;
    LMimes[1] := nil;
    g_object_ref(ADrop);
    gdk_drop_read_async(ADrop, @LMimes[0], G_PRIORITY_DEFAULT, nil, @DropReadRaw, ATarget);
  end
  else if LFormats and Gtk4DropHasFiles <> 0 then
  begin
    g_object_ref(ADrop);
    gdk_drop_read_value_async(ADrop, gdk_file_list_get_type, G_PRIORITY_DEFAULT, nil, @DropRead, ATarget);
  end
  else if LFormats and Gtk4DropHasText <> 0 then
  begin
    g_object_ref(ADrop);
    gdk_drop_read_value_async(ADrop, TypeString, G_PRIORITY_DEFAULT, nil, @DropRead, ATarget);
  end
  else
    DropFinish(ATarget, ADrop, 0, '', '');
end;

function Gtk4DropRegister(AHandle: PtrUInt; ANotify: TGtk4DropNotify; AData: Pointer): Pointer;
var
  LTarget: PDropTarget;
begin
  Result := nil;
  if not Gtk4IsHandle(AHandle) or (TGtk4Widget(AHandle).Widget = nil) or not Assigned(ANotify) then
    Exit;
  New(LTarget);
  LTarget^.Notify := ANotify;
  LTarget^.Data := AData;
  LTarget^.Handle := TGtk4Widget(AHandle);
  LTarget^.Point := Point(0, 0);
  LTarget^.Shift := [];
  LTarget^.Action := Gtk4DragCopy;
  LTarget^.Controller := gtk_drop_target_async_new(nil,
    GdkDragAction(Gtk4DragCopy or Gtk4DragMove or Gtk4DragLink));
  Gtk4Connect(LTarget^.Controller, 'drag-enter', @DropMotion, LTarget);
  Gtk4Connect(LTarget^.Controller, 'drag-motion', @DropMotion, LTarget);
  Gtk4Connect(LTarget^.Controller, 'drag-leave', @DropLeave, LTarget);
  Gtk4Connect(LTarget^.Controller, 'drop', @DropDone, LTarget);
  g_object_ref(LTarget^.Controller);
  gtk_widget_add_controller(TGtk4Widget(AHandle).Widget, PGtkEventController(LTarget^.Controller));
  if FTargets = nil then
    FTargets := TFPList.Create;
  FTargets.Add(LTarget);
  Result := LTarget;
end;

procedure Gtk4DropUnregister(ATarget: Pointer);
var
  LTarget: PDropTarget;
  LWidget: PGtkWidget;
begin
  LTarget := PDropTarget(ATarget);
  if (LTarget = nil) or (FTargets = nil) or (FTargets.Remove(LTarget) < 0) then
    Exit;
  g_signal_handlers_disconnect_matched(LTarget^.Controller, G_SIGNAL_MATCH_DATA, 0, 0, nil, nil, LTarget);
  LWidget := gtk_event_controller_get_widget(PGtkEventController(LTarget^.Controller));
  if LWidget <> nil then
    gtk_widget_remove_controller(LWidget, PGtkEventController(LTarget^.Controller));
  g_object_unref(LTarget^.Controller);
  Dispose(LTarget);
end;

function PathsToUriList(const AData: TBytes): TBytes;
var
  LFile: PGFile;
  LList: TStringList;
  LResult: string;
  LUri: PAnsiChar;
  I: Integer;
begin
  LResult := '';
  LList := TStringList.Create;
  try
    LList.Text := BytesToText(AData);
    for I := 0 to LList.Count - 1 do
      if LList[I] <> '' then
      begin
        if Pos('://', LList[I]) > 0 then
          LResult := LResult + LList[I] + #13#10
        else
        begin
          LFile := g_file_new_for_path(PAnsiChar(LList[I]));
          LUri := g_file_get_uri(LFile);
          if LUri <> nil then
          begin
            LResult := LResult + LUri + #13#10;
            g_free(LUri);
          end;
          g_object_unref(LFile);
        end;
      end;
  finally
    LList.Free;
  end;
  Result := nil;
  SetLength(Result, Length(LResult));
  if LResult <> '' then
    Move(LResult[1], Result[0], Length(LResult));
end;

procedure DragPerformed(ADrag: PGdkDrag; AData: Pointer); cdecl;
begin
  FDragSuccess := True;
end;

procedure DragFinished(ADrag: PGdkDrag; AData: Pointer); cdecl;
begin
  FDragDone := True;
end;

procedure DragCancelled(ADrag: PGdkDrag; AReason: Integer; AData: Pointer); cdecl;
begin
  FDragSuccess := False;
  FDragDone := True;
end;

procedure Gtk4DragCancel;
begin
  if FDragActive then
  begin
    FDragSuccess := False;
    FDragDone := True;
  end;
end;

function Gtk4DragRun(AHandle: PtrUInt; const AMimes: array of string; const AData: array of TBytes;
  AActions: Integer; out AResult: Integer): Boolean;
var
  I: Integer;
  LBytes: PGBytes;
  LContent: PGdkContentProvider;
  LCount: Integer;
  LDevice: PGdkDevice;
  LDrag: PGdkDrag;
  LNative: PGtkNative;
  LProviders: array of PGdkContentProvider;
  LSurface: PGdkSurface;
  LWidget: PGtkWidget;
  LX: Double;
  LY: Double;
  LPayload: TBytes;
begin
  Result := False;
  AResult := 0;
  if FDragActive or not Gtk4IsHandle(AHandle) or (Length(AMimes) = 0) or (Length(AMimes) <> Length(AData)) then
    Exit;
  LWidget := TGtk4Widget(AHandle).Widget;
  if LWidget = nil then
    Exit;
  LNative := gtk_widget_get_native(LWidget);
  if LNative = nil then
    Exit;
  LSurface := gtk_native_get_surface(LNative);
  LDevice := gdk_seat_get_pointer(gdk_display_get_default_seat(gtk_widget_get_display(LWidget)));
  if (LSurface = nil) or (LDevice = nil) then
    Exit;
  LProviders := nil;
  SetLength(LProviders, Length(AMimes) + 1);
  LCount := 0;
  for I := 0 to High(AMimes) do
    if Length(AData[I]) > 0 then
    begin
      if SameText(AMimes[I], MimeFiles) then
        LPayload := PathsToUriList(AData[I])
      else
        LPayload := AData[I];
      if Length(LPayload) = 0 then
        Continue;
      LBytes := g_bytes_new(@LPayload[0], Length(LPayload));
      LProviders[LCount] := gdk_content_provider_new_for_bytes(PAnsiChar(AMimes[I]), LBytes);
      g_bytes_unref(LBytes);
      Inc(LCount);
      {$IFDEF MSWINDOWS}
      if SameText(AMimes[I], MimeFiles) then
      begin
        LPayload := BuildWinIdList(AData[I]);
        if Length(LPayload) > 0 then
        begin
          LBytes := g_bytes_new(@LPayload[0], Length(LPayload));
          LProviders[LCount] := gdk_content_provider_new_for_bytes(MimeWinIdList, LBytes);
          g_bytes_unref(LBytes);
          Inc(LCount);
        end;
      end;
      {$ENDIF}
    end;
  if LCount = 0 then
    Exit;
  LContent := gdk_content_provider_new_union(@LProviders[0], LCount);
  LX := 0;
  LY := 0;
  gdk_surface_get_device_position(LSurface, LDevice, @LX, @LY, nil);
  FDragDone := False;
  FDragSuccess := False;
  LDrag := gdk_drag_begin(LSurface, LDevice, LContent, GdkDragAction(AActions), LX, LY);
  g_object_unref(LContent);
  if LDrag = nil then
    Exit;
  SetLength(FLocalMimes, Length(AMimes));
  SetLength(FLocalData, Length(AData));
  for I := 0 to High(AMimes) do
  begin
    FLocalMimes[I] := AMimes[I];
    FLocalData[I] := AData[I];
  end;
  FDragActive := True;
  try
    Gtk4Connect(LDrag, 'drop-performed', @DragPerformed, nil);
    Gtk4Connect(LDrag, 'dnd-finished', @DragFinished, nil);
    Gtk4Connect(LDrag, 'cancel', @DragCancelled, nil);
    while not FDragDone do
      g_main_context_iteration(nil, 1);
    Result := FDragSuccess;
    if Result then
      AResult := Integer(gdk_drag_get_selected_action(LDrag));
    gdk_drag_drop_done(LDrag, Ord(Result));
  finally
    FDragActive := False;
    FLocalMimes := nil;
    FLocalData := nil;
    g_signal_handlers_disconnect_matched(LDrag, G_SIGNAL_MATCH_FUNC, 0, 0, nil, @DragPerformed, nil);
    g_signal_handlers_disconnect_matched(LDrag, G_SIGNAL_MATCH_FUNC, 0, 0, nil, @DragFinished, nil);
    g_signal_handlers_disconnect_matched(LDrag, G_SIGNAL_MATCH_FUNC, 0, 0, nil, @DragCancelled, nil);
    g_object_unref(LDrag);
  end;
end;

finalization
  FreeAndNil(FTargets);

end.
