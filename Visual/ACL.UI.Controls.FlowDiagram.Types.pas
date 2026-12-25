////////////////////////////////////////////////////////////////////////////////
//
//  Project:   Artem's Controls Library aka ACL
//             v7.0
//
//  Purpose:   Flow Diagram - the model: cards (nodes) with fields and ports,
//             links, routing, layered auto layout and XML persistence.
//             Every coordinate of the model is in logical units (pixels at 96 dpi).
//
//  FPC:       Not tested
//
unit ACL.UI.Controls.FlowDiagram.Types;

{$I ACL.Config.inc}

interface

uses

  // System
  {System.}Classes,
  {System.}Generics.Collections,
  {System.}Generics.Defaults,
  {System.}Math,
  {System.}SysUtils,
  {System.}Types,
  System.UITypes,
  // ACL
  ACL.FileFormats.XML,
  ACL.Graphics;
const
  // Card metrics, logical units.
  acFlowNodeDefaultWidth = 248;
  acFlowNodeMinWidth = 120;
  acFlowHeaderHeight = 36;
  acFlowSubtitleHeight = 15;
  acFlowRowHeight = 24;
  acFlowPortRowHeight = 22;
  acFlowTextLineHeight = 16;
  acFlowChipHeight = 20;
  acFlowFooterHeight = 24;
  acFlowPadding = 10;
  acFlowPortRadius = 5;
  acFlowLinkStub = 18;
type
  TACLFlowData = class;
  TACLFlowNode = class;
  TACLFlowField = class;
  TACLFlowPort = class;
  TACLFlowLink = class;
  TACLFlowNodeKind = (fnkTrigger, fnkAgent, fnkTool, fnkDataSource, fnkRouter,
    fnkApproval, fnkGroup, fnkOutput);
  TACLFlowNodeState = (fnsIdle, fnsQueued, fnsRunning, fnsWaiting, fnsDone, fnsFailed, fnsSkipped);
  TACLFlowPortKind = (fpkInput, fpkOutput);
  TACLFlowFieldKind = (
    ffkText,      // read-only "caption: value" line
    ffkEdit,      // single-line text, edited in place
    ffkMemo,      // multi-line text limited to MaxLines, with an ellipsis
    ffkChoice,    // current value with a drop arrow
    ffkNumber,    // number with units, optionally a slider
    ffkToggle,    // switch
    ffkTags,      // chips with a "+"
    ffkKeyValue,  // key on the left, value on the right, both data
    ffkSection,   // caption of a group of rows
    ffkSeparator  // thin line
  );
  TACLFlowLinkAnimation = (flaNone, flaDashes, flaGradient, flaParticles);
  TACLFlowLinkArrow = (flhTriangle, flhOpen, flhDot, flhNone);
  TACLFlowLinkRouting = (flrCurved, flrOrthogonal);
  TACLFlowEasing = (feLinear, feInOut, feOutCubic);
  TACLFlowChange = (fcStructure, fcLayout, fcContent, fcState, fcSelection, fcLinkStyle);
  TACLFlowChanges = set of TACLFlowChange;
  TACLFlowPointArray = array of TPointF;
  TACLFlowColorArray = array of TAlphaColor;
  TACLFlowStringArray = array of string;
  // Width of a text in logical units. The control answers with real metrics;
  // without a control the model estimates.
  TACLFlowMeasureTextEvent = function (const AText: string; ABold: Boolean): Integer of object;
  TACLFlowChangeEvent = procedure (Sender: TObject; AChanges: TACLFlowChanges) of object;

  { TACLFlowLinkStyle }

  TACLFlowLinkStyleValue = (lsvColor, lsvGradient, lsvGradientFrom, lsvGradientTo,
    lsvWidth, lsvDashLength, lsvGapLength, lsvOpacity, lsvArrow, lsvGlow,
    lsvAnimation, lsvAnimationSpeed, lsvParticleCount, lsvParticleSize,
    lsvParticleColor, lsvRouting, lsvBandLength);
  TACLFlowLinkStyleValues = set of TACLFlowLinkStyleValue;
  // Look and motion of a link. A value that was never set comes from the parent:
  // the link's style falls back to TACLFlowData.DefaultLinkStyle.
  TACLFlowLinkStyle = class(TPersistent)
  strict private
    FAssigned: TACLFlowLinkStyleValues;
    FData: TACLFlowData;
    FGradientStops: TACLFlowColorArray;
    FParent: TACLFlowLinkStyle;
    FValues: array[TACLFlowLinkStyleValue] of Double;
    function GetAnimation: TACLFlowLinkAnimation;
    function GetArrow: TACLFlowLinkArrow;
    function GetBool(AIndex: Integer): Boolean;
    function GetColor(AIndex: Integer): TAlphaColor;
    function GetInt(AIndex: Integer): Integer;
    function GetRouting: TACLFlowLinkRouting;
    function GetSingle(AIndex: Integer): Single;
    function GetValue(AIndex: TACLFlowLinkStyleValue): Double;
    procedure SetAnimation(AValue: TACLFlowLinkAnimation);
    procedure SetArrow(AValue: TACLFlowLinkArrow);
    procedure SetBool(AIndex: Integer; AValue: Boolean);
    procedure SetColor(AIndex: Integer; AValue: TAlphaColor);
    procedure SetInt(AIndex: Integer; AValue: Integer);
    procedure SetRouting(AValue: TACLFlowLinkRouting);
    procedure SetSingle(AIndex: Integer; AValue: Single);
    procedure SetValue(AIndex: TACLFlowLinkStyleValue; const AValue: Double);
  protected
    procedure Changed;
    procedure Load(ANode: TACLXMLNode);
    procedure Save(ANode: TACLXMLNode);
  public
    constructor Create(AData: TACLFlowData; AParent: TACLFlowLinkStyle);
    procedure Assign(Source: TPersistent); override;
    function GradientStops: TACLFlowColorArray;
    function IsAssigned(AValue: TACLFlowLinkStyleValue): Boolean;
    function IsEmpty: Boolean;
    // Back to the parent's values.
    procedure Reset;
    // Two or more colours spread evenly along the path; an empty array returns to GradientFrom / GradientTo.
    procedure SetGradientStops(const AColors: array of TAlphaColor);
    property Animation: TACLFlowLinkAnimation read GetAnimation write SetAnimation;
    // Logical units per second; a negative speed runs from the target to the source.
    property AnimationSpeed: Single index Ord(lsvAnimationSpeed) read GetSingle write SetSingle;
    property Arrow: TACLFlowLinkArrow read GetArrow write SetArrow;
    // Length of the highlight band of flaGradient, logical units.
    property BandLength: Single index Ord(lsvBandLength) read GetSingle write SetSingle;
    // Solid colour, used when Gradient is off. None: the colour of the control's style.
    property Color: TAlphaColor index Ord(lsvColor) read GetColor write SetColor;
    // DashLength = 0 draws a solid stroke.
    property DashLength: Single index Ord(lsvDashLength) read GetSingle write SetSingle;
    property GapLength: Single index Ord(lsvGapLength) read GetSingle write SetSingle;
    property Glow: Boolean index Ord(lsvGlow) read GetBool write SetBool;
    property Gradient: Boolean index Ord(lsvGradient) read GetBool write SetBool;
    // None: the accent of the source node's kind / of the target node's kind.
    property GradientFrom: TAlphaColor index Ord(lsvGradientFrom) read GetColor write SetColor;
    property GradientTo: TAlphaColor index Ord(lsvGradientTo) read GetColor write SetColor;
    property Opacity: Integer index Ord(lsvOpacity) read GetInt write SetInt; // 0..255
    property ParticleColor: TAlphaColor index Ord(lsvParticleColor) read GetColor write SetColor;
    property ParticleCount: Integer index Ord(lsvParticleCount) read GetInt write SetInt;
    property ParticleSize: Single index Ord(lsvParticleSize) read GetSingle write SetSingle;
    property Routing: TACLFlowLinkRouting read GetRouting write SetRouting;
    property Width: Single index Ord(lsvWidth) read GetSingle write SetSingle;
  end;

  { TACLFlowPort }

  TACLFlowPort = class
  strict private
    FCaption: string;
    FDataType: string;
    FField: TACLFlowField;
    FId: string;
    FKind: TACLFlowPortKind;
    FNode: TACLFlowNode;
    FTag: NativeInt;
    procedure SetCaption(const AValue: string);
  protected
    FInHeader: Boolean;
  public
    // Centre of the port, relative to the node's top-left corner. Set by the layout.
    ViewPos: TPointF;
    constructor Create(ANode: TACLFlowNode; AKind: TACLFlowPortKind;
      const AId, ACaption: string; AField: TACLFlowField);
    function Position: TPointF; // absolute
    function LinkCount: Integer;
    property Caption: string read FCaption write SetCaption;
    // Free text ("text", "json", "tool"...): OnCanLink may compare the two ends.
    property DataType: string read FDataType write FDataType;
    // The row that carries the port, nil for a port of the card itself.
    property Field: TACLFlowField read FField;
    property Id: string read FId;
    property Kind: TACLFlowPortKind read FKind;
    property Node: TACLFlowNode read FNode;
    property Tag: NativeInt read FTag write FTag;
  end;

  { TACLFlowField }

  TACLFlowField = class
  strict private
    FCaption: string;
    FDecimals: Integer;
    FId: string;
    FItems: TStrings;
    FKind: TACLFlowFieldKind;
    FMaxLines: Integer;
    FMaxValue: Double;
    FMinValue: Double;
    FNode: TACLFlowNode;
    FPort: TACLFlowPort;
    FReadOnly: Boolean;
    FSlider: Boolean;
    FStep: Double;
    FTag: NativeInt;
    FUnits: string;
    FValue: string;
    function GetAsBoolean: Boolean;
    function GetAsFloat: Double;
    function GetItems: TStrings;
    procedure SetAsBoolean(AValue: Boolean);
    procedure SetAsFloat(const AValue: Double);
    procedure SetCaption(const AValue: string);
    procedure SetMaxLines(AValue: Integer);
    procedure SetValue(const AValue: string);
  protected
    FPortOwned: TACLFlowPort;
    procedure Load(ANode: TACLXMLNode);
    procedure Save(ANode: TACLXMLNode);
  public
    // Set by the layout, relative to the node's top-left corner.
    ViewRect: TRect;
    ValueRect: TRect;
    ViewChips: array of TRect;
    ViewChipAdd: TRect;
    // Free for the view: wrapped lines of a memo and the key they were made for.
    ViewCacheKey: string;
    ViewCache: TACLFlowStringArray;
    constructor Create(ANode: TACLFlowNode; AKind: TACLFlowFieldKind; const AId, ACaption, AValue: string);
    destructor Destroy; override;
    // Gives the row a port on its left (input) or right (output) edge.
    function AddPort(AKind: TACLFlowPortKind): TACLFlowPort;
    function DisplayValue: string;
    function HasItems: Boolean;
    function IsEditable: Boolean;
    function Tags: TACLFlowStringArray;
    procedure SetTags(const ATags: array of string);
    procedure TagAdd(const ATag: string);
    procedure TagDelete(AIndex: Integer);
    property AsBoolean: Boolean read GetAsBoolean write SetAsBoolean;
    property AsFloat: Double read GetAsFloat write SetAsFloat;
    property Caption: string read FCaption write SetCaption;
    property Decimals: Integer read FDecimals write FDecimals;
    property Id: string read FId;
    // Choices of a ffkChoice row, or tags offered by the "+" of a ffkTags row.
    property Items: TStrings read GetItems;
    property Kind: TACLFlowFieldKind read FKind;
    property MaxLines: Integer read FMaxLines write SetMaxLines;
    property MaxValue: Double read FMaxValue write FMaxValue;
    property MinValue: Double read FMinValue write FMinValue;
    property Node: TACLFlowNode read FNode;
    property Port: TACLFlowPort read FPort;
    property ReadOnly: Boolean read FReadOnly write FReadOnly;
    property Slider: Boolean read FSlider write FSlider;
    property Step: Double read FStep write FStep;
    property Tag: NativeInt read FTag write FTag;
    property Units: string read FUnits write FUnits;
    // Text for every kind: '1' / '0' for a toggle, a comma-separated list for tags.
    property Value: string read FValue write SetValue;
  end;

  { TACLFlowFields }

  TACLFlowFields = class(TObjectList<TACLFlowField>)
  strict private
    FNode: TACLFlowNode;
  public
    constructor Create(ANode: TACLFlowNode);
    function Add(AKind: TACLFlowFieldKind; const AId, ACaption, AValue: string): TACLFlowField; reintroduce;
    function AddChoice(const AId, ACaption, AValue: string; const AItems: array of string): TACLFlowField;
    function AddEdit(const AId, ACaption, AValue: string): TACLFlowField;
    function AddKeyValue(const AId, AKey, AValue: string): TACLFlowField;
    function AddMemo(const AId, ACaption, AValue: string; AMaxLines: Integer = 3): TACLFlowField;
    function AddNumber(const AId, ACaption: string; const AValue, AMin, AMax, AStep: Double;
      const AUnits: string = ''; ASlider: Boolean = False; ADecimals: Integer = 0): TACLFlowField;
    function AddSection(const ACaption: string): TACLFlowField;
    function AddSeparator: TACLFlowField;
    function AddTags(const AId, ACaption: string; const ATags: array of string): TACLFlowField;
    function AddText(const AId, ACaption, AValue: string): TACLFlowField;
    function AddToggle(const AId, ACaption: string; AValue: Boolean): TACLFlowField;
    function Find(const AId: string): TACLFlowField;
  end;

  { TACLFlowNode }

  TACLFlowNode = class
  strict private
    FBadge: string;
    FCollapsed: Boolean;
    FData: Pointer;
    FEnabled: Boolean;
    FFields: TACLFlowFields;
    FFooterText: string;
    FHeight: Integer;
    FHint: string;
    FId: string;
    FKind: TACLFlowNodeKind;
    FOwner: TACLFlowData;
    FPorts: TObjectList<TACLFlowPort>;
    FSelected: Boolean;
    FSubtitle: string;
    FTag: NativeInt;
    FTitle: string;
    FWidth: Integer;
    function GetBounds: TRect;
    function GetHeight: Integer;
    procedure SetBadge(const AValue: string);
    procedure SetCollapsed(AValue: Boolean);
    procedure SetEnabled(AValue: Boolean);
    procedure SetFooterText(const AValue: string);
    procedure SetKind(AValue: TACLFlowNodeKind);
    procedure SetLeft(AValue: Integer);
    procedure SetSubtitle(const AValue: string);
    procedure SetTitle(const AValue: string);
    procedure SetTop(AValue: Integer);
    procedure SetWidth(AValue: Integer);
  protected
    FStatusText: string;
    FDirty: Boolean;
    FLeft: Integer;
    FTop: Integer;
    FLayer: Integer;
    FOrder: Double;
    FState: TACLFlowNodeState;
    FStateStart: Int64;
    FStateEnd: Int64;
    FBodyTop: Integer;
    FFooterTop: Integer;
    procedure Calculate;
    procedure ContentChanged(ALayout: Boolean);
    procedure Load(ANode: TACLXMLNode);
    procedure Save(ANode: TACLXMLNode);
  public
    constructor Create(AOwner: TACLFlowData; AKind: TACLFlowNodeKind; const AId: string);
    destructor Destroy; override;
    function AddInput(const AId: string; const ACaption: string = ''): TACLFlowPort;
    function AddOutput(const AId: string; const ACaption: string = ''): TACLFlowPort;
    function FindPort(const AId: string): TACLFlowPort;
    function HasFooter: Boolean;
    function HeaderHeight: Integer;
    // Milliseconds since the node started to run; frozen when it finished.
    function Elapsed: Int64;
    procedure MoveTo(ALeft, ATop: Integer);
    // Run state. Running starts the clock; done, failed and skipped stop it; idle clears it.
    procedure SetState(AState: TACLFlowNodeState; const AStatusText: string = '');
    property Badge: string read FBadge write SetBadge;
    property Bounds: TRect read GetBounds;
    property Collapsed: Boolean read FCollapsed write SetCollapsed;
    property Data: Pointer read FData write FData;
    property Enabled: Boolean read FEnabled write SetEnabled;
    property Fields: TACLFlowFields read FFields;
    property FooterText: string read FFooterText write SetFooterText;
    property Height: Integer read GetHeight;
    property Hint: string read FHint write FHint;
    property Id: string read FId;
    property Kind: TACLFlowNodeKind read FKind write SetKind;
    property Left: Integer read FLeft write SetLeft;
    property Owner: TACLFlowData read FOwner;
    property Ports: TObjectList<TACLFlowPort> read FPorts;
    property Selected: Boolean read FSelected write FSelected;
    property State: TACLFlowNodeState read FState;
    property StatusText: string read FStatusText;
    property Subtitle: string read FSubtitle write SetSubtitle;
    property Tag: NativeInt read FTag write FTag;
    property Title: string read FTitle write SetTitle;
    property Top: Integer read FTop write SetTop;
    property Width: Integer read FWidth write SetWidth;
  end;

  { TACLFlowLink }

  TACLFlowLink = class
  strict private
    FCaption: string;
    FOwner: TACLFlowData;
    FSelected: Boolean;
    FSource: TACLFlowPort;
    FStyle: TACLFlowLinkStyle;
    FTag: NativeInt;
    FTarget: TACLFlowPort;
    function GetAnimation: TACLFlowLinkAnimation;
    function GetAnimationSpeed: Single;
    procedure SetAnimation(AValue: TACLFlowLinkAnimation);
    procedure SetAnimationSpeed(AValue: Single);
    procedure SetCaption(const AValue: string);
  protected
    procedure Calculate;
  public
    // The path, flattened, in logical units; Lengths[i] is the distance from the start to Points[i].
    Points: TACLFlowPointArray;
    Lengths: array of Single;
    Bounds: TRectF;
    // Animation clocks, owned by the control (ticks; 0 = not running).
    PulseStart: Int64;
    PulseDuration: Integer;
    RevealStart: Int64;
    Phase: Double;
    constructor Create(AOwner: TACLFlowData; ASource, ATarget: TACLFlowPort);
    destructor Destroy; override;
    function Length: Single;
    function PointAt(ADistance: Single): TPointF;
    function DistanceTo(const P: TPointF): Single;
    // True if the path, as it was last calculated, passes through the rectangle.
    function IntersectsRect(const R: TRectF): Boolean;
    property Animation: TACLFlowLinkAnimation read GetAnimation write SetAnimation;
    property AnimationSpeed: Single read GetAnimationSpeed write SetAnimationSpeed;
    property Caption: string read FCaption write SetCaption;
    property Owner: TACLFlowData read FOwner;
    property Selected: Boolean read FSelected write FSelected;
    property Source: TACLFlowPort read FSource;
    property Style: TACLFlowLinkStyle read FStyle;
    property Tag: NativeInt read FTag write FTag;
    property Target: TACLFlowPort read FTarget;
  end;

  { TACLFlowData }

  TACLFlowData = class
  strict private
    FChanges: TACLFlowChanges;
    FDefaultLinkStyle: TACLFlowLinkStyle;
    FLinks: TObjectList<TACLFlowLink>;
    FNodes: TObjectList<TACLFlowNode>;
    FUpdateCount: Integer;
    FOnChanged: TACLFlowChangeEvent;
    FOnMeasureText: TACLFlowMeasureTextEvent;
  protected
    FLinksDirty: Boolean;
    function MeasureText(const AText: string; ABold: Boolean): Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure BeginUpdate;
    procedure EndUpdate;
    procedure Changed(AChanges: TACLFlowChanges);
    // Recalculates the cards and the paths that are out of date. The control calls it before it draws.
    procedure Validate;
    procedure InvalidateLayout;
    function AddNode(AKind: TACLFlowNodeKind; const ATitle: string; const AId: string = ''): TACLFlowNode;
    function AddLink(ASource, ATarget: TACLFlowPort; const ACaption: string = ''): TACLFlowLink;
    function CanLink(ASource, ATarget: TACLFlowPort): Boolean;
    procedure Clear;
    // Every node back to idle, every link animation clock stopped.
    procedure ResetRun;
    procedure DeleteLink(ALink: TACLFlowLink);
    procedure DeleteNode(ANode: TACLFlowNode);
    function FindLink(ASource, ATarget: TACLFlowPort): TACLFlowLink;
    function FindNode(const AId: string): TACLFlowNode;
    function UniqueId(const APrefix: string): string;
    function ContentBounds: TRect;
    // Layered left-to-right layout: longest-path layers, barycentre ordering.
    procedure AutoLayout(AHorzGap: Integer = 90; AVertGap: Integer = 32);
    // Persistence
    procedure LoadFromStream(AStream: TStream);
    procedure LoadFromString(const AValue: string);
    // Reads the nodes into AList when it is given. AAppend keeps what is there and renames clashing ids.
    procedure LoadFromXML(ARoot: TACLXMLNode; AAppend: Boolean = False;
      AList: TList<TACLFlowNode> = nil; AOffsetX: Integer = 0; AOffsetY: Integer = 0);
    procedure SaveToStream(AStream: TStream);
    function SaveToString(ASelectedOnly: Boolean = False): string;
    procedure SaveToXML(ARoot: TACLXMLNode; ASelectedOnly: Boolean = False);
    property DefaultLinkStyle: TACLFlowLinkStyle read FDefaultLinkStyle;
    property Links: TObjectList<TACLFlowLink> read FLinks;
    property Nodes: TObjectList<TACLFlowNode> read FNodes;
    property OnChanged: TACLFlowChangeEvent read FOnChanged write FOnChanged;
    property OnMeasureText: TACLFlowMeasureTextEvent read FOnMeasureText write FOnMeasureText;
  end;
