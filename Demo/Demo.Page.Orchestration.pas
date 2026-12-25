unit Demo.Page.Orchestration;

interface

uses
{$IFDEF FPC}
  LCLIntf,
  LCLType,
  LMessages,
{$ELSE}
  {Winapi.}Windows,
{$ENDIF}
  {Winapi.}Messages,{$IFDEF ACL_FPC_WINDOWS} ACL.Utils.Messages,{$ENDIF}
  {System.}Classes,
  {System.}Generics.Collections,
  {System.}Math,
  {System.}StrUtils,
  {System.}SysUtils,
  {System.}TypInfo,
  {System.}Types,
  System.UITypes,
  {Vcl.}Controls,
  {Vcl.}Forms,
  {Vcl.}Menus,
  ACL.Threading,
  ACL.Timers,
  ACL.UI.Application,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.Buttons,
  ACL.UI.Controls.FlowDiagram,
  ACL.UI.Controls.FlowDiagram.Types,
  ACL.UI.Controls.FlowPalette,
  ACL.UI.Controls.Labels,
  ACL.UI.Controls.Panel,
  ACL.UI.Controls.TabControl,
  ACL.UI.Menus,
  Demo.Pages;

type

  { TFlowNodeProxy }

  // What the Inspector panel shows for the selected card: it lists published properties
  // of a component, and a card of the flow is a plain object.
  TFlowNodeProxy = class(TComponent)
  strict private
    FNode: TACLFlowNode;
    function GetBadge: string;
    function GetCollapsed: Boolean;
    function GetEnabled: Boolean;
    function GetFooterText: string;
    function GetId: string;
    function GetKind: TACLFlowNodeKind;
    function GetState: TACLFlowNodeState;
    function GetSubtitle: string;
    function GetTitle: string;
    function GetWidth: Integer;
    procedure SetBadge(const AValue: string);
    procedure SetCollapsed(AValue: Boolean);
    procedure SetEnabled(AValue: Boolean);
    procedure SetFooterText(const AValue: string);
    procedure SetId(const AValue: string);
    procedure SetKind(AValue: TACLFlowNodeKind);
    procedure SetState(AValue: TACLFlowNodeState);
    procedure SetSubtitle(const AValue: string);
    procedure SetTitle(const AValue: string);
    procedure SetWidth(AValue: Integer);
  public
    constructor Create(AOwner: TComponent; ANode: TACLFlowNode); reintroduce;
  published
    property Badge: string read GetBadge write SetBadge;
    property Collapsed: Boolean read GetCollapsed write SetCollapsed;
    property Enabled: Boolean read GetEnabled write SetEnabled;
    property FooterText: string read GetFooterText write SetFooterText;
    property Id: string read GetId write SetId;
    property Kind: TACLFlowNodeKind read GetKind write SetKind;
    property State: TACLFlowNodeState read GetState write SetState;
    property Subtitle: string read GetSubtitle write SetSubtitle;
    property Title: string read GetTitle write SetTitle;
    property Width: Integer read GetWidth write SetWidth;
  end;

  { TOrchestrationPage }

  // An orchestration of agents drawn with TACLFlowDiagram: a trigger, a planner, a router,
  // two workers with a tool and an MCP server each, a human approval and an output.
  // The cards are built with the public API (see the Preset* methods): copy them.
  // "Run" is a fake: a timer walks the graph, sets the state of the cards and animates the links.
  // The list on the left is a TACLFlowPalette: drag a kind onto the canvas, or double-click it.
  // Start the demo with -orchestration to open this tab; -flow:command;command... runs the
  // test commands of TestCommand after the first show (hint=planner, menu=canvas, zoom=75...).
  TOrchestrationPage = class(TDemoPage)
  strict private type
    TRunInfo = record
      Start: Int64;
      Duration: Integer;
      CalleesStarted: Boolean;
    end;
  strict private
    FFail: TACLCheckBox;
    FFitOnResize: Boolean;
    FFlow: TACLFlowDiagram;
    FGlow: TACLCheckBox;
    FGradient: TACLCheckBox;
    FLinkMode: TACLFlowLinkAnimation;
    FLinks: TACLButton;
    FAnimations: TACLButton;
    FMenu: TACLPopupMenu;
    FPalette: TACLFlowPalette;
    FPaletteButton: TACLButton;
    FPaletteMode: Integer;
    FTestCommands: TStringList;
    FTestNoPopup: Boolean;
    FTestTimer: TACLTimer;
    FTestWait: Int64;
    FProxy: TFlowNodeProxy;
    FReadOnly: TACLCheckBox;
    FRender: TACLButton;
    FRouting: TACLButton;
    FDragButton: TACLButton;
    FRun: TDictionary<string, TRunInfo>;
    FRunStart: Int64;
    FRunTimer: TACLTimer;
    FSaved: string;
    FStatus: TACLLabel;
    FStatusTimer: TACLTimer;
    FStress: Boolean;

    function NewBar: TACLPanel;
    function NewButton(ABar: TACLPanel; const ACaption: string; AOnClick: TNotifyEvent; AWidth: Integer): TACLButton;
    function NewCheckBox(ABar: TACLPanel; const ACaption: string; AOnClick: TNotifyEvent; AWidth: Integer): TACLCheckBox;
    //# Cards. Build* fills a card that exists: the palette hands one over, Preset* makes one.
    procedure BuildAgent(ANode: TACLFlowNode; const AModel, APrompt: string; const ATools: array of string);
    procedure BuildApproval(ANode: TACLFlowNode; const AWho: string);
    procedure BuildMcp(ANode: TACLFlowNode; const AAddress: string; const ATools: array of string);
    procedure BuildOutput(ANode: TACLFlowNode; const AChannel: string);
    procedure BuildRouter(ANode: TACLFlowNode; const AConditions: array of string);
    procedure BuildTool(ANode: TACLFlowNode; const AName: string; const AArguments: array of string);
    procedure BuildTrigger(ANode: TACLFlowNode; const ASource: string);
    function PresetAgent(const AId, ATitle, AModel, APrompt: string; const ATools: array of string): TACLFlowNode;
    function PresetApproval(const AId, ATitle, AWho: string): TACLFlowNode;
    function PresetMcp(const AId, ATitle, AAddress: string; const ATools: array of string): TACLFlowNode;
    function PresetOutput(const AId, ATitle, AChannel: string): TACLFlowNode;
    function PresetRouter(const AId, ATitle: string; const AConditions: array of string): TACLFlowNode;
    function PresetTool(const AId, ATitle, AName: string; const AArguments: array of string): TACLFlowNode;
    function PresetTrigger(const AId, ATitle, ASource: string): TACLFlowNode;
    procedure Link(const ASource, ASourcePort, ATarget, ATargetPort: string; const ACaption: string = '');
    procedure DropProxy;
    procedure Populate;
    procedure PopulateStress;
    procedure FirstShow;
    //# Fake run
    function ActiveAnimation: TACLFlowLinkAnimation;
    function IsCallee(ANode: TACLFlowNode): Boolean;
    procedure NodeFinish(ANode: TACLFlowNode; AFailed: Boolean; const AStatus: string);
    procedure NodeStart(ANode: TACLFlowNode);
    procedure RunStop;
    procedure SetLinkActive(ALink: TACLFlowLink; AActive: Boolean);
    procedure UpdateStatus;
    procedure UpdateRenderCaption;
    //# Test commands
    function TestFindLink(const AText: string): TACLFlowLink;
    function TestPoint(const ATarget: string; out APoint: TPoint): Boolean;
    procedure TestCheckRouting;
    procedure TestCommand(const ACommand: string);
    procedure TestHint(const ATarget: string);
    procedure HandlerTestTimer(Sender: TObject);
    //# Handlers
    procedure HandlerAnimations(Sender: TObject);
    procedure HandlerAutoLayout(Sender: TObject);
    procedure HandlerCanLink(Sender: TObject; ASource, ATarget: TACLFlowPort; var AAllow: Boolean);
    procedure HandlerChanged(Sender: TObject);
    procedure HandlerClear(Sender: TObject);
    procedure HandlerContextMenu(Sender: TObject; const AHitTest: TACLFlowHitTest;
      const AScreenPos: TPoint; var AHandled: Boolean);
    procedure HandlerFlowMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure HandlerFlowResize(Sender: TObject);
    procedure HandlerFieldChanged(Sender: TObject; AField: TACLFlowField);
    procedure HandlerFieldChanging(Sender: TObject; AField: TACLFlowField; var AValue: string; var AAllow: Boolean);
    procedure HandlerGetFieldChoices(Sender: TObject; AField: TACLFlowField; AChoices: TStrings);
    procedure HandlerGetNodeHint(Sender: TObject; ANode: TACLFlowNode; var AHint: string);
    procedure HandlerGlow(Sender: TObject);
    procedure HandlerGradient(Sender: TObject);
    procedure HandlerLinkCreated(Sender: TObject; ALink: TACLFlowLink);
    procedure HandlerLinkDeleted(Sender: TObject; ALink: TACLFlowLink);
    procedure HandlerLinks(Sender: TObject);
    procedure HandlerLoad(Sender: TObject);
    procedure HandlerMenuClick(Sender: TObject);
    procedure HandlerNodeDblClick(Sender: TObject; ANode: TACLFlowNode);
    procedure HandlerNodeRename(Sender: TObject; ANode: TACLFlowNode; var ATitle: string; var AAllow: Boolean);
    procedure HandlerPalette(Sender: TObject);
    procedure HandlerPaletteCreateNode(Sender: TObject; AKind: TACLFlowPaletteKind; ANode: TACLFlowNode);
    procedure HandlerPaletteNodeAdded(Sender: TObject; AKind: TACLFlowPaletteKind; ANode: TACLFlowNode);
    procedure HandlerReadOnly(Sender: TObject);
    procedure HandlerRender(Sender: TObject);
    procedure HandlerReset(Sender: TObject);
    procedure HandlerRouting(Sender: TObject);
    procedure HandlerBackgroundDrag(Sender: TObject);
    procedure HandlerRun(Sender: TObject);
    procedure HandlerRunTimer(Sender: TObject);
    procedure HandlerSave(Sender: TObject);
    procedure HandlerSelectionChanged(Sender: TObject);
    procedure HandlerStatusTimer(Sender: TObject);
    procedure HandlerStress(Sender: TObject);
    procedure HandlerZoomToFit(Sender: TObject);
  protected
    procedure AppChanged(AChanges: TACLApplicationChanges); override;
    procedure Build; override;
  public
    destructor Destroy; override;
    class function Title: string; override;
  end;

