unit Demo.Page.Routing;

interface

uses
  {System.}Classes,
  {System.}SysUtils,
  {System.}Types,
  {Vcl.}Controls,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.BindingDiagram,
  ACL.UI.Controls.BindingDiagram.SubClass,
  ACL.UI.Controls.BindingDiagram.Types,
  ACL.UI.Controls.Buttons,
  ACL.UI.Controls.Labels,
  ACL.UI.Controls.Panel,
  Demo.Pages;

type

  { TRoutingPage }

  // An audio routing board: sources on the left, a mixer, outputs on the right.
  // Drag from one pin to another to add a link.
  TRoutingPage = class(TDemoPage)
  strict private
    FDiagram: TACLBindingDiagram;
    FEditable: TACLCheckBox;
    FStatus: TACLLabel;

    function AddButton(AParent: TWinControl; const ACaption: string;
      AOnClick: TNotifyEvent; AWidth: Integer): TACLButton;
    function AddObject(const ACaption: string; X, Y: Integer;
      const AInputs, AOutputs: array of string): TACLBindingDiagramObject;
    procedure Link(ASource: TACLBindingDiagramObject; const ASourcePin: string;
      ATarget: TACLBindingDiagramObject; const ATargetPin: string);
    function PinName(APin: TACLBindingDiagramObjectPin): string;
    procedure Populate;
    procedure UpdateStatus;
    //# Handlers
    procedure HandlerDelete(Sender: TObject);
    procedure HandlerEditable(Sender: TObject);
    procedure HandlerLinkCreated(Sender: TObject; ALink: TACLBindingDiagramLink);
    procedure HandlerLinkCreating(Sender: TObject;
      ASourcePin, ATargetPin: TACLBindingDiagramObjectPin; var AAccept: Boolean);
    procedure HandlerLinkRemoving(Sender: TObject;
      ALink: TACLBindingDiagramLink; var AAccept: Boolean);
    procedure HandlerObjectRemoving(Sender: TObject;
      AObject: TACLBindingDiagramObject; var AAccept: Boolean);
    procedure HandlerReset(Sender: TObject);
    procedure HandlerSelectionChanged(Sender: TObject);
  protected
    procedure Build; override;
  public
    class function Title: string; override;
  end;

implementation

{ TRoutingPage }

class function TRoutingPage.Title: string;
begin
  Result := 'Routing';
end;

function TRoutingPage.AddButton(AParent: TWinControl; const ACaption: string;
  AOnClick: TNotifyEvent; AWidth: Integer): TACLButton;
begin
  Result := TACLButton.Create(Self);
  Result.Left := AParent.ControlCount * 10000; // keeps the creation order for alLeft
  Result.Width := Scale(AWidth);
  Result.Parent := AParent;
  Result.Align := alLeft;
  Result.AlignWithMargins := True;
  Result.Caption := ACaption;
  Result.OnClick := AOnClick;
end;

function TRoutingPage.AddObject(const ACaption: string; X, Y: Integer;
  const AInputs, AOutputs: array of string): TACLBindingDiagramObject;
var
  S: string;
begin
  Result := FDiagram.Data.AddObject(ACaption);
  Result.CanRemove := True; // off by default: the Delete key and DeleteSelectedObject skip the object
  Result.Position := Point(Scale(X), Scale(Y));
  for S in AInputs do
    Result.Add(S, [opmInput]);
  for S in AOutputs do
    Result.Add(S, [opmOutput]);
end;

procedure TRoutingPage.Build;
var
  LBar: TACLPanel;
begin
  LBar := TACLPanel.Create(Self);
  LBar.Height := Scale(32);
  LBar.Borders := [];
  AlignTop(LBar, Host);

  AddButton(LBar, 'Reset', HandlerReset, 80);
  AddButton(LBar, 'Delete selected', HandlerDelete, 120);

  FEditable := TACLCheckBox.Create(Self);
  FEditable.Left := 30000;
  FEditable.Width := Scale(90);
  FEditable.Parent := LBar;
  FEditable.Align := alLeft;
  FEditable.AlignWithMargins := True;
  FEditable.Caption := 'Editable';
  FEditable.Checked := True;
  FEditable.OnClick := HandlerEditable;

  FStatus := TACLLabel.Create(Self);
  FStatus.Parent := LBar;
  FStatus.Align := alClient;
  FStatus.AlignWithMargins := True;
  FStatus.AlignmentVert := taVerticalCenter;

  FDiagram := TACLBindingDiagram.Create(Self);
  FDiagram.Parent := Host;
  FDiagram.Align := alClient;
  FDiagram.OnLinkCreated := HandlerLinkCreated;
  FDiagram.OnLinkCreating := HandlerLinkCreating;
  FDiagram.OnLinkRemoving := HandlerLinkRemoving;
  FDiagram.OnObjectRemoving := HandlerObjectRemoving;
  FDiagram.OnSelectionChanged := HandlerSelectionChanged;

  Populate;
end;

