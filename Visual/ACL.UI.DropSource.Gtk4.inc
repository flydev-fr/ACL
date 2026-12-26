{%MainUnit ACL.UI.DropSource.pas}

uses
  LCLIntf,
  LCLType,
  Gtk4DragDrop;

type

  { TACLDropSourceImpl }

  TACLDropSourceImpl = class(TACLDropSource)
  protected
    procedure ExecuteImpl; override;
  public
    procedure Cancel; override;
  end;

  { TACLDropSourceImpl }

  procedure TACLDropSourceImpl.Cancel;
  begin
    inherited;
    Gtk4DragCancel;
  end;

  procedure TACLDropSourceImpl.ExecuteImpl;
  var
    LActions: Integer;
    LControl: TWinControl;
    LCount: Integer;
    LData: array of TBytes;
    LMedium: TStgMedium;
    LMimes: array of string;
    LProvider: TACLDragDropDataProvider;
    LResult: Integer;
    LText: string;
    I, J: Integer;
  begin
    FDropResult := [];
    LActions := 0;
    if dsaCopy in AllowedActions then
      LActions := LActions or Gtk4DragCopy;
    if dsaMove in AllowedActions then
      LActions := LActions or Gtk4DragMove;
    if dsaLink in AllowedActions then
      LActions := LActions or Gtk4DragLink;

    LControl := Control;
    while (LControl <> nil) and not LControl.Visible do
      LControl := LControl.Parent;
    if (LControl = nil) or not LControl.HandleAllocated then
      Exit;

    LCount := 0;
    LData := nil;
    LMimes := nil;
    SetLength(LData, DataProviders.Count);
    SetLength(LMimes, DataProviders.Count);
    for I := 0 to DataProviders.Count - 1 do
    begin
      LProvider := DataProviders[I];
      if not LProvider.HasData then
        Continue;
      LText := '';
      if LProvider is TACLDragDropDataProviderText then
      begin
        LMimes[LCount] := 'text/plain;charset=utf-8';
        LText := TACLDragDropDataProviderText(LProvider).Text;
      end
      else if (LProvider is TACLDragDropDataProviderFiles) and (LProvider.GetFormat.cfFormat = CF_HDROP) then
      begin
        LMimes[LCount] := 'text/uri-list';
        for J := 0 to TACLDragDropDataProviderFiles(LProvider).Data.Count - 1 do
          LText := LText + TACLDragDropDataProviderFiles(LProvider).Data.Names[J] + #10;
      end
      else
      begin
        LMimes[LCount] := ClipboardFormatToMimeType(LProvider.GetFormat.cfFormat);
        if (LMimes[LCount] <> '') and LProvider.Store(LMedium, LProvider.GetFormat) then
        try
          if LMedium.Size > 1 then
            SetString(LText, PAnsiChar(LMedium.Data), LMedium.Size - 1);
        finally
          ReleaseStgMedium(LMedium);
        end;
        if LText = '' then
          LText := #10;
      end;
      if (LMimes[LCount] = '') or (LText = '') then
        Continue;
      SetLength(LData[LCount], Length(LText));
      Move(LText[1], LData[LCount][0], Length(LText));
      Inc(LCount);
    end;
    if LCount = 0 then
      Exit;
    SetLength(LData, LCount);
    SetLength(LMimes, LCount);

    if Gtk4DragRun(LControl.Handle, LMimes, LData, LActions, LResult) then
    begin
      if LResult and Gtk4DragCopy <> 0 then
        Include(FDropResult, dsaCopy);
      if LResult and Gtk4DragMove <> 0 then
        Include(FDropResult, dsaMove);
      if LResult and Gtk4DragLink <> 0 then
        Include(FDropResult, dsaLink);
    end;
  end;