implementation

const
  LinkModeNames: array[TACLFlowLinkAnimation] of string = ('none', 'dashes', 'gradient', 'particles');
  Models: array[0..3] of string = ('fable-5-2', 'opus-5-5', 'sonnet-5', 'haiku-5');
  KnownTools: array[0..5] of string = ('search_docs', 'create_ticket', 'refund', 'lookup_invoice', 'send_mail', 'run_sql');
  // What the "..." button and the right click offer; the tag of the menu item.
  MenuRename = 1;
  MenuCollapse = 2;
  MenuDisable = 3;
  MenuDuplicate = 4;
  MenuDelete = 5;

{ TFlowNodeProxy }

constructor TFlowNodeProxy.Create(AOwner: TComponent; ANode: TACLFlowNode);
begin
  inherited Create(AOwner);
  FNode := ANode;
end;

function TFlowNodeProxy.GetBadge: string;
begin
  Result := FNode.Badge;
end;

function TFlowNodeProxy.GetCollapsed: Boolean;
begin
  Result := FNode.Collapsed;
end;

function TFlowNodeProxy.GetEnabled: Boolean;
begin
  Result := FNode.Enabled;
end;

function TFlowNodeProxy.GetFooterText: string;
begin
  Result := FNode.FooterText;
end;

function TFlowNodeProxy.GetId: string;
begin
  Result := FNode.Id;
end;

function TFlowNodeProxy.GetKind: TACLFlowNodeKind;
begin
  Result := FNode.Kind;
end;

function TFlowNodeProxy.GetState: TACLFlowNodeState;
begin
  Result := FNode.State;
end;

function TFlowNodeProxy.GetSubtitle: string;
begin
  Result := FNode.Subtitle;
end;

function TFlowNodeProxy.GetTitle: string;
begin
  Result := FNode.Title;
end;

function TFlowNodeProxy.GetWidth: Integer;
begin
  Result := FNode.Width;
end;

procedure TFlowNodeProxy.SetBadge(const AValue: string);
begin
  FNode.Badge := AValue;
end;

procedure TFlowNodeProxy.SetCollapsed(AValue: Boolean);
begin
  FNode.Collapsed := AValue;
end;

procedure TFlowNodeProxy.SetEnabled(AValue: Boolean);
begin
  FNode.Enabled := AValue;
end;

procedure TFlowNodeProxy.SetFooterText(const AValue: string);
begin
  FNode.FooterText := AValue;
end;

procedure TFlowNodeProxy.SetId(const AValue: string);
begin
  // read-only: the id is given when the card is created
end;

procedure TFlowNodeProxy.SetKind(AValue: TACLFlowNodeKind);
begin
  FNode.Kind := AValue;
end;

procedure TFlowNodeProxy.SetState(AValue: TACLFlowNodeState);
begin
  FNode.SetState(AValue);
end;

procedure TFlowNodeProxy.SetSubtitle(const AValue: string);
begin
  FNode.Subtitle := AValue;
end;

procedure TFlowNodeProxy.SetTitle(const AValue: string);
begin
  FNode.Title := AValue;
end;

procedure TFlowNodeProxy.SetWidth(AValue: Integer);
begin
  FNode.Width := AValue;
end;

{ TOrchestrationPage }

class function TOrchestrationPage.Title: string;
begin
  Result := 'Orchestration';
end;

destructor TOrchestrationPage.Destroy;
begin
  TACLMainThread.Unsubscribe(Self);
  FreeAndNil(FTestTimer);
  FreeAndNil(FTestCommands);
  FreeAndNil(FRunTimer);
  FreeAndNil(FStatusTimer);
  FreeAndNil(FRun);
  inherited;
end;

procedure TOrchestrationPage.AppChanged(AChanges: TACLApplicationChanges);
begin
  // The control follows the theme and the scale by itself: nothing to do here but say so.
  if acDarkMode in AChanges then
    Log('Orchestration: theme changed, the flow picked its colours again.');
end;

function TOrchestrationPage.NewBar: TACLPanel;
begin
  Result := TACLPanel.Create(Self);
  Result.Height := Scale(32);
  Result.Borders := [];
  AlignTop(Result, Host);
end;

function TOrchestrationPage.NewButton(ABar: TACLPanel; const ACaption: string;
  AOnClick: TNotifyEvent; AWidth: Integer): TACLButton;
begin
  Result := TACLButton.Create(Self);
  Result.Left := ABar.ControlCount * 10000; // keeps the creation order for alLeft
  Result.Width := Scale(AWidth);
  Result.Parent := ABar;
  Result.Align := alLeft;
  Result.AlignWithMargins := True;
  Result.Caption := ACaption;
  Result.OnClick := AOnClick;
end;

function TOrchestrationPage.NewCheckBox(ABar: TACLPanel; const ACaption: string;
  AOnClick: TNotifyEvent; AWidth: Integer): TACLCheckBox;
begin
  Result := TACLCheckBox.Create(Self);
  Result.Left := ABar.ControlCount * 10000;
  Result.Width := Scale(AWidth);
  Result.Parent := ABar;
  Result.Align := alLeft;
  Result.AlignWithMargins := True;
  Result.Caption := ACaption;
  Result.OnClick := AOnClick;
end;

procedure TOrchestrationPage.Build;
var
  LBar: TACLPanel;

  procedure AddMenuItem(const ACaption: string; ATag: Integer);
  var
    LItem: TMenuItem;
  begin
    LItem := FMenu.CreateMenuItem;
    LItem.Caption := ACaption;
    LItem.Tag := ATag;
    LItem.OnClick := HandlerMenuClick;
    FMenu.Items.Add(LItem);
  end;

begin
  FRun := TDictionary<string, TRunInfo>.Create;
  FLinkMode := flaNone;
  FFitOnResize := True;

  LBar := NewBar;
  NewButton(LBar, 'Auto layout', HandlerAutoLayout, 84);
  NewButton(LBar, 'Zoom to fit', HandlerZoomToFit, 84);
  NewButton(LBar, 'Run', HandlerRun, 56);
  NewButton(LBar, 'Reset', HandlerReset, 56);
  FFail := NewCheckBox(LBar, 'Fail a branch', nil, 100);
  FReadOnly := NewCheckBox(LBar, 'Read-only', HandlerReadOnly, 86);

  LBar := NewBar;
  NewButton(LBar, 'Save', HandlerSave, 52);
  NewButton(LBar, 'Clear', HandlerClear, 52);
  NewButton(LBar, 'Load', HandlerLoad, 52);
  NewButton(LBar, 'Stress test', HandlerStress, 84);
  FAnimations := NewButton(LBar, 'Motion: system', HandlerAnimations, 112);
  FRender := NewButton(LBar, 'Render: auto', HandlerRender, 160);

  LBar := NewBar;
  FLinks := NewButton(LBar, 'Links: none', HandlerLinks, 116);
  FGradient := NewCheckBox(LBar, 'Gradient', HandlerGradient, 78);
  FGradient.Checked := True;
  FGlow := NewCheckBox(LBar, 'Glow', HandlerGlow, 58);
  FRouting := NewButton(LBar, 'Routing: curved', HandlerRouting, 130);
  FPaletteButton := NewButton(LBar, 'Palette: wide', HandlerPalette, 110);
  FDragButton := NewButton(LBar, 'Drag: select', HandlerBackgroundDrag, 110);

  FStatus := TACLLabel.Create(Self);
  FStatus.AutoSize := False;
  FStatus.Height := Scale(20);
  AlignTop(FStatus, Host);

  // The palette lists what the application can build; OnCreateNode builds it.
  FPalette := TACLFlowPalette.Create(Self);
  FPalette.Width := Scale(204);
  FPalette.Parent := Host;
  FPalette.Align := alLeft;
  FPalette.AlignWithMargins := True;
  FPalette.ShowHint := True;
  FPalette.Kinds.Add(fnkTrigger, 'trigger', 'Trigger', 'Starts the flow');
  FPalette.Kinds.Add(fnkAgent, 'agent', 'Agent', 'A model with its tools');
  FPalette.Kinds.Add(fnkTool, 'tool', 'Tool', 'A function to call');
  FPalette.Kinds.Add(fnkDataSource, 'mcp', 'MCP server', 'Tools over MCP');
  FPalette.Kinds.Add(fnkRouter, 'router', 'Router', 'Branches on a condition');
  FPalette.Kinds.Add(fnkApproval, 'approval', 'Human approval', 'Waits for somebody');
  FPalette.Kinds.Add(fnkGroup, 'group', 'Sub-flow', 'A flow as one card');
  FPalette.Kinds.Add(fnkOutput, 'output', 'Output', 'Sends the answer');
  FPalette.OnCreateNode := HandlerPaletteCreateNode;
  FPalette.OnNodeAdded := HandlerPaletteNodeAdded;

  FFlow := TACLFlowDiagram.Create(Self);
  FFlow.Parent := Host;
  FFlow.Align := alClient;
  FPalette.Diagram := FFlow;
  FFlow.ShowHint := True;
  FFlow.OnMouseDown := HandlerFlowMouseDown;
  FFlow.OnResize := HandlerFlowResize;
  FFlow.OnCanLink := HandlerCanLink;
  FFlow.OnChanged := HandlerChanged;
  FFlow.OnContextMenu := HandlerContextMenu;
  FFlow.OnFieldChanged := HandlerFieldChanged;
  FFlow.OnFieldChanging := HandlerFieldChanging;
  FFlow.OnGetFieldChoices := HandlerGetFieldChoices;
  FFlow.OnGetNodeHint := HandlerGetNodeHint;
  FFlow.OnLinkCreated := HandlerLinkCreated;
  FFlow.OnLinkDeleted := HandlerLinkDeleted;
  FFlow.OnNodeDblClick := HandlerNodeDblClick;
  FFlow.OnNodeRename := HandlerNodeRename;
  FFlow.OnSelectionChanged := HandlerSelectionChanged;

  // The control builds no menu: it tells where one is wanted.
  FMenu := TACLPopupMenu.Create(Self);
  AddMenuItem('Rename', MenuRename);
  AddMenuItem('Collapse / expand', MenuCollapse);
  AddMenuItem('Enable / disable', MenuDisable);
  AddMenuItem('Duplicate', MenuDuplicate);
  AddMenuItem('Delete', MenuDelete);

  FRunTimer := TACLTimer.CreateEx(HandlerRunTimer, 100);
  FRunTimer.Enabled := False;
  FStatusTimer := TACLTimer.CreateEx(HandlerStatusTimer, 500);
  FStatusTimer.Enabled := True;

  Populate;
  // The page has no window yet: the zoom needs the size of the view.
  TACLMainThread.RunPostponed(FirstShow, Self);