const
  acFlowNodeKindNames: array[TACLFlowNodeKind] of string = (
    'trigger', 'agent', 'tool', 'datasource', 'router', 'approval', 'group', 'output');
  acFlowFieldKindNames: array[TACLFlowFieldKind] of string = (
    'text', 'edit', 'memo', 'choice', 'number', 'toggle', 'tags', 'keyvalue', 'section', 'separator');
  acFlowNodeStateNames: array[TACLFlowNodeState] of string = (
    'Idle', 'Queued', 'Running', 'Waiting', 'Done', 'Failed', 'Skipped');
function acFlowTicks: Int64;
function acFlowEase(AEasing: TACLFlowEasing; const T: Double): Double;
function acFlowBlend(AFore, ABack: TAlphaColor; AAlpha: Integer): TAlphaColor;
function acFlowLerp(A, B: TAlphaColor; const T: Double): TAlphaColor;
function acFlowLuminance(AColor: TAlphaColor): Double;
function acFlowContrast(A, B: TAlphaColor): Double;
function acFlowFloatToStr(const AValue: Double; ADecimals: Integer = -1): string;
function acFlowStrToFloat(const AValue: string; const ADefault: Double = 0): Double;
// Colour at position T (0..1) of evenly spread stops.
function acFlowGradient(const AStops: TACLFlowColorArray; T: Double): TAlphaColor;
implementation

type
  TFlowNodeList = TList<TACLFlowNode>;
  TFlowNodeLayers = TObjectList<TFlowNodeList>;

  TFlowRouter = class
  strict private
    FLink: TACLFlowLink;
    FObstacles: array of TRectF;
    FOwnRects: array[0..1] of TRectF;
    function Hits(const APoints: TACLFlowPointArray; AFirstHit: PInteger = nil): Integer;
    function BuildCurve(const A, B: TPointF; const AWay: TACLFlowPointArray): TACLFlowPointArray;
    function BuildOrthogonal(const AAnchors: TACLFlowPointArray; ARadius: Single): TACLFlowPointArray;
    function BuildSmooth(const AAnchors: TACLFlowPointArray; AFull: Boolean): TACLFlowPointArray;
    function OrthogonalAnchors(const A, B: TPointF; AStub, ARoom: Single; AHits: PInteger = nil): TACLFlowPointArray;
    function RouteCurved(const A, B: TPointF): TACLFlowPointArray;
    function RouteOrthogonal(const A, B: TPointF; ARadius: Single): TACLFlowPointArray;
  public
    constructor Create(ALink: TACLFlowLink);
    function Route: TACLFlowPointArray;
  end;

var
  FFormat: TFormatSettings;
function acFlowTicks: Int64;
begin
{$IFDEF FPC}
  Result := GetTickCount64;
{$ELSE}
  Result := TThread.GetTickCount64;
{$ENDIF}
end;

function acFlowEase(AEasing: TACLFlowEasing; const T: Double): Double;
var
  X: Double;
begin
  X := EnsureRange(T, 0, 1);
  case AEasing of
    feInOut:
      if X < 0.5 then
        Result := 4 * X * X * X
      else
        Result := 1 - Power(-2 * X + 2, 3) / 2;
    feOutCubic:
      Result := 1 - Power(1 - X, 3);
  else
    Result := X;
  end;
end;

function acFlowBlend(AFore, ABack: TAlphaColor; AAlpha: Integer): TAlphaColor;
begin
  Result := acFlowLerp(ABack, AFore, AAlpha / 255);
end;

function acFlowLerp(A, B: TAlphaColor; const T: Double): TAlphaColor;
var
  X: Double;
begin
  X := EnsureRange(T, 0, 1);
  Result := TAlphaColor.FromARGB(
    Round(A.A + (B.A - A.A) * X), Round(A.R + (B.R - A.R) * X),
    Round(A.G + (B.G - A.G) * X), Round(A.B + (B.B - A.B) * X));
end;

function acFlowLuminance(AColor: TAlphaColor): Double;
  function Channel(AValue: Byte): Double;
  begin
    Result := AValue / 255;
    if Result <= 0.03928 then
      Result := Result / 12.92
    else
      Result := Power((Result + 0.055) / 1.055, 2.4);
  end;

