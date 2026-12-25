type

  { TIPCServer }

  TIPCServer = class
  public
    constructor Create(const AAppId: string; const ACompanionAppIds: array of string);
    class function TryConnect(const AAppId: string): IACLIPCClient;
  end;

{ TIPCServer }

constructor TIPCServer.Create(const AAppId: string; const ACompanionAppIds: array of string);
begin
end;

class function TIPCServer.TryConnect(const AAppId: string): IACLIPCClient;
begin
  Result := nil;
end;

{ TACLAppAtom }

constructor TACLAppAtom.Create(const AppId: string);
begin
  FSysPath := AppId;
end;

destructor TACLAppAtom.Destroy;
begin
  inherited Destroy;
end;