end;

procedure TOrchestrationPage.FirstShow;
var
  LParam: Integer;
begin
  for LParam := 1 to ParamCount do
  begin
    if SameText(ParamStr(LParam), '-orchestration') then
      (Host.Parent as TACLPageControl).ActivePage := Host;
    // -flow:zoom=75;edit=planner.model runs test commands, one each tenth of a second.
    if SameText(Copy(ParamStr(LParam), 1, 6), '-flow:') then
    begin
      FTestCommands := TStringList.Create;
      FTestCommands.StrictDelimiter := True;
      FTestCommands.Delimiter := ';';
      FTestCommands.DelimitedText := Copy(ParamStr(LParam), 7, MaxInt);
      FTestNoPopup := True;
    end;
  end;
  FFlow.HandleNeeded;
  FFlow.ZoomToFit;
  UpdateRenderCaption;
  UpdateStatus;
  if FTestCommands <> nil then
  begin
    // The window takes its place first: the commands start half a second later.
    FTestWait := Int64(acFlowTicks) + 500;
    FTestTimer := TACLTimer.CreateEx(HandlerTestTimer, 100);
    FTestTimer.Enabled := True;
  end;
end;

{$REGION ' Cards '}

function TOrchestrationPage.PresetAgent(const AId, ATitle, AModel, APrompt: string;
  const ATools: array of string): TACLFlowNode;
begin
  Result := FFlow.Data.AddNode(fnkAgent, ATitle, AId);
  BuildAgent(Result, AModel, APrompt, ATools);
end;

procedure TOrchestrationPage.BuildAgent(ANode: TACLFlowNode; const AModel, APrompt: string;
  const ATools: array of string);
var
  LField: TACLFlowField;
begin
  ANode.Subtitle := AModel;
  ANode.Hint := 'An agent: a model, a system prompt and the tools it may call.';
  ANode.AddInput('in').DataType := 'flow';
  ANode.AddOutput('out').DataType := 'flow';
  ANode.Fields.AddChoice('model', 'Model', AModel, Models);
  ANode.Fields.AddMemo('prompt', 'System prompt', APrompt, 3);
  ANode.Fields.AddNumber('temperature', 'Temperature', 0.3, 0, 1, 0.05, '', True, 2);
  ANode.Fields.AddNumber('steps', 'Max steps', 12, 1, 50, 1, 'steps');
  ANode.Fields.AddToggle('ask', 'Ask before writing', True);
  // The row carries its own port: the tools hang on it, not on the card.
  LField := ANode.Fields.AddTags('tools', 'Tools', ATools);
  LField.AddPort(fpkOutput).DataType := 'tool';
end;

function TOrchestrationPage.PresetApproval(const AId, ATitle, AWho: string): TACLFlowNode;
begin
  Result := FFlow.Data.AddNode(fnkApproval, ATitle, AId);
  BuildApproval(Result, AWho);
end;

procedure TOrchestrationPage.BuildApproval(ANode: TACLFlowNode; const AWho: string);
begin
  ANode.Hint := 'The run waits here until somebody approves.';
  ANode.AddInput('in').DataType := 'flow';
  ANode.AddOutput('out').DataType := 'flow';
  ANode.Fields.AddEdit('who', 'Approver', AWho);
  ANode.Fields.AddNumber('timeout', 'Timeout', 30, 1, 240, 5, 'min');
  ANode.Fields.AddChoice('default', 'On timeout', 'Reject', ['Reject', 'Approve', 'Escalate']);
end;

function TOrchestrationPage.PresetMcp(const AId, ATitle, AAddress: string;
  const ATools: array of string): TACLFlowNode;
begin
  Result := FFlow.Data.AddNode(fnkDataSource, ATitle, AId);
  BuildMcp(Result, AAddress, ATools);
end;

procedure TOrchestrationPage.BuildMcp(ANode: TACLFlowNode; const AAddress: string; const ATools: array of string);
begin
  ANode.Subtitle := 'MCP server';
  ANode.AddInput('in').DataType := 'tool';
  ANode.Fields.AddEdit('address', 'Address', AAddress);
  ANode.Fields.AddToggle('readonly', 'Read-only', True);
  ANode.Fields.AddTags('enabled', 'Enabled tools', ATools);
end;

function TOrchestrationPage.PresetOutput(const AId, ATitle, AChannel: string): TACLFlowNode;
begin
  Result := FFlow.Data.AddNode(fnkOutput, ATitle, AId);
  BuildOutput(Result, AChannel);
end;

procedure TOrchestrationPage.BuildOutput(ANode: TACLFlowNode; const AChannel: string);
begin
  ANode.AddInput('in').DataType := 'flow';
  ANode.Fields.AddChoice('channel', 'Channel', AChannel, ['E-mail', 'Chat', 'Webhook']);
  ANode.Fields.AddToggle('log', 'Keep a transcript', True);
end;

function TOrchestrationPage.PresetRouter(const AId, ATitle: string;
  const AConditions: array of string): TACLFlowNode;
begin
  Result := FFlow.Data.AddNode(fnkRouter, ATitle, AId);
  BuildRouter(Result, AConditions);
end;

procedure TOrchestrationPage.BuildRouter(ANode: TACLFlowNode; const AConditions: array of string);
var
  LField: TACLFlowField;
  I: Integer;
begin
  ANode.Hint := 'One output per condition: the first that holds wins.';
  ANode.AddInput('in').DataType := 'flow';
  ANode.Fields.AddSection('Conditions');
  // One row per condition, each with its own output port.
  for I := 0 to Length(AConditions) div 2 - 1 do
  begin
    LField := ANode.Fields.AddKeyValue(AConditions[2 * I], AConditions[2 * I], AConditions[2 * I + 1]);
    LField.AddPort(fpkOutput).DataType := 'flow';
  end;
end;

function TOrchestrationPage.PresetTool(const AId, ATitle, AName: string;
  const AArguments: array of string): TACLFlowNode;
begin
  Result := FFlow.Data.AddNode(fnkTool, ATitle, AId);
  BuildTool(Result, AName, AArguments);
end;

procedure TOrchestrationPage.BuildTool(ANode: TACLFlowNode; const AName: string; const AArguments: array of string);
var
  I: Integer;
begin
  ANode.Subtitle := AName;
  ANode.AddInput('in').DataType := 'tool';
  ANode.Fields.AddText('name', 'Function', AName);
  ANode.Fields.AddSection('Arguments');
  for I := 0 to Length(AArguments) div 2 - 1 do
    ANode.Fields.AddKeyValue('arg' + IntToStr(I), AArguments[2 * I], AArguments[2 * I + 1]);
  ANode.Fields.AddNumber('timeout', 'Timeout', 20, 1, 300, 1, 's');
end;

function TOrchestrationPage.PresetTrigger(const AId, ATitle, ASource: string): TACLFlowNode;
begin
  Result := FFlow.Data.AddNode(fnkTrigger, ATitle, AId);
  BuildTrigger(Result, ASource);
end;

procedure TOrchestrationPage.BuildTrigger(ANode: TACLFlowNode; const ASource: string);
begin
  ANode.Badge := 'webhook';
  ANode.AddOutput('out').DataType := 'flow';
  ANode.Fields.AddText('source', 'Source', ASource);
  ANode.Fields.AddToggle('enabled', 'Enabled', True);
end;

procedure TOrchestrationPage.Link(const ASource, ASourcePort, ATarget, ATargetPort, ACaption: string);
begin
  FFlow.Data.AddLink(FFlow.Data.FindNode(ASource).FindPort(ASourcePort),
    FFlow.Data.FindNode(ATarget).FindPort(ATargetPort), ACaption);
end;

procedure TOrchestrationPage.DropProxy;
begin
  // The proxy points to a card that is about to go.
  if FProxy <> nil then
  begin
    DemoShell.Inspect(FFlow);
    FreeAndNil(FProxy);
  end;
end;