begin
  Result := 0.2126 * Channel(AColor.R) + 0.7152 * Channel(AColor.G) + 0.0722 * Channel(AColor.B);
end;

function acFlowContrast(A, B: TAlphaColor): Double;
var
  L1, L2: Double;
begin
  L1 := acFlowLuminance(A);
  L2 := acFlowLuminance(B);
  if L1 < L2 then
    Result := (L2 + 0.05) / (L1 + 0.05)
  else
    Result := (L1 + 0.05) / (L2 + 0.05);
end;

function acFlowFloatToStr(const AValue: Double; ADecimals: Integer = -1): string;
begin
  if ADecimals >= 0 then
    Result := FormatFloat('0.' + StringOfChar('0', ADecimals), AValue, FFormat)
  else
    Result := FloatToStr(AValue, FFormat);
  if (ADecimals = 0) and (Result <> '') and (Result[System.Length(Result)] = '.') then
    SetLength(Result, System.Length(Result) - 1);
end;

function acFlowStrToFloat(const AValue: string; const ADefault: Double = 0): Double;
begin
  Result := StrToFloatDef(StringReplace(AValue, ',', '.', []), ADefault, FFormat);
end;

function acFlowGradient(const AStops: TACLFlowColorArray; T: Double): TAlphaColor;
var
  LCount, LIndex: Integer;
  LPos: Double;
begin
  LCount := System.Length(AStops);
  if LCount = 0 then
    Exit(TAlphaColor.None);
  if LCount = 1 then
    Exit(AStops[0]);
  T := EnsureRange(T, 0, 1);
  LPos := T * (LCount - 1);
  LIndex := Min(Trunc(LPos), LCount - 2);
  Result := acFlowLerp(AStops[LIndex], AStops[LIndex + 1], LPos - LIndex);
end;

function ColorToText(AColor: TAlphaColor): string;
begin
  Result := IntToHex(Cardinal(AColor), 8);
end;

function TextToColor(const AText: string): TAlphaColor;
begin
  Result := TAlphaColor(StrToInt64Def('$' + AText, 0));
end;

function RectFOf(const R: TRect; AInflate: Single): TRectF;
begin
  Result := TRectF.Create(R.Left - AInflate, R.Top - AInflate, R.Right + AInflate, R.Bottom + AInflate);
end;

function SegmentHitsRect(const A, B: TPointF; const R: TRectF): Boolean;
var
  T0, T1, LDx, LDy: Double;
  function Clip(const P, Q: Double): Boolean;
  var
    LR: Double;
  begin
    Result := True;
    if P = 0 then
      Exit(Q >= 0);
    LR := Q / P;
    if P < 0 then
    begin
      if LR > T1 then Exit(False);
      if LR > T0 then T0 := LR;
    end
    else
    begin
      if LR < T0 then Exit(False);
      if LR < T1 then T1 := LR;
    end;
  end;

begin
  // Liang-Barsky
  T0 := 0;
  T1 := 1;
  LDx := B.X - A.X;
  LDy := B.Y - A.Y;
  Result := Clip(-LDx, A.X - R.Left) and Clip(LDx, R.Right - A.X) and
    Clip(-LDy, A.Y - R.Top) and Clip(LDy, R.Bottom - A.Y);
end;

{ TFlowRouter }

constructor TFlowRouter.Create(ALink: TACLFlowLink);
var
  LNode: TACLFlowNode;
  LCount: Integer;
begin
  FLink := ALink;
  SetLength(FObstacles, ALink.Owner.Nodes.Count);
  LCount := 0;
  for LNode in ALink.Owner.Nodes do
    if (LNode <> ALink.Source.Node) and (LNode <> ALink.Target.Node) then
    begin
      FObstacles[LCount] := RectFOf(LNode.Bounds, 6);
      Inc(LCount);
    end;
  SetLength(FObstacles, LCount);
  // The path leaves and enters its own cards through their edges: a little smaller, so that the ports do not count.
  FOwnRects[0] := RectFOf(ALink.Source.Node.Bounds, -3);
  FOwnRects[1] := RectFOf(ALink.Target.Node.Bounds, -3);
end;

function TFlowRouter.Hits(const APoints: TACLFlowPointArray; AFirstHit: PInteger): Integer;
var
  LHit: Boolean;
  I, J: Integer;
begin
  Result := 0;
  if AFirstHit <> nil then
    AFirstHit^ := -1;
  for J := 0 to High(FObstacles) do
  begin
    LHit := False;
    for I := 0 to High(APoints) - 1 do
      if SegmentHitsRect(APoints[I], APoints[I + 1], FObstacles[J]) then
      begin
        LHit := True;
        Break;
      end;
    if LHit then
    begin
      if (AFirstHit <> nil) and (AFirstHit^ < 0) then
        AFirstHit^ := J;
      Inc(Result);
    end;
  end;
  for J := 0 to 1 do
    for I := 0 to High(APoints) - 1 do
      if SegmentHitsRect(APoints[I], APoints[I + 1], FOwnRects[J]) then
      begin
        Inc(Result);
        Break;
      end;
end;

function TFlowRouter.BuildCurve(const A, B: TPointF; const AWay: TACLFlowPointArray): TACLFlowPointArray;
var
  LAnchors: TACLFlowPointArray;
  LCount, LSteps: Integer;
  LHandle, T, U: Single;
  P0, P1, P2, P3: TPointF;
  I, J: Integer;
begin
  SetLength(LAnchors, System.Length(AWay) + 2);
  LAnchors[0] := A;
  for I := 0 to High(AWay) do
    LAnchors[I + 1] := AWay[I];
  LAnchors[High(LAnchors)] := B;
  LCount := 0;
  SetLength(Result, 0);
  for I := 0 to High(LAnchors) - 1 do
  begin
    P0 := LAnchors[I];
    P3 := LAnchors[I + 1];
    if P3.X >= P0.X then
      LHandle := EnsureRange((P3.X - P0.X) * 0.5, 24, 180)
    else
      LHandle := EnsureRange(60 + (P0.X - P3.X) * 0.3, 60, 220);
    // A short segment between two way points must not loop.
    if System.Length(AWay) > 0 then
      LHandle := Min(LHandle, Max(24, Abs(P3.X - P0.X) * 0.5));
    P1 := TPointF.Create(P0.X + LHandle, P0.Y);
    P2 := TPointF.Create(P3.X - LHandle, P3.Y);
    LSteps := EnsureRange(Round((Abs(P3.X - P0.X) + Abs(P3.Y - P0.Y)) / 7), 10, 48);
    SetLength(Result, LCount + LSteps + 1);
    for J := Ord(I > 0) to LSteps do
    begin
      T := J / LSteps;
      U := 1 - T;
      Result[LCount] := TPointF.Create(
        U * U * U * P0.X + 3 * U * U * T * P1.X + 3 * U * T * T * P2.X + T * T * T * P3.X,
        U * U * U * P0.Y + 3 * U * U * T * P1.Y + 3 * U * T * T * P2.Y + T * T * T * P3.Y);
      Inc(LCount);
    end;
  end;
  SetLength(Result, LCount);
end;

function TFlowRouter.RouteCurved(const A, B: TPointF): TACLFlowPointArray;
const
  // Distance kept from the cards by a way around them: the widest that is free.
  Rooms: array[0..2] of Single = (64, 44, 28);
var
  LBest, LTry: TACLFlowPointArray;
  LBestHits, LHit, LHits, LNextHit, LSide: Integer;
  LForward, LImproved: Boolean;
  LWay, LWayTry: TACLFlowPointArray;
  LPoint: TPointF;
  LRect: TRectF;
  LAnchors, LAnchorsTry: TACLFlowPointArray;
  LAttempt, I, J: Integer;
begin
  SetLength(LWay, 0);
  LBest := BuildCurve(A, B, LWay);
  LBestHits := Hits(LBest, @LHit);
  LAttempt := 0;
  while (LBestHits > 0) and (LHit >= 0) and (LAttempt < 3) do
  begin
    Inc(LAttempt);
    LRect := FObstacles[LHit];
    LRect.Inflate(12, 12);
    LImproved := False;
    LNextHit := -1;
    // Pass above or below the card, along its whole width: the nearer side first.
    for LSide := 0 to 1 do
    begin
      if (LSide = 0) = (Abs(A.Y + B.Y - 2 * LRect.Top) <= Abs(A.Y + B.Y - 2 * LRect.Bottom)) then
        LPoint := TPointF.Create(LRect.Left, LRect.Top)
      else
        LPoint := TPointF.Create(LRect.Left, LRect.Bottom);
      LForward := B.X >= A.X;
      if not LForward then
        LPoint.X := LRect.Right;
      // Way points stay ordered along the direction of the link.
      SetLength(LWayTry, System.Length(LWay) + 2);
      J := 0;
      while (J < System.Length(LWay)) and ((LWay[J].X < LPoint.X) = LForward) do
        Inc(J);
      for I := 0 to J - 1 do
        LWayTry[I] := LWay[I];
      LWayTry[J] := LPoint;
      if LForward then
        LWayTry[J + 1] := TPointF.Create(LRect.Right, LPoint.Y)
      else
        LWayTry[J + 1] := TPointF.Create(LRect.Left, LPoint.Y);
      for I := J to High(LWay) do
        LWayTry[I + 2] := LWay[I];
      LTry := BuildCurve(A, B, LWayTry);
      LHits := Hits(LTry, @J);
      if LHits < LBestHits then
      begin
        LBest := LTry;
        LBestHits := LHits;
        LNextHit := J;
        LWay := Copy(LWayTry);
        LImproved := True;
        Break;
      end;
    end;
    if not LImproved then
      Break;
    LHit := LNextHit;
  end;
  // A curve that still runs under a card - a link that goes backwards always crosses its own
  // two cards - takes the way of the right-angled route, which goes around the cards, and stays
  // a curve: the corners of that way only guide it. The way is taken wide enough for the curve
  // to round every corner in full; failing that, wide with some corners rounded less.
  for LSide := 0 to 1 do
    if LBestHits > 0 then
      for I := Low(Rooms) to High(Rooms) do
      begin
        LAnchors := OrthogonalAnchors(A, B, Rooms[I], Rooms[I], @LHits);
        if LHits = 0 then
        begin
          LTry := BuildSmooth(LAnchors, LSide = 0);
          if Hits(LTry) = 0 then
          begin
            LBest := LTry;
            LBestHits := 0;
            Break;
          end;
        end;
      end;
  // No room for that: the way hugs the cards, and each corner is rounded as far as the cards allow.
  if LBestHits > 0 then
  begin
    LAnchors := OrthogonalAnchors(A, B, 1.5 * acFlowLinkStub, 12, @LHits);
    LAnchorsTry := OrthogonalAnchors(A, B, acFlowLinkStub, 12, @J);
    if (J < LHits) or (J = LHits) and (System.Length(LAnchorsTry) < System.Length(LAnchors)) then
      LAnchors := LAnchorsTry;
    LTry := BuildSmooth(LAnchors, False);
    if Hits(LTry) < LBestHits then
      LBest := LTry;
  end;
  Result := LBest;
end;

function TFlowRouter.BuildSmooth(const AAnchors: TACLFlowPointArray; AFull: Boolean): TACLFlowPointArray;
const
  // Share of the two sides of a corner that its curve takes: all of it, unless a card is in the way.
  Shares: array[0..5] of Single = (1, 0.75, 0.5, 0.33, 0.2, 0.1);
var
  LArc, LCorner: TACLFlowPointArray;
  LCount, LSteps: Integer;
  LIn, LOut, LLenIn, LLenOut: Single;
  P, PA, PB, PC: TPointF;
  T, U: Single;
  I, J, K: Integer;

  procedure Add(const APoint: TPointF);
  begin
    if (LCount > 0) and (Result[LCount - 1].Distance(APoint) < 0.05) then
      Exit;
    if LCount = System.Length(Result) then
      SetLength(Result, LCount + 64);
    Result[LCount] := APoint;
    Inc(LCount);
  end;

begin
  LCount := 0;
  SetLength(Result, 0);
  SetLength(LCorner, 3);
  Add(AAnchors[0]);
  for I := 1 to High(AAnchors) - 1 do
  begin
    PB := AAnchors[I];
    LLenIn := PB.Distance(AAnchors[I - 1]);
    LLenOut := PB.Distance(AAnchors[I + 1]);
    if (LLenIn < 0.5) or (LLenOut < 0.5) then
    begin
      Add(PB);
      Continue;
    end;
    // Two corners share the side between them, half each: the curves meet in its middle
    // with the same direction. The first and the last side are not shared.
    LIn := LLenIn;
    if I > 1 then
      LIn := LIn / 2;
    LOut := LLenOut;
    if I < High(AAnchors) - 1 then
      LOut := LOut / 2;
    for K := Low(Shares) to High(Shares) do
    begin
      T := LIn * Shares[K] / LLenIn;
      PA := TPointF.Create(PB.X + (AAnchors[I - 1].X - PB.X) * T, PB.Y + (AAnchors[I - 1].Y - PB.Y) * T);
      T := LOut * Shares[K] / LLenOut;
      PC := TPointF.Create(PB.X + (AAnchors[I + 1].X - PB.X) * T, PB.Y + (AAnchors[I + 1].Y - PB.Y) * T);
      LSteps := EnsureRange(Round((PA.Distance(PB) + PB.Distance(PC)) / 6), 6, 40);
      SetLength(LArc, LSteps + 1);
      for J := 0 to LSteps do
      begin
        T := J / LSteps;
        U := 1 - T;
        LArc[J] := TPointF.Create(U * U * PA.X + 2 * U * T * PB.X + T * T * PC.X,
          U * U * PA.Y + 2 * U * T * PB.Y + T * T * PC.Y);
      end;
      // The curve cuts the corner: it must not meet a card that the corner itself goes around.
      LCorner[0] := PA;
      LCorner[1] := PB;
      LCorner[2] := PC;
      if AFull or (K = High(Shares)) or (Hits(LArc) <= Hits(LCorner)) then
        Break;
    end;
    for J := 0 to High(LArc) do
    begin
      P := LArc[J];
      Add(P);
    end;
  end;
  Add(AAnchors[High(AAnchors)]);
  SetLength(Result, LCount);