procedure TRoutingPage.Link(ASource: TACLBindingDiagramObject; const ASourcePin: string;
  ATarget: TACLBindingDiagramObject; const ATargetPin: string);
begin
  FDiagram.Data.AddLink(ASource.Find(ASourcePin), ATarget.Find(ATargetPin), [laInput]); // the arrow head is drawn at the target pin
end;

function TRoutingPage.PinName(APin: TACLBindingDiagramObjectPin): string;
begin
  Result := APin.Owner.Caption + '.' + APin.Caption;
end;

procedure TRoutingPage.Populate;
var
  LDeckA, LDeckB, LHeadphones, LMicrophone, LMixer, LRecorder, LSpeakers: TACLBindingDiagramObject;
begin
  FDiagram.Data.BeginUpdate;
  try
    FDiagram.Data.Clear;
    LDeckA := AddObject('Deck A', 20, 20, [], ['Left', 'Right']);
    LDeckB := AddObject('Deck B', 20, 110, [], ['Left', 'Right']);
    LMicrophone := AddObject('Microphone', 20, 200, [], ['Mono']);
    LMixer := AddObject('Mixer', 170, 40,
      ['Channel 1', 'Channel 2', 'Channel 3'], ['Master L', 'Master R', 'Monitor']);
    LSpeakers := AddObject('Speakers', 310, 20, ['Left', 'Right'], []);
    LHeadphones := AddObject('Headphones', 310, 110, ['Stereo'], []);
    LRecorder := AddObject('Recorder', 310, 180, ['Left', 'Right'], []);

    Link(LDeckA, 'Left', LMixer, 'Channel 1');
    Link(LDeckB, 'Left', LMixer, 'Channel 2');
    Link(LMicrophone, 'Mono', LMixer, 'Channel 3');
    Link(LMixer, 'Master L', LSpeakers, 'Left');
    Link(LMixer, 'Master R', LSpeakers, 'Right');
    Link(LMixer, 'Monitor', LHeadphones, 'Stereo');
    // The recorder is left free: link it by hand.
    LRecorder.Hint := 'Drag from a mixer output to one of these pins.';
  finally
    FDiagram.Data.EndUpdate;
  end;
  UpdateStatus;
end;

procedure TRoutingPage.UpdateStatus;
var
  LSelection: string;
begin
  if FDiagram.SelectedObjectAsObject <> nil then
    LSelection := ', selected: ' + FDiagram.SelectedObjectAsObject.Caption
  else if FDiagram.SelectedObjectAsLink <> nil then
    LSelection := Format(', selected: %s -> %s',
      [PinName(FDiagram.SelectedObjectAsLink.Source), PinName(FDiagram.SelectedObjectAsLink.Target)])
  else
    LSelection := '';
  FStatus.Caption := Format('%d devices, %d links%s',
    [FDiagram.Data.ObjectCount, FDiagram.Data.LinkCount, LSelection]);
end;

procedure TRoutingPage.HandlerDelete(Sender: TObject);
begin
  FDiagram.DeleteSelectedObject;
  UpdateStatus;
end;

procedure TRoutingPage.HandlerEditable(Sender: TObject);
var
  LAllow: Boolean;
begin
  LAllow := FEditable.Checked;
  FDiagram.OptionsBehavior.AllowCreateLinks := LAllow;
  FDiagram.OptionsBehavior.AllowDeleteLinks := LAllow;
  FDiagram.OptionsBehavior.AllowDeleteObjects := LAllow;
  FDiagram.OptionsBehavior.AllowEditLinks := LAllow;
  FDiagram.OptionsBehavior.AllowMoveObjects := LAllow;
end;

procedure TRoutingPage.HandlerLinkCreated(Sender: TObject; ALink: TACLBindingDiagramLink);
begin
  Log(Format('Routing: linked %s -> %s', [PinName(ALink.Source), PinName(ALink.Target)]));
  UpdateStatus;
end;

procedure TRoutingPage.HandlerLinkCreating(Sender: TObject;
  ASourcePin, ATargetPin: TACLBindingDiagramObjectPin; var AAccept: Boolean);
begin
  // A device cannot feed itself.
  AAccept := ASourcePin.Owner <> ATargetPin.Owner;
  if not AAccept then
    Log('Routing: a device cannot be linked to itself.');
end;

procedure TRoutingPage.HandlerLinkRemoving(Sender: TObject;
  ALink: TACLBindingDiagramLink; var AAccept: Boolean);
begin
  Log(Format('Routing: unlinked %s -> %s', [PinName(ALink.Source), PinName(ALink.Target)]));
end;

procedure TRoutingPage.HandlerObjectRemoving(Sender: TObject;
  AObject: TACLBindingDiagramObject; var AAccept: Boolean);
begin
  Log('Routing: removed ' + AObject.Caption);
end;

procedure TRoutingPage.HandlerReset(Sender: TObject);
begin
  Populate;
end;

procedure TRoutingPage.HandlerSelectionChanged(Sender: TObject);
begin
  UpdateStatus;
end;

initialization
  TDemoPages.Register(TRoutingPage);
end.