procedure TOrchestrationPage.Populate;
begin
  FStress := False;
  DropProxy;
  FFlow.BeginUpdate;
  try
    FFlow.Data.Clear;
    PresetTrigger('trigger', 'New ticket', 'Helpdesk');
    PresetAgent('planner', 'Planner', Models[0],
      'You read a support ticket and decide who handles it. Answer with one word: billing or technical. ' +
      'Never answer the customer yourself.', ['search_docs']);
    PresetRouter('router', 'Route by intent',
      ['billing', 'intent = "billing"', 'technical', 'intent = "technical"']);
    PresetAgent('billing', 'Billing agent', Models[2],
      'You solve invoice and refund questions. Check the invoice before any refund.',
      ['lookup_invoice', 'refund']);
    PresetAgent('support', 'Support agent', Models[2],
      'You solve technical questions from the knowledge base. Quote the article you used.',
      ['search_docs', 'create_ticket']);
    PresetTool('refund', 'Refund API', 'refund', ['invoice', '{{invoice.id}}', 'amount', '{{amount}}']);
    PresetMcp('billingdb', 'Billing database', 'mcp://billing.local:7801', ['lookup_invoice', 'run_sql']);
    PresetTool('search', 'Search docs', 'search_docs', ['query', '{{ticket.subject}}', 'top', '5']);
    PresetMcp('knowledge', 'Knowledge base', 'mcp://kb.local:7802', ['search_docs']);
    PresetApproval('approval', 'Human approval', 'support-lead');
    PresetOutput('output', 'Reply to customer', 'E-mail');

    Link('trigger', 'out', 'planner', 'in');
    Link('planner', 'out', 'router', 'in');
    Link('router', 'billing', 'billing', 'in', 'billing');
    Link('router', 'technical', 'support', 'in', 'technical');
    Link('billing', 'tools', 'refund', 'in');
    Link('billing', 'tools', 'billingdb', 'in');
    Link('support', 'tools', 'search', 'in');
    Link('support', 'tools', 'knowledge', 'in');
    Link('billing', 'out', 'approval', 'in');
    Link('support', 'out', 'approval', 'in');
    Link('approval', 'out', 'output', 'in');

    // Small cards for the leaves.
    FFlow.Data.FindNode('refund').Collapsed := False;
    FFlow.Data.AutoLayout;
  finally
    FFlow.EndUpdate;
  end;
  FFlow.ClearUndo;
  UpdateStatus;
end;

procedure TOrchestrationPage.PopulateStress;
var
  LNode: TACLFlowNode;
  LNodes: array[0..3, 0..3] of TACLFlowNode;
  X, Y, LCount: Integer;
begin
  // 16 collapsed cards in four columns, 30 links between neighbouring columns, all animated.
  FStress := True;
  DropProxy;
  FFlow.BeginUpdate;
  try
    FFlow.Data.Clear;
    for X := 0 to 3 do
      for Y := 0 to 3 do
      begin
        LNode := FFlow.Data.AddNode(TACLFlowNodeKind((X * 4 + Y) mod 8), Format('Node %d.%d', [X + 1, Y + 1]));
        LNode.AddInput('in');
        LNode.AddOutput('out');
        LNode.Width := 160;
        LNode.Collapsed := True;
        LNode.MoveTo(X * 330, Y * 120);
        LNodes[X, Y] := LNode;
      end;
    LCount := 0;
    for X := 0 to 2 do
      for Y := 0 to 3 do
      begin
        FFlow.Data.AddLink(LNodes[X, Y].FindPort('out'), LNodes[X + 1, Y].FindPort('in'));
        Inc(LCount);
        FFlow.Data.AddLink(LNodes[X, Y].FindPort('out'), LNodes[X + 1, (Y + 1) mod 4].FindPort('in'));
        Inc(LCount);
        if (LCount < 30) and (Y < 2) then
        begin
          FFlow.Data.AddLink(LNodes[X, Y].FindPort('out'), LNodes[X + 1, (Y + 2) mod 4].FindPort('in'));
          Inc(LCount);
        end;
      end;
  finally
    FFlow.EndUpdate;
  end;
  FFlow.ClearUndo;
  FFlow.ZoomToFit;
  Log(Format('Orchestration: stress flow with %d links.', [FFlow.Data.Links.Count]));
end;

{$ENDREGION}

{$REGION ' Fake run '}

function TOrchestrationPage.ActiveAnimation: TACLFlowLinkAnimation;
begin
  // Links that carry data move; with "Links: particles" they show dots, else a travelling band.
  if FLinkMode = flaParticles then
    Result := flaParticles
  else
    Result := flaGradient;
end;

function TOrchestrationPage.IsCallee(ANode: TACLFlowNode): Boolean;
var
  LLink: TACLFlowLink;
begin
  // A tool or an MCP server is started by the agent that calls it, not by the flow.
  Result := False;
  for LLink in FFlow.Data.Links do
    if (LLink.Target.Node = ANode) and (LLink.Source.DataType = 'tool') then
      Exit(True);
end;

procedure TOrchestrationPage.SetLinkActive(ALink: TACLFlowLink; AActive: Boolean);
begin
  if AActive then
  begin
    ALink.Style.Animation := ActiveAnimation;
    ALink.Style.AnimationSpeed := 140;
    ALink.Style.Glow := True;
  end
  else
    ALink.Style.Reset;
end;

procedure TOrchestrationPage.NodeStart(ANode: TACLFlowNode);
var
  LInfo: TRunInfo;
begin
  LInfo.Start := acFlowTicks;
  LInfo.CalleesStarted := False;
  case ANode.Kind of
    fnkAgent:
      begin
        LInfo.Duration := 2200;
        FFlow.SetNodeState(ANode, fnsRunning, 'Thinking...');
      end;
    fnkApproval:
      begin
        LInfo.Duration := 2600;
        FFlow.SetNodeState(ANode, fnsWaiting, 'Waiting for ' + ANode.Fields.Find('who').Value);
      end;
    fnkTool, fnkDataSource:
      begin
        LInfo.Duration := 1300;
        FFlow.SetNodeState(ANode, fnsRunning, 'Calling...');
      end;
  else
    LInfo.Duration := 900;
    FFlow.SetNodeState(ANode, fnsRunning, 'Working...');
  end;
  FRun.AddOrSetValue(ANode.Id, LInfo);
  FFlow.MakeVisible(ANode);
end;

procedure TOrchestrationPage.NodeFinish(ANode: TACLFlowNode; AFailed: Boolean; const AStatus: string);
var
  LLink: TACLFlowLink;
begin
  if AFailed then
    FFlow.SetNodeState(ANode, fnsFailed, AStatus)
  else
    FFlow.SetNodeState(ANode, fnsDone, AStatus);
  case ANode.Kind of
    fnkAgent:
      ANode.FooterText := Format('%d tokens', [900 + Random(2400)]);
    fnkTool:
      ANode.FooterText := IfThen(AFailed, 'HTTP 500', 'HTTP 200');
    fnkDataSource:
      ANode.FooterText := Format('%d rows', [1 + Random(40)]);
  end;
  for LLink in FFlow.Data.Links do
  begin
    // What came in is consumed; what goes out starts to flow.
    if LLink.Target.Node = ANode then
      SetLinkActive(LLink, False)
    else if (LLink.Source.Node = ANode) and (LLink.Source.DataType <> 'tool') and not AFailed then
    begin
      SetLinkActive(LLink, True);
      FFlow.PulseLink(LLink, 650);
      LLink.Tag := NativeInt(acFlowTicks - FRunStart + 650);
    end;
  end;
  Log(Format('Run: %s %s (%s)', [ANode.Title, IfThen(AFailed, 'failed', 'done'), AStatus]));
end;

procedure TOrchestrationPage.RunStop;
var
  LLink: TACLFlowLink;
begin
  FRunTimer.Enabled := False;
  for LLink in FFlow.Data.Links do
    SetLinkActive(LLink, False);
end;

procedure TOrchestrationPage.HandlerRun(Sender: TObject);
var
  LNode: TACLFlowNode;
begin
  if FStress then
    Populate;
  RunStop;
  FFlow.ResetRun;
  FRun.Clear;
  FRunStart := acFlowTicks;
  FFlow.BeginUpdate;
  try
    for LNode in FFlow.Data.Nodes do
    begin
      LNode.FooterText := '';
      if LNode.Enabled then
        FFlow.SetNodeState(LNode, fnsQueued, 'Queued')
      else
        FFlow.SetNodeState(LNode, fnsSkipped, 'Disabled');
    end;
  finally
    FFlow.EndUpdate;
  end;
  Log('Run: started' + IfThen(FFail.Checked, ', the refund tool will fail.', '.'));
  FRunTimer.Enabled := True;
end;

procedure TOrchestrationPage.HandlerRunTimer(Sender: TObject);
var
  LAlive, LAllDone, LAnyBad, LBusy, LCalleeFailed, LHasSource: Boolean;
  LInfo: TRunInfo;
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
  LNow: Int64;