end;

function TFlowRouter.BuildOrthogonal(const AAnchors: TACLFlowPointArray; ARadius: Single): TACLFlowPointArray;
var
  ArcSteps: Integer;
  LCount: Integer;
  LIn, LOut, LRadius: Single;
  P, PA, PB, PC: TPointF;
  T, U: Single;
  I, J: Integer;
begin
  ArcSteps := EnsureRange(Round(ARadius / 2), 5, 14);
  SetLength(Result, System.Length(AAnchors) * (ArcSteps + 2));
  LCount := 0;
  Result[LCount] := AAnchors[0];
  Inc(LCount);
  for I := 1 to High(AAnchors) - 1 do
  begin
    PA := AAnchors[I - 1];
    PB := AAnchors[I];
    PC := AAnchors[I + 1];
    LIn := PB.Distance(PA);
    LOut := PB.Distance(PC);
    LRadius := Min(ARadius, Min(LIn, LOut) / 2);
    if LRadius < 1 then
    begin
      Result[LCount] := PB;
      Inc(LCount);
      Continue;
    end;
    PA := TPointF.Create(PB.X + (PA.X - PB.X) * LRadius / LIn, PB.Y + (PA.Y - PB.Y) * LRadius / LIn);
    PC := TPointF.Create(PB.X + (PC.X - PB.X) * LRadius / LOut, PB.Y + (PC.Y - PB.Y) * LRadius / LOut);
    // A quadratic curve through the corner is close enough to a quarter of a circle.
    for J := 0 to ArcSteps do
    begin
      T := J / ArcSteps;
      U := 1 - T;
      P := TPointF.Create(U * U * PA.X + 2 * U * T * PB.X + T * T * PC.X,
        U * U * PA.Y + 2 * U * T * PB.Y + T * T * PC.Y);
      Result[LCount] := P;
      Inc(LCount);
    end;
  end;
  Result[LCount] := AAnchors[High(AAnchors)];
  Inc(LCount);
  SetLength(Result, LCount);
end;

function TFlowRouter.RouteOrthogonal(const A, B: TPointF; ARadius: Single): TACLFlowPointArray;
begin
  Result := BuildOrthogonal(OrthogonalAnchors(A, B, acFlowLinkStub, 12), ARadius);
end;

function TFlowRouter.OrthogonalAnchors(const A, B: TPointF; AStub, ARoom: Single; AHits: PInteger): TACLFlowPointArray;
const
  HitCost = 100000;
var
  LBest: TACLFlowPointArray;
  LBestScore: Double;
  procedure Consider(const AAnchors: array of TPointF);
  var
    LAnchors: TACLFlowPointArray;
    LScore: Double;
    I: Integer;
  begin
    SetLength(LAnchors, System.Length(AAnchors));
    LScore := 0;
    for I := 0 to High(AAnchors) do
    begin
      LAnchors[I] := AAnchors[I];
      if I > 0 then
        LScore := LScore + AAnchors[I].Distance(AAnchors[I - 1]);
    end;
    LScore := LScore + Hits(LAnchors) * HitCost;
    if LScore < LBestScore then
    begin
      LBestScore := LScore;
      LBest := LAnchors;
    end;
  end;

var
  LRect: TRectF;
  LX1, LX2: Single;
  I: Integer;
begin
  LBestScore := MaxDouble;
  LX1 := A.X + AStub;
  LX2 := B.X - AStub;
  if LX2 >= LX1 then
  begin
    Consider([A, TPointF.Create((LX1 + LX2) / 2, A.Y), TPointF.Create((LX1 + LX2) / 2, B.Y), B]);
    if LBestScore >= HitCost then
    begin
      Consider([A, TPointF.Create(LX1, A.Y), TPointF.Create(LX1, B.Y), B]);
      Consider([A, TPointF.Create(LX2, A.Y), TPointF.Create(LX2, B.Y), B]);
      for I := 0 to High(FObstacles) do
      begin
        LRect := FObstacles[I];
        if (LRect.Left - 10 > LX1) and (LRect.Left - 10 < LX2) then
          Consider([A, TPointF.Create(LRect.Left - 10, A.Y), TPointF.Create(LRect.Left - 10, B.Y), B]);
        if (LRect.Right + 10 > LX1) and (LRect.Right + 10 < LX2) then
          Consider([A, TPointF.Create(LRect.Right + 10, A.Y), TPointF.Create(LRect.Right + 10, B.Y), B]);
      end;
    end;
  end;
  if LBestScore >= HitCost then
  begin
    // Around: out of the source, along a free horizontal channel, into the target.
    Consider([A, TPointF.Create(LX1, A.Y), TPointF.Create(LX1, (A.Y + B.Y) / 2),
      TPointF.Create(LX2, (A.Y + B.Y) / 2), TPointF.Create(LX2, B.Y), B]);
    for I := -2 to High(FObstacles) do
    begin
      if I = -2 then
        LRect := RectFOf(FLink.Source.Node.Bounds, 6)
      else if I = -1 then
        LRect := RectFOf(FLink.Target.Node.Bounds, 6)
      else
        LRect := FObstacles[I];
      Consider([A, TPointF.Create(LX1, A.Y), TPointF.Create(LX1, LRect.Top - ARoom),
        TPointF.Create(LX2, LRect.Top - ARoom), TPointF.Create(LX2, B.Y), B]);
      Consider([A, TPointF.Create(LX1, A.Y), TPointF.Create(LX1, LRect.Bottom + ARoom),
        TPointF.Create(LX2, LRect.Bottom + ARoom), TPointF.Create(LX2, B.Y), B]);
    end;
  end;
  if AHits <> nil then
    AHits^ := Trunc(LBestScore / HitCost);
  Result := LBest;
end;

function TFlowRouter.Route: TACLFlowPointArray;
var
  A, B: TPointF;
begin
  A := FLink.Source.Position;
  B := FLink.Target.Position;
  if FLink.Style.Routing = flrOrthogonal then
    Result := RouteOrthogonal(A, B, 9)
  else
    Result := RouteCurved(A, B);
end;

{ TACLFlowLinkStyle }

constructor TACLFlowLinkStyle.Create(AData: TACLFlowData; AParent: TACLFlowLinkStyle);
begin
  FData := AData;
  FParent := AParent;
  if AParent = nil then
  begin
    // The root holds every default.
    FValues[lsvGradient] := 1;
    FValues[lsvWidth] := 2;
    FValues[lsvDashLength] := 0;
    FValues[lsvGapLength] := 6;
    FValues[lsvOpacity] := 255;
    FValues[lsvArrow] := Ord(flhTriangle);
    FValues[lsvAnimation] := Ord(flaNone);
    FValues[lsvAnimationSpeed] := 60;
    FValues[lsvParticleCount] := 3;
    FValues[lsvParticleSize] := 6;
    FValues[lsvRouting] := Ord(flrCurved);
    FValues[lsvBandLength] := 70;
  end;
end;

procedure TACLFlowLinkStyle.Assign(Source: TPersistent);
var
  LSource: TACLFlowLinkStyle;
  LValue: TACLFlowLinkStyleValue;
begin
  if Source is TACLFlowLinkStyle then
  begin
    LSource := TACLFlowLinkStyle(Source);
    for LValue := Low(LValue) to High(LValue) do
      if LSource.IsAssigned(LValue) or (FParent = nil) then
        FValues[LValue] := LSource.GetValue(LValue);
    if FParent <> nil then
      FAssigned := LSource.FAssigned;
    FGradientStops := Copy(LSource.FGradientStops);
    Changed;
  end
  else
    inherited;
end;

procedure TACLFlowLinkStyle.Changed;
begin
  if FData <> nil then
  begin
    FData.FLinksDirty := True;
    FData.Changed([fcLinkStyle]);
  end;
end;

function TACLFlowLinkStyle.GetValue(AIndex: TACLFlowLinkStyleValue): Double;
begin
  if (FParent = nil) or (AIndex in FAssigned) then
    Result := FValues[AIndex]
  else
    Result := FParent.GetValue(AIndex);
end;

procedure TACLFlowLinkStyle.SetValue(AIndex: TACLFlowLinkStyleValue; const AValue: Double);
begin
  if not (AIndex in FAssigned) or (FValues[AIndex] <> AValue) then
  begin
    Include(FAssigned, AIndex);
    FValues[AIndex] := AValue;
    Changed;
  end;
end;

function TACLFlowLinkStyle.GetAnimation: TACLFlowLinkAnimation;
begin
  Result := TACLFlowLinkAnimation(Round(GetValue(lsvAnimation)));
end;

function TACLFlowLinkStyle.GetArrow: TACLFlowLinkArrow;
begin
  Result := TACLFlowLinkArrow(Round(GetValue(lsvArrow)));
end;

function TACLFlowLinkStyle.GetBool(AIndex: Integer): Boolean;
begin
  Result := GetValue(TACLFlowLinkStyleValue(AIndex)) <> 0;
end;

function TACLFlowLinkStyle.GetColor(AIndex: Integer): TAlphaColor;
begin
  Result := TAlphaColor(Round(GetValue(TACLFlowLinkStyleValue(AIndex))));
end;

function TACLFlowLinkStyle.GetInt(AIndex: Integer): Integer;
begin
  Result := Round(GetValue(TACLFlowLinkStyleValue(AIndex)));
end;

function TACLFlowLinkStyle.GetRouting: TACLFlowLinkRouting;
begin
  Result := TACLFlowLinkRouting(Round(GetValue(lsvRouting)));
end;

function TACLFlowLinkStyle.GetSingle(AIndex: Integer): Single;
begin
  Result := GetValue(TACLFlowLinkStyleValue(AIndex));
end;

function TACLFlowLinkStyle.GradientStops: TACLFlowColorArray;
begin
  if (System.Length(FGradientStops) = 0) and (FParent <> nil) then
    Result := FParent.GradientStops
  else
    Result := FGradientStops;
end;

function TACLFlowLinkStyle.IsAssigned(AValue: TACLFlowLinkStyleValue): Boolean;
begin
  Result := (FParent = nil) or (AValue in FAssigned);
end;

function TACLFlowLinkStyle.IsEmpty: Boolean;
begin
  Result := (FAssigned = []) and (System.Length(FGradientStops) = 0);
end;

procedure TACLFlowLinkStyle.Reset;
begin
  if FParent <> nil then
  begin
    FAssigned := [];
    SetLength(FGradientStops, 0);
    Changed;
  end;
end;

procedure TACLFlowLinkStyle.SetAnimation(AValue: TACLFlowLinkAnimation);
begin
  SetValue(lsvAnimation, Ord(AValue));
end;

procedure TACLFlowLinkStyle.SetArrow(AValue: TACLFlowLinkArrow);
begin
  SetValue(lsvArrow, Ord(AValue));
end;

procedure TACLFlowLinkStyle.SetBool(AIndex: Integer; AValue: Boolean);
begin
  SetValue(TACLFlowLinkStyleValue(AIndex), Ord(AValue));
end;

procedure TACLFlowLinkStyle.SetColor(AIndex: Integer; AValue: TAlphaColor);
begin
  SetValue(TACLFlowLinkStyleValue(AIndex), Cardinal(AValue));
end;

procedure TACLFlowLinkStyle.SetGradientStops(const AColors: array of TAlphaColor);
var
  I: Integer;
begin
  SetLength(FGradientStops, System.Length(AColors));
  for I := 0 to High(AColors) do
    FGradientStops[I] := AColors[I];
  Changed;
end;

procedure TACLFlowLinkStyle.SetInt(AIndex: Integer; AValue: Integer);
begin
  SetValue(TACLFlowLinkStyleValue(AIndex), AValue);
end;

procedure TACLFlowLinkStyle.SetRouting(AValue: TACLFlowLinkRouting);
begin
  SetValue(lsvRouting, Ord(AValue));
end;

procedure TACLFlowLinkStyle.SetSingle(AIndex: Integer; AValue: Single);
begin
  SetValue(TACLFlowLinkStyleValue(AIndex), AValue);
