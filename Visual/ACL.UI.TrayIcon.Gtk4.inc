{%MainUnit ACL.UI.TrayIcon.pas}

{$IFDEF ACL_FPC_WINDOWS}
uses
  Gtk4Platform,
  Gtk4Widgets;
{$ENDIF}

type

  { TACLTrayIconImpl }

  TACLTrayIconImpl = class(TACLTrayIconIntf)
{$IFDEF ACL_FPC_WINDOWS}
  strict private
    FIcon: PtrUInt;
    FTimestamp: TACLTimestamp;
    FTray: Pointer;
  public
    procedure HandleMessage(AMessage: Integer);
    constructor Create(AIcon: TACLTrayIcon);
    destructor Destroy; override;
    procedure ShowMenu; override;
{$ENDIF}
  public
    procedure BalloonHint(const ATitle, AText: string; AIcon: TACLTrayBalloonIcon); override;
    procedure Update; override;
  end;

{$IFDEF ACL_FPC_WINDOWS}

  procedure TrayIconEvent(AData: Pointer; AMessage: LongInt);
  begin
    try
      TACLTrayIconImpl(AData).HandleMessage(AMessage);
    except
      if Assigned(ApplicationHandleException) then
        ApplicationHandleException(TACLTrayIconImpl(AData));
    end;
  end;

  { TACLTrayIcon }

  class function TACLTrayIcon.Capabilities: TACLTrayIconCapabilities;
  begin
    Result := [ticClick, ticClickMid, ticMove];
  end;

  { TACLTrayIconImpl }

  constructor TACLTrayIconImpl.Create(AIcon: TACLTrayIcon);
  begin
    inherited;
    FTimestamp := TACLThread.Timestamp;
    FTray := Gtk4WinTrayCreate(@TrayIconEvent, Self);
    Update;
  end;

  destructor TACLTrayIconImpl.Destroy;
  begin
    Gtk4WinTrayFree(FTray);
    Gtk4WinDestroyIcon(FIcon);
    inherited;
  end;

  procedure TACLTrayIconImpl.BalloonHint(const ATitle, AText: string; AIcon: TACLTrayBalloonIcon);
  begin
    Gtk4WinTrayBalloon(FTray, UTF8Decode(ATitle), UTF8Decode(AText), Ord(AIcon));
  end;

  procedure TACLTrayIconImpl.HandleMessage(AMessage: Integer);
  begin
    case AMessage of
      $0405:
        CallNotifyEvent(Owner, Owner.OnBallonHintClick);
      WM_LBUTTONDOWN, WM_LBUTTONDBLCLK:
        Owner.MouseDown(mbLeft);
      WM_RBUTTONDOWN, WM_RBUTTONDBLCLK:
        Owner.MouseDown(mbRight);
      WM_MBUTTONDOWN, WM_MBUTTONDBLCLK:
        Owner.MouseDown(mbMiddle);
      WM_LBUTTONUP:
        Owner.MouseUp(mbLeft);
      WM_RBUTTONUP:
        Owner.MouseUp(mbRight);
      WM_MBUTTONUP:
        Owner.MouseUp(mbMiddle);
      WM_MOUSEMOVE:
        if TACLThread.IsTimeout(FTimestamp, 2000) then
          Owner.MouseMove
        else
          FTimestamp := 0;
    end;
  end;

  procedure TACLTrayIconImpl.ShowMenu;
  begin
    if (Owner.PopupMenu <> nil) and (Application.MainForm <> nil) and Application.MainForm.Visible then
      Application.MainForm.BringToFront;
    inherited;
  end;

  procedure TACLTrayIconImpl.Update;
  var
    LIcon: PtrUInt;
  begin
    LIcon := Gtk4IconHandle(ActualIcon, True);
    Gtk4WinTraySet(FTray, LIcon, UTF8Decode(Owner.Hint));
    Gtk4WinDestroyIcon(FIcon);
    FIcon := LIcon;
  end;

{$ELSE}

  { TACLTrayIcon }

  class function TACLTrayIcon.Capabilities: TACLTrayIconCapabilities;
  begin
    Result := [];
  end;

  { TACLTrayIconImpl }

  procedure TACLTrayIconImpl.BalloonHint(const ATitle, AText: string; AIcon: TACLTrayBalloonIcon);
  begin
  end;

  procedure TACLTrayIconImpl.Update;
  begin
  end;

{$ENDIF}