begin
  LNow := acFlowTicks;
  LAlive := False;
  for LNode in FFlow.Data.Nodes do
    case LNode.State of
      fnsQueued:
        begin
          LAlive := True;
          if IsCallee(LNode) then
            Continue;
          LAllDone := True;
          LAnyBad := False;
          LHasSource := False;
          for LLink in FFlow.Data.Links do
            if LLink.Target.Node = LNode then
            begin
              LHasSource := True;
              if LLink.Source.Node.State in [fnsFailed, fnsSkipped] then
                LAnyBad := True
              else if (LLink.Source.Node.State <> fnsDone) or (LNow - FRunStart < LLink.Tag) then
                LAllDone := False;
            end;
          if LAnyBad then
          begin
            FFlow.SetNodeState(LNode, fnsSkipped, 'Skipped: an input failed');
            for LLink in FFlow.Data.Links do
              if LLink.Target.Node = LNode then
                SetLinkActive(LLink, False);
          end
          else if LAllDone or not LHasSource then
            NodeStart(LNode);
        end;

      fnsRunning, fnsWaiting:
        begin
          LAlive := True;
          if not FRun.TryGetValue(LNode.Id, LInfo) then
            Continue;
          // An agent calls its tools a moment after it started, and waits for them.
          if not LInfo.CalleesStarted and (LNow - LInfo.Start >= 500) then
          begin
            LInfo.CalleesStarted := True;
            FRun.AddOrSetValue(LNode.Id, LInfo);
            for LLink in FFlow.Data.Links do
              if (LLink.Source.Node = LNode) and (LLink.Source.DataType = 'tool') and
                (LLink.Target.Node.State = fnsQueued) then
              begin
                SetLinkActive(LLink, True);
                FFlow.PulseLink(LLink, 500);
                NodeStart(LLink.Target.Node);
                FFlow.SetNodeState(LNode, fnsRunning, 'Calling ' + LLink.Target.Node.Title);
              end;
          end;
          if LNow - LInfo.Start < LInfo.Duration then
            Continue;
          LBusy := False;
          LCalleeFailed := False;
          for LLink in FFlow.Data.Links do
            if (LLink.Source.Node = LNode) and (LLink.Source.DataType = 'tool') then
            begin
              LBusy := LBusy or (LLink.Target.Node.State in [fnsQueued, fnsRunning]);
              LCalleeFailed := LCalleeFailed or (LLink.Target.Node.State = fnsFailed);
            end;
          if LBusy then
            Continue;
          if (LNode.Id = 'refund') and FFail.Checked then
            NodeFinish(LNode, True, 'Refused by the bank')
          else if LCalleeFailed then
            NodeFinish(LNode, True, 'A tool failed')
          else if LNode.Kind = fnkApproval then
            NodeFinish(LNode, False, 'Approved')
          else
            NodeFinish(LNode, False, 'Done');
        end;
    end;
  if not LAlive then
  begin
    RunStop;
    Log('Run: finished.');
  end;
  UpdateStatus;
end;

procedure TOrchestrationPage.HandlerReset(Sender: TObject);
var
  LNode: TACLFlowNode;
begin
  RunStop;
  if FStress then
    Populate
  else
  begin
    FFlow.ResetRun;
    for LNode in FFlow.Data.Nodes do
      LNode.FooterText := '';
  end;
  FFlow.ZoomToFit;
  UpdateStatus;
end;

{$ENDREGION}

procedure TOrchestrationPage.UpdateStatus;
var
  LText: string;
begin
  LText := Format('%d cards, %d links, zoom %d %%', [FFlow.Data.Nodes.Count, FFlow.Data.Links.Count,
    Round(FFlow.Zoom * 100)]);
  if FFlow.SelectedCount > 1 then
    LText := LText + Format(', %d selected', [FFlow.SelectedCount])
  else if FFlow.SelectedNode <> nil then
    LText := LText + ', selected: ' + FFlow.SelectedNode.Title
  else if FFlow.SelectedLink <> nil then
    LText := LText + Format(', selected: %s -> %s',
      [FFlow.SelectedLink.Source.Node.Title, FFlow.SelectedLink.Target.Node.Title]);
  if FFlow.FramesPerSecond > 0 then
    LText := LText + Format(', %.0f frames/s, %.1f ms a frame', [FFlow.FramesPerSecond, FFlow.PaintTime]);
  if FFlow.CanUndo then
    LText := LText + ', undo available';
  if FFlow.CanRedo then
    LText := LText + ', redo available';
  FStatus.Caption := LText;
end;

procedure TOrchestrationPage.HandlerStatusTimer(Sender: TObject);
begin
  if FFlow.Showing then
    UpdateStatus;
end;

procedure TOrchestrationPage.HandlerAnimations(Sender: TObject);
const
  Names: array[TACLFlowAnimationMode] of string = ('system', 'always', 'never');
begin
  FFlow.AnimationMode := TACLFlowAnimationMode((Ord(FFlow.AnimationMode) + 1) mod 3);
  FAnimations.Caption := 'Motion: ' + Names[FFlow.AnimationMode];
end;

procedure TOrchestrationPage.HandlerAutoLayout(Sender: TObject);
begin
  FFlow.AutoLayout;
  FFlow.ZoomToFit;
end;

procedure TOrchestrationPage.HandlerCanLink(Sender: TObject; ASource, ATarget: TACLFlowPort; var AAllow: Boolean);
begin
  // A tools row feeds tools and MCP servers only; the flow ports feed each other.
  AAllow := ASource.DataType = ATarget.DataType;
end;

procedure TOrchestrationPage.HandlerChanged(Sender: TObject);
begin
  UpdateStatus;
end;

procedure TOrchestrationPage.HandlerClear(Sender: TObject);
begin
  RunStop;
  DropProxy;
  FFlow.Data.Clear;
  FFlow.ClearUndo;
  Log('Orchestration: cleared.');
  UpdateStatus;
end;

procedure TOrchestrationPage.HandlerContextMenu(Sender: TObject; const AHitTest: TACLFlowHitTest;
  const AScreenPos: TPoint; var AHandled: Boolean);
var
  LKind: string;
begin
  AHandled := True;
  LKind := GetEnumName(TypeInfo(TACLFlowHitKind), Ord(AHitTest.Kind));
  if AHitTest.Node <> nil then
  begin
    Log(Format('Orchestration: menu asked for the card %s (%s)', [AHitTest.Node.Title, LKind]));
    // A test run only wants the line above: a popup would wait for a click that never comes.
    if not FTestNoPopup then
      FMenu.Popup(AScreenPos.X, AScreenPos.Y);
  end
  else if AHitTest.Link <> nil then
    Log(Format('Orchestration: menu asked for the link %s -> %s (%s)',
      [AHitTest.Link.Source.Node.Title, AHitTest.Link.Target.Node.Title, LKind]))
  else
    Log(Format('Orchestration: menu asked for the canvas (%s).', [LKind]));
end;

