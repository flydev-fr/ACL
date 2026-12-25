{%MainUnit ACL.UI.DropSource.pas}

type

  { TACLDropSourceImpl }

  TACLDropSourceImpl = class(TACLDropSource)
  protected
    procedure ExecuteImpl; override;
  end;

  { TACLDropSourceImpl }

  procedure TACLDropSourceImpl.ExecuteImpl;
  begin
    FDropResult := [];
  end;