end;

const
  LinkStyleValueNames: array[TACLFlowLinkStyleValue] of string = (
    'color', 'gradient', 'from', 'to', 'width', 'dash', 'gap', 'opacity', 'arrow', 'glow',
    'animation', 'speed', 'particles', 'particleSize', 'particleColor', 'routing', 'band');
  LinkStyleColors = [lsvColor, lsvGradientFrom, lsvGradientTo, lsvParticleColor];
procedure TACLFlowLinkStyle.Load(ANode: TACLXMLNode);
var
  LList: TStringList;
  LText: string;
  LValue: TACLFlowLinkStyleValue;
  I: Integer;
begin
  FAssigned := [];
  SetLength(FGradientStops, 0);
  if ANode = nil then
    Exit;
  for LValue := Low(LValue) to High(LValue) do
    if ANode.Attrs.Contains(LinkStyleValueNames[LValue]) then
    begin
      LText := ANode.Attrs.Get(LinkStyleValueNames[LValue]);
      if LValue in LinkStyleColors then
        FValues[LValue] := Cardinal(TextToColor(LText))
      else
        FValues[LValue] := acFlowStrToFloat(LText);
      Include(FAssigned, LValue);
    end;
  LText := ANode.Attrs.Get('stops');
  if LText <> '' then
  begin
    LList := TStringList.Create;
    try
      LList.CommaText := LText;
      SetLength(FGradientStops, LList.Count);
      for I := 0 to LList.Count - 1 do
        FGradientStops[I] := TextToColor(LList[I]);
    finally
      LList.Free;
    end;
  end;
end;

procedure TACLFlowLinkStyle.Save(ANode: TACLXMLNode);
var
  LText: string;
  LValue: TACLFlowLinkStyleValue;
  I: Integer;
begin
  for LValue := Low(LValue) to High(LValue) do
    if IsAssigned(LValue) then
    begin
      if LValue in LinkStyleColors then
        ANode.Attrs.Add(LinkStyleValueNames[LValue], ColorToText(TAlphaColor(Round(FValues[LValue]))))
      else
        ANode.Attrs.Add(LinkStyleValueNames[LValue], acFlowFloatToStr(FValues[LValue]));
    end;
  if System.Length(FGradientStops) > 0 then
  begin
    LText := '';
    for I := 0 to High(FGradientStops) do
    begin
      if I > 0 then
        LText := LText + ',';
      LText := LText + ColorToText(FGradientStops[I]);
    end;
    ANode.Attrs.Add('stops', LText);
  end;
end;

{ TACLFlowPort }

constructor TACLFlowPort.Create(ANode: TACLFlowNode; AKind: TACLFlowPortKind;
  const AId, ACaption: string; AField: TACLFlowField);
begin
  FNode := ANode;
  FKind := AKind;
  FId := AId;
  FCaption := ACaption;
  FField := AField;
end;

function TACLFlowPort.LinkCount: Integer;
var
  LLink: TACLFlowLink;
begin
  Result := 0;
  for LLink in FNode.Owner.Links do
    if (LLink.Source = Self) or (LLink.Target = Self) then
      Inc(Result);
end;

function TACLFlowPort.Position: TPointF;
begin
  FNode.Owner.Validate;
  Result := TPointF.Create(FNode.Left + ViewPos.X, FNode.Top + ViewPos.Y);
end;

procedure TACLFlowPort.SetCaption(const AValue: string);
begin
  if FCaption <> AValue then
  begin
    FCaption := AValue;
    FNode.ContentChanged(True);
  end;
end;

{ TACLFlowField }

constructor TACLFlowField.Create(ANode: TACLFlowNode;
  AKind: TACLFlowFieldKind; const AId, ACaption, AValue: string);
begin
  FNode := ANode;
  FKind := AKind;
  FId := AId;
  FCaption := ACaption;
  FValue := AValue;
  FMaxLines := 3;
  FMaxValue := 100;
  FStep := 1;
end;

destructor TACLFlowField.Destroy;
begin
  FreeAndNil(FItems);
  inherited;
end;

function TACLFlowField.AddPort(AKind: TACLFlowPortKind): TACLFlowPort;
begin
  if FPort = nil then
  begin
    FPort := TACLFlowPort.Create(FNode, AKind, FId, '', Self);
    FNode.Ports.Add(FPort);
    FNode.ContentChanged(True);
  end;
  Result := FPort;
end;

function TACLFlowField.DisplayValue: string;
begin
  case FKind of
    ffkNumber:
      begin
        Result := acFlowFloatToStr(AsFloat, FDecimals);
        if FUnits <> '' then
          Result := Result + ' ' + FUnits;
      end;
    ffkToggle:
      if AsBoolean then
        Result := 'On'
      else
        Result := 'Off';
  else
    Result := FValue;
  end;
end;

function TACLFlowField.GetAsBoolean: Boolean;
begin
  Result := (FValue = '1') or SameText(FValue, 'true');
end;

function TACLFlowField.GetAsFloat: Double;
begin
  Result := acFlowStrToFloat(FValue);
end;

function TACLFlowField.GetItems: TStrings;
begin
  if FItems = nil then
    FItems := TStringList.Create;
  Result := FItems;
end;

function TACLFlowField.HasItems: Boolean;
begin
  Result := (FItems <> nil) and (FItems.Count > 0);
end;

function TACLFlowField.IsEditable: Boolean;
begin
  Result := not FReadOnly and FNode.Enabled and
    (FKind in [ffkEdit, ffkMemo, ffkChoice, ffkNumber, ffkToggle, ffkTags, ffkKeyValue]);
end;

procedure TACLFlowField.SetAsBoolean(AValue: Boolean);
begin
  if AValue then
    Value := '1'
  else
    Value := '0';
end;

procedure TACLFlowField.SetAsFloat(const AValue: Double);
begin
  Value := acFlowFloatToStr(AValue, FDecimals);
end;

procedure TACLFlowField.SetCaption(const AValue: string);
begin
  if FCaption <> AValue then
  begin
    FCaption := AValue;
    FNode.ContentChanged(False);
  end;
end;

procedure TACLFlowField.SetMaxLines(AValue: Integer);
begin
  AValue := EnsureRange(AValue, 1, 20);
  if FMaxLines <> AValue then
  begin
    FMaxLines := AValue;
    FNode.ContentChanged(True);
  end;
end;

procedure TACLFlowField.SetTags(const ATags: array of string);
var
  LText: string;
  I: Integer;
begin
  LText := '';
  for I := 0 to High(ATags) do
  begin
    if I > 0 then
      LText := LText + ',';
    LText := LText + ATags[I];
  end;
  Value := LText;
end;

procedure TACLFlowField.SetValue(const AValue: string);
begin
  if FValue <> AValue then
  begin
    FValue := AValue;
    ViewCacheKey := '';
    FNode.ContentChanged(FKind = ffkTags);
  end;
end;

procedure TACLFlowField.TagAdd(const ATag: string);
var
  LTags: TACLFlowStringArray;
  I: Integer;
begin
  if Trim(ATag) = '' then
    Exit;
  LTags := Tags;
  for I := 0 to High(LTags) do
    if SameText(LTags[I], Trim(ATag)) then
      Exit;
  SetLength(LTags, System.Length(LTags) + 1);
  LTags[High(LTags)] := Trim(ATag);
  SetTags(LTags);
end;

procedure TACLFlowField.TagDelete(AIndex: Integer);
var
  LTags: TACLFlowStringArray;
  I: Integer;
begin
  LTags := Tags;
  if (AIndex < 0) or (AIndex > High(LTags)) then
    Exit;
  for I := AIndex to High(LTags) - 1 do
    LTags[I] := LTags[I + 1];
  SetLength(LTags, System.Length(LTags) - 1);
  SetTags(LTags);
end;

function TACLFlowField.Tags: TACLFlowStringArray;
var
  LCount, LPos, LStart: Integer;
  LItem: string;
begin
  SetLength(Result, 0);
  LCount := 0;
  LStart := 1;
  for LPos := 1 to System.Length(FValue) + 1 do
    if (LPos > System.Length(FValue)) or (FValue[LPos] = ',') then
    begin
      LItem := Trim(Copy(FValue, LStart, LPos - LStart));
      if LItem <> '' then
      begin
        SetLength(Result, LCount + 1);
        Result[LCount] := LItem;
        Inc(LCount);
      end;
      LStart := LPos + 1;
    end;
end;

procedure TACLFlowField.Load(ANode: TACLXMLNode);
begin
  FCaption := ANode.Attrs.Get('caption');
  FValue := ANode.Attrs.Get('value');
  FMinValue := acFlowStrToFloat(ANode.Attrs.Get('min'), 0);
  FMaxValue := acFlowStrToFloat(ANode.Attrs.Get('max'), 100);
  FStep := acFlowStrToFloat(ANode.Attrs.Get('step'), 1);
  FDecimals := ANode.Attrs.GetAsInt32('decimals');
  FUnits := ANode.Attrs.Get('units');
  FSlider := ANode.Attrs.GetAsBool('slider');
  FReadOnly := ANode.Attrs.GetAsBool('readonly');
  FMaxLines := EnsureRange(ANode.Attrs.GetAsInt32('lines', 3), 1, 20);
  if ANode.Attrs.Contains('items') then
    Items.Text := ANode.Attrs.Get('items');
  if ANode.Attrs.Contains('port') then
  begin
    AddPort(TACLFlowPortKind(Ord(ANode.Attrs.Get('port') = 'out')));
    FPort.DataType := ANode.Attrs.Get('portType');
  end;
end;

procedure TACLFlowField.Save(ANode: TACLXMLNode);
begin
  ANode.Attrs.Add('kind', acFlowFieldKindNames[FKind]);
  ANode.Attrs.Add('id', FId);
  ANode.Attrs.Add('caption', FCaption);
  ANode.Attrs.Add('value', FValue);
  if FKind = ffkNumber then
  begin
    ANode.Attrs.Add('min', acFlowFloatToStr(FMinValue));
    ANode.Attrs.Add('max', acFlowFloatToStr(FMaxValue));
    ANode.Attrs.Add('step', acFlowFloatToStr(FStep));
    ANode.Attrs.Add('decimals', FDecimals);
    ANode.Attrs.Add('units', FUnits);
    ANode.Attrs.Add('slider', FSlider);
  end;
  if FKind = ffkMemo then
    ANode.Attrs.Add('lines', FMaxLines);
  if FReadOnly then
    ANode.Attrs.Add('readonly', True);
  if HasItems then
    ANode.Attrs.Add('items', FItems.Text);
  if FPort <> nil then
  begin
    if FPort.Kind = fpkOutput then
      ANode.Attrs.Add('port', 'out')
    else
      ANode.Attrs.Add('port', 'in');
    if FPort.DataType <> '' then
      ANode.Attrs.Add('portType', FPort.DataType);
  end;
end;

{ TACLFlowFields }

constructor TACLFlowFields.Create(ANode: TACLFlowNode);
begin
  inherited Create(True);
  FNode := ANode;
end;

function TACLFlowFields.Add(AKind: TACLFlowFieldKind; const AId, ACaption, AValue: string): TACLFlowField;
var
  LId: string;
  LIndex: Integer;
begin
  LId := AId;
  if LId = '' then
    LId := 'f';
  if Find(LId) <> nil then
  begin
    LIndex := 2;
    while Find(LId + IntToStr(LIndex)) <> nil do
      Inc(LIndex);
    LId := LId + IntToStr(LIndex);
  end;
  Result := TACLFlowField.Create(FNode, AKind, LId, ACaption, AValue);
  inherited Add(Result);
  FNode.ContentChanged(True);
end;

function TACLFlowFields.AddChoice(const AId, ACaption, AValue: string;
  const AItems: array of string): TACLFlowField;
var
  I: Integer;
begin
  Result := Add(ffkChoice, AId, ACaption, AValue);
  for I := 0 to High(AItems) do
    Result.Items.Add(AItems[I]);
end;

function TACLFlowFields.AddEdit(const AId, ACaption, AValue: string): TACLFlowField;
begin
  Result := Add(ffkEdit, AId, ACaption, AValue);
end;

function TACLFlowFields.AddKeyValue(const AId, AKey, AValue: string): TACLFlowField;
begin
  Result := Add(ffkKeyValue, AId, AKey, AValue);
end;

function TACLFlowFields.AddMemo(const AId, ACaption, AValue: string; AMaxLines: Integer): TACLFlowField;
begin
  Result := Add(ffkMemo, AId, ACaption, AValue);
  Result.MaxLines := AMaxLines;
end;

function TACLFlowFields.AddNumber(const AId, ACaption: string; const AValue, AMin, AMax, AStep: Double;
  const AUnits: string; ASlider: Boolean; ADecimals: Integer): TACLFlowField;
begin
  Result := Add(ffkNumber, AId, ACaption, acFlowFloatToStr(AValue, ADecimals));
  Result.MinValue := AMin;
  Result.MaxValue := AMax;
  Result.Step := AStep;
  Result.Units := AUnits;
  Result.Slider := ASlider;
  Result.Decimals := ADecimals;