procedure TOrchestrationPage.HandlerFlowMouseDown(Sender: TObject;
  Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  // From now on the user decides what the view shows.
  FFitOnResize := False;
end;

procedure TOrchestrationPage.HandlerFlowResize(Sender: TObject);
begin
  // Until the user touches the canvas, the whole flow stays in view when the window is resized.
  if FFitOnResize and FFlow.HandleAllocated then
    FFlow.ZoomToFit;
end;

procedure TOrchestrationPage.HandlerFieldChanged(Sender: TObject; AField: TACLFlowField);
begin
  Log(Format('Orchestration: %s.%s = %s', [AField.Node.Title, AField.Id, AField.DisplayValue]));
  // The subtitle of an agent shows its model.
  if (AField.Id = 'model') and (AField.Node.Kind = fnkAgent) then
    AField.Node.Subtitle := AField.Value;
end;

procedure TOrchestrationPage.HandlerFieldChanging(Sender: TObject;
  AField: TACLFlowField; var AValue: string; var AAllow: Boolean);
begin
  // The application validates: a prompt cannot be empty, an approver is written in lower case.
  if (AField.Id = 'prompt') and (Trim(AValue) = '') then
  begin
    AAllow := False;
    Log('Orchestration: an empty system prompt is refused.');
  end;
  if AField.Id = 'who' then
    AValue := LowerCase(Trim(AValue));
end;

procedure TOrchestrationPage.HandlerGetFieldChoices(Sender: TObject; AField: TACLFlowField; AChoices: TStrings);
var
  LTool: string;
begin
  // The "+" of a tags row asks what may be added.
  if AField.Kind = ffkTags then
    for LTool in KnownTools do
      AChoices.Add(LTool);
end;

procedure TOrchestrationPage.HandlerGetNodeHint(Sender: TObject; ANode: TACLFlowNode; var AHint: string);
begin
  if ANode.State <> fnsIdle then
    AHint := Format('%s: %s', [ANode.Title, ANode.StatusText]);
end;

procedure TOrchestrationPage.HandlerGlow(Sender: TObject);
begin
  FFlow.DefaultLinkStyle.Glow := FGlow.Checked;
end;

procedure TOrchestrationPage.HandlerGradient(Sender: TObject);
begin
  FFlow.DefaultLinkStyle.Gradient := FGradient.Checked;
end;

procedure TOrchestrationPage.HandlerLinkCreated(Sender: TObject; ALink: TACLFlowLink);
begin
  Log(Format('Orchestration: linked %s.%s -> %s.%s',
    [ALink.Source.Node.Title, ALink.Source.Id, ALink.Target.Node.Title, ALink.Target.Id]));
end;

procedure TOrchestrationPage.HandlerLinkDeleted(Sender: TObject; ALink: TACLFlowLink);
begin
  Log(Format('Orchestration: unlinked %s -> %s', [ALink.Source.Node.Title, ALink.Target.Node.Title]));
end;

procedure TOrchestrationPage.HandlerLinks(Sender: TObject);
begin
  // The default style is shared by every link that did not set its own.
  FLinkMode := TACLFlowLinkAnimation((Ord(FLinkMode) + 1) mod (Ord(High(TACLFlowLinkAnimation)) + 1));
  FFlow.DefaultLinkStyle.Animation := FLinkMode;
  FLinks.Caption := 'Links: ' + LinkModeNames[FLinkMode];
end;

procedure TOrchestrationPage.HandlerLoad(Sender: TObject);
var
  LStream: TStringStream;
begin
  if FSaved = '' then
  begin
    Log('Orchestration: nothing saved yet.');
    Exit;
  end;
  LStream := TStringStream.Create(FSaved, TEncoding.UTF8);
  try
    LStream.Position := 0;
    FFlow.LoadFromStream(LStream);
  finally
    LStream.Free;
  end;
  // The round trip: what is saved again must be what was loaded.
  Log(Format('Orchestration: loaded %d cards and %d links; saved again it is %s.',
    [FFlow.Data.Nodes.Count, FFlow.Data.Links.Count,
    IfThen(FFlow.Data.SaveToString = FSaved, 'identical', 'DIFFERENT')]));
  UpdateStatus;
end;

procedure TOrchestrationPage.HandlerMenuClick(Sender: TObject);
var
  LNode: TACLFlowNode;
begin
  LNode := FFlow.SelectedNode;
  if LNode = nil then
    Exit;
  case TComponent(Sender).Tag of
    MenuRename:
      FFlow.EditTitle(LNode);
    MenuCollapse:
      LNode.Collapsed := not LNode.Collapsed;
    MenuDisable:
      LNode.Enabled := not LNode.Enabled;
    MenuDuplicate:
      begin
        FFlow.CopyToClipboard;
        FFlow.PasteFromClipboard;
      end;
    MenuDelete:
      FFlow.DeleteSelection;
  end;
end;

procedure TOrchestrationPage.HandlerNodeDblClick(Sender: TObject; ANode: TACLFlowNode);
begin
  Log('Orchestration: double click on ' + ANode.Title);
  ANode.Collapsed := not ANode.Collapsed;
end;

procedure TOrchestrationPage.HandlerNodeRename(Sender: TObject;
  ANode: TACLFlowNode; var ATitle: string; var AAllow: Boolean);
begin
  ATitle := Trim(ATitle);
  Log(Format('Orchestration: %s renamed to %s', [ANode.Title, ATitle]));
end;

procedure TOrchestrationPage.HandlerReadOnly(Sender: TObject);
begin
  FFlow.ReadOnly := FReadOnly.Checked;
end;

procedure TOrchestrationPage.HandlerRender(Sender: TObject);
begin
  // Default (Direct2D when the system has it), then each render forced.
  FFlow.RenderMode := TACLFlowRenderMode((Ord(FFlow.RenderMode) + 1) mod 3);
  UpdateRenderCaption;
end;

procedure TOrchestrationPage.UpdateRenderCaption;
const
  Names: array[TACLFlowRenderMode] of string = ('auto', {$IFDEF FPC}'Cairo'{$ELSE}'GDI+'{$ENDIF}, 'Direct2D');
begin
  if FFlow.RenderMode = frmDefault then
    FRender.Caption := Format('Render: auto (%s)', [Names[FFlow.ActiveRenderMode]])
  else if FFlow.RenderMode <> FFlow.ActiveRenderMode then
    FRender.Caption := Format('Render: %s (not here: %s)', [Names[FFlow.RenderMode], Names[FFlow.ActiveRenderMode]])
  else
    FRender.Caption := 'Render: ' + Names[FFlow.RenderMode];
end;

procedure TOrchestrationPage.HandlerPalette(Sender: TObject);
const
  Names: array[0..2] of string = ('wide', 'icons', 'hidden');
begin
  // Collapsing the palette: the full list, the glyphs alone, nothing.
  FPaletteMode := (FPaletteMode + 1) mod 3;
  FPalette.Visible := FPaletteMode < 2;
  FPalette.Compact := FPaletteMode = 1;
  if FPalette.Compact then
    FPalette.Width := FPalette.CompactWidth
  else
    FPalette.Width := Scale(204);
  FPaletteButton.Caption := 'Palette: ' + Names[FPaletteMode];
end;

procedure TOrchestrationPage.HandlerPaletteCreateNode(Sender: TObject;
  AKind: TACLFlowPaletteKind; ANode: TACLFlowNode);
begin
  // The palette knows names and glyphs only: what a card holds is decided here.
  // ANode may belong to no diagram (the palette measures the card it drags): only ANode is touched.
  if AKind.Name = 'trigger' then
    BuildTrigger(ANode, 'Manual')
  else if AKind.Name = 'agent' then
    BuildAgent(ANode, Models[2], 'Describe what this agent does.', [])
  else if AKind.Name = 'tool' then
    BuildTool(ANode, 'new_tool', ['input', '{{input}}'])
  else if AKind.Name = 'mcp' then
    BuildMcp(ANode, 'mcp://localhost:7800', [])
  else if AKind.Name = 'router' then
    BuildRouter(ANode, ['yes', 'answer = "yes"', 'no', 'answer = "no"'])
  else if AKind.Name = 'approval' then
    BuildApproval(ANode, 'support-lead')
  else if AKind.Name = 'group' then
  begin
    ANode.Subtitle := 'sub-flow';
    ANode.Hint := 'A whole flow run as one step.';
    ANode.AddInput('in').DataType := 'flow';
    ANode.AddOutput('out').DataType := 'flow';
    ANode.Fields.AddEdit('flow', 'Flow', 'refunds.xml');
    ANode.Fields.AddText('cards', 'Cards', '6');
    ANode.Fields.AddToggle('inline', 'Run inline', True);
  end
  else
    BuildOutput(ANode, 'Chat');
end;

procedure TOrchestrationPage.HandlerPaletteNodeAdded(Sender: TObject;
  AKind: TACLFlowPaletteKind; ANode: TACLFlowNode);
begin
  FFitOnResize := False;
  Log(Format('Orchestration: %s added from the palette at %d, %d (id %s).',
    [ANode.Title, ANode.Left, ANode.Top, ANode.Id]));
  UpdateStatus;
end;

{$REGION ' Test commands '}

// What cannot be done without the real mouse (hints, menus), and what a picture must show at a
// chosen moment, is asked here: -flow:zoom=75;state=trigger:done;hint=planner;menu=canvas
// Each command runs a tenth of a second after the one before; wait=500 waits longer.

procedure TOrchestrationPage.HandlerTestTimer(Sender: TObject);
var
  LCommand: string;
begin
  if Int64(acFlowTicks) < FTestWait then
    Exit;
  if FTestCommands.Count = 0 then
  begin
    FTestTimer.Enabled := False;
    Exit;
  end;
  // From the first command on, the view is what the commands make it.
  FFitOnResize := False;
  LCommand := Trim(FTestCommands[0]);
  FTestCommands.Delete(0);
  try
    TestCommand(LCommand);
  except
    on E: Exception do
      Log(Format('Orchestration: test command "%s" failed: %s', [LCommand, E.Message]));
  end;
  UpdateStatus;
end;

function TOrchestrationPage.TestFindLink(const AText: string): TACLFlowLink;
var
  LLink: TACLFlowLink;
  LPos: Integer;
  LSource, LTarget: string;
begin
  // "planner>router": the first link between the two cards.
  LPos := Pos('>', AText);
  LSource := Copy(AText, 1, LPos - 1);
  LTarget := Copy(AText, LPos + 1, MaxInt);
  for LLink in FFlow.Data.Links do
    if (LLink.Source.Node.Id = LSource) and (LLink.Target.Node.Id = LTarget) then
      Exit(LLink);
  raise Exception.CreateFmt('no link %s', [AText]);
end;

function TOrchestrationPage.TestPoint(const ATarget: string; out APoint: TPoint): Boolean;
var
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
  LPort: TACLFlowPort;
  LPos: Integer;
  X, Y: Integer;
begin
  // A point of the canvas, in client pixels: "canvas" (where nothing is), "planner" (the middle
  // of the card), "planner.out" (a port), "planner>router" (the middle of a link).
  Result := True;
  FFlow.Data.Validate;
  if ATarget = 'canvas' then
  begin
    Y := 12;
    while Y < FFlow.ClientHeight - 12 do
    begin
      X := 12;
      while X < FFlow.ClientWidth - 12 do
      begin
        APoint := Point(X, Y);
        if FFlow.HitTest(APoint).Kind = fhNone then
          Exit;
        Inc(X, 16);
      end;
      Inc(Y, 16);
    end;
    Exit(False);
  end;
  if Pos('>', ATarget) > 0 then
  begin
    LLink := TestFindLink(ATarget);
    APoint := FFlow.WorldToClient(LLink.PointAt(LLink.Length * 0.3));
    Exit;
  end;
  LPos := Pos('.', ATarget);
  if LPos > 0 then
  begin
    LNode := FFlow.Data.FindNode(Copy(ATarget, 1, LPos - 1));
    if LNode = nil then
      Exit(False);
    LPort := LNode.FindPort(Copy(ATarget, LPos + 1, MaxInt));
    if LPort = nil then
      Exit(False);
    APoint := FFlow.WorldToClient(LPort.Position);
    Exit;
  end;
  LNode := FFlow.Data.FindNode(ATarget);
  Result := LNode <> nil;
  if Result then
    APoint := Point(FFlow.NodeClientRect(LNode).CenterPoint.X, FFlow.NodeClientRect(LNode).Top +
      Round(12 * FFlow.Scale));
end;

procedure TOrchestrationPage.TestHint(const ATarget: string);
var
  LInfo: {Vcl.}Controls.THintInfo;
  LPoint: TPoint;
begin
  if not TestPoint(ATarget, LPoint) then
    raise Exception.CreateFmt('nothing called %s', [ATarget]);
  // Twice: the method of the control, and the message the hint window of the VCL sends
  // when the pointer rests there. Both must give the text of OnGetNodeHint.
  FillChar(LInfo, SizeOf(LInfo), 0);
  LInfo.HintControl := FFlow;
  LInfo.HintWindowClass := THintWindow;
  LInfo.CursorPos := LPoint;
  LInfo.HintStr := GetShortHint(FFlow.Hint);
  FFlow.Perform(CM_HINTSHOW, 0, LPARAM(@LInfo));
  Log(Format('Orchestration: hint of %s at %d, %d: "%s" (by CM_HINTSHOW: "%s")',
    [ATarget, LPoint.X, LPoint.Y, FFlow.HintAt(LPoint), LInfo.HintStr]));
end;

procedure TOrchestrationPage.TestCheckRouting;
const
  Names: array[TACLFlowLinkRouting] of string = ('curved', 'orthogonal');
var
  LBad, LOwn: Integer;
  LBounds: TRectF;
  LDistance, LLength: Single;
  LHit: Boolean;
  LLink: TACLFlowLink;
  LList: string;
  LNode: TACLFlowNode;
  LPoint: TPointF;
  LRouting, LSaved: TACLFlowLinkRouting;
begin
  // Walks every link, two units at a time, and looks whether it passes under a card:
  // any card but its own two, and its own two away from the ports.
  LSaved := FFlow.DefaultLinkStyle.Routing;
  for LRouting := Low(LRouting) to High(LRouting) do
  begin
    FFlow.DefaultLinkStyle.Routing := LRouting;
    FFlow.Data.Validate;
    LBad := 0;
    LOwn := 0;
    LList := '';
    for LLink in FFlow.Data.Links do
    begin
      LLength := LLink.Length;
      LHit := False;
      for LNode in FFlow.Data.Nodes do
      begin
        LBounds := TRectF.Create(LNode.Bounds.Left + 1, LNode.Bounds.Top + 1, LNode.Bounds.Right - 1, LNode.Bounds.Bottom - 1);
        LDistance := 0;
        while LDistance <= LLength do
        begin
          LPoint := LLink.PointAt(LDistance);
          if LBounds.Contains(LPoint) then
          begin
            if (LNode <> LLink.Source.Node) and (LNode <> LLink.Target.Node) then
              LHit := True
            else if (LDistance > 14) and (LDistance < LLength - 14) then
            begin
              Inc(LOwn);
              LList := LList + Format(' %s>%s(own)', [LLink.Source.Node.Id, LLink.Target.Node.Id]);
              Break;
            end;
          end;
          LDistance := LDistance + 2;
        end;
      end;
      if LHit then
      begin
        Inc(LBad);
        LList := LList + Format(' %s>%s', [LLink.Source.Node.Id, LLink.Target.Node.Id]);
      end;
    end;
    Log(Format('Orchestration: routing %s: %d links, %d under another card, %d under their own card.%s',
      [Names[LRouting], FFlow.Data.Links.Count, LBad, LOwn, LList]));
  end;
  FFlow.DefaultLinkStyle.Routing := LSaved;
end;

procedure TOrchestrationPage.TestCommand(const ACommand: string);
const
  ArrowNames: array[TACLFlowLinkArrow] of string = ('triangle', 'open', 'dot', 'none');
  MotionNames: array[TACLFlowAnimationMode] of string = ('system', 'always', 'never');
  RenderNames: array[TACLFlowRenderMode] of string = ('auto', 'gdip', 'd2d');
  RenderTitles: array[TACLFlowRenderMode] of string = ('auto', {$IFDEF FPC}'Cairo'{$ELSE}'GDI+'{$ENDIF}, 'Direct2D');
  RoutingNames: array[TACLFlowLinkRouting] of string = ('curved', 'orthogonal');
var
  LAnimation: TACLFlowLinkAnimation;
  LArrow: TACLFlowLinkArrow;
  LField: TACLFlowField;
  LKind: TACLFlowPaletteKind;
  LLink: TACLFlowLink;
  LMotion: TACLFlowAnimationMode;
  LName, LValue, LRest: string;
  LNode, LOther: TACLFlowNode;
  LPoint: TPoint;
  LPos: Integer;
  LRender: TACLFlowRenderMode;
  LRouting: TACLFlowLinkRouting;
  LState: TACLFlowNodeState;
  LPaths: array of TACLFlowPointArray;
  LBounds: TRectF;
  LCount, LSteps, I, J, K: Integer;
  LCrossed: Boolean;

  function Split(const AText: string; ASeparator: Char; out ARest: string): string;
  var
    LIndex: Integer;
  begin
    LIndex := Pos(ASeparator, AText);
    if LIndex = 0 then
    begin
      Result := AText;
      ARest := '';
    end
    else
    begin
      Result := Copy(AText, 1, LIndex - 1);
      ARest := Copy(AText, LIndex + 1, MaxInt);
    end;
  end;

  function Node(const AId: string): TACLFlowNode;
  begin
    Result := FFlow.Data.FindNode(AId);
    if Result = nil then
      raise Exception.CreateFmt('no card %s', [AId]);
  end;

begin
  if ACommand = '' then
    Exit;
  LName := LowerCase(Split(ACommand, '=', LValue));
  if LName = 'wait' then
    FTestWait := Int64(acFlowTicks) + StrToIntDef(LValue, 300)
  else if LName = 'log' then
    Log('Orchestration: ' + LValue)
  else if LName = 'popup' then
    FTestNoPopup := LValue <> 'on'
  else if LName = 'zoom' then
    FFlow.Zoom := StrToIntDef(LValue, 100) / 100
  else if LName = 'fit' then
    FFlow.ZoomToFit
  else if LName = 'scroll' then
    FFlow.ScrollBy(StrToIntDef(Split(LValue, ',', LRest), 0), StrToIntDef(LRest, 0))
  else if LName = 'show' then
    FFlow.MakeVisible(Node(LValue))
  else if LName = 'focus' then
  begin
    // The demo is not the active program during a test: the focus is set for its thread only.
  {$IFDEF FPC}
    if LValue = 'palette' then
      LCLIntf.SetFocus(FPalette.Handle)
    else
      LCLIntf.SetFocus(FFlow.Handle);
  {$ELSE}
    if LValue = 'palette' then
      {Winapi.}Windows.SetFocus(FPalette.Handle)
    else
      {Winapi.}Windows.SetFocus(FFlow.Handle);
  {$ENDIF}
  end
  else if LName = 'motion' then
  begin
    for LMotion := Low(LMotion) to High(LMotion) do
      if MotionNames[LMotion] = LValue then
        FFlow.AnimationMode := LMotion;
    FAnimations.Caption := 'Motion: ' + MotionNames[FFlow.AnimationMode];
  end
  else if LName = 'links' then
  begin
    for LAnimation := Low(LAnimation) to High(LAnimation) do
      if LinkModeNames[LAnimation] = LValue then
        FLinkMode := LAnimation;
    FFlow.DefaultLinkStyle.Animation := FLinkMode;
    FLinks.Caption := 'Links: ' + LinkModeNames[FLinkMode];
  end
  else if LName = 'render' then
  begin
    for LRender := Low(LRender) to High(LRender) do
      if RenderNames[LRender] = LValue then
        FFlow.RenderMode := LRender;
    UpdateRenderCaption;
    Log(Format('Orchestration: RenderMode %s, painting with %s.',
      [RenderTitles[FFlow.RenderMode], RenderTitles[FFlow.ActiveRenderMode]]));
  end
  else if LName = 'routing' then
  begin
    for LRouting := Low(LRouting) to High(LRouting) do
      if RoutingNames[LRouting] = LValue then
        FFlow.DefaultLinkStyle.Routing := LRouting;
    FRouting.Caption := 'Routing: ' + RoutingNames[FFlow.DefaultLinkStyle.Routing];
  end
  else if LName = 'arrow' then
  begin
    for LArrow := Low(LArrow) to High(LArrow) do
      if ArrowNames[LArrow] = LValue then
        FFlow.DefaultLinkStyle.Arrow := LArrow;
  end
  else if LName = 'width' then
    FFlow.DefaultLinkStyle.Width := StrToIntDef(LValue, 2)
  else if LName = 'glow' then
    FFlow.DefaultLinkStyle.Glow := LValue = 'on'
  else if LName = 'gradient' then
    FFlow.DefaultLinkStyle.Gradient := LValue = 'on'
  else if LName = 'stops' then
  begin
    // Three colours along one link, or along all of them.
    if LValue = 'all' then
      FFlow.DefaultLinkStyle.SetGradientStops([TAlphaColor($FFFF5A5A), TAlphaColor($FFFFD23F), TAlphaColor($FF3DDC97)])
    else
    begin
      LLink := TestFindLink(LValue);
      LLink.Style.Gradient := True;
      LLink.Style.Width := 4;
      LLink.Style.SetGradientStops([TAlphaColor($FFFF5A5A), TAlphaColor($FFFFD23F), TAlphaColor($FF3DDC97)]);
    end;
  end
  else if LName = 'reveal' then
    FFlow.LinkRevealDuration := StrToIntDef(LValue, 450)
  else if LName = 'fade' then
    FFlow.LinkFadeDuration := StrToIntDef(LValue, 280)
  else if LName = 'stress' then
    HandlerStress(nil)
  else if LName = 'sample' then
  begin
    Populate;
    FFlow.ZoomToFit;
  end
  else if LName = 'run' then
    HandlerRun(nil)
  else if LName = 'check' then
    TestCheckRouting
  else if LName = 'pos' then
  begin
    LRest := '';
    for LNode in FFlow.Data.Nodes do
      LRest := LRest + Format(' %s %d,%d %dx%d;', [LNode.Id, LNode.Left, LNode.Top, LNode.Width, LNode.Height]);
    Log('Orchestration:' + LRest);
  end
  else if LName = 'frame' then
    Log(Format('Orchestration: painting with %s, %.0f frames/s, %.2f ms a frame, %d links.',
      [RenderTitles[FFlow.ActiveRenderMode], FFlow.FramesPerSecond, FFlow.PaintTime, FFlow.Data.Links.Count]))
  else if LName = 'select' then
    FFlow.Select(Node(LValue))
  else if LName = 'selectalso' then
    FFlow.Select(Node(LValue), True)
  else if LName = 'selectlink' then
    FFlow.SelectLink(TestFindLink(LValue))
  else if LName = 'state' then
  begin
    LNode := Node(Split(LValue, ':', LRest));
    for LState := Low(LState) to High(LState) do
      if SameText(acFlowNodeStateNames[LState], LRest) then
        FFlow.SetNodeState(LNode, LState, acFlowNodeStateNames[LState]);
  end
  else if LName = 'badge' then
  begin
    LNode := Node(Split(LValue, ':', LRest));
    LNode.Badge := LRest;
  end
  else if LName = 'title' then
  begin
    LNode := Node(Split(LValue, ':', LRest));
    LNode.Title := StringReplace(LRest, '_', ' ', [rfReplaceAll]);
  end
  else if LName = 'collapse' then
    Node(LValue).Collapsed := not Node(LValue).Collapsed
  else if LName = 'move' then
  begin
    LNode := Node(Split(LValue, ':', LRest));
    LNode.MoveTo(StrToIntDef(Split(LRest, ',', LValue), 0), StrToIntDef(LValue, 0));
  end
  else if LName = 'edit' then
  begin
    LNode := Node(Split(LValue, '.', LRest));
    LField := LNode.Fields.Find(LRest);
    if (LField = nil) or not FFlow.EditField(LField) then
      Log(Format('Orchestration: %s cannot be edited now.', [LValue]));
  end
  else if LName = 'rename' then
    FFlow.EditTitle(Node(LValue))
  else if LName = 'endedit' then
    FFlow.CancelEdit
  else if LName = 'link' then
  begin
    // planner.out>output.in: made as the user makes it, and drawn on.
    LNode := Node(Split(Split(LValue, '>', LRest), '.', LName));
    LOther := Node(Split(LRest, '.', LValue));
    LLink := FFlow.Data.AddLink(LNode.FindPort(LName), LOther.FindPort(LValue));
    FFlow.RevealLink(LLink);
  end
  else if LName = 'unlink' then
  begin
    FFlow.SelectLink(TestFindLink(LValue));
    FFlow.DeleteSelection;
  end
  else if LName = 'delete' then
    FFlow.DeleteSelection
  else if LName = 'undo' then
    FFlow.Undo
  else if LName = 'redo' then
    FFlow.Redo
  else if LName = 'copy' then
    FFlow.CopyToClipboard
  else if LName = 'cut' then
    FFlow.CutToClipboard
  else if LName = 'paste' then
    FFlow.PasteFromClipboard
  else if LName = 'hint' then
    TestHint(LValue)
  else if LName = 'menu' then
  begin
    // What a right click there does, without the mouse: the handler of OnContextMenu logs the hit.
    if LValue = 'key' then
      LPoint := Point(-1, -1)
    else if not TestPoint(LValue, LPoint) then
      raise Exception.CreateFmt('nothing called %s', [LValue]);
    Log(Format('Orchestration: ContextMenuAt(%d, %d) for %s returned %s.',
      [LPoint.X, LPoint.Y, LValue, BoolToStr(FFlow.ContextMenuAt(LPoint), True)]));
  end
  else if LName = 'rclick' then
  begin
    // A right click as the system would post it: it must come back through OnContextMenu.
    if not TestPoint(LValue, LPoint) then
      raise Exception.CreateFmt('nothing called %s', [LValue]);
    Log(Format('Orchestration: right click posted to the canvas at %d, %d (%s).', [LPoint.X, LPoint.Y, LValue]));
    PostMessage(FFlow.Handle, WM_RBUTTONDOWN, MK_RBUTTON, MakeLParam(LPoint.X, LPoint.Y));
    PostMessage(FFlow.Handle, {$IFDEF FPC}LM_RBUTTONUP{$ELSE}WM_RBUTTONUP{$ENDIF}, 0, MakeLParam(LPoint.X, LPoint.Y));
  end
  else if LName = 'where' then
  begin
    if TestPoint(LValue, LPoint) then
    begin
      LPoint := FFlow.ClientToScreen(LPoint);
      LPos := GetParentForm(FFlow).Left;
      Log(Format('Orchestration: %s is at %d, %d of the window.',
        [LValue, LPoint.X - LPos, LPoint.Y - GetParentForm(FFlow).Top]));
    end;
  end
  else if LName = 'palette' then
  begin
    if LValue = 'icons' then
      FPaletteMode := 0
    else if LValue = 'hidden' then
      FPaletteMode := 1
    else
      FPaletteMode := 2;
    HandlerPalette(nil);
  end
  else if LName = 'pick' then
    FPalette.ItemIndex := FPalette.Kinds.Find(LValue).Index
  else if LName = 'detach' then
  begin
    // The palette on its own: it lists and selects, and adds nothing.
    FPalette.Diagram := nil;
    Log('Orchestration: the palette has no canvas now.');
  end
  else if LName = 'add' then
  begin
    LKind := FPalette.Kinds.Find(LValue);
    // The links as they run before the card comes: the place it takes must be clear of them.
    FFlow.Data.Validate;
    SetLength(LPaths, FFlow.Data.Links.Count);
    for I := 0 to High(LPaths) do
      LPaths[I] := Copy(FFlow.Data.Links[I].Points);
    LNode := FPalette.AddToDiagram(LKind);
    if LNode = nil then
      Log('Orchestration: the palette added nothing.')
    else
    begin
      LBounds := TRectF.Create(LNode.Bounds);
      LCount := 0;
      for I := 0 to High(LPaths) do
      begin
        LCrossed := False;
        for J := 0 to High(LPaths[I]) - 1 do
        begin
          LSteps := Max(1, Ceil(LPaths[I][J].Distance(LPaths[I][J + 1])));
          for K := 0 to LSteps do
            if LBounds.Contains(TPointF.Create(
              LPaths[I][J].X + (LPaths[I][J + 1].X - LPaths[I][J].X) * K / LSteps,
              LPaths[I][J].Y + (LPaths[I][J + 1].Y - LPaths[I][J].Y) * K / LSteps))
            then
              LCrossed := True;
        end;
        Inc(LCount, Ord(LCrossed));
      end;
      LSteps := 0;
      for LOther in FFlow.Data.Nodes do
        if (LOther <> LNode) and LOther.Bounds.IntersectsWith(LNode.Bounds) then
          Inc(LSteps);
      Log(Format('Orchestration: %s landed at %d, %d (%dx%d): %d links ran through that place, %d cards under it.',
        [LNode.Id, LNode.Left, LNode.Top, LNode.Width, LNode.Height, LCount, LSteps]));
    end;
  end
  else if LName = 'drop' then
  begin
    // drop=router@400,300: as a drop at this point of the canvas (client pixels).
    LKind := FPalette.Kinds.Find(Split(LValue, '@', LRest));
    LPoint := Point(StrToIntDef(Split(LRest, ',', LValue), 0), StrToIntDef(LValue, 0));
    if FPalette.AddToDiagramAt(LKind, FFlow.ClientToScreen(LPoint)) = nil then
      Log('Orchestration: the point is not over the canvas, nothing added.');
  end
  else
    Log(Format('Orchestration: unknown test command "%s".', [ACommand]));
end;

{$ENDREGION}

procedure TOrchestrationPage.HandlerBackgroundDrag(Sender: TObject);
begin
  if FFlow.BackgroundDrag = fbdSelect then
  begin
    FFlow.BackgroundDrag := fbdPan;
    FDragButton.Caption := 'Drag: pan';
  end
  else
  begin
    FFlow.BackgroundDrag := fbdSelect;
    FDragButton.Caption := 'Drag: select';
  end;
end;

procedure TOrchestrationPage.HandlerRouting(Sender: TObject);
begin
  if FFlow.DefaultLinkStyle.Routing = flrCurved then
  begin
    FFlow.DefaultLinkStyle.Routing := flrOrthogonal;
    FRouting.Caption := 'Routing: orthogonal';
  end
  else
  begin
    FFlow.DefaultLinkStyle.Routing := flrCurved;
    FRouting.Caption := 'Routing: curved';
  end;
end;

procedure TOrchestrationPage.HandlerSave(Sender: TObject);
var
  LStream: TStringStream;
begin
  LStream := TStringStream.Create('', TEncoding.UTF8);
  try
    FFlow.SaveToStream(LStream);
    FSaved := LStream.DataString;
  finally
    LStream.Free;
  end;
  Log(Format('Orchestration: saved %d cards and %d links, %d characters of XML.',
    [FFlow.Data.Nodes.Count, FFlow.Data.Links.Count, Length(FSaved)]));
end;

procedure TOrchestrationPage.HandlerSelectionChanged(Sender: TObject);
var
  LOld: TFlowNodeProxy;
begin
  // The Inspector takes a component: a new proxy for each selected card.
  LOld := FProxy;
  if FFlow.SelectedNode <> nil then
  begin
    FProxy := TFlowNodeProxy.Create(Self, FFlow.SelectedNode);
    DemoShell.Inspect(FProxy);
  end
  else
  begin
    FProxy := nil;
    DemoShell.Inspect(FFlow);
  end;
  LOld.Free;
  UpdateStatus;
end;

procedure TOrchestrationPage.HandlerStress(Sender: TObject);
begin
  RunStop;
  PopulateStress;
  if FLinkMode = flaNone then
    HandlerLinks(nil);
  UpdateStatus;
end;

procedure TOrchestrationPage.HandlerZoomToFit(Sender: TObject);
begin
  FFlow.ZoomToFit;
  UpdateStatus;
end;

initialization
  TDemoPages.Register(TOrchestrationPage);
end.
