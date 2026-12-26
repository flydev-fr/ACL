{%MainUnit ACL.UI.DropTarget.pas}

uses
  LCLIntf,
  Gtk4DragDrop;

type

  { TACLDropTargetHookImpl }

  TACLDropTargetHookImpl = class(TACLDropTargetHook)
  strict private
    FFiles: string;
    FFormats: Integer;
    FTarget: Pointer;
    FText: string;
  protected
    function GetData(AFormat: TClipboardFormat; out AMedium: TStgMedium): Boolean; override;
    function HasData(AFormat: TClipboardFormat): Boolean; override;
    procedure UpdateRegistration(AHandle: TWndHandle; ARegister: Boolean); override;
  public
    destructor Destroy; override;
    function HandleEvent(AEvent: Integer; const APoint: TPoint; AShift: TShiftState;
      AFormats: Integer; const AFiles, AText: string; var AAction: Integer): Boolean;
  end;

  function DropTargetNotify(AData: Pointer; AEvent: Integer; const APoint: TPoint; AShift: TShiftState;
    AFormats: Integer; const AFiles, AText: string; var AAction: Integer): Boolean;
  begin
    try
      Result := TACLDropTargetHookImpl(AData).HandleEvent(AEvent, APoint, AShift, AFormats, AFiles, AText, AAction);
    except
      Result := False;
      Application.HandleException(nil);
    end;
  end;

  { TACLDropTargetHookImpl }

  destructor TACLDropTargetHookImpl.Destroy;
  begin
    Gtk4DropUnregister(FTarget);
    FTarget := nil;
    inherited;
  end;

  function TACLDropTargetHookImpl.GetData(AFormat: TClipboardFormat; out AMedium: TStgMedium): Boolean;
  var
    LData: TBytes;
  begin
    AMedium := Default(TStgMedium);
    if (AFormat = CF_HDROP) and (FFiles <> '') then
      Result := MediumAlloc(PChar(FFiles), Length(FFiles), AMedium)
    else if (AFormat = CF_TEXT) and (FText <> '') then
      Result := MediumAlloc(PChar(FText), Length(FText), AMedium)
    else if (AFormat <> CF_HDROP) and (AFormat <> CF_TEXT) and
      Gtk4DragLocalGet(ClipboardFormatToMimeType(AFormat), LData) then
      Result := MediumAlloc(@LData[0], Length(LData), AMedium)
    else
      Result := False;
  end;

  function TACLDropTargetHookImpl.HandleEvent(AEvent: Integer; const APoint: TPoint; AShift: TShiftState;
    AFormats: Integer; const AFiles, AText: string; var AAction: Integer): Boolean;
  const
    Actions: array[TACLDropAction] of Integer = (Gtk4DragCopy, Gtk4DragMove, Gtk4DragLink);
  var
    LAction: TACLDropAction;
  begin
    Result := False;
    if AEvent = Gtk4DropLeave then
    begin
      HideHint;
      ActiveTarget := nil;
      FFormats := 0;
      Exit;
    end;

    LAction := daCopy;
    if AAction = Gtk4DragMove then
      LAction := daMove;
    if AAction = Gtk4DragLink then
      LAction := daLink;

    Result := True;
    if AEvent = Gtk4DropOver then
    begin
      FFormats := AFormats;
      DoDragOver(APoint, AShift, Result, LAction);
    end
    else
    begin
      FFiles := TrimRight(AFiles);
      FText := AText;
      try
        DoDragOver(APoint, AShift, Result, LAction);
        HideHint;
        if (ActiveTarget <> nil) and Result then
          ActiveTarget.DoDrop(AShift, APoint, LAction);
        ActiveTarget := nil;
      finally
        FFiles := '';
        FText := '';
        FFormats := 0;
      end;
    end;
    AAction := Actions[LAction];
  end;

  function TACLDropTargetHookImpl.HasData(AFormat: TClipboardFormat): Boolean;
  var
    LData: TBytes;
  begin
    if AFormat = CF_HDROP then
      Result := FFormats and Gtk4DropHasFiles <> 0
    else if AFormat = CF_TEXT then
      Result := FFormats and Gtk4DropHasText <> 0
    else
      Result := Gtk4DragLocalGet(ClipboardFormatToMimeType(AFormat), LData);
  end;

  procedure TACLDropTargetHookImpl.UpdateRegistration(AHandle: TWndHandle; ARegister: Boolean);
  begin
    Gtk4DropUnregister(FTarget);
    FTarget := nil;
    if ARegister then
      FTarget := Gtk4DropRegister(AHandle, @DropTargetNotify, Self);
  end;