end;

function TACLFlowFields.AddSection(const ACaption: string): TACLFlowField;
begin
  Result := Add(ffkSection, 'section', ACaption, '');
end;

function TACLFlowFields.AddSeparator: TACLFlowField;
begin
  Result := Add(ffkSeparator, 'separator', '', '');
end;

function TACLFlowFields.AddTags(const AId, ACaption: string; const ATags: array of string): TACLFlowField;
begin
  Result := Add(ffkTags, AId, ACaption, '');
  Result.SetTags(ATags);
end;

function TACLFlowFields.AddText(const AId, ACaption, AValue: string): TACLFlowField;
begin
  Result := Add(ffkText, AId, ACaption, AValue);
end;

function TACLFlowFields.AddToggle(const AId, ACaption: string; AValue: Boolean): TACLFlowField;
begin
  Result := Add(ffkToggle, AId, ACaption, IntToStr(Ord(AValue)));
end;

function TACLFlowFields.Find(const AId: string): TACLFlowField;
var
  I: Integer;
begin
  for I := 0 to Count - 1 do
    if Items[I].Id = AId then
      Exit(Items[I]);
  Result := nil;
end;

{ TACLFlowNode }

constructor TACLFlowNode.Create(AOwner: TACLFlowData; AKind: TACLFlowNodeKind; const AId: string);
begin
  FOwner := AOwner;
  FKind := AKind;
  FId := AId;
  FEnabled := True;
  FWidth := acFlowNodeDefaultWidth;
  FDirty := True;
  FPorts := TObjectList<TACLFlowPort>.Create(True);
  FFields := TACLFlowFields.Create(Self);
end;

destructor TACLFlowNode.Destroy;
begin
  FreeAndNil(FFields);
  FreeAndNil(FPorts);
  inherited;
end;

function TACLFlowNode.AddInput(const AId, ACaption: string): TACLFlowPort;
begin
  Result := TACLFlowPort.Create(Self, fpkInput, AId, ACaption, nil);
  FPorts.Add(Result);
  ContentChanged(True);
end;

function TACLFlowNode.AddOutput(const AId, ACaption: string): TACLFlowPort;
begin
  Result := TACLFlowPort.Create(Self, fpkOutput, AId, ACaption, nil);
  FPorts.Add(Result);
  ContentChanged(True);
end;

procedure TACLFlowNode.Calculate;
var
  LRowInputs, LRowOutputs: TList<TACLFlowPort>;
  procedure PlaceFreePorts(var Y: Integer);
  var
    LFreeIn, LFreeOut: Integer;
    LPort: TACLFlowPort;
    I: Integer;
  begin
    LFreeIn := 0;
    LFreeOut := 0;
    for LPort in FPorts do
      if LPort.Field = nil then
      begin
        if LPort.Kind = fpkInput then
          Inc(LFreeIn)
        else
          Inc(LFreeOut);
      end;
    for LPort in FPorts do
      if LPort.Field = nil then
      begin
        // A single port without a caption sits on the header.
        LPort.FInHeader := (LPort.Caption = '') and
          ((LPort.Kind = fpkInput) and (LFreeIn = 1) or (LPort.Kind = fpkOutput) and (LFreeOut = 1));
        if LPort.FInHeader then
          LPort.ViewPos := TPointF.Create(Ord(LPort.Kind = fpkOutput) * FWidth, acFlowHeaderHeight / 2)
        else if LPort.Kind = fpkInput then
          LRowInputs.Add(LPort)
        else
          LRowOutputs.Add(LPort);
      end;
    if not FCollapsed then
    begin
      for I := 0 to LRowInputs.Count - 1 do
        LRowInputs[I].ViewPos := TPointF.Create(0, Y + I * acFlowPortRowHeight + acFlowPortRowHeight / 2);
      for I := 0 to LRowOutputs.Count - 1 do
        LRowOutputs[I].ViewPos := TPointF.Create(FWidth, Y + I * acFlowPortRowHeight + acFlowPortRowHeight / 2);
      Inc(Y, Max(LRowInputs.Count, LRowOutputs.Count) * acFlowPortRowHeight);
    end;
  end;

  procedure PlaceCollapsedPorts;
  var
    LCount: array[TACLFlowPortKind] of Integer;
    LIndex: array[TACLFlowPortKind] of Integer;
    LPort: TACLFlowPort;
  begin
    LCount[fpkInput] := 0;
    LCount[fpkOutput] := 0;
    for LPort in FPorts do
      if not LPort.FInHeader then
        Inc(LCount[LPort.Kind]);
    // Many ports need a taller card to stay apart.
    FHeight := Max(FHeight, 10 + Max(LCount[fpkInput], LCount[fpkOutput]) * 14);
    LIndex[fpkInput] := 0;
    LIndex[fpkOutput] := 0;
    for LPort in FPorts do
      if LPort.FInHeader then
        LPort.ViewPos := TPointF.Create(Ord(LPort.Kind = fpkOutput) * FWidth, FHeight / 2)
      else
      begin
        Inc(LIndex[LPort.Kind]);
        LPort.ViewPos := TPointF.Create(Ord(LPort.Kind = fpkOutput) * FWidth,
          FHeight * LIndex[LPort.Kind] / (LCount[LPort.Kind] + 1));
      end;
  end;

  procedure PlaceChips(AField: TACLFlowField; var Y: Integer);
  var
    LTags: TACLFlowStringArray;
    LWidth, X, I: Integer;
  begin
    LTags := AField.Tags;
    SetLength(AField.ViewChips, System.Length(LTags));
    X := acFlowPadding;
    for I := 0 to High(LTags) do
    begin
      LWidth := Min(FOwner.MeasureText(LTags[I], False) + 18, FWidth - 2 * acFlowPadding);
      if (X + LWidth > FWidth - acFlowPadding) and (X > acFlowPadding) then
      begin
        X := acFlowPadding;
        Inc(Y, acFlowChipHeight + 4);
      end;
      AField.ViewChips[I] := Rect(X, Y, X + LWidth, Y + acFlowChipHeight);
      Inc(X, LWidth + 4);
    end;
    if AField.ReadOnly then
      AField.ViewChipAdd := Rect(0, 0, 0, 0)
    else
    begin
      if X + acFlowChipHeight > FWidth - acFlowPadding then
      begin
        X := acFlowPadding;
        Inc(Y, acFlowChipHeight + 4);
      end;
      AField.ViewChipAdd := Rect(X, Y, X + acFlowChipHeight, Y + acFlowChipHeight);
    end;
    Inc(Y, acFlowChipHeight + 4);
  end;

var
  LField: TACLFlowField;
  LSplit, LTop, Y: Integer;
begin
  FDirty := False;
  LRowInputs := TList<TACLFlowPort>.Create;
  LRowOutputs := TList<TACLFlowPort>.Create;
  try
    Y := HeaderHeight;
    FBodyTop := Y;
    PlaceFreePorts(Y);
    if FCollapsed then
    begin
      FHeight := HeaderHeight;
      FFooterTop := FHeight;
      PlaceCollapsedPorts;
      Exit;
    end;
    if (FFields.Count > 0) or (Y > FBodyTop) then
      Inc(Y, 4);
    LSplit := Round(FWidth * 0.40);
    for LField in FFields do
    begin
      LTop := Y;
      case LField.Kind of
        ffkSeparator:
          begin
            Inc(Y, 9);
            LField.ValueRect := Rect(acFlowPadding, LTop + 4, FWidth - acFlowPadding, LTop + 5);
          end;
        ffkSection:
          begin
            Inc(Y, 22);
            LField.ValueRect := Rect(acFlowPadding, LTop, FWidth - acFlowPadding, Y);
          end;
        ffkMemo:
          begin
            Inc(Y, acFlowTextLineHeight + 2);
            LField.ValueRect := Rect(acFlowPadding, Y, FWidth - acFlowPadding,
              Y + LField.MaxLines * acFlowTextLineHeight + 8);
            Y := LField.ValueRect.Bottom + 5;
          end;
        ffkTags:
          begin
            Inc(Y, acFlowTextLineHeight + 4);
            LField.ValueRect := Rect(acFlowPadding, Y, FWidth - acFlowPadding, Y);
            PlaceChips(LField, Y);
            LField.ValueRect.Bottom := Y - 4;
            Inc(Y, 1);
          end;
      else
        Inc(Y, acFlowRowHeight);
        LField.ValueRect := Rect(LSplit, LTop + 2, FWidth - acFlowPadding, Y - 2);
      end;
      LField.ViewRect := Rect(0, LTop, FWidth, Y);
      if LField.Port <> nil then
      begin
        if LField.Kind in [ffkMemo, ffkTags] then
          LTop := LTop + (acFlowTextLineHeight + 2) div 2
        else
          LTop := (LTop + Y) div 2;
        LField.Port.ViewPos := TPointF.Create(Ord(LField.Port.Kind = fpkOutput) * FWidth, LTop);
      end;
    end;
    if (FFields.Count > 0) or (Y > FBodyTop) then
      Inc(Y, 4);
    FFooterTop := Y;
    if HasFooter then
      Inc(Y, acFlowFooterHeight);
    FHeight := Y;
  finally
    LRowInputs.Free;
    LRowOutputs.Free;
  end;
end;

procedure TACLFlowNode.ContentChanged(ALayout: Boolean);
begin
  if ALayout then
  begin
    FDirty := True;
    FOwner.FLinksDirty := True;
    FOwner.Changed([fcLayout, fcContent]);
  end
  else
    FOwner.Changed([fcContent]);
end;

function TACLFlowNode.Elapsed: Int64;
begin
  if FStateStart = 0 then
    Result := 0
  else if FStateEnd <> 0 then
    Result := FStateEnd - FStateStart
  else
    Result := acFlowTicks - FStateStart;
end;

function TACLFlowNode.FindPort(const AId: string): TACLFlowPort;
var
  I: Integer;
begin
  for I := 0 to FPorts.Count - 1 do
    if FPorts[I].Id = AId then
      Exit(FPorts[I]);
  Result := nil;
end;

function TACLFlowNode.GetBounds: TRect;
begin
  Result := Rect(FLeft, FTop, FLeft + FWidth, FTop + Height);
end;

function TACLFlowNode.GetHeight: Integer;
begin
  if FDirty then
    Calculate;
  Result := FHeight;
end;

function TACLFlowNode.HasFooter: Boolean;
begin
  Result := (FFooterText <> '') or (FState <> fnsIdle) or (FStatusText <> '');
end;

function TACLFlowNode.HeaderHeight: Integer;
begin
  Result := acFlowHeaderHeight;
  if (FSubtitle <> '') and not FCollapsed then
    Inc(Result, acFlowSubtitleHeight);
end;

procedure TACLFlowNode.MoveTo(ALeft, ATop: Integer);
begin
  if (ALeft <> FLeft) or (ATop <> FTop) then
  begin
    FLeft := ALeft;
    FTop := ATop;
    FOwner.FLinksDirty := True;
    FOwner.Changed([fcLayout]);
  end;
end;

procedure TACLFlowNode.SetBadge(const AValue: string);
begin
  if FBadge <> AValue then
  begin
    FBadge := AValue;
    ContentChanged(False);
  end;
end;

procedure TACLFlowNode.SetCollapsed(AValue: Boolean);
begin
  if FCollapsed <> AValue then
  begin
    FCollapsed := AValue;
    ContentChanged(True);
  end;
end;

procedure TACLFlowNode.SetEnabled(AValue: Boolean);
begin
  if FEnabled <> AValue then
  begin
    FEnabled := AValue;
    ContentChanged(False);
  end;
end;

procedure TACLFlowNode.SetFooterText(const AValue: string);
begin
  if FFooterText <> AValue then
  begin
    FFooterText := AValue;
    ContentChanged(True);
  end;
end;

procedure TACLFlowNode.SetKind(AValue: TACLFlowNodeKind);
begin
  if FKind <> AValue then
  begin
    FKind := AValue;
    ContentChanged(False);
  end;
end;

procedure TACLFlowNode.SetLeft(AValue: Integer);
begin
  MoveTo(AValue, FTop);
end;

procedure TACLFlowNode.SetState(AState: TACLFlowNodeState; const AStatusText: string);
var
  LFooter: Boolean;
begin
  if (FState = AState) and (FStatusText = AStatusText) then
    Exit;
  LFooter := HasFooter;
  case AState of
    fnsIdle, fnsQueued:
      begin
        FStateStart := 0;
        FStateEnd := 0;
      end;
    fnsRunning:
      if FState <> fnsWaiting then
      begin
        FStateStart := acFlowTicks;
        FStateEnd := 0;
      end;
    fnsWaiting:
      if FStateStart = 0 then
        FStateStart := acFlowTicks;
  else
    if (FStateStart <> 0) and (FStateEnd = 0) then
      FStateEnd := acFlowTicks;
  end;
  FState := AState;
  FStatusText := AStatusText;
  if LFooter <> HasFooter then
  begin
    FDirty := True;
    FOwner.FLinksDirty := True;
    FOwner.Changed([fcState, fcLayout]);
  end
  else
    FOwner.Changed([fcState]);
