{%MainUnit ACL.UI.TrayIcon.pas}

type

  { TACLTrayIconImpl }

  TACLTrayIconImpl = class(TACLTrayIconIntf)
  public
    procedure BalloonHint(const ATitle, AText: string; AIcon: TACLTrayBalloonIcon); override;
    procedure Update; override;
  end;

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

