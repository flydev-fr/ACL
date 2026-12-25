unit Demo.Pages;

interface

uses
  {System.}Classes,
  {System.}Generics.Collections,
  {System.}SysUtils,
  {Vcl.}Controls,
  {Vcl.}Forms,
  ACL.FileFormats.INI,
  ACL.UI.Application,
{$IFDEF FPC}
  ACL.UI.Controls.Base,
{$ENDIF}
  ACL.UI.Controls.Labels,
  ACL.UI.Controls.TabControl,
  ACL.Utils.DPIAware;

type
{$IFDEF FPC}

  { TDemoControlHelper }

  TDemoControlHelper = class helper(TACLControlHelper) for TControl
  strict private
    procedure SetAlignWithMargins(AValue: Boolean);
  public
    property AlignWithMargins: Boolean write SetAlignWithMargins;
  end;

  { TDemoCustomControlHelper }

  TDemoCustomControlHelper = class helper for TACLCustomControl
  strict private
    procedure SetAlignWithMargins(AValue: Boolean);
  public
    property AlignWithMargins: Boolean write SetAlignWithMargins;
  end;

  { TDemoGraphicControlHelper }

  TDemoGraphicControlHelper = class helper for TACLGraphicControl
  strict private
    procedure SetAlignWithMargins(AValue: Boolean);
  public
    property AlignWithMargins: Boolean write SetAlignWithMargins;
  end;
{$ENDIF}

  { IDemoShell }

  // What the main form offers to the pages.
  IDemoShell = interface
  ['{6E0C3B4E-0E1B-4B7B-9D4F-6A1F1D0B7C11}']
    function Config: TACLIniFile;
    // Shows the object's published properties in the Inspector panel.
    procedure Inspect(AObject: TComponent);
    function LayoutFileName: string;
    procedure LayoutLoad;
    procedure LayoutReset;
    procedure LayoutSave;
    // Writes one line to the Output panel.
    procedure Log(const AText: string);
  end;

  { TDemoPage }

  // One tab of the demo. A page builds its controls in code, inside Host.
  TDemoPageClass = class of TDemoPage;
  TDemoPage = class(TComponent)
  strict private
    FHost: TACLPageControlPage;
    FTopOrder: Integer;
  protected
    function AddNote(const AText: string): TACLLabel;
    // Adds a form row: a caption on the left, the control on the right.
    // The label owns the placement of the control (TACLLabel.SubControl).
    function AddRow(AParent: TWinControl; const ACaption: string;
      AControl: TControl; AWidth: Integer = 220; AHeight: Integer = 28): TACLLabel;
    // Docks a control to the top of its parent, below the ones already there.
    procedure AlignTop(AControl: TControl; AParent: TWinControl);
    procedure AppChanged(AChanges: TACLApplicationChanges); virtual;
    procedure Build; virtual; abstract;
    procedure Log(const AText: string);
    // Scales a size given for 96 dpi to the form's current dpi.
    function Scale(AValue: Integer): Integer;
  public
    constructor Create(AHost: TACLPageControlPage); reintroduce; virtual;
    class function Title: string; virtual; abstract;
    property Host: TACLPageControlPage read FHost;
  end;

  { TDemoPages }

  TDemoPages = class
  strict private
    class var FClasses: TList<TDemoPageClass>;
    class var FPages: TList<TDemoPage>;
  public
    class constructor Create;
    class destructor Destroy;
    class procedure AppChanged(AChanges: TACLApplicationChanges);
    class procedure Clear;
    class procedure Populate(APageControl: TACLPageControl);
    class procedure Register(APage: TDemoPageClass);
  end;

var
  // Set by the main form for its lifetime.
  DemoShell: IDemoShell;

implementation

{$IFDEF FPC}

{ TDemoControlHelper }

procedure TDemoControlHelper.SetAlignWithMargins(AValue: Boolean);
var
  LMargins: TACLMargins;
begin
  if not TACLControls.GetMargins(Self, LMargins) then
  begin
    if AValue then
      BorderSpacing.Around := TACLMargins.Default
    else
      BorderSpacing.Around := 0;
  end;
end;

{ TDemoCustomControlHelper }

procedure TDemoCustomControlHelper.SetAlignWithMargins(AValue: Boolean);
begin
  if AValue then
    Margins.All := TACLMargins.Default
  else
    Margins.All := 0;
end;

{ TDemoGraphicControlHelper }

procedure TDemoGraphicControlHelper.SetAlignWithMargins(AValue: Boolean);
begin
  if AValue then
    Margins.All := TACLMargins.Default
  else
    Margins.All := 0;
end;

{$ENDIF}

{ TDemoPage }

constructor TDemoPage.Create(AHost: TACLPageControlPage);
begin
  inherited Create(AHost);
  FHost := AHost;
  Build;
end;

function TDemoPage.AddNote(const AText: string): TACLLabel;
begin
  Result := TACLLabel.Create(Self);
  Result.Caption := AText;
  AlignTop(Result, Host);
end;

function TDemoPage.AddRow(AParent: TWinControl; const ACaption: string;
  AControl: TControl; AWidth, AHeight: Integer): TACLLabel;
begin
  Result := TACLLabel.Create(Self);
  Result.Caption := ACaption;
  // The row is as tall as the label: the label does not grow to fit its sub-control.
  Result.AutoSize := False;
  Result.Height := Scale(AHeight);
  Result.AlignmentVert := taVerticalCenter;
  AlignTop(Result, AParent);
  AControl.Parent := AParent;
  AControl.Width := Scale(AWidth);
  Result.SubControl.Control := AControl;
end;

procedure TDemoPage.AlignTop(AControl: TControl; AParent: TWinControl);
begin
  // Controls are only aligned once the parent has a window: until then the order
  // of alTop controls is the order of their Top values, so each one gets a larger Top.
  Inc(FTopOrder);
  AControl.Top := 10000 + FTopOrder * 100;
  AControl.Parent := AParent;
  AControl.Align := alTop;
  AControl.AlignWithMargins := True;
end;

procedure TDemoPage.AppChanged(AChanges: TACLApplicationChanges);
begin
  // nothing by default
end;

procedure TDemoPage.Log(const AText: string);
begin
  if DemoShell <> nil then
    DemoShell.Log(AText);
end;

function TDemoPage.Scale(AValue: Integer): Integer;
begin
  Result := dpiApply(AValue, GetParentForm(Host).PixelsPerInch);
end;

{ TDemoPages }

class constructor TDemoPages.Create;
begin
  FClasses := TList<TDemoPageClass>.Create;
  FPages := TList<TDemoPage>.Create;
end;

class destructor TDemoPages.Destroy;
begin
  FPages.Free;
  FClasses.Free;
end;

class procedure TDemoPages.AppChanged(AChanges: TACLApplicationChanges);
var
  LPage: TDemoPage;
begin
  for LPage in FPages do
    LPage.AppChanged(AChanges);
end;

class procedure TDemoPages.Clear;
begin
  FPages.Clear;
end;

class procedure TDemoPages.Populate(APageControl: TACLPageControl);
var
  LClass: TDemoPageClass;
begin
  for LClass in FClasses do
    FPages.Add(LClass.Create(APageControl.AddPage(LClass.Title)));
  APageControl.ActiveIndex := 0;
end;

class procedure TDemoPages.Register(APage: TDemoPageClass);
begin
  FClasses.Add(APage);
end;

end.