end;

procedure TACLFlowNode.SetSubtitle(const AValue: string);
begin
  if FSubtitle <> AValue then
  begin
    FSubtitle := AValue;
    ContentChanged(True);
  end;
end;

procedure TACLFlowNode.SetTitle(const AValue: string);
begin
  if FTitle <> AValue then
  begin
    FTitle := AValue;
    ContentChanged(False);
  end;
end;

procedure TACLFlowNode.SetTop(AValue: Integer);
begin
  MoveTo(FLeft, AValue);
end;

procedure TACLFlowNode.SetWidth(AValue: Integer);
begin
  AValue := Max(AValue, acFlowNodeMinWidth);
  if FWidth <> AValue then
  begin
    FWidth := AValue;
    ContentChanged(True);
  end;
end;

procedure TACLFlowNode.Load(ANode: TACLXMLNode);
var
  LField: TACLFlowField;
  LKind: TACLFlowFieldKind;
  LName: string;
  LPort: TACLFlowPort;
  LSub: TACLXMLNode;
  I: Integer;
begin
  FTitle := ANode.Attrs.Get('title');
  FSubtitle := ANode.Attrs.Get('subtitle');
  FBadge := ANode.Attrs.Get('badge');
  FFooterText := ANode.Attrs.Get('footer');
  FHint := ANode.Attrs.Get('hint');
  FCollapsed := ANode.Attrs.GetAsBool('collapsed');
  FEnabled := ANode.Attrs.GetAsBool('enabled', True);
  FLeft := ANode.Attrs.GetAsInt32('x');
  FTop := ANode.Attrs.GetAsInt32('y');
  FWidth := Max(ANode.Attrs.GetAsInt32('w', acFlowNodeDefaultWidth), acFlowNodeMinWidth);
  for I := 0 to ANode.Count - 1 do
  begin
    LSub := ANode[I];
    if LSub.NodeName = 'port' then
    begin
      if LSub.Attrs.Get('kind') = 'out' then
        LPort := AddOutput(LSub.Attrs.Get('id'), LSub.Attrs.Get('caption'))
      else
        LPort := AddInput(LSub.Attrs.Get('id'), LSub.Attrs.Get('caption'));
      LPort.DataType := LSub.Attrs.Get('type');
    end
    else if LSub.NodeName = 'field' then
    begin
      LName := LSub.Attrs.Get('kind');
      for LKind := Low(LKind) to High(LKind) do
        if acFlowFieldKindNames[LKind] = LName then
        begin
          LField := FFields.Add(LKind, LSub.Attrs.Get('id'), '', '');
          LField.Load(LSub);
          Break;
        end;
    end;
  end;
  FDirty := True;
end;

procedure TACLFlowNode.Save(ANode: TACLXMLNode);
var
  LField: TACLFlowField;
  LPort: TACLFlowPort;
  LSub: TACLXMLNode;
begin
  ANode.Attrs.Add('id', FId);
  ANode.Attrs.Add('kind', acFlowNodeKindNames[FKind]);
  ANode.Attrs.Add('title', FTitle);
  if FSubtitle <> '' then
    ANode.Attrs.Add('subtitle', FSubtitle);
  if FBadge <> '' then
    ANode.Attrs.Add('badge', FBadge);
  if FFooterText <> '' then
    ANode.Attrs.Add('footer', FFooterText);
  if FHint <> '' then
    ANode.Attrs.Add('hint', FHint);
  if FCollapsed then
    ANode.Attrs.Add('collapsed', True);
  if not FEnabled then
    ANode.Attrs.Add('enabled', False);
  ANode.Attrs.Add('x', FLeft);
  ANode.Attrs.Add('y', FTop);
  ANode.Attrs.Add('w', FWidth);
  for LPort in FPorts do
    if LPort.Field = nil then
    begin
      LSub := ANode.Add('port');
      LSub.Attrs.Add('id', LPort.Id);
      if LPort.Kind = fpkOutput then
        LSub.Attrs.Add('kind', 'out')
      else
        LSub.Attrs.Add('kind', 'in');
      if LPort.Caption <> '' then
        LSub.Attrs.Add('caption', LPort.Caption);
      if LPort.DataType <> '' then
        LSub.Attrs.Add('type', LPort.DataType);
    end;
  for LField in FFields do
    LField.Save(ANode.Add('field'));
end;

{ TACLFlowLink }

constructor TACLFlowLink.Create(AOwner: TACLFlowData; ASource, ATarget: TACLFlowPort);
begin
  FOwner := AOwner;
  FSource := ASource;
  FTarget := ATarget;
  FStyle := TACLFlowLinkStyle.Create(AOwner, AOwner.DefaultLinkStyle);
end;

destructor TACLFlowLink.Destroy;
begin
  FreeAndNil(FStyle);
  inherited;
end;

procedure TACLFlowLink.Calculate;
var
  LRouter: TFlowRouter;
  I: Integer;
begin
  LRouter := TFlowRouter.Create(Self);
  try
    Points := LRouter.Route;
  finally
    LRouter.Free;
  end;
  SetLength(Lengths, System.Length(Points));
  if System.Length(Points) = 0 then
  begin
    Bounds := TRectF.Create(0, 0, 0, 0);
    Exit;
  end;
  Bounds := TRectF.Create(Points[0], Points[0]);
  Lengths[0] := 0;
  for I := 1 to High(Points) do
  begin
    Lengths[I] := Lengths[I - 1] + Points[I].Distance(Points[I - 1]);
    Bounds.Left := Min(Bounds.Left, Points[I].X);
    Bounds.Top := Min(Bounds.Top, Points[I].Y);
    Bounds.Right := Max(Bounds.Right, Points[I].X);
    Bounds.Bottom := Max(Bounds.Bottom, Points[I].Y);
  end;
end;

function TACLFlowLink.DistanceTo(const P: TPointF): Single;
var
  A, B: TPointF;
  LLen, T: Single;
  I: Integer;
begin
  Result := MaxSingle;
  for I := 0 to High(Points) - 1 do
  begin
    A := Points[I];
    B := Points[I + 1];
    LLen := Sqr(B.X - A.X) + Sqr(B.Y - A.Y);
    if LLen = 0 then
      T := 0
    else
      T := EnsureRange(((P.X - A.X) * (B.X - A.X) + (P.Y - A.Y) * (B.Y - A.Y)) / LLen, 0, 1);
    Result := Min(Result, P.Distance(TPointF.Create(A.X + (B.X - A.X) * T, A.Y + (B.Y - A.Y) * T)));
  end;
end;

function TACLFlowLink.IntersectsRect(const R: TRectF): Boolean;
var
  I: Integer;
begin
  Result := False;
  if (System.Length(Points) = 0) or (Bounds.Right < R.Left) or (Bounds.Left > R.Right) or
    (Bounds.Bottom < R.Top) or (Bounds.Top > R.Bottom)
  then
    Exit;
  if System.Length(Points) = 1 then
    Exit(R.Contains(Points[0]));
  for I := 0 to High(Points) - 1 do
    if SegmentHitsRect(Points[I], Points[I + 1], R) then
      Exit(True);
end;

function TACLFlowLink.GetAnimation: TACLFlowLinkAnimation;
begin
  Result := FStyle.Animation;
end;

function TACLFlowLink.GetAnimationSpeed: Single;
begin
  Result := FStyle.AnimationSpeed;
end;

function TACLFlowLink.Length: Single;
begin
  if System.Length(Lengths) = 0 then
    Result := 0
  else
    Result := Lengths[High(Lengths)];
end;

function TACLFlowLink.PointAt(ADistance: Single): TPointF;
var
  LHigh, LLow, LMid: Integer;
  T: Single;
begin
  if System.Length(Points) = 0 then
    Exit(TPointF.Create(0, 0));
  if ADistance <= 0 then
    Exit(Points[0]);
  if ADistance >= Length then
    Exit(Points[High(Points)]);
  LLow := 0;
  LHigh := High(Points);
  while LHigh - LLow > 1 do
  begin
    LMid := (LLow + LHigh) div 2;
    if Lengths[LMid] <= ADistance then
      LLow := LMid
    else
      LHigh := LMid;
  end;
  if Lengths[LHigh] = Lengths[LLow] then
    T := 0
  else
    T := (ADistance - Lengths[LLow]) / (Lengths[LHigh] - Lengths[LLow]);
  Result := TPointF.Create(Points[LLow].X + (Points[LHigh].X - Points[LLow].X) * T,
    Points[LLow].Y + (Points[LHigh].Y - Points[LLow].Y) * T);
end;

procedure TACLFlowLink.SetAnimation(AValue: TACLFlowLinkAnimation);
begin
  FStyle.Animation := AValue;
end;

procedure TACLFlowLink.SetAnimationSpeed(AValue: Single);
begin
  FStyle.AnimationSpeed := AValue;
end;

procedure TACLFlowLink.SetCaption(const AValue: string);
begin
  if FCaption <> AValue then
  begin
    FCaption := AValue;
    FOwner.Changed([fcContent]);
  end;
end;

{ TACLFlowData }

constructor TACLFlowData.Create;
begin
  FDefaultLinkStyle := TACLFlowLinkStyle.Create(Self, nil);
  FNodes := TObjectList<TACLFlowNode>.Create(True);
  FLinks := TObjectList<TACLFlowLink>.Create(True);
end;

destructor TACLFlowData.Destroy;
begin
  FOnChanged := nil;
  Inc(FUpdateCount);
  FreeAndNil(FLinks);
  FreeAndNil(FNodes);
  FreeAndNil(FDefaultLinkStyle);
  inherited;
end;

function TACLFlowData.AddLink(ASource, ATarget: TACLFlowPort; const ACaption: string): TACLFlowLink;
begin
  if (ASource = nil) or (ATarget = nil) then
    raise EInvalidOperation.Create('A link needs two ports');
  Result := TACLFlowLink.Create(Self, ASource, ATarget);
  FLinks.Add(Result);
  FLinksDirty := True;
  if ACaption <> '' then
    Result.Caption := ACaption;
  Changed([fcStructure]);
end;

function TACLFlowData.AddNode(AKind: TACLFlowNodeKind; const ATitle, AId: string): TACLFlowNode;
var
  LId: string;
begin
  LId := AId;
  if (LId = '') or (FindNode(LId) <> nil) then
    LId := UniqueId(acFlowNodeKindNames[AKind]);
  Result := TACLFlowNode.Create(Self, AKind, LId);
  FNodes.Add(Result);
  Result.Title := ATitle;
  FLinksDirty := True;
  Changed([fcStructure]);
end;

procedure TACLFlowData.BeginUpdate;
begin
  Inc(FUpdateCount);
end;

function TACLFlowData.CanLink(ASource, ATarget: TACLFlowPort): Boolean;
begin
  Result := (ASource <> nil) and (ATarget <> nil) and (ASource.Kind = fpkOutput) and
    (ATarget.Kind = fpkInput) and (ASource.Node <> ATarget.Node) and (FindLink(ASource, ATarget) = nil);
end;

procedure TACLFlowData.Changed(AChanges: TACLFlowChanges);
begin
  FChanges := FChanges + AChanges;
  if (FUpdateCount = 0) and (FChanges <> []) then
  begin
    AChanges := FChanges;
    FChanges := [];
    if Assigned(FOnChanged) then
      FOnChanged(Self, AChanges);
  end;
end;

procedure TACLFlowData.Clear;
begin
  BeginUpdate;
  try
    FLinks.Clear;
    FNodes.Clear;
    Changed([fcStructure]);
  finally
    EndUpdate;
  end;
end;

function TACLFlowData.ContentBounds: TRect;
var
  LNode: TACLFlowNode;
begin
  Validate;
  Result := Rect(0, 0, 0, 0);
  for LNode in FNodes do
    if Result.IsEmpty then
      Result := LNode.Bounds
    else
      Result.Union(LNode.Bounds);
end;

procedure TACLFlowData.DeleteLink(ALink: TACLFlowLink);
begin
  if FLinks.Remove(ALink) >= 0 then
    Changed([fcStructure]);
end;

procedure TACLFlowData.DeleteNode(ANode: TACLFlowNode);
var
  I: Integer;
begin
  BeginUpdate;
  try
    for I := FLinks.Count - 1 downto 0 do
      if (FLinks[I].Source.Node = ANode) or (FLinks[I].Target.Node = ANode) then
        FLinks.Delete(I);
    FNodes.Remove(ANode);
    FLinksDirty := True;
    Changed([fcStructure]);
  finally
    EndUpdate;
  end;
end;

procedure TACLFlowData.EndUpdate;
begin
  Dec(FUpdateCount);
  if FUpdateCount = 0 then
    Changed([]);
end;

function TACLFlowData.FindLink(ASource, ATarget: TACLFlowPort): TACLFlowLink;
var
  I: Integer;
begin
  for I := 0 to FLinks.Count - 1 do
    if (FLinks[I].Source = ASource) and (FLinks[I].Target = ATarget) then
      Exit(FLinks[I]);
  Result := nil;
end;

function TACLFlowData.FindNode(const AId: string): TACLFlowNode;
var
  I: Integer;
begin
  for I := 0 to FNodes.Count - 1 do
    if FNodes[I].Id = AId then
      Exit(FNodes[I]);
  Result := nil;
end;

procedure TACLFlowData.InvalidateLayout;
var
  LNode: TACLFlowNode;
begin
  for LNode in FNodes do
    LNode.FDirty := True;
  FLinksDirty := True;
end;

function TACLFlowData.MeasureText(const AText: string; ABold: Boolean): Integer;
begin
  if Assigned(FOnMeasureText) then
    Result := FOnMeasureText(AText, ABold)
  else
    Result := Round(System.Length(AText) * 6.4);
end;

function TACLFlowData.UniqueId(const APrefix: string): string;
var
  LIndex: Integer;
begin
  LIndex := 1;
  repeat
    Result := APrefix + IntToStr(LIndex);
    Inc(LIndex);
  until FindNode(Result) = nil;
end;

procedure TACLFlowData.Validate;
var
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
begin
  for LNode in FNodes do
    if LNode.FDirty then
    begin
      LNode.Calculate;
      FLinksDirty := True;
    end;
  if FLinksDirty then
  begin
    FLinksDirty := False;
    for LLink in FLinks do
      LLink.Calculate;
  end;
end;

procedure TACLFlowData.AutoLayout(AHorzGap, AVertGap: Integer);
var
  LLayers: TFlowNodeLayers;
  LVisit: TDictionary<TACLFlowNode, Integer>; // 1 = on the stack, 2 = done
  LForward: TList<TACLFlowLink>;
  procedure Visit(ANode: TACLFlowNode);
  var
    LLink: TACLFlowLink;
    LState: Integer;
  begin
    LVisit.AddOrSetValue(ANode, 1);
    for LLink in FLinks do
      if LLink.Source.Node = ANode then
      begin
        if not LVisit.TryGetValue(LLink.Target.Node, LState) then
          LState := 0;
        // A link back to a node on the stack closes a cycle: it takes no part in the layering.
        if LState = 1 then
          Continue;
        LForward.Add(LLink);
        if LState = 0 then
          Visit(LLink.Target.Node);
      end;
    LVisit.AddOrSetValue(ANode, 2);
  end;

  function Barycentre(ANode: TACLFlowNode; ADown: Boolean): Double;
  var
    LCount: Integer;
    LLink: TACLFlowLink;
    LSum: Double;
  begin
    LSum := 0;
    LCount := 0;
    for LLink in LForward do
      if ADown and (LLink.Target.Node = ANode) then
      begin
        LSum := LSum + LLink.Source.Node.FOrder + LLink.Source.ViewPos.Y / 10000;
        Inc(LCount);
      end
      else if not ADown and (LLink.Source.Node = ANode) then
      begin
        LSum := LSum + LLink.Target.Node.FOrder;
        Inc(LCount);
      end;
    if LCount = 0 then
      Result := ANode.FOrder
    else
      Result := LSum / LCount;
  end;

  procedure SortLayer(ALayer: TList<TACLFlowNode>; ADown: Boolean);
  var
    LKeys: TDictionary<TACLFlowNode, Double>;
    LNode: TACLFlowNode;
    I: Integer;
  begin
    LKeys := TDictionary<TACLFlowNode, Double>.Create;
    try
      for LNode in ALayer do
        LKeys.Add(LNode, Barycentre(LNode, ADown));
      ALayer.Sort(TComparer<TACLFlowNode>.Construct(
        function (const L, R: TACLFlowNode): Integer
        begin
          Result := CompareValue(LKeys[L], LKeys[R]);
          if Result = 0 then
            Result := CompareValue(L.FOrder, R.FOrder);
        end));
      for I := 0 to ALayer.Count - 1 do
        ALayer[I].FOrder := I;
    finally
      LKeys.Free;
    end;
  end;

var
  LChanged: Boolean;
  LLayer: TList<TACLFlowNode>;
  LLink: TACLFlowLink;
  LMinTop: Integer;
  LNode: TACLFlowNode;
  LWidth, X, Y: Integer;
  I, J, LPass: Integer;
begin
  if FNodes.Count = 0 then
    Exit;
  Validate;
  LLayers := TFlowNodeLayers.Create(True);
  LVisit := TDictionary<TACLFlowNode, Integer>.Create;
  LForward := TList<TACLFlowLink>.Create;
  BeginUpdate;
  try
    for LNode in FNodes do
    begin
      LNode.FLayer := 0;
      LNode.FOrder := LNode.Top;
    end;
    for LNode in FNodes do
      if not LVisit.ContainsKey(LNode) then
        Visit(LNode);
    // Longest path from a source.
    I := 0;
    repeat
      LChanged := False;
      for LLink in LForward do
        if LLink.Target.Node.FLayer < LLink.Source.Node.FLayer + 1 then
        begin
          LLink.Target.Node.FLayer := LLink.Source.Node.FLayer + 1;
          LChanged := True;
        end;
      Inc(I);
    until not LChanged or (I > FNodes.Count + 1);
    // A node with outputs only is pulled next to its first consumer.
    for LNode in FNodes do
    begin
      J := MaxInt;
      LChanged := False;
      for LLink in LForward do
      begin
        if LLink.Target.Node = LNode then
          LChanged := True;
        if LLink.Source.Node = LNode then
          J := Min(J, LLink.Target.Node.FLayer - 1);
      end;
      if not LChanged and (J <> MaxInt) and (J > LNode.FLayer) then
        LNode.FLayer := J;
    end;
    for LNode in FNodes do
    begin
      while LLayers.Count <= LNode.FLayer do
        LLayers.Add(TList<TACLFlowNode>.Create);
      LLayers[LNode.FLayer].Add(LNode);
    end;
    for LLayer in LLayers do
      SortLayer(LLayer, True);
    for LPass := 1 to 4 do
    begin
      for I := 1 to LLayers.Count - 1 do
        SortLayer(LLayers[I], True);
      for I := LLayers.Count - 2 downto 0 do
        SortLayer(LLayers[I], False);
    end;
    for I := 1 to LLayers.Count - 1 do
      SortLayer(LLayers[I], True);
    X := 0;
    for LLayer in LLayers do
    begin
      LWidth := 0;
      Y := 0;
      for LNode in LLayer do
      begin
        LNode.FLeft := X;
        LNode.FTop := Y;
        Inc(Y, LNode.Height + AVertGap);
        LWidth := Max(LWidth, LNode.Width);
      end;
      // Centre the column on the axis.
      for LNode in LLayer do
        LNode.FTop := LNode.FTop - (Y - AVertGap) div 2;
      Inc(X, LWidth + AHorzGap);
    end;
    LMinTop := MaxInt;
    for LNode in FNodes do
      LMinTop := Min(LMinTop, LNode.Top);
    for LNode in FNodes do
      LNode.FTop := LNode.FTop - LMinTop;
    FLinksDirty := True;
    Changed([fcLayout]);
  finally
    EndUpdate;
    LForward.Free;
    LVisit.Free;
    LLayers.Free;
  end;
end;

procedure TACLFlowData.LoadFromStream(AStream: TStream);
var
  LDocument: TACLXMLDocument;
  LRoot: TACLXMLNode;
begin
  LDocument := TACLXMLDocument.Create;
  try
    LDocument.LoadFromStream(AStream);
    if LDocument.FindNode('flow', LRoot) then
      LoadFromXML(LRoot)
    else
      raise EInvalidOperation.Create('Not a flow document');
  finally
    LDocument.Free;
  end;
end;

procedure TACLFlowData.LoadFromString(const AValue: string);
var
  LStream: TStringStream;
begin
  LStream := TStringStream.Create(AValue, TEncoding.UTF8);
  try
    LStream.Position := 0;
    LoadFromStream(LStream);
  finally
    LStream.Free;
  end;
end;

procedure TACLFlowData.LoadFromXML(ARoot: TACLXMLNode; AAppend: Boolean;
  AList: TList<TACLFlowNode>; AOffsetX, AOffsetY: Integer);
var
  LIds: TDictionary<string, TACLFlowNode>;
  LKind: TACLFlowNodeKind;
  LLink: TACLFlowLink;
  LName: string;
  LNode, LTarget: TACLFlowNode;
  LSource: TACLFlowNode;
  LSub: TACLXMLNode;
  K: TACLFlowNodeKind;
  I: Integer;
begin
  LIds := TDictionary<string, TACLFlowNode>.Create;
  BeginUpdate;
  try
    if not AAppend then
    begin
      Clear;
      if ARoot.FindNode('linkStyle', LSub) then
        FDefaultLinkStyle.Load(LSub);
    end;
    for I := 0 to ARoot.Count - 1 do
    begin
      LSub := ARoot[I];
      if LSub.NodeName <> 'node' then
        Continue;
      LName := LSub.Attrs.Get('kind');
      LKind := fnkAgent;
      for K := Low(K) to High(K) do
        if acFlowNodeKindNames[K] = LName then
          LKind := K;
      LNode := AddNode(LKind, '', LSub.Attrs.Get('id'));
      LNode.Load(LSub);
      LNode.FLeft := LNode.FLeft + AOffsetX;
      LNode.FTop := LNode.FTop + AOffsetY;
      LIds.AddOrSetValue(LSub.Attrs.Get('id'), LNode);
      if AList <> nil then
        AList.Add(LNode);
    end;
    for I := 0 to ARoot.Count - 1 do
    begin
      LSub := ARoot[I];
      if LSub.NodeName <> 'link' then
        Continue;
      if LIds.TryGetValue(LSub.Attrs.Get('from'), LSource) and
        LIds.TryGetValue(LSub.Attrs.Get('to'), LTarget) and
        (LSource.FindPort(LSub.Attrs.Get('fromPort')) <> nil) and
        (LTarget.FindPort(LSub.Attrs.Get('toPort')) <> nil) then
      begin
        LLink := AddLink(LSource.FindPort(LSub.Attrs.Get('fromPort')),
          LTarget.FindPort(LSub.Attrs.Get('toPort')), LSub.Attrs.Get('caption'));
        LLink.Style.Load(LSub.FindNode('style'));
      end;
    end;
    FLinksDirty := True;
    Changed([fcStructure]);
  finally
    EndUpdate;
    LIds.Free;
  end;
end;

procedure TACLFlowData.ResetRun;
var
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
begin
  BeginUpdate;
  try
    for LNode in FNodes do
      LNode.SetState(fnsIdle);
    for LLink in FLinks do
    begin
      LLink.PulseStart := 0;
      LLink.RevealStart := 0;
    end;
    Changed([fcState]);
  finally
    EndUpdate;
  end;
end;

procedure TACLFlowData.SaveToStream(AStream: TStream);
var
  LDocument: TACLXMLDocument;
begin
  LDocument := TACLXMLDocument.Create;
  try
    SaveToXML(LDocument.Add('flow'));
    LDocument.SaveToStream(AStream, TACLXMLDocumentFormatSettings.Text);
  finally
    LDocument.Free;
  end;
end;

function TACLFlowData.SaveToString(ASelectedOnly: Boolean): string;
var
  LDocument: TACLXMLDocument;
  LStream: TStringStream;
begin
  LStream := TStringStream.Create('', TEncoding.UTF8);
  LDocument := TACLXMLDocument.Create;
  try
    SaveToXML(LDocument.Add('flow'), ASelectedOnly);
    LDocument.SaveToStream(LStream, TACLXMLDocumentFormatSettings.Text);
    Result := LStream.DataString;
  finally
    LDocument.Free;
    LStream.Free;
  end;
end;

procedure TACLFlowData.SaveToXML(ARoot: TACLXMLNode; ASelectedOnly: Boolean);
var
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
  LSub: TACLXMLNode;
begin
  ARoot.Attrs.Add('version', 1);
  if not ASelectedOnly and not FDefaultLinkStyle.IsEmpty then
    FDefaultLinkStyle.Save(ARoot.Add('linkStyle'));
  for LNode in FNodes do
    if not ASelectedOnly or LNode.Selected then
      LNode.Save(ARoot.Add('node'));
  for LLink in FLinks do
    if not ASelectedOnly or LLink.Source.Node.Selected and LLink.Target.Node.Selected then
    begin
      LSub := ARoot.Add('link');
      LSub.Attrs.Add('from', LLink.Source.Node.Id);
      LSub.Attrs.Add('fromPort', LLink.Source.Id);
      LSub.Attrs.Add('to', LLink.Target.Node.Id);
      LSub.Attrs.Add('toPort', LLink.Target.Id);
      if LLink.Caption <> '' then
        LSub.Attrs.Add('caption', LLink.Caption);
      if not LLink.Style.IsEmpty then
        LLink.Style.Save(LSub.Add('style'));
    end;
end;

initialization

  FFormat := FormatSettings;
  FFormat.DecimalSeparator := '.';
  FFormat.ThousandSeparator := #0;
end.
