////////////////////////////////////////////////////////////////////////////////
//
//  Project:   Artem's Controls Library aka ACL
//             v7.0
//
//  Purpose:   Flow Diagram - a canvas of cards joined by links, for designing
//             and watching an orchestration (agents, tools, routers...).
//             Drawn with TACL2DRender, zoomable, skinned, DPI-aware.
//
//  FPC:       Not tested
//
unit ACL.UI.Controls.FlowDiagram;

{$I ACL.Config.inc}

interface

uses
{$IFDEF FPC}
  LCLIntf,
  LCLType,
{$ELSE}
  {Winapi.}Windows,
{$ENDIF}
  {Winapi.}Messages,{$IFDEF ACL_FPC_WINDOWS} ACL.Utils.Messages,{$ENDIF}
  // System
  {System.}Classes,
  {System.}Generics.Collections,
  {System.}Math,
  {System.}SysUtils,
  {System.}Types,
  {System.}Variants,
  System.UITypes,
  // Vcl
  {Vcl.}Clipbrd,
  {Vcl.}Controls,
  {Vcl.}Graphics,
  {Vcl.}Forms,
  {Vcl.}StdCtrls,
  // ACL
  ACL.FileFormats.XML,
  ACL.Geometry,
  ACL.Graphics,
  ACL.Graphics.Ex,
  ACL.Timers,
  ACL.UI.Animation,
  ACL.UI.Application,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.BaseEditors,
  ACL.UI.Controls.ComboBox,
  ACL.UI.Controls.FlowDiagram.Types,
  ACL.UI.Controls.Memo,
  ACL.UI.Controls.ScrollBar,
  ACL.UI.Controls.SpinEdit,
  ACL.UI.Controls.TextEdit,
  ACL.UI.Resources,
  ACL.Utils.Common,
  ACL.Utils.DPIAware,
  ACL.Utils.Messaging;

type
  TACLFlowDiagram = class;

  { TACLStyleFlowDiagram }

  // No skin defines these resources yet: an empty colour falls back to a value
  // derived from the background and the text colours (see TACLFlowDiagram.UpdateResources).
  TACLStyleFlowDiagram = class(TACLStyleContent)
  protected
    procedure InitializeResources; override;
  published
    property ColorAccent: TACLResourceColor index 6 read GetColor write SetColor stored IsColorStored;
    property ColorCard: TACLResourceColor index 7 read GetColor write SetColor stored IsColorStored;
    property ColorCardBorder: TACLResourceColor index 8 read GetColor write SetColor stored IsColorStored;
    property ColorGrid: TACLResourceColor index 9 read GetColor write SetColor stored IsColorStored;
    property ColorLink: TACLResourceColor index 10 read GetColor write SetColor stored IsColorStored;
    property ColorTextMuted: TACLResourceColor index 11 read GetColor write SetColor stored IsColorStored;
    property ColorKindTrigger: TACLResourceColor index 12 read GetColor write SetColor stored IsColorStored;
    property ColorKindAgent: TACLResourceColor index 13 read GetColor write SetColor stored IsColorStored;
    property ColorKindTool: TACLResourceColor index 14 read GetColor write SetColor stored IsColorStored;
    property ColorKindDataSource: TACLResourceColor index 15 read GetColor write SetColor stored IsColorStored;
    property ColorKindRouter: TACLResourceColor index 16 read GetColor write SetColor stored IsColorStored;
    property ColorKindApproval: TACLResourceColor index 17 read GetColor write SetColor stored IsColorStored;
    property ColorKindGroup: TACLResourceColor index 18 read GetColor write SetColor stored IsColorStored;
    property ColorKindOutput: TACLResourceColor index 19 read GetColor write SetColor stored IsColorStored;
    property ColorStateRunning: TACLResourceColor index 20 read GetColor write SetColor stored IsColorStored;
    property ColorStateDone: TACLResourceColor index 21 read GetColor write SetColor stored IsColorStored;
    property ColorStateFailed: TACLResourceColor index 22 read GetColor write SetColor stored IsColorStored;
    property ColorStateWaiting: TACLResourceColor index 23 read GetColor write SetColor stored IsColorStored;
    property FontText: TACLResourceFont index 0 read GetFont write SetFont stored IsFontStored;
    property FontTitle: TACLResourceFont index 1 read GetFont write SetFont stored IsFontStored;
  end;

  { TACLFlowHitTest }

  TACLFlowHitKind = (fhNone, fhNode, fhNodeTitle, fhNodeMenu, fhNodeCollapse,
    fhField, fhFieldChip, fhFieldChipAdd, fhPort, fhLink, fhMinimap);

  TACLFlowHitTest = record
    Kind: TACLFlowHitKind;
    Node: TACLFlowNode;
    Field: TACLFlowField;
    Port: TACLFlowPort;
    Link: TACLFlowLink;
    ChipIndex: Integer;
    procedure Reset;
    function SameAs(const AOther: TACLFlowHitTest): Boolean;
  end;

  TACLFlowAnimationMode = (famSystem, famAlways, famNever);
  // frmDefault: Direct2D when the system offers it, GDI+ otherwise.
  TACLFlowRenderMode = (frmDefault, frmGdip, frmDirect2D);
  // What a left-button drag on the empty canvas does. Shift+drag does the other one.
  // The middle button and Space+drag always pan.
  TACLFlowBackgroundDrag = (fbdSelect, fbdPan);

  { TACLFlowColors }

  // The colours a flow control paints with, worked out from a TACLStyleFlowDiagram
  // and the theme. Shared by TACLFlowDiagram and TACLFlowPalette, so that they match.
  TACLFlowColorId = (fciCanvas, fciCard, fciBorder, fciText, fciMuted, fciGrid, fciAccent, fciLink,
    fciInput, fciRunning, fciDone, fciFailed, fciWaiting);
  TACLFlowColors = record
    Dark: Boolean;
    Colors: array[TACLFlowColorId] of TAlphaColor;
    Kinds: array[TACLFlowNodeKind] of TAlphaColor;
    procedure Update(AStyle: TACLStyleFlowDiagram);
  end;

  TACLFlowCanLinkEvent = procedure (Sender: TObject;
    ASource, ATarget: TACLFlowPort; var AAllow: Boolean) of object;
  TACLFlowLinkEvent = procedure (Sender: TObject; ALink: TACLFlowLink) of object;
  TACLFlowNodeEvent = procedure (Sender: TObject; ANode: TACLFlowNode) of object;
  TACLFlowNodeHintEvent = procedure (Sender: TObject; ANode: TACLFlowNode; var AHint: string) of object;
  TACLFlowNodeRenameEvent = procedure (Sender: TObject; ANode: TACLFlowNode;
    var ATitle: string; var AAllow: Boolean) of object;
  TACLFlowContextEvent = procedure (Sender: TObject; const AHitTest: TACLFlowHitTest;
    const AScreenPos: TPoint; var AHandled: Boolean) of object;
  TACLFlowFieldEvent = procedure (Sender: TObject; AField: TACLFlowField) of object;
  TACLFlowFieldEditEvent = procedure (Sender: TObject; AField: TACLFlowField; var AAllow: Boolean) of object;
  TACLFlowFieldChangingEvent = procedure (Sender: TObject; AField: TACLFlowField;
    var AValue: string; var AAllow: Boolean) of object;
  TACLFlowFieldChoicesEvent = procedure (Sender: TObject; AField: TACLFlowField; AChoices: TStrings) of object;

  { TACLFlowDiagram }

  TACLFlowDiagram = class(TACLCustomControl)
  protected type
    TFontId = (fiText, fiBold, fiSmall, fiSmallBold);
    TDragMode = (dmNone, dmPending, dmMoveNodes, dmLink, dmRubber, dmPan, dmSlider, dmMinimap);
    TEditKind = (ekNone, ekField, ekTitle, ekTagAdd);
    TDyingLink = class
      Points: TACLFlowPointArray;
      Colors: TACLFlowColorArray;
      Width: Single;
      Start: Int64;
      Bounds: TRectF;
    end;
  public const
    MinZoom = 0.1;
    MaxZoom = 4.0;
    DefaultGridSize = 16;
    DefaultCompactZoom = 0.5;
  strict private const
    CardRadius = 8;
    DefaultRevealDuration = 450;
    DefaultFadeDuration = 280;
    TimerInterval = 15;
    UndoLimit = 100;
    WM_FLOW_RELEASE = WM_USER + 71;
  strict private
    FAnimationMode: TACLFlowAnimationMode;
    FBorders: TACLBorders;
    FColors: array[TACLFlowColorId] of TAlphaColor;
    FCompactZoom: Single;
    FData: TACLFlowData;
    FDying: TObjectList<TDyingLink>;
    FFitCache: TDictionary<string, string>;
    FFonts: array[TFontId] of TFont;
    FGridSize: Integer;
    FHot: TACLFlowHitTest;
    FHScroll: TACLScrollBar;
    FKindColors: array[TACLFlowNodeKind] of TAlphaColor;
    FLinkAnimations: Boolean;
    FOrigin: TPointF;
    FReadOnly: Boolean;
    FD2DRender: TACL2DRender;
    FD2DFailed: Boolean;
    FDark: Boolean;
    FFadeDuration: Integer;
    FGhostKind: TACLFlowNodeKind;
    FGhostRect: TRect;
    FGhostTitle: string;
    FGhostVisible: Boolean;
    FRevealDuration: Integer;
    FScaledFonts: array[TFontId] of TFont;
    FScaledFontsScale: Single;
    FGdipRender: TACL2DRender;
    FRender: TACL2DRender; // the one that paints now
    FRenderMode: TACLFlowRenderMode;
    FShowGrid: Boolean;
    FShowMinimap: Boolean;
    FSnapToGrid: Boolean;
    FBackgroundDrag: TACLFlowBackgroundDrag;
    FPanFromBackground: Boolean;
    FSpaceDown: Boolean;
    FStyle: TACLStyleFlowDiagram;
    FStyleScrollBox: TACLStyleScrollBox;
    FTimer: TACLTimer;
    FVScroll: TACLScrollBar;
    FZoom: Single;
    // Dragging
    FDragAnchor: TPoint;
    FDragHit: TACLFlowHitTest;
    FDragMode: TDragMode;
    FDragMoved: Boolean;
    FDragOrigin: TPointF;
    FDragStarts: TDictionary<TACLFlowNode, TPoint>;
    FDragToggle: Boolean;
    FLinkPort: TACLFlowPort;
    FLinkPos: TPointF;
    FLinkTarget: TACLFlowPort;
    FLinkTargetValid: Boolean;
    FRubber: TRectF;
    FRubberBase: TList<TACLFlowNode>;
    // Editing
    FEditField: TACLFlowField;
    FEditKind: TEditKind;
    FEditClosing: Boolean;
    FEditNode: TACLFlowNode;
    FEditor: TWinControl;
    FEditorTrash: TWinControl;
    // Undo
    FRedo: TStringList;
    FUndo: TStringList;
    FUndoLock: Integer;
    // Animation statistics
    FFps: Single;
    FFrames: Integer;
    FLastTick: Int64;
    FPaintTicks: Int64;
    FPaintTime: Single;
    FStatFrames: Integer;
    FStatStart: Int64;
    FUpdatingScrollBars: Boolean;

    FOnCanLink: TACLFlowCanLinkEvent;
    FOnChanged: TNotifyEvent;
    FOnContextMenu: TACLFlowContextEvent;
    FOnFieldChanged: TACLFlowFieldEvent;
    FOnFieldChanging: TACLFlowFieldChangingEvent;
    FOnFieldEdit: TACLFlowFieldEditEvent;
    FOnGetFieldChoices: TACLFlowFieldChoicesEvent;
    FOnGetNodeHint: TACLFlowNodeHintEvent;
    FOnLinkCreated: TACLFlowLinkEvent;
    FOnLinkDeleted: TACLFlowLinkEvent;
    FOnNodeDblClick: TACLFlowNodeEvent;
    FOnNodeDeleted: TACLFlowNodeEvent;
    FOnNodeRename: TACLFlowNodeRenameEvent;
    FOnSelectionChanged: TNotifyEvent;
    FOnZoomChanged: TNotifyEvent;

    function GetDefaultLinkStyle: TACLFlowLinkStyle;
    function GetScale: Single;
    procedure SetAnimationMode(AValue: TACLFlowAnimationMode);
    procedure SetBorders(AValue: TACLBorders);
    procedure SetCompactZoom(AValue: Single);
    procedure SetFadeDuration(AValue: Integer);
    procedure SetRevealDuration(AValue: Integer);
    procedure SetGridSize(AValue: Integer);
    procedure SetLinkAnimations(AValue: Boolean);
    procedure SetReadOnly(AValue: Boolean);
    procedure SetRenderMode(AValue: TACLFlowRenderMode);
    procedure SetShowGrid(AValue: Boolean);
    procedure SetShowMinimap(AValue: Boolean);
    procedure SetStyle(AValue: TACLStyleFlowDiagram);
    procedure SetStyleScrollBox(AValue: TACLStyleScrollBox);
    procedure SetZoomProp(AValue: Single);
    //# Handlers
    procedure HandlerDataChanged(Sender: TObject; AChanges: TACLFlowChanges);
    procedure HandlerEditorExit(Sender: TObject);
    procedure HandlerEditorSelect(Sender: TObject);
    function HandlerMeasureText(const AText: string; ABold: Boolean): Integer;
    procedure HandlerRenderRecreate(Sender: TObject);
    procedure HandlerScroll(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: Integer);
    procedure HandlerTimer(Sender: TObject);
    //# Messages
    procedure CMChildKey(var Message: TCMChildKey); message CM_CHILDKEY;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure WMFlowRelease(var Message: TMessage); message WM_FLOW_RELEASE;
    procedure WMGetDlgCode(var Message: TWMGetDlgCode); message WM_GETDLGCODE;
  protected
    //# Geometry
    function WorldRectToClient(const R: TRectF): TRect;
    function ViewRect: TRect;
    function ViewWorldRect: TRectF;
    function MinimapRect: TRect;
    function MinimapVisible: Boolean;
    function MinimapWorld(out AScale: Single; out AOffset: TPointF): TRectF;
    function IsCompact: Boolean;
    function Snap(AValue: Integer): Integer;
    function NodeButtonRect(ANode: TACLFlowNode; AIndex: Integer): TRect;
    function NodeTitleRect(ANode: TACLFlowNode): TRect;
    //# Resources
    procedure UpdateResources;
    function KindColor(AKind: TACLFlowNodeKind): TAlphaColor;
    function StateColor(AState: TACLFlowNodeState): TAlphaColor;
    //# Animation
    function AnimationsAllowed: Boolean;
    function IsLinkAnimated(ALink: TACLFlowLink): Boolean;
    procedure UpdateTimer;
    procedure InvalidateLink(ALink: TACLFlowLink);
    procedure InvalidateNode(ANode: TACLFlowNode);
    procedure InvalidateWorld(const R: TRectF; AInflate: Single);
    //# Drawing
    procedure CreateRender;
    procedure DoPaint(ARender: TACL2DRender; const AClip: TRect);
    function Fit(const AText: string; AFont: TFontId; AWidth: Integer): string;
    function TextWidth(const AText: string; AFont: TFontId): Single;
    procedure DrawDropGhost;
    function DoInsertNode(AKind: TACLFlowNodeKind; const ATitle: string;
      AClientPos: PPoint; AInit: TACLFlowNodeEvent): TACLFlowNode;
    function DropOrigin(const AClientPos: TPoint; AWidth: Integer): TPoint;
    function FindFreeSpot(const AOrigin: TPoint; AWidth, AHeight: Integer; AIgnore: TACLFlowNode): TPoint;
    function GetHintText(const P: TPoint): string;
    function WrapText(AField: TACLFlowField; AWidth: Integer): TACLFlowStringArray;
    function RoundPath(const R: TRectF; ATopLeft, ATopRight, ABottomRight, ABottomLeft: Single): TACL2DRenderPath;
    procedure FillRound(const R: TRectF; ARadius: Single; AColor: TAlphaColor);
    procedure StrokeRound(const R: TRectF; ARadius: Single; AColor: TAlphaColor; AWidth: Single);
    procedure FillRoundGradient(const R: TRectF; ARadius: Single; AColor1, AColor2: TAlphaColor; ARoundBottom: Boolean);
    procedure DrawPolyline(const APoints: TACLFlowPointArray; AColor: TAlphaColor; AWidth: Single);
    procedure DrawText(const AText: string; const R: TRect; AColor: TAlphaColor; AFont: TFontId;
      AHorz: TAlignment = taLeftJustify; AFit: Boolean = True);
    procedure DrawGrid(const AWorldClip: TRectF);
    procedure DrawSpinner(const ACenter: TPointF; ARadius: Single; AColor: TAlphaColor);
    procedure DrawNode(ANode: TACLFlowNode);
    procedure DrawNodeField(ANode: TACLFlowNode; AField: TACLFlowField; AAccent: TAlphaColor);
    procedure DrawNodePorts(ANode: TACLFlowNode; AAccent: TAlphaColor);
    procedure DrawLink(ALink: TACLFlowLink);
    procedure DrawLinkCaption(ALink: TACLFlowLink);
    procedure DrawLinkStroke(const APoints: TACLFlowPointArray; const ALengths: array of Single;
      const AStops: TACLFlowColorArray; AWidth, AFrom, ATo, ADash, AGap, ADashPhase: Single;
      ABandPos, ABandLength: Single; ABandColor: TAlphaColor; ADim: Integer);
    procedure DrawArrow(ALink: TACLFlowLink; AColor: TAlphaColor; AWidth: Single);
    procedure DrawDragLink;
    procedure DrawDying(ALink: TDyingLink);
    procedure DrawMinimap;
    function LinkStops(ALink: TACLFlowLink): TACLFlowColorArray;
    //# Editing
    procedure BeginEdit(AKind: TEditKind; ANode: TACLFlowNode; AField: TACLFlowField);
    procedure EndEdit(AAccept: Boolean);
    procedure PositionEditor;
    procedure UpdateEditorColors;
    function ChangeField(AField: TACLFlowField; AValue: string): Boolean;
    //# Undo
    procedure PushUndo;
    procedure RestoreSnapshot(const ASnapshot: string);
    //# Interaction
    function CanLinkPorts(APort1, APort2: TACLFlowPort; out ASource, ATarget: TACLFlowPort): Boolean;
    procedure DoChanged;
    procedure DoSelectionChanged;
    procedure SetHot(const AHitTest: TACLFlowHitTest);
    procedure SetOrigin(const AValue: TPointF);
    procedure SliderDrag(AField: TACLFlowField; const AWorld: TPointF);
    procedure UpdateCursor;
    procedure UpdateScrollBars;
    procedure FinishDrag(ACancel: Boolean);

    procedure BoundsChanged; override;
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
    procedure DoContextPopup(MousePos: TPoint; var Handled: Boolean); override;
    procedure DoGetHint(const P: TPoint; var AHint: string); override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure KeyUp(var Key: Word; Shift: TShiftState); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    function MouseWheel(Direction: TACLMouseWheelDirection;
      Shift: TShiftState; const MousePos: TPoint): Boolean; override;
    procedure Paint; override;
    procedure ResourceChanged; override;
    procedure SetTargetDPI(AValue: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure BeginUpdate;
    procedure EndUpdate;
    function HitTest(const P: TPoint): TACLFlowHitTest;
    // Client pixels to and from the logical units of the model.
    function ClientToWorld(const P: TPoint): TPointF;
    function WorldToClient(const P: TPointF): TPoint;
    // Where a card is painted now, in client pixels.
    function NodeClientRect(ANode: TACLFlowNode): TRect;
    // The text the hint window would show at this point: a port, a card (OnGetNodeHint), a link.
    function HintAt(const P: TPoint): string;
    // What a right click at this point does: selects what is there and raises OnContextMenu.
    // A negative X stands for the menu key. True if the event handled it.
    function ContextMenuAt(const P: TPoint): Boolean;

    //# New cards. One undo step each; the new card is selected.
    // AInit fills the card (ports, fields) before it is placed.
    // InsertNode: the middle of the header goes to the point (client pixels), snapped to the grid.
    // InsertNodeAtCenter: the middle of the view, moved aside until it covers no other card.
    function InsertNode(AKind: TACLFlowNodeKind; const ATitle: string;
      const AClientPos: TPoint; AInit: TACLFlowNodeEvent = nil): TACLFlowNode;
    function InsertNodeAtCenter(AKind: TACLFlowNodeKind; const ATitle: string;
      AInit: TACLFlowNodeEvent = nil): TACLFlowNode;
    // The outline of a card that is being dragged in from another control (see TACLFlowPalette).
    // The size is in logical units. False when the point is not over the canvas: nothing is shown.
    function ShowDropGhost(const AClientPos: TPoint; AKind: TACLFlowNodeKind;
      const ATitle: string; AWidth, AHeight: Integer): Boolean;
    procedure HideDropGhost;

    //# Selection
    procedure ClearSelection;
    procedure Select(ANode: TACLFlowNode; AAddToSelection: Boolean = False);
    procedure SelectAll;
    procedure SelectLink(ALink: TACLFlowLink);
    function SelectedCount: Integer;
    function SelectedLink: TACLFlowLink;
    function SelectedNode: TACLFlowNode;

    //# Editing commands. They do nothing in read-only mode.
    procedure CopyToClipboard;
    procedure CutToClipboard;
    procedure DeleteSelection;
    procedure PasteFromClipboard;
    function CanUndo: Boolean;
    function CanRedo: Boolean;
    procedure Undo;
    procedure Redo;
    procedure ClearUndo;
    // Opens the in-place editor of a field, or toggles it. False if the field cannot be edited now.
    function EditField(AField: TACLFlowField): Boolean;
    procedure EditTitle(ANode: TACLFlowNode);
    procedure CancelEdit;
    function IsEditing: Boolean;

    //# View
    procedure AutoLayout;
    procedure MakeVisible(ANode: TACLFlowNode);
    procedure ScrollBy(ADeltaX, ADeltaY: Single);
    procedure SetZoom(AValue: Single; const AAnchor: TPoint);
    procedure ZoomToFit;

    //# Run state and animation
    procedure SetNodeState(ANode: TACLFlowNode; AState: TACLFlowNodeState; const AStatusText: string = '');
    // One highlight that travels along the link, from the source to the target.
    procedure PulseLink(ALink: TACLFlowLink; ADuration: Integer = 700);
    // Draws the link on, from the source to the target. Done by the control for a link the user creates.
    procedure RevealLink(ALink: TACLFlowLink);
    procedure ResetRun;
    // Turns the animation of every link on or off, whatever its style says.
    procedure AnimateLinks(AValue: Boolean);

    //# Persistence
    procedure LoadFromStream(AStream: TStream);
    procedure SaveToStream(AStream: TStream);

    property Data: TACLFlowData read FData;
    property DefaultLinkStyle: TACLFlowLinkStyle read GetDefaultLinkStyle;
    // Measured while something animates: paints per second and milliseconds per paint.
    property FramesPerSecond: Single read FFps;
    property PaintTime: Single read FPaintTime;
    // The render that paints now: frmDirect2D or frmGdip, never frmDefault.
    function ActiveRenderMode: TACLFlowRenderMode;
    // Milliseconds a new link takes to draw itself on, and a deleted one to fade.
    property LinkFadeDuration: Integer read FFadeDuration write SetFadeDuration;
    property LinkRevealDuration: Integer read FRevealDuration write SetRevealDuration;
    property Origin: TPointF read FOrigin write SetOrigin;
    property Scale: Single read GetScale;
  published
    property AnimationMode: TACLFlowAnimationMode read FAnimationMode write SetAnimationMode default famSystem;
    property Borders: TACLBorders read FBorders write SetBorders default acAllBorders;
    // Below this zoom the cards show a header and ports only, and fields cannot be edited.
    property CompactZoom: Single read FCompactZoom write SetCompactZoom;
    property GridSize: Integer read FGridSize write SetGridSize default DefaultGridSize;
    property LinkAnimations: Boolean read FLinkAnimations write SetLinkAnimations default True;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly default False;
    property RenderMode: TACLFlowRenderMode read FRenderMode write SetRenderMode default frmDefault;
    property BackgroundDrag: TACLFlowBackgroundDrag read FBackgroundDrag write FBackgroundDrag default fbdSelect;
    property ResourceCollection;
    property ShowGrid: Boolean read FShowGrid write SetShowGrid default True;
    property ShowMinimap: Boolean read FShowMinimap write SetShowMinimap default True;
    property SnapToGrid: Boolean read FSnapToGrid write FSnapToGrid default True;
    property Style: TACLStyleFlowDiagram read FStyle write SetStyle;
    property StyleScrollBox: TACLStyleScrollBox read FStyleScrollBox write SetStyleScrollBox;
    property TabOrder;
    property TabStop default True;
    property Zoom: Single read FZoom write SetZoomProp;
    //# Events
    property OnCanLink: TACLFlowCanLinkEvent read FOnCanLink write FOnCanLink;
    property OnChanged: TNotifyEvent read FOnChanged write FOnChanged;
    // Right click, the menu key, or a click on the "..." button of a card. Show your own menu.
    property OnContextMenu: TACLFlowContextEvent read FOnContextMenu write FOnContextMenu;
    property OnFieldChanged: TACLFlowFieldEvent read FOnFieldChanged write FOnFieldChanged;
    property OnFieldChanging: TACLFlowFieldChangingEvent read FOnFieldChanging write FOnFieldChanging;
    property OnFieldEdit: TACLFlowFieldEditEvent read FOnFieldEdit write FOnFieldEdit;
    property OnGetFieldChoices: TACLFlowFieldChoicesEvent read FOnGetFieldChoices write FOnGetFieldChoices;
    property OnGetNodeHint: TACLFlowNodeHintEvent read FOnGetNodeHint write FOnGetNodeHint;
    property OnLinkCreated: TACLFlowLinkEvent read FOnLinkCreated write FOnLinkCreated;
    property OnLinkDeleted: TACLFlowLinkEvent read FOnLinkDeleted write FOnLinkDeleted;
    property OnNodeDblClick: TACLFlowNodeEvent read FOnNodeDblClick write FOnNodeDblClick;
    property OnNodeDeleted: TACLFlowNodeEvent read FOnNodeDeleted write FOnNodeDeleted;
    property OnNodeRename: TACLFlowNodeRenameEvent read FOnNodeRename write FOnNodeRename;
    property OnSelectionChanged: TNotifyEvent read FOnSelectionChanged write FOnSelectionChanged;
    property OnZoomChanged: TNotifyEvent read FOnZoomChanged write FOnZoomChanged;
  end;

// The glyph of a card kind, drawn in the square R with one colour.
procedure acFlowDrawKindGlyph(ARender: TACL2DRender; AKind: TACLFlowNodeKind; const R: TRectF; AColor: TAlphaColor);

implementation

uses
{$IFDEF FPC}
  System.Diagnostics,
  ACL.Graphics.Ex.Cairo,
  ACL.Utils.Clipboard,
{$ELSE}
  {Winapi.}D2D1,
  ACL.Graphics.Ex.D2D,
  ACL.Graphics.Ex.D2D.Types,
  ACL.Graphics.Ex.Gdip,
{$ENDIF}
  ACL.UI.Controls.TreeList.SubClass;

type
  TWinControlAccess = class(TWinControl);

const
  ClipboardSignature = '<!--acl-flow-->';

{$IFDEF FPC}
function QueryPerformanceFrequency(out AFrequency: Int64): Boolean;
begin
  AFrequency := TStopwatch.Frequency;
  Result := AFrequency > 0;
end;

function QueryPerformanceCounter(out ACount: Int64): Boolean;
begin
  ACount := TStopwatch.GetTimeStamp;
  Result := True;
end;
{$ENDIF}

function WithAlpha(AColor: TAlphaColor; AAlpha: Byte): TAlphaColor;
begin
  Result := AColor;
  Result.A := AAlpha;
end;

function RectFOf(const R: TRect): TRectF; overload;
begin
  Result := TRectF.Create(R.Left, R.Top, R.Right, R.Bottom);
end;

function OffsetRectOf(const R: TRect; ANode: TACLFlowNode): TRect;
begin
  Result := R;
  Result.Offset(ANode.Left, ANode.Top);
end;

function FormatElapsed(AValue: Int64): string;
begin
  if AValue < 60000 then
    Result := acFlowFloatToStr(AValue / 1000, 1) + ' s'
  else
    Result := Format('%d:%.2d', [AValue div 60000, (AValue div 1000) mod 60]);
end;

function SliderRect(AField: TACLFlowField): TRect;
begin
  Result := Rect(AField.ValueRect.Left + 2, AField.ValueRect.Top, AField.ValueRect.Right - 46, AField.ValueRect.Bottom);
end;

{ TACLStyleFlowDiagram }

procedure TACLStyleFlowDiagram.InitializeResources;
const
  Names: array[6..23] of string = ('Accent', 'Card', 'CardBorder', 'Grid', 'Link', 'TextMuted',
    'KindTrigger', 'KindAgent', 'KindTool', 'KindDataSource', 'KindRouter', 'KindApproval',
    'KindGroup', 'KindOutput', 'StateRunning', 'StateDone', 'StateFailed', 'StateWaiting');
var
  I: Integer;
begin
  inherited;
  for I := Low(Names) to High(Names) do
    GetColor(I).InitailizeDefaults('FlowDiagram.Colors.' + Names[I]);
  FontText.InitailizeDefaults('FlowDiagram.Fonts.Text');
  FontTitle.InitailizeDefaults('FlowDiagram.Fonts.Title');
end;

{ TACLFlowHitTest }

procedure TACLFlowHitTest.Reset;
begin
  Kind := fhNone;
  Node := nil;
  Field := nil;
  Port := nil;
  Link := nil;
  ChipIndex := -1;
end;

function TACLFlowHitTest.SameAs(const AOther: TACLFlowHitTest): Boolean;
begin
  Result := (Kind = AOther.Kind) and (Node = AOther.Node) and (Field = AOther.Field) and
    (Port = AOther.Port) and (Link = AOther.Link) and (ChipIndex = AOther.ChipIndex);
end;

{ TACLFlowDiagram }

constructor TACLFlowDiagram.Create(AOwner: TComponent);
var
  LFont: TFontId;
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csCaptureMouse, csDoubleClicks] - [csAcceptsControls];
  FDefaultSize := TSize.Create(480, 320);
  FBorders := acAllBorders;
  FZoom := 1;
  FCompactZoom := DefaultCompactZoom;
  FGridSize := DefaultGridSize;
  FShowGrid := True;
  FShowMinimap := True;
  FSnapToGrid := True;
  FLinkAnimations := True;
  FRevealDuration := DefaultRevealDuration;
  FFadeDuration := DefaultFadeDuration;
  FHot.Reset;
  FDragHit.Reset;
  for LFont := Low(TFontId) to High(TFontId) do
  begin
    FFonts[LFont] := TFont.Create;
    FScaledFonts[LFont] := TFont.Create;
  end;
  FFitCache := TDictionary<string, string>.Create;
  FDying := TObjectList<TDyingLink>.Create(True);
  FDragStarts := TDictionary<TACLFlowNode, TPoint>.Create;
  FRubberBase := TList<TACLFlowNode>.Create;
  FUndo := TStringList.Create;
  FRedo := TStringList.Create;
  FData := TACLFlowData.Create;
  FData.OnMeasureText := HandlerMeasureText;
  FData.OnChanged := HandlerDataChanged;
  FStyle := TACLStyleFlowDiagram.Create(Self);
  FStyleScrollBox := TACLStyleScrollBox.Create(Self);
  FHScroll := TACLScrollBar.CreateEx(Self, sbHorizontal, FStyleScrollBox, soReference);
  FHScroll.Visible := False;
  FHScroll.Parent := Self;
  FHScroll.OnScroll := HandlerScroll;
  FVScroll := TACLScrollBar.CreateEx(Self, sbVertical, FStyleScrollBox, soReference);
  FVScroll.Visible := False;
  FVScroll.Parent := Self;
  FVScroll.OnScroll := HandlerScroll;
  FTimer := TACLTimer.CreateEx(HandlerTimer, TimerInterval);
  FTimer.Enabled := False;
  DoubleBuffered := True;
  FocusOnClick := True;
  TabStop := True;
  UpdateResources;
end;

destructor TACLFlowDiagram.Destroy;
var
  LFont: TFontId;
begin
  FreeAndNil(FTimer);
  FData.OnChanged := nil;
  FreeAndNil(FEditorTrash);
  FreeAndNil(FEditor);
  inherited;
  FreeAndNil(FD2DRender);
  FreeAndNil(FGdipRender);
  FreeAndNil(FData);
  FreeAndNil(FDying);
  FreeAndNil(FDragStarts);
  FreeAndNil(FRubberBase);
  FreeAndNil(FUndo);
  FreeAndNil(FRedo);
  FreeAndNil(FFitCache);
  FreeAndNil(FStyleScrollBox);
  FreeAndNil(FStyle);
  for LFont := Low(TFontId) to High(TFontId) do
  begin
    FreeAndNil(FFonts[LFont]);
    FreeAndNil(FScaledFonts[LFont]);
  end;
end;

procedure TACLFlowDiagram.BeginUpdate;
begin
  FData.BeginUpdate;
end;

procedure TACLFlowDiagram.EndUpdate;
begin
  FData.EndUpdate;
end;

procedure TACLFlowDiagram.BoundsChanged;
begin
  inherited;
  UpdateScrollBars;
end;

procedure TACLFlowDiagram.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.Style := Params.Style or WS_CLIPCHILDREN;
end;

procedure TACLFlowDiagram.CreateWnd;
begin
  inherited;
  FD2DFailed := False;
  UpdateScrollBars;
  UpdateTimer;
end;

procedure TACLFlowDiagram.DestroyWnd;
begin
  if FTimer <> nil then
    FTimer.Enabled := False;
  inherited;
end;

{$REGION ' Resources '}

function TACLFlowDiagram.KindColor(AKind: TACLFlowNodeKind): TAlphaColor;
begin
  Result := FKindColors[AKind];
end;

function TACLFlowDiagram.StateColor(AState: TACLFlowNodeState): TAlphaColor;
begin
  case AState of
    fnsRunning:
      Result := FColors[fciRunning];
    fnsWaiting:
      Result := FColors[fciWaiting];
    fnsDone:
      Result := FColors[fciDone];
    fnsFailed:
      Result := FColors[fciFailed];
  else
    Result := FColors[fciMuted];
  end;
end;

procedure TACLFlowColors.Update(AStyle: TACLStyleFlowDiagram);
const
  KindDark: array[TACLFlowNodeKind] of TAlphaColor = (
    $FFF0B24A, $FF6CB2F0, $FF4FD1B5, $FFB79CF5, $FFFF9F5A, $FFF28BB5, $FF9AA7B8, $FF6FD08C);
  KindLight: array[TACLFlowNodeKind] of TAlphaColor = (
    $FFA86400, $FF1F6FBF, $FF0F7B6C, $FF6B46C1, $FFC2500A, $FFB83280, $FF5A6778, $FF2E7D32);

  function Pick(AResource: TACLResourceColor; AFallback: TAlphaColor): TAlphaColor;
  begin
    Result := AResource.Value;
    if (Result = TAlphaColor.None) or (Result = TAlphaColor.Default) then
      Result := AFallback
    else
      Result.A := MaxByte;
  end;

  // Moves a colour towards the text colour until it can be told from the card.
  function Readable(AColor: TAlphaColor): TAlphaColor;
  var
    I: Integer;
  begin
    Result := AColor;
    for I := 1 to 8 do
    begin
      if acFlowContrast(Result, Colors[fciCard]) >= 3 then
        Break;
      Result := acFlowLerp(Result, Colors[fciText], 0.15);
    end;
  end;

var
  LBackground: TAlphaColor;
  LDark: Boolean;
  LKind: TACLFlowNodeKind;
  LText: TAlphaColor;
begin
  if TACLApplication.IsDarkMode then
    LBackground := Pick(AStyle.ColorContent1, TAlphaColor($FF202020))
  else
    LBackground := Pick(AStyle.ColorContent1, TAlphaColor($FFFFFFFF));
  LDark := acFlowLuminance(LBackground) < 0.25;
  if LDark then
    LText := Pick(AStyle.ColorText, TAlphaColor($FFE8E8E8))
  else
    LText := Pick(AStyle.ColorText, TAlphaColor($FF1E1E1E));
  // The text colour of the skin may belong to another theme than the background.
  if acFlowContrast(LText, LBackground) < 4 then
  begin
    if LDark then
      LText := TAlphaColor($FFE8E8E8)
    else
      LText := TAlphaColor($FF1E1E1E);
  end;

  Dark := LDark;
  Colors[fciText] := LText;
  if LDark then
  begin
    Colors[fciCanvas] := acFlowLerp(LBackground, TAlphaColor.Black, 0.28);
    Colors[fciCard] := Pick(AStyle.ColorCard, acFlowBlend(LText, LBackground, 16));
    Colors[fciAccent] := Pick(AStyle.ColorAccent, TAlphaColor($FF6CB2F0));
    Colors[fciRunning] := Pick(AStyle.ColorStateRunning, TAlphaColor($FF58A6FF));
    Colors[fciDone] := Pick(AStyle.ColorStateDone, TAlphaColor($FF56D364));
    Colors[fciFailed] := Pick(AStyle.ColorStateFailed, TAlphaColor($FFFF7B72));
    Colors[fciWaiting] := Pick(AStyle.ColorStateWaiting, TAlphaColor($FFE3B341));
  end
  else
  begin
    Colors[fciCanvas] := acFlowBlend(LText, LBackground, 14);
    Colors[fciCard] := Pick(AStyle.ColorCard, acFlowLerp(LBackground, TAlphaColor.White, 0.7));
    Colors[fciAccent] := Pick(AStyle.ColorAccent, TAlphaColor($FF1F6FBF));
    Colors[fciRunning] := Pick(AStyle.ColorStateRunning, TAlphaColor($FF1565C0));
    Colors[fciDone] := Pick(AStyle.ColorStateDone, TAlphaColor($FF2E7D32));
    Colors[fciFailed] := Pick(AStyle.ColorStateFailed, TAlphaColor($FFC62828));
    Colors[fciWaiting] := Pick(AStyle.ColorStateWaiting, TAlphaColor($FF9A6700));
  end;
  Colors[fciBorder] := Pick(AStyle.ColorCardBorder, acFlowBlend(LText, Colors[fciCard], 52));
  Colors[fciMuted] := Pick(AStyle.ColorTextMuted, acFlowBlend(LText, Colors[fciCard], 158));
  Colors[fciGrid] := Pick(AStyle.ColorGrid, acFlowBlend(LText, Colors[fciCanvas], 44));
  Colors[fciLink] := Pick(AStyle.ColorLink, acFlowBlend(LText, Colors[fciCanvas], 140));
  Colors[fciInput] := acFlowBlend(LText, Colors[fciCard], 18);
  Colors[fciAccent] := Readable(Colors[fciAccent]);
  Colors[fciRunning] := Readable(Colors[fciRunning]);
  Colors[fciDone] := Readable(Colors[fciDone]);
  Colors[fciFailed] := Readable(Colors[fciFailed]);
  Colors[fciWaiting] := Readable(Colors[fciWaiting]);
  for LKind := Low(LKind) to High(LKind) do
  begin
    if LDark then
      Kinds[LKind] := Pick(AStyle.GetColor(12 + Ord(LKind)), KindDark[LKind])
    else
      Kinds[LKind] := Pick(AStyle.GetColor(12 + Ord(LKind)), KindLight[LKind]);
    Kinds[LKind] := Readable(Kinds[LKind]);
  end;
end;

procedure TACLFlowDiagram.UpdateResources;
var
  LColor: TACLFlowColorId;
  LColors: TACLFlowColors;
  LHeight: Integer;
  LKind: TACLFlowNodeKind;
begin
  if FStyle = nil then
    Exit;
  LColors.Update(Style);
  FDark := LColors.Dark;
  for LColor := Low(LColor) to High(LColor) do
    FColors[LColor] := LColors.Colors[LColor];
  for LKind := Low(LKind) to High(LKind) do
    FKindColors[LKind] := LColors.Kinds[LKind];

  // The fonts are kept at 96 dpi: the world transform of the render scales them with the cards.
  FFonts[fiText].Assign(Style.FontText);
  LHeight := MulDiv(FFonts[fiText].Height, acDefaultDPI, Max(Style.TargetDPI, 1));
  if LHeight = 0 then
    LHeight := -12;
  FFonts[fiText].Height := LHeight;
  FFonts[fiBold].Assign(Style.FontTitle);
  FFonts[fiBold].Height := MulDiv(FFonts[fiBold].Height, acDefaultDPI, Max(Style.TargetDPI, 1));
  if FFonts[fiBold].Style = FFonts[fiText].Style then
    FFonts[fiBold].Style := FFonts[fiBold].Style + [fsBold];
  FFonts[fiSmall].Assign(FFonts[fiText]);
  FFonts[fiSmall].Height := MulDiv(LHeight, 11, 12);
  FFonts[fiSmallBold].Assign(FFonts[fiSmall]);
  FFonts[fiSmallBold].Style := FFonts[fiSmallBold].Style + [fsBold];
  FScaledFontsScale := 0;
  FFitCache.Clear;
  if FData <> nil then
    FData.InvalidateLayout;
  // An editor that is open follows a change of theme.
  if FEditor <> nil then
    UpdateEditorColors;
end;

procedure TACLFlowDiagram.ResourceChanged;
begin
  if (FTimer <> nil) and not (csDestroying in ComponentState) then
  begin
    UpdateResources;
    UpdateScrollBars;
  end;
  inherited;
end;

procedure TACLFlowDiagram.SetTargetDPI(AValue: Integer);
begin
  inherited SetTargetDPI(AValue);
  if IsEditing then
    EndEdit(True);
  FStyle.TargetDPI := AValue;
  FStyleScrollBox.TargetDPI := AValue;
  UpdateResources;
  UpdateScrollBars;
  Invalidate;
end;

function TACLFlowDiagram.HandlerMeasureText(const AText: string; ABold: Boolean): Integer;
begin
  // GDI+ and DirectWrite set the text a little wider than GDI measures it.
  if ABold then
    Result := Round(acTextSize(FFonts[fiSmallBold], AText).cx * 1.08) + 1
  else
    Result := Round(acTextSize(FFonts[fiSmall], AText).cx * 1.08) + 1;
end;

{$ENDREGION}

{$REGION ' Geometry '}

function TACLFlowDiagram.GetScale: Single;
begin
  Result := FZoom * FCurrentPPI / acDefaultDPI;
end;

function TACLFlowDiagram.ClientToWorld(const P: TPoint): TPointF;
var
  LScale: Single;
begin
  LScale := GetScale;
  Result := TPointF.Create(FOrigin.X + P.X / LScale, FOrigin.Y + P.Y / LScale);
end;

function TACLFlowDiagram.WorldToClient(const P: TPointF): TPoint;
var
  LScale: Single;
begin
  LScale := GetScale;
  Result := Point(Round((P.X - FOrigin.X) * LScale), Round((P.Y - FOrigin.Y) * LScale));
end;

function TACLFlowDiagram.WorldRectToClient(const R: TRectF): TRect;
var
  LScale: Single;
begin
  LScale := GetScale;
  Result := Rect(Floor((R.Left - FOrigin.X) * LScale), Floor((R.Top - FOrigin.Y) * LScale),
    Ceil((R.Right - FOrigin.X) * LScale), Ceil((R.Bottom - FOrigin.Y) * LScale));
end;

function TACLFlowDiagram.ViewRect: TRect;
begin
  Result := ClientRect;
  if FBorders <> [] then
    Result.Inflate(-1, -1);
  if (FVScroll <> nil) and FVScroll.Visible then
    Dec(Result.Right, FVScroll.Width);
  if (FHScroll <> nil) and FHScroll.Visible then
    Dec(Result.Bottom, FHScroll.Height);
end;

function TACLFlowDiagram.ViewWorldRect: TRectF;
var
  LView: TRect;
begin
  LView := ViewRect;
  Result.TopLeft := ClientToWorld(LView.TopLeft);
  Result.BottomRight := ClientToWorld(LView.BottomRight);
end;

function TACLFlowDiagram.MinimapRect: TRect;
var
  LView: TRect;
begin
  LView := ViewRect;
  Result := Rect(0, 0, dpiApply(176, FCurrentPPI), dpiApply(116, FCurrentPPI));
  Result.Offset(LView.Right - Result.Width - dpiApply(10, FCurrentPPI),
    LView.Bottom - Result.Height - dpiApply(10, FCurrentPPI));
end;

function TACLFlowDiagram.MinimapVisible: Boolean;
var
  LContent, LView: TRectF;
begin
  // The map is of no use while every card is in the view: it would only hide some of them.
  Result := FShowMinimap and (FData.Nodes.Count > 0);
  if Result then
  begin
    LContent := RectFOf(FData.ContentBounds);
    LView := ViewWorldRect;
    Result := (LContent.Left < LView.Left) or (LContent.Top < LView.Top) or
      (LContent.Right > LView.Right) or (LContent.Bottom > LView.Bottom);
  end;
end;

function TACLFlowDiagram.MinimapWorld(out AScale: Single; out AOffset: TPointF): TRectF;
var
  LMap: TRect;
  LView: TRectF;
begin
  Result := RectFOf(FData.ContentBounds);
  LView := ViewWorldRect;
  Result.Left := Min(Result.Left, LView.Left);
  Result.Top := Min(Result.Top, LView.Top);
  Result.Right := Max(Result.Right, LView.Right);
  Result.Bottom := Max(Result.Bottom, LView.Bottom);
  Result.Inflate(20, 20);
  LMap := MinimapRect;
  LMap.Inflate(-4, -4);
  AScale := Min(LMap.Width / Max(Result.Width, 1), LMap.Height / Max(Result.Height, 1));
  AOffset := TPointF.Create(
    LMap.Left + (LMap.Width - Result.Width * AScale) / 2 - Result.Left * AScale,
    LMap.Top + (LMap.Height - Result.Height * AScale) / 2 - Result.Top * AScale);
end;

function TACLFlowDiagram.IsCompact: Boolean;
begin
  Result := FZoom < FCompactZoom;
end;

function TACLFlowDiagram.Snap(AValue: Integer): Integer;
begin
  if FSnapToGrid and (FGridSize > 1) then
    Result := Round(AValue / FGridSize) * FGridSize
  else
    Result := AValue;
end;

function TACLFlowDiagram.NodeButtonRect(ANode: TACLFlowNode; AIndex: Integer): TRect;
begin
  Result := Rect(0, 0, 20, 20);
  Result.Offset(ANode.Left + ANode.Width - 28 - AIndex * 22, ANode.Top + 8);
end;

function TACLFlowDiagram.NodeTitleRect(ANode: TACLFlowNode): TRect;
begin
  Result := Rect(ANode.Left + 38, ANode.Top + 7, NodeButtonRect(ANode, 1).Left - 4, ANode.Top + 29);
end;

function TACLFlowDiagram.NodeClientRect(ANode: TACLFlowNode): TRect;
begin
  FData.Validate;
  Result := WorldRectToClient(RectFOf(ANode.Bounds));
end;

function TACLFlowDiagram.HitTest(const P: TPoint): TACLFlowHitTest;
var
  LField: TACLFlowField;
  LLink: TACLFlowLink;
  LLocal: TPoint;
  LNode: TACLFlowNode;
  LPort: TACLFlowPort;
  LRect: TRectF;
  LTolerance: Single;
  LWorld: TPointF;
  I, J: Integer;
begin
  Result.Reset;
  if not ViewRect.Contains(P) then
    Exit;
  if MinimapVisible and MinimapRect.Contains(P) then
  begin
    Result.Kind := fhMinimap;
    Exit;
  end;
  FData.Validate;
  LWorld := ClientToWorld(P);
  LTolerance := Max(acFlowPortRadius + 3, 8 / GetScale);
  for I := FData.Nodes.Count - 1 downto 0 do
  begin
    LNode := FData.Nodes[I];
    for LPort in LNode.Ports do
      if LPort.Position.Distance(LWorld) <= LTolerance then
      begin
        Result.Kind := fhPort;
        Result.Node := LNode;
        Result.Port := LPort;
        Exit;
      end;
  end;
  for I := FData.Nodes.Count - 1 downto 0 do
  begin
    LNode := FData.Nodes[I];
    if not RectFOf(LNode.Bounds).Contains(LWorld) then
      Continue;
    Result.Kind := fhNode;
    Result.Node := LNode;
    LLocal := Point(Floor(LWorld.X), Floor(LWorld.Y));
    if LLocal.Y < LNode.Top + LNode.HeaderHeight then
    begin
      if NodeButtonRect(LNode, 0).Contains(LLocal) then
        Result.Kind := fhNodeCollapse
      else if NodeButtonRect(LNode, 1).Contains(LLocal) then
        Result.Kind := fhNodeMenu
      else if NodeTitleRect(LNode).Contains(LLocal) then
        Result.Kind := fhNodeTitle;
    end
    else if not LNode.Collapsed and not IsCompact then
    begin
      LLocal.Offset(-LNode.Left, -LNode.Top);
      for LField in LNode.Fields do
        if LField.ViewRect.Contains(LLocal) then
        begin
          Result.Kind := fhField;
          Result.Field := LField;
          if LField.Kind = ffkTags then
          begin
            for J := 0 to High(LField.ViewChips) do
              if LField.ViewChips[J].Contains(LLocal) then
              begin
                Result.Kind := fhFieldChip;
                Result.ChipIndex := J;
              end;
            if LField.ViewChipAdd.Contains(LLocal) then
              Result.Kind := fhFieldChipAdd;
          end;
          Break;
        end;
    end;
    Exit;
  end;
  LTolerance := Max(4, 6 / GetScale);
  for I := FData.Links.Count - 1 downto 0 do
  begin
    LLink := FData.Links[I];
    LRect := LLink.Bounds;
    LRect.Inflate(LTolerance, LTolerance);
    if LRect.Contains(LWorld) and (LLink.DistanceTo(LWorld) <= LTolerance) then
    begin
      Result.Kind := fhLink;
      Result.Link := LLink;
      Exit;
    end;
  end;
end;

procedure TACLFlowDiagram.UpdateScrollBars;
var
  LBounds: TRect;
  LContent: TRectF;
  LNeedH, LNeedV: Boolean;
  LPass: Integer;
  LView: TRectF;
begin
  if FUpdatingScrollBars or not HandleAllocated or (FData = nil) or (csDestroying in ComponentState) then
    Exit;
  FUpdatingScrollBars := True;
  try
    LContent := RectFOf(FData.ContentBounds);
    for LPass := 0 to 1 do
    begin
      LView := ViewWorldRect;
      LNeedH := (LContent.Left < LView.Left - 0.5) or (LContent.Right > LView.Right + 0.5);
      LNeedV := (LContent.Top < LView.Top - 0.5) or (LContent.Bottom > LView.Bottom + 0.5);
      if (FHScroll.Visible = LNeedH) and (FVScroll.Visible = LNeedV) then
        Break;
      FHScroll.Visible := LNeedH;
      FVScroll.Visible := LNeedV;
    end;
    LBounds := ClientRect;
    if FBorders <> [] then
      LBounds.Inflate(-1, -1);
    if FVScroll.Visible then
      FVScroll.SetBounds(LBounds.Right - FVScroll.Width, LBounds.Top, FVScroll.Width,
        LBounds.Height - IfThen(FHScroll.Visible, FHScroll.Height));
    if FHScroll.Visible then
      FHScroll.SetBounds(LBounds.Left, LBounds.Bottom - FHScroll.Height,
        LBounds.Width - IfThen(FVScroll.Visible, FVScroll.Width), FHScroll.Height);
    LView := ViewWorldRect;
    // Some room around the cards, to drop a new one beside them.
    if FData.Nodes.Count > 0 then
      LContent.Inflate(40, 40);
    LContent.Left := Min(LContent.Left, LView.Left);
    LContent.Top := Min(LContent.Top, LView.Top);
    LContent.Right := Max(LContent.Right, LView.Right);
    LContent.Bottom := Max(LContent.Bottom, LView.Bottom);
    if FHScroll.Visible then
      FHScroll.SetScrollParams(Floor(LContent.Left), Ceil(LContent.Right) - 1,
        Round(LView.Left), Round(LView.Width));
    if FVScroll.Visible then
      FVScroll.SetScrollParams(Floor(LContent.Top), Ceil(LContent.Bottom) - 1,
        Round(LView.Top), Round(LView.Height));
  finally
    FUpdatingScrollBars := False;
  end;
end;

procedure TACLFlowDiagram.HandlerScroll(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: Integer);
begin
  if FUpdatingScrollBars then
    Exit;
  if Sender = FHScroll then
    SetOrigin(TPointF.Create(ScrollPos, FOrigin.Y))
  else
    SetOrigin(TPointF.Create(FOrigin.X, ScrollPos));
end;

procedure TACLFlowDiagram.SetOrigin(const AValue: TPointF);
begin
  if (AValue.X <> FOrigin.X) or (AValue.Y <> FOrigin.Y) then
  begin
    if IsEditing then
      EndEdit(True);
    FOrigin := AValue;
    UpdateScrollBars;
    Invalidate;
  end;
end;

procedure TACLFlowDiagram.ScrollBy(ADeltaX, ADeltaY: Single);
begin
  SetOrigin(TPointF.Create(FOrigin.X + ADeltaX, FOrigin.Y + ADeltaY));
end;

procedure TACLFlowDiagram.SetZoom(AValue: Single; const AAnchor: TPoint);
var
  LWorld: TPointF;
begin
  AValue := EnsureRange(AValue, MinZoom, MaxZoom);
  if SameValue(AValue, FZoom, 0.0001) then
    Exit;
  if IsEditing then
    EndEdit(True);
  LWorld := ClientToWorld(AAnchor);
  FZoom := AValue;
  FOrigin := TPointF.Create(LWorld.X - AAnchor.X / GetScale, LWorld.Y - AAnchor.Y / GetScale);
  UpdateScrollBars;
  Invalidate;
  if Assigned(FOnZoomChanged) then
    FOnZoomChanged(Self);
end;

procedure TACLFlowDiagram.SetZoomProp(AValue: Single);
begin
  SetZoom(AValue, ViewRect.CenterPoint);
end;

procedure TACLFlowDiagram.ZoomToFit;
var
  LBounds: TRectF;
  LLink: TACLFlowLink;
  LPass: Integer;
  LView: TRect;
  LZoom: Single;
begin
  if (FData.Nodes.Count = 0) or not HandleAllocated then
    Exit;
  if IsEditing then
    EndEdit(True);
  LBounds := RectFOf(FData.ContentBounds);
  // A link that goes around the cards runs outside of them: it is a part of the picture.
  for LLink in FData.Links do
    if System.Length(LLink.Points) > 0 then
      LBounds.Union(LLink.Bounds);
  LBounds.Inflate(28, 28);
  // Twice: the first pass may show or hide a scroll bar.
  for LPass := 0 to 1 do
  begin
    LView := ViewRect;
    LZoom := Min(LView.Width / LBounds.Width, LView.Height / LBounds.Height) * acDefaultDPI / FCurrentPPI;
    FZoom := EnsureRange(LZoom, MinZoom, 1.5);
    FOrigin := TPointF.Create(
      LBounds.Left - (LView.Width / GetScale - LBounds.Width) / 2 - LView.Left / GetScale,
      LBounds.Top - (LView.Height / GetScale - LBounds.Height) / 2 - LView.Top / GetScale);
    UpdateScrollBars;
  end;
  Invalidate;
  if Assigned(FOnZoomChanged) then
    FOnZoomChanged(Self);
end;

procedure TACLFlowDiagram.MakeVisible(ANode: TACLFlowNode);
var
  LOrigin: TPointF;
  LRect, LView: TRectF;
begin
  if ANode = nil then
    Exit;
  LRect := RectFOf(ANode.Bounds);
  LRect.Inflate(16, 16);
  LView := ViewWorldRect;
  LOrigin := FOrigin;
  if LRect.Right > LView.Right then
    LOrigin.X := LOrigin.X + LRect.Right - LView.Right;
  if LRect.Left < LView.Left + (LOrigin.X - FOrigin.X) then
    LOrigin.X := FOrigin.X + LRect.Left - LView.Left;
  if LRect.Bottom > LView.Bottom then
    LOrigin.Y := LOrigin.Y + LRect.Bottom - LView.Bottom;
  if LRect.Top < LView.Top + (LOrigin.Y - FOrigin.Y) then
    LOrigin.Y := FOrigin.Y + LRect.Top - LView.Top;
  SetOrigin(LOrigin);
end;

procedure TACLFlowDiagram.AutoLayout;
begin
  if IsEditing then
    EndEdit(True);
  PushUndo;
  FData.AutoLayout;
  DoChanged;
end;

{$ENDREGION}

{$REGION ' Animation '}

function TACLFlowDiagram.AnimationsAllowed: Boolean;
const
  SPI_GETCLIENTAREAANIMATION = $1042;
var
  LValue: BOOL;
begin
  case FAnimationMode of
    famAlways:
      Result := True;
    famNever:
      Result := False;
  else
    Result := acUIAnimations;
    if Result and SystemParametersInfo(SPI_GETCLIENTAREAANIMATION, 0, @LValue, 0) then
      Result := LValue;
  end;
end;

function TACLFlowDiagram.IsLinkAnimated(ALink: TACLFlowLink): Boolean;
begin
  Result := FLinkAnimations and (ALink.Style.Animation <> flaNone) and AnimationsAllowed;
end;

procedure TACLFlowDiagram.InvalidateWorld(const R: TRectF; AInflate: Single);
var
  LRect: TRectF;
begin
  if HandleAllocated then
  begin
    LRect := R;
    LRect.Inflate(AInflate, AInflate);
    InvalidateRect(WorldRectToClient(LRect));
  end;
end;

procedure TACLFlowDiagram.InvalidateLink(ALink: TACLFlowLink);
begin
  InvalidateWorld(ALink.Bounds, 14 + ALink.Style.Width + ALink.Style.ParticleSize);
end;

procedure TACLFlowDiagram.InvalidateNode(ANode: TACLFlowNode);
begin
  InvalidateWorld(RectFOf(ANode.Bounds), 10);
end;

procedure TACLFlowDiagram.UpdateTimer;
var
  LActive: Boolean;
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
begin
  if (FTimer = nil) or (FData = nil) then
    Exit;
  LActive := FDying.Count > 0;
  if not LActive then
    for LLink in FData.Links do
      if (LLink.PulseStart <> 0) or (LLink.RevealStart <> 0) or IsLinkAnimated(LLink) then
      begin
        LActive := True;
        Break;
      end;
  if not LActive then
    for LNode in FData.Nodes do
      if LNode.State in [fnsRunning, fnsWaiting] then
      begin
        LActive := True;
        Break;
      end;
  LActive := LActive and HandleAllocated;
  if LActive and not FTimer.Enabled then
  begin
    FTimer.Interval := TimerInterval;
    FLastTick := acFlowTicks;
    FStatStart := FLastTick;
    FStatFrames := 0;
    FPaintTicks := 0;
  end;
  if not LActive then
  begin
    FFps := 0;
    FPaintTime := 0;
  end;
  FTimer.Enabled := LActive;
end;

procedure TACLFlowDiagram.HandlerTimer(Sender: TObject);
var
  LAllowed: Boolean;
  LDelta: Double;
  LFrequency: Int64;
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
  LNow: Int64;
  LStop: Boolean;
  I: Integer;
begin
  if not HandleAllocated or not Showing then
    Exit;
  // The time between two ticks is measured: the timer is not regular.
  LNow := acFlowTicks;
  LDelta := Min((LNow - FLastTick) / 1000, 0.1);
  FLastTick := LNow;
  LAllowed := AnimationsAllowed;
  LStop := False;
  FData.Validate;
  for LLink in FData.Links do
  begin
    if FLinkAnimations and LAllowed and (LLink.Style.Animation <> flaNone) then
    begin
      LLink.Phase := LLink.Phase + LLink.Style.AnimationSpeed * LDelta;
      InvalidateLink(LLink);
    end;
    if LLink.PulseStart <> 0 then
    begin
      if not LAllowed or (LNow - LLink.PulseStart >= LLink.PulseDuration) then
      begin
        LLink.PulseStart := 0;
        LStop := True;
      end;
      InvalidateLink(LLink);
    end;
    if LLink.RevealStart <> 0 then
    begin
      if not LAllowed or (LNow - LLink.RevealStart >= FRevealDuration) then
      begin
        LLink.RevealStart := 0;
        LStop := True;
      end;
      InvalidateLink(LLink);
    end;
  end;
  for I := FDying.Count - 1 downto 0 do
  begin
    InvalidateWorld(FDying[I].Bounds, 12);
    if LNow - FDying[I].Start >= FFadeDuration then
    begin
      FDying.Delete(I);
      LStop := True;
    end;
  end;
  for LNode in FData.Nodes do
    if LNode.State in [fnsRunning, fnsWaiting] then
      InvalidateNode(LNode);
  if LStop then
    UpdateTimer;

  if LNow - FStatStart >= 1000 then
  begin
    FFps := FStatFrames * 1000 / (LNow - FStatStart);
    if (FStatFrames > 0) and QueryPerformanceFrequency(LFrequency) then
      FPaintTime := FPaintTicks * 1000 / LFrequency / FStatFrames;
    FStatStart := LNow;
    FStatFrames := 0;
    FPaintTicks := 0;
    // Painting must not take more than half of the time: a heavy scene gets fewer frames.
    // The animations follow the clock, so they keep their speed.
    if FPaintTime * 2 <= TimerInterval then
      FTimer.Interval := TimerInterval
    else
      FTimer.Interval := Min(120, Round(FPaintTime * 2));
  end;
end;

procedure TACLFlowDiagram.SetNodeState(ANode: TACLFlowNode;
  AState: TACLFlowNodeState; const AStatusText: string);
begin
  if ANode <> nil then
    ANode.SetState(AState, AStatusText);
end;

procedure TACLFlowDiagram.PulseLink(ALink: TACLFlowLink; ADuration: Integer);
begin
  if (ALink <> nil) and AnimationsAllowed then
  begin
    ALink.PulseStart := acFlowTicks;
    ALink.PulseDuration := Max(ADuration, 50);
    UpdateTimer;
    InvalidateLink(ALink);
  end;
end;

procedure TACLFlowDiagram.RevealLink(ALink: TACLFlowLink);
begin
  if (ALink <> nil) and AnimationsAllowed then
  begin
    ALink.RevealStart := acFlowTicks;
    UpdateTimer;
    Invalidate;
  end;
end;

procedure TACLFlowDiagram.ResetRun;
begin
  FData.ResetRun;
  UpdateTimer;
  Invalidate;
end;

procedure TACLFlowDiagram.AnimateLinks(AValue: Boolean);
begin
  LinkAnimations := AValue;
end;

{$ENDREGION}

{$REGION ' Selection, clipboard, undo '}

procedure TACLFlowDiagram.DoChanged;
begin
  if Assigned(FOnChanged) and not (csDestroying in ComponentState) then
    FOnChanged(Self);
end;

procedure TACLFlowDiagram.DoSelectionChanged;
begin
  Invalidate;
  if Assigned(FOnSelectionChanged) and not (csDestroying in ComponentState) then
    FOnSelectionChanged(Self);
end;

procedure TACLFlowDiagram.ClearSelection;
var
  LChanged: Boolean;
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
begin
  LChanged := False;
  for LNode in FData.Nodes do
  begin
    LChanged := LChanged or LNode.Selected;
    LNode.Selected := False;
  end;
  for LLink in FData.Links do
  begin
    LChanged := LChanged or LLink.Selected;
    LLink.Selected := False;
  end;
  if LChanged then
    DoSelectionChanged;
end;

procedure TACLFlowDiagram.Select(ANode: TACLFlowNode; AAddToSelection: Boolean);
var
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
begin
  for LLink in FData.Links do
    LLink.Selected := False;
  if not AAddToSelection then
    for LNode in FData.Nodes do
      LNode.Selected := False;
  if ANode <> nil then
    ANode.Selected := True;
  DoSelectionChanged;
end;

procedure TACLFlowDiagram.SelectAll;
var
  LNode: TACLFlowNode;
begin
  for LNode in FData.Nodes do
    LNode.Selected := True;
  DoSelectionChanged;
end;

procedure TACLFlowDiagram.SelectLink(ALink: TACLFlowLink);
var
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
begin
  for LNode in FData.Nodes do
    LNode.Selected := False;
  for LLink in FData.Links do
    LLink.Selected := LLink = ALink;
  DoSelectionChanged;
end;

function TACLFlowDiagram.SelectedCount: Integer;
var
  LNode: TACLFlowNode;
begin
  Result := 0;
  for LNode in FData.Nodes do
    if LNode.Selected then
      Inc(Result);
end;

function TACLFlowDiagram.SelectedLink: TACLFlowLink;
var
  LLink: TACLFlowLink;
begin
  for LLink in FData.Links do
    if LLink.Selected then
      Exit(LLink);
  Result := nil;
end;

function TACLFlowDiagram.SelectedNode: TACLFlowNode;
var
  LNode: TACLFlowNode;
begin
  for LNode in FData.Nodes do
    if LNode.Selected then
      Exit(LNode);
  Result := nil;
end;

procedure TACLFlowDiagram.CopyToClipboard;
begin
  if SelectedCount > 0 then
    Clipboard.AsText := ClipboardSignature + FData.SaveToString(True);
end;

procedure TACLFlowDiagram.CutToClipboard;
begin
  if not FReadOnly and (SelectedCount > 0) then
  begin
    CopyToClipboard;
    DeleteSelection;
  end;
end;

procedure TACLFlowDiagram.PasteFromClipboard;
var
  LDocument: TACLXMLDocument;
  LList: TList<TACLFlowNode>;
  LNode: TACLFlowNode;
  LRoot: TACLXMLNode;
  LStream: TStringStream;
  LText: string;
begin
  if FReadOnly or not Clipboard.HasFormat(CF_UNICODETEXT) then
    Exit;
  LText := Clipboard.AsText;
  if Copy(LText, 1, Length(ClipboardSignature)) <> ClipboardSignature then
    Exit;
  Delete(LText, 1, Length(ClipboardSignature));
  if IsEditing then
    EndEdit(True);
  LDocument := TACLXMLDocument.Create;
  LStream := TStringStream.Create(LText, TEncoding.UTF8);
  LList := TList<TACLFlowNode>.Create;
  try
    LStream.Position := 0;
    LDocument.LoadFromStream(LStream);
    if not LDocument.FindNode('flow', LRoot) then
      Exit;
    PushUndo;
    FData.BeginUpdate;
    try
      FData.LoadFromXML(LRoot, True, LList, 2 * FGridSize, 2 * FGridSize);
      for LNode in FData.Nodes do
        LNode.Selected := LList.Contains(LNode);
    finally
      FData.EndUpdate;
    end;
    DoSelectionChanged;
    DoChanged;
  finally
    LList.Free;
    LStream.Free;
    LDocument.Free;
  end;
end;

procedure TACLFlowDiagram.DeleteSelection;

  procedure Fade(ALink: TACLFlowLink);
  var
    LDying: TDyingLink;
  begin
    if Assigned(FOnLinkDeleted) then
      FOnLinkDeleted(Self, ALink);
    if AnimationsAllowed and (Length(ALink.Points) > 1) then
    begin
      LDying := TDyingLink.Create;
      LDying.Points := Copy(ALink.Points);
      LDying.Colors := LinkStops(ALink);
      LDying.Width := ALink.Style.Width;
      LDying.Bounds := ALink.Bounds;
      LDying.Start := acFlowTicks;
      FDying.Add(LDying);
    end;
  end;

var
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
  I: Integer;
begin
  if FReadOnly or (SelectedCount = 0) and (SelectedLink = nil) then
    Exit;
  if IsEditing then
    EndEdit(False);
  FData.Validate;
  PushUndo;
  FHot.Reset;
  FData.BeginUpdate;
  try
    for I := FData.Links.Count - 1 downto 0 do
    begin
      LLink := FData.Links[I];
      if LLink.Selected or LLink.Source.Node.Selected or LLink.Target.Node.Selected then
      begin
        Fade(LLink);
        FData.DeleteLink(LLink);
      end;
    end;
    for I := FData.Nodes.Count - 1 downto 0 do
    begin
      LNode := FData.Nodes[I];
      if LNode.Selected then
      begin
        if Assigned(FOnNodeDeleted) then
          FOnNodeDeleted(Self, LNode);
        FData.DeleteNode(LNode);
      end;
    end;
  finally
    FData.EndUpdate;
  end;
  UpdateTimer;
  DoSelectionChanged;
  DoChanged;
end;

procedure TACLFlowDiagram.PushUndo;
begin
  if FUndoLock > 0 then
    Exit;
  FUndo.Add(FData.SaveToString);
  while FUndo.Count > UndoLimit do
    FUndo.Delete(0);
  FRedo.Clear;
end;

procedure TACLFlowDiagram.RestoreSnapshot(const ASnapshot: string);
type
  TKept = record
    Data: Pointer;
    Selected: Boolean;
    State: TACLFlowNodeState;
    StatusText: string;
    Tag: NativeInt;
  end;
var
  LKept: TDictionary<string, TKept>;
  LItem: TKept;
  LNode: TACLFlowNode;
begin
  // The nodes are created again: what the file does not hold is carried over by id.
  LKept := TDictionary<string, TKept>.Create;
  try
    for LNode in FData.Nodes do
    begin
      LItem.Data := LNode.Data;
      LItem.Selected := LNode.Selected;
      LItem.State := LNode.State;
      LItem.StatusText := LNode.StatusText;
      LItem.Tag := LNode.Tag;
      LKept.AddOrSetValue(LNode.Id, LItem);
    end;
    FHot.Reset;
    FDragHit.Reset;
    FData.BeginUpdate;
    try
      FData.LoadFromString(ASnapshot);
      for LNode in FData.Nodes do
        if LKept.TryGetValue(LNode.Id, LItem) then
        begin
          LNode.Data := LItem.Data;
          LNode.Tag := LItem.Tag;
          LNode.Selected := LItem.Selected;
          LNode.SetState(LItem.State, LItem.StatusText);
        end;
    finally
      FData.EndUpdate;
    end;
  finally
    LKept.Free;
  end;
  DoSelectionChanged;
  DoChanged;
end;

function TACLFlowDiagram.CanUndo: Boolean;
begin
  Result := not FReadOnly and (FUndo.Count > 0);
end;

function TACLFlowDiagram.CanRedo: Boolean;
begin
  Result := not FReadOnly and (FRedo.Count > 0);
end;

procedure TACLFlowDiagram.ClearUndo;
begin
  FUndo.Clear;
  FRedo.Clear;
end;

procedure TACLFlowDiagram.Undo;
var
  LSnapshot: string;
begin
  if not CanUndo then
    Exit;
  if IsEditing then
    EndEdit(False);
  LSnapshot := FUndo[FUndo.Count - 1];
  FUndo.Delete(FUndo.Count - 1);
  FRedo.Add(FData.SaveToString);
  RestoreSnapshot(LSnapshot);
end;

procedure TACLFlowDiagram.Redo;
var
  LSnapshot: string;
begin
  if not CanRedo then
    Exit;
  if IsEditing then
    EndEdit(False);
  LSnapshot := FRedo[FRedo.Count - 1];
  FRedo.Delete(FRedo.Count - 1);
  FUndo.Add(FData.SaveToString);
  RestoreSnapshot(LSnapshot);
end;

procedure TACLFlowDiagram.LoadFromStream(AStream: TStream);
begin
  if IsEditing then
    EndEdit(False);
  FHot.Reset;
  FDragHit.Reset;
  FData.LoadFromStream(AStream);
  ClearUndo;
  DoSelectionChanged;
end;

procedure TACLFlowDiagram.SaveToStream(AStream: TStream);
begin
  FData.SaveToStream(AStream);
end;

procedure TACLFlowDiagram.HandlerDataChanged(Sender: TObject; AChanges: TACLFlowChanges);
begin
  if csDestroying in ComponentState then
    Exit;
  if fcStructure in AChanges then
  begin
    FHot.Reset;
    if (FEditKind <> ekNone) and (FData.Nodes.IndexOf(FEditNode) < 0) then
      CancelEdit;
    if FDragMode <> dmNone then
    begin
      FDragMode := dmNone;
      FLinkPort := nil;
      FLinkTarget := nil;
    end;
  end;
  if AChanges * [fcStructure, fcLayout] <> [] then
    UpdateScrollBars;
  UpdateTimer;
  Invalidate;
end;

{$ENDREGION}

{$REGION ' Editing '}

function TACLFlowDiagram.IsEditing: Boolean;
begin
  Result := FEditKind <> ekNone;
end;

procedure TACLFlowDiagram.CancelEdit;
begin
  EndEdit(False);
end;

function TACLFlowDiagram.ChangeField(AField: TACLFlowField; AValue: string): Boolean;
var
  LAllow: Boolean;
begin
  if AField.Kind = ffkNumber then
    AValue := acFlowFloatToStr(EnsureRange(acFlowStrToFloat(AValue, AField.AsFloat),
      AField.MinValue, AField.MaxValue), AField.Decimals);
  LAllow := True;
  if Assigned(FOnFieldChanging) then
    FOnFieldChanging(Self, AField, AValue, LAllow);
  Result := LAllow and (AValue <> AField.Value);
  if Result then
  begin
    PushUndo;
    AField.Value := AValue;
    if Assigned(FOnFieldChanged) then
      FOnFieldChanged(Self, AField);
    DoChanged;
  end;
end;

function TACLFlowDiagram.EditField(AField: TACLFlowField): Boolean;
var
  LAllow: Boolean;
begin
  Result := False;
  if (AField = nil) or FReadOnly or IsCompact or AField.Node.Collapsed or
    not AField.IsEditable or (AField.Kind = ffkTags)
  then
    Exit;
  LAllow := True;
  if Assigned(FOnFieldEdit) then
    FOnFieldEdit(Self, AField, LAllow);
  if not LAllow then
    Exit;
  Result := True;
  if AField.Kind = ffkToggle then
    ChangeField(AField, IntToStr(Ord(not AField.AsBoolean)))
  else
    BeginEdit(ekField, AField.Node, AField);
end;

procedure TACLFlowDiagram.EditTitle(ANode: TACLFlowNode);
begin
  if (ANode <> nil) and not FReadOnly then
    BeginEdit(ekTitle, ANode, nil);
end;

procedure TACLFlowDiagram.BeginEdit(AKind: TEditKind; ANode: TACLFlowNode; AField: TACLFlowField);
var
  LChoices: TStringList;
  LCombo: TACLComboBox;
  LEdit: TACLEdit;
  LMemo: TACLMemo;
  LSpin: TACLSpinEdit;
  LTags: TACLFlowStringArray;
  LFontHeight: Integer;
  LPPI: Integer;
  I: Integer;
begin
  EndEdit(True);
  FreeAndNil(FEditorTrash);
  FData.Validate;
  MakeVisible(ANode);

  LChoices := TStringList.Create;
  try
    if (AField <> nil) and ((AKind = ekTagAdd) or (AField.Kind = ffkChoice)) then
    begin
      if AField.HasItems then
        LChoices.Assign(AField.Items);
      if Assigned(FOnGetFieldChoices) then
        FOnGetFieldChoices(Self, AField, LChoices);
      if AKind = ekTagAdd then
      begin
        LTags := AField.Tags;
        for I := 0 to High(LTags) do
          if LChoices.IndexOf(LTags[I]) >= 0 then
            LChoices.Delete(LChoices.IndexOf(LTags[I]));
      end;
    end;

    FEditKind := AKind;
    FEditNode := ANode;
    FEditField := AField;
    if LChoices.Count > 0 then
    begin
      LCombo := TACLComboBox.Create(Self);
      FEditor := LCombo;
      LCombo.Parent := Self;
      LCombo.Mode := cbmList;
      LCombo.Items.Assign(LChoices);
      if AKind = ekField then
        LCombo.ItemIndex := LChoices.IndexOf(AField.Value);
      LCombo.OnSelect := HandlerEditorSelect;
    end
    else if (AKind = ekField) and (AField.Kind = ffkMemo) then
    begin
      LMemo := TACLMemo.Create(Self);
      FEditor := LMemo;
      LMemo.Parent := Self;
      LMemo.WordWrap := True;
      LMemo.Text := AField.Value;
    end
    else if (AKind = ekField) and (AField.Kind = ffkNumber) then
    begin
      LSpin := TACLSpinEdit.Create(Self);
      FEditor := LSpin;
      LSpin.Parent := Self;
      if (AField.Decimals > 0) or (Frac(AField.Step) <> 0) then
      begin
        LSpin.OptionsValue.ValueType := evtFloat;
        LSpin.OptionsValue.FloatPrecision := Max(AField.Decimals, 1);
        LSpin.OptionsValue.MinValue := AField.MinValue;
        LSpin.OptionsValue.MaxValue := AField.MaxValue;
        LSpin.OptionsValue.IncCount := AField.Step;
        LSpin.Value := AField.AsFloat;
      end
      else
      begin
        LSpin.OptionsValue.MinValue := Round(AField.MinValue);
        LSpin.OptionsValue.MaxValue := Round(AField.MaxValue);
        LSpin.OptionsValue.IncCount := Max(Round(AField.Step), 1);
        LSpin.Value := Round(AField.AsFloat);
      end;
    end
    else
    begin
      LEdit := TACLEdit.Create(Self);
      FEditor := LEdit;
      LEdit.Parent := Self;
      case AKind of
        ekTitle:
          LEdit.Text := ANode.Title;
        ekField:
          LEdit.Text := AField.Value;
      else
        LEdit.TextHint := 'New tag';
      end;
    end;
  finally
    LChoices.Free;
  end;
  TWinControlAccess(FEditor).OnExit := HandlerEditorExit;
  UpdateEditorColors;
  // The editor is a real control: it takes the scale of the card it sits on,
  // so that its font and its buttons follow the zoom.
  LPPI := EnsureRange(Round(FCurrentPPI * FZoom), 48, 480);
  if LPPI <> acGetCurrentDpi(FEditor) then
  begin
    // The font of the editor is the font of its parent: it has to be let go before it can change.
    LFontHeight := TWinControlAccess(FEditor).Font.Height;
    TWinControlAccess(FEditor).ParentFont := False;
  {$IFDEF FPC}
    FEditor.AutoAdjustLayout(lapAutoAdjustForDPI, acGetCurrentDpi(FEditor), LPPI, 0, 0);
  {$ELSE}
    FEditor.ScaleForPPI(LPPI);
  {$ENDIF}
    TWinControlAccess(FEditor).Font.Height := MulDiv(LFontHeight, LPPI, FCurrentPPI);
  end;
  PositionEditor;
  FEditor.Visible := True;
  FEditor.BringToFront;
  if FEditor.CanFocus then
    FEditor.SetFocus;
  if FEditor is TACLEdit then
    TACLEdit(FEditor).Select(0, Length(TACLEdit(FEditor).Text))
  else if FEditor is TACLComboBox then
    TACLComboBox(FEditor).DroppedDown := True;
  Invalidate;
end;

procedure TACLFlowDiagram.UpdateEditorColors;

  procedure Apply(AStyle: TACLStyleEdit);
  begin
    // The editor continues the box of the field it stands on: same fill, same text.
    AStyle.ColorContent.Value := FColors[fciInput];
    AStyle.ColorContentDisabled.Value := FColors[fciInput];
    AStyle.ColorText.Value := FColors[fciText];
    AStyle.ColorTextDisabled.Value := FColors[fciMuted];
    AStyle.ColorTextHint.Value := FColors[fciMuted];
  end;

var
  LList: TACLStyleTreeList;
begin
  if FEditor is TACLMemo then
    Apply(TACLMemo(FEditor).Style)
  else if FEditor is TACLSpinEdit then
    Apply(TACLSpinEdit(FEditor).Style)
  else if FEditor is TACLEdit then
    Apply(TACLEdit(FEditor).Style)
  else if FEditor is TACLComboBox then
  begin
    Apply(TACLComboBox(FEditor).Style);
    // The list that drops is a part of the same editor.
    LList := TACLComboBox(FEditor).StyleDropDownList;
    LList.RowColor1.Value := FColors[fciInput];
    LList.RowColor2.Value := FColors[fciInput];
    LList.RowColorText.Value := FColors[fciText];
  end;
end;

procedure TACLFlowDiagram.PositionEditor;
var
  LHeight: Integer;
  LPPI: Integer;
  LRect: TRect;
  LView: TRect;
  LWorld: TRect;
begin
  if FEditor = nil then
    Exit;
  case FEditKind of
    ekTitle:
      LWorld := NodeTitleRect(FEditNode);
    ekTagAdd:
      LWorld := OffsetRectOf(Rect(FEditField.ValueRect.Left, FEditField.ViewChipAdd.Top - 2,
        FEditField.ValueRect.Right, FEditField.ViewChipAdd.Bottom + 2), FEditNode);
  else
    LWorld := OffsetRectOf(FEditField.ValueRect, FEditNode);
  end;
  LRect := WorldRectToClient(RectFOf(LWorld));
  LHeight := LRect.Height;
  // The least sizes follow the zoom as the editor does.
  LPPI := acGetCurrentDpi(FEditor);
  if FEditor is TACLMemo then
    LHeight := Max(LHeight, dpiApply(96, LPPI))
  else
    LHeight := Max(LHeight, dpiApply(22, LPPI));
  if LRect.Width < dpiApply(90, LPPI) then
    LRect.Right := LRect.Left + dpiApply(90, LPPI);
  if not (FEditor is TACLMemo) then
    LRect.Top := LRect.Top - (LHeight - LRect.Height) div 2;
  LRect.Bottom := LRect.Top + LHeight;
  LView := ViewRect;
  if LRect.Right > LView.Right then
    LRect.Offset(LView.Right - LRect.Right, 0);
  if LRect.Bottom > LView.Bottom then
    LRect.Offset(0, LView.Bottom - LRect.Bottom);
  if LRect.Left < LView.Left then
    LRect.Offset(LView.Left - LRect.Left, 0);
  if LRect.Top < LView.Top then
    LRect.Offset(0, LView.Top - LRect.Top);
  FEditor.BoundsRect := LRect;
  // An editor that sizes itself is centred on the row.
  if not (FEditor is TACLMemo) and (FEditor.Height <> LRect.Height) then
    FEditor.Top := LRect.Top + (LRect.Height - FEditor.Height) div 2;
end;

procedure TACLFlowDiagram.EndEdit(AAccept: Boolean);
var
  LAllow: Boolean;
  LField: TACLFlowField;
  LHadFocus: Boolean;
  LKind: TEditKind;
  LNode: TACLFlowNode;
  LTags: TACLFlowStringArray;
  LValue: string;
  I: Integer;
begin
  if (FEditor = nil) or FEditClosing then
    Exit;
  FEditClosing := True;
  try
    if FEditor is TACLComboBox then
    begin
      if TACLComboBox(FEditor).ItemIndex >= 0 then
        LValue := TACLComboBox(FEditor).Items[TACLComboBox(FEditor).ItemIndex]
      else
        AAccept := False;
    end
    else if FEditor is TACLMemo then
      LValue := TrimRight(TACLMemo(FEditor).Text)
    else if FEditor is TACLSpinEdit then
      LValue := acFlowFloatToStr(Double(TACLSpinEdit(FEditor).Value))
    else
      LValue := TACLEdit(FEditor).Text;

    LKind := FEditKind;
    LNode := FEditNode;
    LField := FEditField;
    LHadFocus := FEditor.HandleAllocated and
    {$IFDEF FPC}
      acIsChildOrSelf(FEditor, FindControl(GetFocus));
    {$ELSE}
      ((GetFocus = FEditor.Handle) or IsChild(FEditor.Handle, GetFocus));
    {$ENDIF}
    FEditKind := ekNone;
    FEditNode := nil;
    FEditField := nil;
    // The editor may be the sender of the event we are in: it is freed later.
    FEditorTrash := FEditor;
    FEditor := nil;
    FEditorTrash.Visible := False;
    if HandleAllocated then
      PostMessage(Handle, WM_FLOW_RELEASE, 0, 0);
    if LHadFocus and CanFocus and not (csDestroying in ComponentState) then
      SetFocus;

    if AAccept and (FData.Nodes.IndexOf(LNode) >= 0) then
      case LKind of
        ekField:
          ChangeField(LField, LValue);
        ekTitle:
          if (Trim(LValue) <> '') and (LValue <> LNode.Title) then
          begin
            LAllow := True;
            if Assigned(FOnNodeRename) then
              FOnNodeRename(Self, LNode, LValue, LAllow);
            if LAllow then
            begin
              PushUndo;
              LNode.Title := LValue;
              DoChanged;
            end;
          end;
        ekTagAdd:
          if Trim(LValue) <> '' then
          begin
            LTags := LField.Tags;
            LValue := StringReplace(Trim(LValue), ',', ' ', [rfReplaceAll]);
            for I := 0 to High(LTags) do
              if SameText(LTags[I], LValue) then
                LValue := '';
            if LValue <> '' then
            begin
              if LField.Value <> '' then
                LValue := LField.Value + ',' + LValue;
              ChangeField(LField, LValue);
            end;
          end;
      end;
    Invalidate;
  finally
    FEditClosing := False;
  end;
end;

procedure TACLFlowDiagram.HandlerEditorExit(Sender: TObject);
begin
  if Sender = FEditor then
    EndEdit(True);
end;

procedure TACLFlowDiagram.HandlerEditorSelect(Sender: TObject);
begin
  if Sender = FEditor then
    EndEdit(True);
end;

procedure TACLFlowDiagram.WMFlowRelease(var Message: TMessage);
begin
  FreeAndNil(FEditorTrash);
end;

procedure TACLFlowDiagram.CMChildKey(var Message: TCMChildKey);
begin
  if (FEditor <> nil) and not FEditClosing then
  begin
    if Message.CharCode = VK_ESCAPE then
    begin
      if (FEditor is TACLComboBox) and TACLComboBox(FEditor).DroppedDown then
      begin
        inherited;
        Exit;
      end;
      EndEdit(False);
      Message.Result := 1;
      Exit;
    end;
    // In a memo Enter starts a new line: Ctrl+Enter commits.
    if (Message.CharCode = VK_RETURN) and
      (not (FEditor is TACLMemo) or (GetKeyState(VK_CONTROL) < 0)) and
      not ((FEditor is TACLComboBox) and TACLComboBox(FEditor).DroppedDown) then
    begin
      EndEdit(True);
      Message.Result := 1;
      Exit;
    end;
  end;
  inherited;
end;

{$ENDREGION}

{$REGION ' Interaction '}

function TACLFlowDiagram.CanLinkPorts(APort1, APort2: TACLFlowPort; out ASource, ATarget: TACLFlowPort): Boolean;
begin
  ASource := APort1;
  ATarget := APort2;
  if (APort1 <> nil) and (APort1.Kind = fpkInput) then
  begin
    ASource := APort2;
    ATarget := APort1;
  end;
  Result := FData.CanLink(ASource, ATarget);
  if Result and Assigned(FOnCanLink) then
    FOnCanLink(Self, ASource, ATarget, Result);
end;

procedure TACLFlowDiagram.SetHot(const AHitTest: TACLFlowHitTest);
begin
  if not FHot.SameAs(AHitTest) then
  begin
    FHot := AHitTest;
    UpdateCursor;
    Invalidate;
    if ShowHint then
      Application.CancelHint;
  end;
end;

procedure TACLFlowDiagram.UpdateCursor;
begin
  if FSpaceDown or (FDragMode = dmPan) then
    Cursor := crSizeAll
  else
    case FHot.Kind of
      fhPort:
        if FReadOnly then
          Cursor := crDefault
        else
          Cursor := crCross;
      fhNodeMenu, fhNodeCollapse:
        Cursor := crHandPoint;
      fhFieldChip, fhFieldChipAdd:
        if FReadOnly or FHot.Field.ReadOnly then
          Cursor := crDefault
        else
          Cursor := crHandPoint;
      fhField:
        if not FReadOnly and FHot.Field.IsEditable and (FHot.Field.Kind <> ffkTags) then
          Cursor := crHandPoint
        else
          Cursor := crDefault;
    else
      Cursor := crDefault;
    end;
end;

procedure TACLFlowDiagram.CMMouseLeave(var Message: TMessage);
var
  LHit: TACLFlowHitTest;
begin
  inherited;
  if FDragMode = dmNone then
  begin
    LHit.Reset;
    SetHot(LHit);
  end;
end;

procedure TACLFlowDiagram.WMGetDlgCode(var Message: TWMGetDlgCode);
begin
  Message.Result := DLGC_WANTARROWS or DLGC_WANTCHARS;
end;

procedure TACLFlowDiagram.SliderDrag(AField: TACLFlowField; const AWorld: TPointF);
var
  LRect: TRect;
  LValue: Double;
begin
  LRect := OffsetRectOf(SliderRect(AField), AField.Node);
  if LRect.Width <= 0 then
    Exit;
  LValue := AField.MinValue + EnsureRange((AWorld.X - LRect.Left) / LRect.Width, 0, 1) *
    (AField.MaxValue - AField.MinValue);
  if AField.Step > 0 then
    LValue := AField.MinValue + Round((LValue - AField.MinValue) / AField.Step) * AField.Step;
  AField.AsFloat := EnsureRange(LValue, AField.MinValue, AField.MaxValue);
end;

procedure TACLFlowDiagram.FinishDrag(ACancel: Boolean);
var
  LLink: TACLFlowLink;
  LMode: TDragMode;
  LNode: TACLFlowNode;
  LPair: TPair<TACLFlowNode, TPoint>;
  LSource, LTarget: TACLFlowPort;
  LTags: TACLFlowStringArray;
  LText: string;
  I: Integer;
begin
  LMode := FDragMode;
  FDragMode := dmNone;
  case LMode of
    dmPending:
      if not ACancel then
        case FDragHit.Kind of
          fhNodeCollapse:
            begin
              PushUndo;
              FDragHit.Node.Collapsed := not FDragHit.Node.Collapsed;
              DoChanged;
            end;
          fhNodeMenu:
            begin
              ACancel := False;
              if Assigned(FOnContextMenu) then
                FOnContextMenu(Self, FDragHit, ClientToScreen(WorldToClient(TPointF.Create(
                  NodeButtonRect(FDragHit.Node, 1).Left, NodeButtonRect(FDragHit.Node, 1).Bottom))), ACancel);
            end;
        else
          if FDragToggle then
          begin
            FDragHit.Node.Selected := not FDragHit.Node.Selected;
            DoSelectionChanged;
          end
          else
          begin
            if SelectedCount > 1 then
              Select(FDragHit.Node);
            case FDragHit.Kind of
              fhField:
                EditField(FDragHit.Field);
              fhFieldChipAdd:
                if not FReadOnly and FDragHit.Field.IsEditable then
                  BeginEdit(ekTagAdd, FDragHit.Node, FDragHit.Field);
              fhFieldChip:
                if not FReadOnly and FDragHit.Field.IsEditable then
                begin
                  LTags := FDragHit.Field.Tags;
                  LText := '';
                  for I := 0 to High(LTags) do
                    if I <> FDragHit.ChipIndex then
                    begin
                      if LText <> '' then
                        LText := LText + ',';
                      LText := LText + LTags[I];
                    end;
                  FHot.Reset;
                  ChangeField(FDragHit.Field, LText);
                end;
            end;
          end;
        end;
    dmMoveNodes:
      begin
        if ACancel then
        begin
          FData.BeginUpdate;
          try
            for LPair in FDragStarts do
              if FData.Nodes.IndexOf(LPair.Key) >= 0 then
                LPair.Key.MoveTo(LPair.Value.X, LPair.Value.Y);
          finally
            FData.EndUpdate;
          end;
          if FUndo.Count > 0 then
            FUndo.Delete(FUndo.Count - 1);
        end
        else
          DoChanged;
        FDragStarts.Clear;
      end;
    dmLink:
      begin
        if not ACancel and (FLinkTarget <> nil) and CanLinkPorts(FLinkPort, FLinkTarget, LSource, LTarget) then
        begin
          PushUndo;
          LLink := FData.AddLink(LSource, LTarget);
          RevealLink(LLink);
          if Assigned(FOnLinkCreated) then
            FOnLinkCreated(Self, LLink);
          DoChanged;
        end;
        FLinkPort := nil;
        FLinkTarget := nil;
        Invalidate;
      end;
    dmRubber:
      begin
        if ACancel then
          for LNode in FData.Nodes do
            LNode.Selected := FRubberBase.Contains(LNode);
        FRubberBase.Clear;
        DoSelectionChanged;
      end;
    dmSlider:
      begin
        if Assigned(FOnFieldChanged) then
          FOnFieldChanged(Self, FDragHit.Field);
        DoChanged;
      end;
    dmPan:
      begin
        if FPanFromBackground and not ACancel and (FOrigin = FDragOrigin) then
          ClearSelection;
        UpdateCursor;
      end;
  end;
  FPanFromBackground := False;
  FDragToggle := False;
end;

procedure TACLFlowDiagram.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  LHit: TACLFlowHitTest;
  LNode: TACLFlowNode;
  LOffset: TPointF;
  LScale: Single;
  LWorld: TPointF;
begin
  inherited;
  if IsEditing then
    EndEdit(True);
  if FDragMode <> dmNone then
    FinishDrag(True);
  FDragAnchor := Point(X, Y);
  FDragMoved := False;
  FDragToggle := False;
  FPanFromBackground := False;
  LHit := HitTest(FDragAnchor);
  LWorld := ClientToWorld(FDragAnchor);

  if (Button = mbMiddle) or (Button = mbLeft) and FSpaceDown then
  begin
    FDragMode := dmPan;
    FDragOrigin := FOrigin;
    UpdateCursor;
    Exit;
  end;
  if Button <> mbLeft then
    Exit;
  FDragHit := LHit;

  if ssDouble in Shift then
  begin
    case LHit.Kind of
      fhNodeTitle:
        if FReadOnly then
        begin
          if Assigned(FOnNodeDblClick) then
            FOnNodeDblClick(Self, LHit.Node);
        end
        else
          EditTitle(LHit.Node);
      fhNode, fhField:
        if Assigned(FOnNodeDblClick) then
          FOnNodeDblClick(Self, LHit.Node);
    end;
    Exit;
  end;

  case LHit.Kind of
    fhMinimap:
      begin
        FDragMode := dmMinimap;
        MinimapWorld(LScale, LOffset);
        SetOrigin(TPointF.Create(
          (X - LOffset.X) / LScale - ViewWorldRect.Width / 2,
          (Y - LOffset.Y) / LScale - ViewWorldRect.Height / 2));
      end;
    fhPort:
      if not FReadOnly then
      begin
        FDragMode := dmLink;
        FLinkPort := LHit.Port;
        FLinkPos := LWorld;
        FLinkTarget := nil;
      end;
    fhLink:
      SelectLink(LHit.Link);
    fhNone:
      if (FBackgroundDrag = fbdPan) xor (ssShift in Shift) then
      begin
        // A plain click still clears the selection: see FinishDrag.
        FPanFromBackground := not (ssCtrl in Shift);
        FDragMode := dmPan;
        FDragOrigin := FOrigin;
        UpdateCursor;
      end
      else
      begin
        FDragMode := dmRubber;
        FRubber := TRectF.Create(LWorld, LWorld);
        FRubberBase.Clear;
        if ssCtrl in Shift then
        begin
          for LNode in FData.Nodes do
            if LNode.Selected then
              FRubberBase.Add(LNode);
        end
        else
          ClearSelection;
      end;
  else
    // A card or one of its parts.
    if (LHit.Kind = fhField) and (LHit.Field.Kind = ffkNumber) and LHit.Field.Slider and
      not FReadOnly and LHit.Field.IsEditable and
      OffsetRectOf(SliderRect(LHit.Field), LHit.Node).Contains(Point(Floor(LWorld.X), Floor(LWorld.Y))) then
    begin
      PushUndo;
      FDragMode := dmSlider;
      SliderDrag(LHit.Field, LWorld);
      Exit;
    end;
    if ssCtrl in Shift then
      FDragToggle := True
    else if not LHit.Node.Selected then
      Select(LHit.Node);
    FDragMode := dmPending;
  end;
end;

procedure TACLFlowDiagram.MouseMove(Shift: TShiftState; X, Y: Integer);
var
  LAnchor: TACLFlowNode;
  LDelta: TPoint;
  LHit: TACLFlowHitTest;
  LNode: TACLFlowNode;
  LOffset: TPointF;
  LPair: TPair<TACLFlowNode, TPoint>;
  LPoint: TPoint;
  LRect: TRectF;
  LScale: Single;
  LSource, LTarget: TACLFlowPort;
  LStart: TPoint;
  LWorld: TPointF;
begin
  inherited;
  LPoint := Point(X, Y);
  LWorld := ClientToWorld(LPoint);
  LScale := GetScale;
  case FDragMode of
    dmNone:
      SetHot(HitTest(LPoint));

    dmPending:
      if (Abs(X - FDragAnchor.X) > 3) or (Abs(Y - FDragAnchor.Y) > 3) then
      begin
        if FReadOnly or (FDragHit.Node = nil) or (FDragHit.Kind in [fhNodeMenu, fhNodeCollapse]) then
          Exit;
        if not FDragHit.Node.Selected then
          Select(FDragHit.Node, FDragToggle);
        FDragToggle := False;
        PushUndo;
        FDragStarts.Clear;
        for LNode in FData.Nodes do
          if LNode.Selected then
            FDragStarts.Add(LNode, Point(LNode.Left, LNode.Top));
        FDragMode := dmMoveNodes;
        FHot.Reset;
      end;

    dmMoveNodes:
      begin
        LAnchor := FDragHit.Node;
        if not FDragStarts.TryGetValue(LAnchor, LStart) then
          Exit;
        // The grabbed card snaps; the others keep their distance to it.
        LDelta.X := Snap(LStart.X + Round((X - FDragAnchor.X) / LScale)) - LStart.X;
        LDelta.Y := Snap(LStart.Y + Round((Y - FDragAnchor.Y) / LScale)) - LStart.Y;
        FData.BeginUpdate;
        try
          for LPair in FDragStarts do
            LPair.Key.MoveTo(LPair.Value.X + LDelta.X, LPair.Value.Y + LDelta.Y);
        finally
          FData.EndUpdate;
        end;
      end;

    dmLink:
      begin
        FLinkPos := LWorld;
        LHit := HitTest(LPoint);
        if (LHit.Kind = fhPort) and (LHit.Port <> FLinkPort) then
          FLinkTarget := LHit.Port
        else
          FLinkTarget := nil;
        FLinkTargetValid := (FLinkTarget <> nil) and CanLinkPorts(FLinkPort, FLinkTarget, LSource, LTarget);
        Invalidate;
      end;

    dmRubber:
      begin
        FRubber.BottomRight := LWorld;
        LRect := FRubber;
        LRect.NormalizeRect;
        for LNode in FData.Nodes do
          LNode.Selected := FRubberBase.Contains(LNode) or LRect.IntersectsWith(RectFOf(LNode.Bounds));
        Invalidate;
      end;

    dmPan:
      SetOrigin(TPointF.Create(FDragOrigin.X - (X - FDragAnchor.X) / LScale,
        FDragOrigin.Y - (Y - FDragAnchor.Y) / LScale));

    dmSlider:
      SliderDrag(FDragHit.Field, LWorld);

    dmMinimap:
      begin
        MinimapWorld(LScale, LOffset);
        SetOrigin(TPointF.Create(
          (X - LOffset.X) / LScale - ViewWorldRect.Width / 2,
          (Y - LOffset.Y) / LScale - ViewWorldRect.Height / 2));
      end;
  end;
end;

procedure TACLFlowDiagram.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  if FDragMode <> dmNone then
    FinishDrag(False);
  if not (csDestroying in ComponentState) and HandleAllocated then
    SetHot(HitTest(Point(X, Y)));
end;

function TACLFlowDiagram.MouseWheel(Direction: TACLMouseWheelDirection;
  Shift: TShiftState; const MousePos: TPoint): Boolean;
var
  LAnchor: TPoint;
  LStep: Single;
begin
  Result := True;
  LStep := 64 / FZoom;
  if Direction = mwdUp then
    LStep := -LStep;
  if ssCtrl in Shift then
  begin
  {$IFDEF LCLGtk4}
    LAnchor := MousePos;
  {$ELSE}
    LAnchor := ScreenToClient(MousePos);
  {$ENDIF}
    if Direction = mwdUp then
      SetZoom(FZoom * 1.15, LAnchor)
    else
      SetZoom(FZoom / 1.15, LAnchor);
  end
  else if ssShift in Shift then
    ScrollBy(LStep, 0)
  else
    ScrollBy(0, LStep);
end;

procedure TACLFlowDiagram.KeyDown(var Key: Word; Shift: TShiftState);
var
  LDelta: TPoint;
  LNode: TACLFlowNode;
  LStep: Integer;
begin
  inherited;
  if IsEditing then
    Exit;
  case Key of
    VK_SPACE:
      begin
        FSpaceDown := True;
        UpdateCursor;
      end;
    VK_ESCAPE:
      if FDragMode <> dmNone then
        FinishDrag(True)
      else
        ClearSelection;
    VK_DELETE:
      DeleteSelection;
    VK_F2:
      EditTitle(SelectedNode);
    VK_LEFT, VK_RIGHT, VK_UP, VK_DOWN:
      begin
        if ssCtrl in Shift then
          LStep := 1
        else
          LStep := Max(FGridSize, 1);
        LDelta := Point(0, 0);
        case Key of
          VK_LEFT: LDelta.X := -LStep;
          VK_RIGHT: LDelta.X := LStep;
          VK_UP: LDelta.Y := -LStep;
        else
          LDelta.Y := LStep;
        end;
        if (SelectedCount > 0) and not FReadOnly then
        begin
          PushUndo;
          FData.BeginUpdate;
          try
            for LNode in FData.Nodes do
              if LNode.Selected then
                LNode.MoveTo(LNode.Left + LDelta.X, LNode.Top + LDelta.Y);
          finally
            FData.EndUpdate;
          end;
          DoChanged;
        end
        else
          ScrollBy(LDelta.X * 2, LDelta.Y * 2);
      end;
    VK_ADD, VK_OEM_PLUS:
      if ssCtrl in Shift then
        SetZoomProp(FZoom * 1.15);
    VK_SUBTRACT, VK_OEM_MINUS:
      if ssCtrl in Shift then
        SetZoomProp(FZoom / 1.15);
    Ord('0'):
      if ssCtrl in Shift then
        ZoomToFit;
    Ord('A'):
      if ssCtrl in Shift then
        SelectAll;
    Ord('C'):
      if ssCtrl in Shift then
        CopyToClipboard;
    Ord('X'):
      if ssCtrl in Shift then
        CutToClipboard;
    Ord('V'):
      if ssCtrl in Shift then
        PasteFromClipboard;
    Ord('Z'):
      if ssCtrl in Shift then
      begin
        if ssShift in Shift then
          Redo
        else
          Undo;
      end;
    Ord('Y'):
      if ssCtrl in Shift then
        Redo;
  else
    Exit;
  end;
  if Key <> VK_SPACE then
    Key := 0;
end;

procedure TACLFlowDiagram.KeyUp(var Key: Word; Shift: TShiftState);
begin
  inherited;
  if Key = VK_SPACE then
  begin
    FSpaceDown := False;
    UpdateCursor;
  end;
end;

function TACLFlowDiagram.FindFreeSpot(const AOrigin: TPoint; AWidth, AHeight: Integer; AIgnore: TACLFlowNode): TPoint;
const
  Margin = 12;
var
  LFree: Boolean;
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
  LRect: TRect;
  LView: TRectF;
  LLinks: Boolean;
  LRing, LRings, LStep, DX, DY: Integer;
begin
  // Rings around the wanted place, nearest first. The steps are whole grid cells,
  // so a place that was on the grid stays on it.
  LStep := Max(FGridSize, 1);
  LStep := LStep * Max(1, Round(32 / LStep));
  // First a place in sight that is clear of the cards and of the links; where the view has none,
  // a place clear of the cards alone, wherever it is.
  LView := ViewWorldRect;
  for LLinks := (FData.Links.Count > 0) downto False do
  begin
    LRings := 60;
    if LLinks then
      LRings := Min(LRings, Ceil(Max(LView.Width, LView.Height) / LStep));
    for LRing := 0 to LRings do
      for DY := -LRing to LRing do
        for DX := -LRing to LRing do
          if Max(Abs(DX), Abs(DY)) = LRing then
          begin
            Result := Point(AOrigin.X + DX * LStep, AOrigin.Y + DY * LStep);
            if LLinks and ((Result.X < LView.Left) or (Result.Y < LView.Top) or
              (Result.X + AWidth > LView.Right) or (Result.Y + AHeight > LView.Bottom))
            then
              Continue;
            LRect := Rect(Result.X - Margin, Result.Y - Margin, Result.X + AWidth + Margin, Result.Y + AHeight + Margin);
            LFree := True;
            for LNode in FData.Nodes do
              if (LNode <> AIgnore) and LNode.Bounds.IntersectsWith(LRect) then
              begin
                LFree := False;
                Break;
              end;
            if LFree and LLinks then
              for LLink in FData.Links do
                if LLink.IntersectsRect(TRectF.Create(LRect)) then
                begin
                  LFree := False;
                  Break;
                end;
            if LFree then
              Exit;
          end;
  end;
  Result := AOrigin;
end;

function TACLFlowDiagram.DropOrigin(const AClientPos: TPoint; AWidth: Integer): TPoint;
var
  LWorld: TPointF;
begin
  // The pointer holds the card by the middle of its header.
  LWorld := ClientToWorld(AClientPos);
  Result := Point(Snap(Round(LWorld.X) - AWidth div 2), Snap(Round(LWorld.Y) - acFlowHeaderHeight div 2));
end;

function TACLFlowDiagram.DoInsertNode(AKind: TACLFlowNodeKind; const ATitle: string;
  AClientPos: PPoint; AInit: TACLFlowNodeEvent): TACLFlowNode;
var
  LCenter: TPointF;
  LSpot: TPoint;
begin
  Result := nil;
  if FReadOnly then
    Exit;
  if IsEditing then
    EndEdit(True);
  HideDropGhost;
  PushUndo;
  // The links as they run now: a card put at the centre keeps clear of them.
  FData.Validate;
  FData.BeginUpdate;
  try
    Result := FData.AddNode(AKind, ATitle);
    try
      if Assigned(AInit) then
        AInit(Self, Result);
    except
      // Half a card is no card: the flow and the undo list are as they were.
      FData.DeleteNode(Result);
      if FUndo.Count > 0 then
        FUndo.Delete(FUndo.Count - 1);
      raise;
    end;
    if AClientPos <> nil then
      LSpot := DropOrigin(AClientPos^, Result.Width)
    else
    begin
      LCenter := ViewWorldRect.CenterPoint;
      LSpot := Point(Snap(Round(LCenter.X) - Result.Width div 2), Snap(Round(LCenter.Y) - Result.Height div 2));
      LSpot := FindFreeSpot(LSpot, Result.Width, Result.Height, Result);
    end;
    Result.MoveTo(LSpot.X, LSpot.Y);
  finally
    FData.EndUpdate;
  end;
  Select(Result);
  if AClientPos = nil then
    MakeVisible(Result);
  DoChanged;
end;

function TACLFlowDiagram.InsertNode(AKind: TACLFlowNodeKind; const ATitle: string;
  const AClientPos: TPoint; AInit: TACLFlowNodeEvent): TACLFlowNode;
begin
  Result := DoInsertNode(AKind, ATitle, @AClientPos, AInit);
end;

function TACLFlowDiagram.InsertNodeAtCenter(AKind: TACLFlowNodeKind; const ATitle: string;
  AInit: TACLFlowNodeEvent): TACLFlowNode;
begin
  Result := DoInsertNode(AKind, ATitle, nil, AInit);
end;

function TACLFlowDiagram.ShowDropGhost(const AClientPos: TPoint; AKind: TACLFlowNodeKind;
  const ATitle: string; AWidth, AHeight: Integer): Boolean;
var
  LOrigin: TPoint;
  LRect: TRect;
begin
  Result := not FReadOnly and HandleAllocated and ViewRect.Contains(AClientPos);
  if not Result then
  begin
    HideDropGhost;
    Exit;
  end;
  AWidth := Max(AWidth, acFlowNodeMinWidth);
  LOrigin := DropOrigin(AClientPos, AWidth);
  LRect := Rect(LOrigin.X, LOrigin.Y, LOrigin.X + AWidth, LOrigin.Y + Max(AHeight, acFlowHeaderHeight));
  if not FGhostVisible or (LRect <> FGhostRect) or (AKind <> FGhostKind) or (ATitle <> FGhostTitle) then
  begin
    FGhostVisible := True;
    FGhostRect := LRect;
    FGhostKind := AKind;
    FGhostTitle := ATitle;
    Invalidate;
  end;
end;

procedure TACLFlowDiagram.HideDropGhost;
begin
  if FGhostVisible then
  begin
    FGhostVisible := False;
    Invalidate;
  end;
end;

procedure TACLFlowDiagram.DrawDropGhost;
var
  LAccent: TAlphaColor;
  LHeader, LRect: TRectF;
  LPath: TACL2DRenderPath;
  LRadius: Single;
begin
  LRect := RectFOf(FGhostRect);
  LAccent := KindColor(FGhostKind);
  FillRound(LRect, CardRadius, WithAlpha(FColors[fciCard], 180));
  LHeader := LRect;
  LHeader.Bottom := Min(LRect.Bottom, LRect.Top + acFlowHeaderHeight);
  LRadius := IfThen(LHeader.Bottom >= LRect.Bottom, CardRadius, 0);
  LPath := RoundPath(LHeader, CardRadius, CardRadius, LRadius, LRadius);
  try
    FRender.FillPath(LPath, WithAlpha(LAccent, 70));
  finally
    LPath.Free;
  end;
  LHeader := TRectF.Create(LRect.Left + 10, LRect.Top + 8, LRect.Left + 30, LRect.Top + 28);
  FillRound(LHeader, 5, LAccent);
  LHeader.Inflate(-4, -4);
  if acFlowContrast(FColors[fciCard], LAccent) >= 2.2 then
    acFlowDrawKindGlyph(FRender, FGhostKind, LHeader, FColors[fciCard])
  else
    acFlowDrawKindGlyph(FRender, FGhostKind, LHeader, FColors[fciText]);
  DrawText(FGhostTitle, Rect(FGhostRect.Left + 38, FGhostRect.Top + 8, FGhostRect.Right - 10, FGhostRect.Top + 28),
    FColors[fciText], fiBold);
  LPath := RoundPath(LRect, CardRadius, CardRadius, CardRadius, CardRadius);
  try
    FRender.DrawPath(LPath, LAccent, Max(1.5, 1.5 / GetScale), ssDash);
  finally
    LPath.Free;
  end;
end;

function TACLFlowDiagram.ContextMenuAt(const P: TPoint): Boolean;
var
  LHit: TACLFlowHitTest;
  LPos: TPoint;
begin
  LPos := P;
  if (LPos.X < 0) and (SelectedNode <> nil) then
    LPos := WorldToClient(TPointF.Create(SelectedNode.Left + 20, SelectedNode.Top + 20));
  LHit := HitTest(LPos);
  if (LHit.Node <> nil) and not LHit.Node.Selected then
    Select(LHit.Node)
  else if LHit.Link <> nil then
    SelectLink(LHit.Link);
  Result := False;
  if Assigned(FOnContextMenu) then
    FOnContextMenu(Self, LHit, ClientToScreen(LPos), Result);
end;

procedure TACLFlowDiagram.DoContextPopup(MousePos: TPoint; var Handled: Boolean);
begin
  Handled := ContextMenuAt(MousePos);
  if not Handled then
    inherited;
end;

function TACLFlowDiagram.GetHintText(const P: TPoint): string;
var
  LHit: TACLFlowHitTest;
begin
  Result := '';
  LHit := HitTest(P);
  if LHit.Kind = fhPort then
  begin
    Result := LHit.Port.Caption;
    if Result = '' then
      Result := LHit.Port.Id;
    if LHit.Port.DataType <> '' then
      Result := Result + ' (' + LHit.Port.DataType + ')';
  end
  else if LHit.Node <> nil then
  begin
    Result := LHit.Node.Hint;
    if Assigned(FOnGetNodeHint) then
      FOnGetNodeHint(Self, LHit.Node, Result);
  end
  else if LHit.Link <> nil then
    Result := LHit.Link.Caption;
end;

function TACLFlowDiagram.HintAt(const P: TPoint): string;
begin
  Result := Hint;
  DoGetHint(P, Result);
end;

procedure TACLFlowDiagram.DoGetHint(const P: TPoint; var AHint: string);
var
  LHit: TACLFlowHitTest;
begin
  LHit := HitTest(P);
  // Over the empty canvas the hint of the control itself stays.
  if (LHit.Node <> nil) or (LHit.Link <> nil) then
    AHint := GetHintText(P);
  inherited;
end;

{$ENDREGION}

{$REGION ' Properties '}

function TACLFlowDiagram.GetDefaultLinkStyle: TACLFlowLinkStyle;
begin
  Result := FData.DefaultLinkStyle;
end;

procedure TACLFlowDiagram.SetAnimationMode(AValue: TACLFlowAnimationMode);
begin
  if FAnimationMode <> AValue then
  begin
    FAnimationMode := AValue;
    UpdateTimer;
    Invalidate;
  end;
end;

procedure TACLFlowDiagram.SetBorders(AValue: TACLBorders);
begin
  if FBorders <> AValue then
  begin
    FBorders := AValue;
    UpdateScrollBars;
    Invalidate;
  end;
end;

procedure TACLFlowDiagram.SetCompactZoom(AValue: Single);
begin
  FCompactZoom := EnsureRange(AValue, 0, MaxZoom);
  Invalidate;
end;

procedure TACLFlowDiagram.SetGridSize(AValue: Integer);
begin
  FGridSize := EnsureRange(AValue, 1, 200);
  Invalidate;
end;

procedure TACLFlowDiagram.SetLinkAnimations(AValue: Boolean);
begin
  if FLinkAnimations <> AValue then
  begin
    FLinkAnimations := AValue;
    UpdateTimer;
    Invalidate;
  end;
end;

procedure TACLFlowDiagram.SetReadOnly(AValue: Boolean);
begin
  if FReadOnly <> AValue then
  begin
    if AValue then
    begin
      EndEdit(True);
      if FDragMode <> dmNone then
        FinishDrag(True);
    end;
    FReadOnly := AValue;
    UpdateCursor;
    Invalidate;
  end;
end;

procedure TACLFlowDiagram.SetRenderMode(AValue: TACLFlowRenderMode);
begin
  if FRenderMode <> AValue then
  begin
    FRenderMode := AValue;
    FD2DFailed := False;
    FScaledFontsScale := 0;
    FFitCache.Clear;
    Invalidate;
  end;
end;

function TACLFlowDiagram.ActiveRenderMode: TACLFlowRenderMode;
begin
  CreateRender;
  if (FRenderMode <> frmGdip) and (FD2DRender <> nil) then
    Result := frmDirect2D
  else
    Result := frmGdip;
end;

procedure TACLFlowDiagram.SetFadeDuration(AValue: Integer);
begin
  FFadeDuration := Max(AValue, 1);
end;

procedure TACLFlowDiagram.SetRevealDuration(AValue: Integer);
begin
  FRevealDuration := Max(AValue, 1);
end;

procedure TACLFlowDiagram.SetShowGrid(AValue: Boolean);
begin
  if FShowGrid <> AValue then
  begin
    FShowGrid := AValue;
    Invalidate;
  end;
end;

procedure TACLFlowDiagram.SetShowMinimap(AValue: Boolean);
begin
  if FShowMinimap <> AValue then
  begin
    FShowMinimap := AValue;
    Invalidate;
  end;
end;

procedure TACLFlowDiagram.SetStyle(AValue: TACLStyleFlowDiagram);
begin
  FStyle.Assign(AValue);
end;

procedure TACLFlowDiagram.SetStyleScrollBox(AValue: TACLStyleScrollBox);
begin
  FStyleScrollBox.Assign(AValue);
end;

{$ENDREGION}

{$REGION ' Drawing '}

procedure TACLFlowDiagram.CreateRender;
begin
  // frmDefault and frmDirect2D both ask for Direct2D; where it is missing, GDI+ paints.
  // Direct2D draws into the device context of WM_PAINT, as GDI+ does, and not into a swap chain
  // of the window: a swap chain hides the child windows (the scroll bars, the in-place editor)
  // and the window cannot go back to GDI painting afterwards.
{$IFNDEF FPC}
  if (FD2DRender = nil) and not FD2DFailed and (FRenderMode <> frmGdip) and
    not (csDesigning in ComponentState) then
  begin
    try
      if TACLDirect2D.Initialize then
        FD2DRender := TACLDirect2DGdiCompatibleRender.Create(HandlerRenderRecreate);
    except
      FD2DRender := nil;
    end;
    // Not asked again at each paint; a new window handle or a new RenderMode asks again.
    FD2DFailed := FD2DRender = nil;
  end;
  if FGdipRender = nil then
    FGdipRender := TACLGdiplusRender.Create;
{$ELSE}
  if FGdipRender = nil then
    FGdipRender := TACLCairoRender.Create;
{$ENDIF}
end;

procedure TACLFlowDiagram.HandlerRenderRecreate(Sender: TObject);
begin
  // Also called by the Direct2D render at the end of a paint, when its device was lost.
  FreeAndNil(FD2DRender);
  FD2DFailed := False;
  FScaledFontsScale := 0;
  FFitCache.Clear;
  if HandleAllocated then
    Invalidate;
end;

procedure TACLFlowDiagram.Paint;
var
  LDone: Boolean;
  LRender: TACL2DRender;
  LStart, LStop: Int64;
begin
  // The time of a paint runs to the end of EndPaint: there Direct2D sends its work to the device.
  QueryPerformanceCounter(LStart);
  CreateRender;
  LRender := FGdipRender;
  if (FRenderMode <> frmGdip) and (FD2DRender <> nil) then
    LRender := FD2DRender;
  LDone := False;
  if LRender = FD2DRender then
  try
    LRender.BeginPaint(Canvas.Handle, ClientRect, Canvas.ClipRect);
    try
      DoPaint(LRender, Canvas.ClipRect);
    finally
      LRender.EndPaint;
    end;
    LDone := True;
  except
    // Direct2D gave up (driver, remote session): GDI+ takes over for good.
    FreeAndNil(FD2DRender);
    FD2DFailed := True;
    FFitCache.Clear;
  end;
  if not LDone then
  begin
    FGdipRender.BeginPaint(Canvas.Handle, ClientRect, Canvas.ClipRect);
    try
      DoPaint(FGdipRender, Canvas.ClipRect);
    finally
      FGdipRender.EndPaint;
    end;
  end;
  QueryPerformanceCounter(LStop);
  Inc(FStatFrames);
  Inc(FPaintTicks, LStop - LStart);
end;

procedure TACLFlowDiagram.DoPaint(ARender: TACL2DRender; const AClip: TRect);
var
  LClip: TRect;
  LClipData: TACL2DRenderRawData;
  LLink: TACLFlowLink;
  LNode: TACLFlowNode;
  LRect: TRectF;
  LScale: Single;
  LState: TACL2DRenderRawData;
  LView: TRect;
  LWorldClip: TRectF;
  LXForm: TXForm;
  I: Integer;
begin
  FRender := ARender;
  try
    FData.Validate;
    ARender.SetGeometrySmoothing(TACLBoolean.True);
    // The Direct2D render of ACL starts each paint with the smoothing off, and SetGeometrySmoothing
    // does nothing there: curves and thin links came out as stairs. It has a switch of its own.
  {$IFNDEF FPC}
    if ARender is TACLDirect2DAbstractRender then
      TACLDirect2DAbstractRender(ARender).SetGeometryAntialiasing(True);
  {$ENDIF}
    ARender.FillRectangle(ClientRect, FColors[fciCanvas]);
    LView := ViewRect;
    if ARender.Clip(LView, LClipData) then
    try
      LScale := GetScale;
      LClip := AClip;
      LClip.Intersect(LView);
      LWorldClip.TopLeft := ClientToWorld(LClip.TopLeft);
      LWorldClip.BottomRight := ClientToWorld(LClip.BottomRight);
      LWorldClip.Inflate(2, 2);

      ARender.SaveWorldTransform(LState);
      try
        LXForm.eM11 := LScale;
        LXForm.eM12 := 0;
        LXForm.eM21 := 0;
        LXForm.eM22 := LScale;
        LXForm.eDx := -FOrigin.X * LScale;
        LXForm.eDy := -FOrigin.Y * LScale;
        ARender.ModifyWorldTransform(LXForm);

        if FShowGrid then
          DrawGrid(LWorldClip);
        for I := 0 to FDying.Count - 1 do
          DrawDying(FDying[I]);
        for LLink in FData.Links do
        begin
          LRect := LLink.Bounds;
          LRect.Inflate(24, 24);
          if LRect.IntersectsWith(LWorldClip) then
            DrawLink(LLink);
        end;
        for LNode in FData.Nodes do
        begin
          LRect := RectFOf(LNode.Bounds);
          LRect.Inflate(14, 14);
          if LRect.IntersectsWith(LWorldClip) then
            DrawNode(LNode);
        end;
        for LLink in FData.Links do
          if LLink.Caption <> '' then
            DrawLinkCaption(LLink);
        if FGhostVisible then
          DrawDropGhost;
        if FDragMode = dmLink then
          DrawDragLink;
        if FDragMode = dmRubber then
        begin
          LRect := FRubber;
          LRect.NormalizeRect;
          ARender.FillRectangle(LRect.Left, LRect.Top, LRect.Right, LRect.Bottom, WithAlpha(FColors[fciAccent], 36));
          ARender.DrawRectangle(LRect.Left, LRect.Top, LRect.Right, LRect.Bottom, FColors[fciAccent], 1 / LScale);
        end;
      finally
        ARender.RestoreWorldTransform(LState);
      end;
      if MinimapVisible then
        DrawMinimap;
    finally
      ARender.ClipRestore(LClipData);
    end;
    if FBorders <> [] then
    begin
      // Four filled strips: a stroked rectangle lies half outside the window, and each render
      // rounds that half its own way.
      ARender.FillRectangle(Rect(0, 0, ClientWidth, 1), FColors[fciBorder]);
      ARender.FillRectangle(Rect(0, ClientHeight - 1, ClientWidth, ClientHeight), FColors[fciBorder]);
      ARender.FillRectangle(Rect(0, 1, 1, ClientHeight - 1), FColors[fciBorder]);
      ARender.FillRectangle(Rect(ClientWidth - 1, 1, ClientWidth, ClientHeight - 1), FColors[fciBorder]);
    end;
  finally
    FRender := nil;
  end;
end;

function TACLFlowDiagram.Fit(const AText: string; AFont: TFontId; AWidth: Integer): string;
var
  LHigh, LLow, LMid: Integer;
  LKey: string;
begin
  if (AText = '') or (AWidth < 6) then
    Exit('');
  if FRender = nil then
    Exit(AText);
  // The width of a text depends on the scale (see TextWidth): the scale is part of the key.
  LKey := Char(Ord('0') + Ord(AFont)) + IntToStr(AWidth) + '@' + IntToStr(Round(GetScale * 1000)) + #1 + AText;
  if FFitCache.TryGetValue(LKey, Result) then
    Exit;
  if TextWidth(AText, AFont) <= AWidth then
    Result := AText
  else
  begin
    LLow := 0;
    LHigh := Length(AText) - 1;
    while LLow < LHigh do
    begin
      LMid := (LLow + LHigh + 1) div 2;
      if TextWidth(TrimRight(Copy(AText, 1, LMid)) + #$2026, AFont) <= AWidth then
        LLow := LMid
      else
        LHigh := LMid - 1;
    end;
    if LLow = 0 then
      Result := ''
    else
      Result := TrimRight(Copy(AText, 1, LLow)) + #$2026;
  end;
  if FFitCache.Count > 4000 then
    FFitCache.Clear;
  FFitCache.Add(LKey, Result);
end;

function TACLFlowDiagram.TextWidth(const AText: string; AFont: TFontId): Single;
var
  LFont: TFontId;
  LHeight: Integer;
  LScale: Single;
begin
  // The text is drawn through the world transform, at the size of the screen. There the glyphs
  // are not in proportion to their size at 96 dpi (hinting): a text that fits by the plain measure
  // may be cut by the clip rectangle. So it is measured at both sizes and the wider one counts.
  Result := FRender.MeasureText(AText, FFonts[AFont]).cx;
  LScale := GetScale;
  if Abs(LScale - 1) > 0.01 then
  begin
    if FScaledFontsScale <> LScale then
    begin
      for LFont := Low(TFontId) to High(TFontId) do
      begin
        FScaledFonts[LFont].Assign(FFonts[LFont]);
        LHeight := Round(FFonts[LFont].Height * LScale);
        if LHeight = 0 then
          LHeight := -1;
        FScaledFonts[LFont].Height := LHeight;
      end;
      FScaledFontsScale := LScale;
    end;
    Result := Max(Result, FRender.MeasureText(AText, FScaledFonts[AFont]).cx / LScale);
  end;
  // The rasterizer may still give a glyph one pixel more than the measure says.
  Result := Result + 1 / LScale;
end;

function TACLFlowDiagram.WrapText(AField: TACLFlowField; AWidth: Integer): TACLFlowStringArray;
var
  LCount: Integer;
  LKey: string;
  LLine, LRest, LText, LWord: string;
  LPos: Integer;

  procedure Flush;
  begin
    SetLength(Result, LCount + 1);
    Result[LCount] := LLine;
    Inc(LCount);
    LLine := '';
  end;

begin
  LKey := IntToStr(AWidth) + '|' + IntToStr(AField.MaxLines) + '|' + IntToStr(Round(GetScale * 1000));
  if (AField.ViewCacheKey = LKey) or (FRender = nil) then
    Exit(AField.ViewCache);
  SetLength(Result, 0);
  LCount := 0;
  LLine := '';
  LText := StringReplace(StringReplace(AField.Value, #13#10, #10, [rfReplaceAll]), #13, #10, [rfReplaceAll]);
  LPos := 1;
  while LPos <= Length(LText) do
  begin
    if LCount = AField.MaxLines - 1 then
    begin
      // The last line takes what is left and is cut with an ellipsis.
      LRest := StringReplace(Copy(LText, LPos, MaxInt), #10, ' ', [rfReplaceAll]);
      if LLine <> '' then
        LRest := LLine + ' ' + LRest;
      LLine := Fit(Trim(LRest), fiText, AWidth);
      Flush;
      Break;
    end;
    if LText[LPos] = #10 then
    begin
      Flush;
      Inc(LPos);
      Continue;
    end;
    LWord := '';
    while (LPos <= Length(LText)) and (LText[LPos] <> ' ') and (LText[LPos] <> #10) do
    begin
      LWord := LWord + LText[LPos];
      Inc(LPos);
    end;
    while (LPos <= Length(LText)) and (LText[LPos] = ' ') do
      Inc(LPos);
    if LLine = '' then
      LLine := LWord
    else if TextWidth(LLine + ' ' + LWord, fiText) <= AWidth then
      LLine := LLine + ' ' + LWord
    else
    begin
      Flush;
      if LCount = AField.MaxLines - 1 then
      begin
        LRest := StringReplace(LWord + ' ' + Copy(LText, LPos, MaxInt), #10, ' ', [rfReplaceAll]);
        LLine := Fit(Trim(LRest), fiText, AWidth);
        Flush;
        LPos := MaxInt - 1;
        Break;
      end;
      LLine := LWord;
    end;
  end;
  if (LLine <> '') and (LCount < AField.MaxLines) then
  begin
    LLine := Fit(LLine, fiText, AWidth);
    Flush;
  end;
  AField.ViewCache := Result;
  AField.ViewCacheKey := LKey;
end;

function TACLFlowDiagram.RoundPath(const R: TRectF;
  ATopLeft, ATopRight, ABottomRight, ABottomLeft: Single): TACL2DRenderPath;
begin
  Result := FRender.CreatePath;
  Result.FigureStart;
  Result.AddLine(R.Left + ATopLeft, R.Top, R.Right - ATopRight, R.Top);
  if ATopRight > 0 then
    Result.AddArc(R.Right - ATopRight, R.Top + ATopRight, ATopRight, ATopRight, 270, 90);
  Result.AddLine(R.Right, R.Top + ATopRight, R.Right, R.Bottom - ABottomRight);
  if ABottomRight > 0 then
    Result.AddArc(R.Right - ABottomRight, R.Bottom - ABottomRight, ABottomRight, ABottomRight, 0, 90);
  Result.AddLine(R.Right - ABottomRight, R.Bottom, R.Left + ABottomLeft, R.Bottom);
  if ABottomLeft > 0 then
    Result.AddArc(R.Left + ABottomLeft, R.Bottom - ABottomLeft, ABottomLeft, ABottomLeft, 90, 90);
  Result.AddLine(R.Left, R.Bottom - ABottomLeft, R.Left, R.Top + ATopLeft);
  if ATopLeft > 0 then
    Result.AddArc(R.Left + ATopLeft, R.Top + ATopLeft, ATopLeft, ATopLeft, 180, 90);
  Result.FigureClose;
end;

procedure TACLFlowDiagram.FillRound(const R: TRectF; ARadius: Single; AColor: TAlphaColor);
var
  LPath: TACL2DRenderPath;
begin
  ARadius := Min(ARadius, Min(R.Width, R.Height) / 2);
  LPath := RoundPath(R, ARadius, ARadius, ARadius, ARadius);
  try
    FRender.FillPath(LPath, AColor);
  finally
    LPath.Free;
  end;
end;

procedure TACLFlowDiagram.StrokeRound(const R: TRectF; ARadius: Single; AColor: TAlphaColor; AWidth: Single);
var
  LPath: TACL2DRenderPath;
begin
  ARadius := Min(ARadius, Min(R.Width, R.Height) / 2);
  LPath := RoundPath(R, ARadius, ARadius, ARadius, ARadius);
  try
    FRender.DrawPath(LPath, AColor, Max(AWidth, 1 / GetScale));
  finally
    LPath.Free;
  end;
end;

procedure TACLFlowDiagram.FillRoundGradient(const R: TRectF; ARadius: Single;
  AColor1, AColor2: TAlphaColor; ARoundBottom: Boolean);
var
  LBottom: Single;
  LPath: TACL2DRenderPath;
  LRect: TRectF;
begin
  // The render fills only plain rectangles with a gradient: two rounded caps in the end colours,
  // and the gradient between them.
  LBottom := IfThen(ARoundBottom, ARadius, 0);
  LRect := R;
  LRect.Right := R.Left + ARadius + 2;
  LPath := RoundPath(LRect, ARadius, 0, 0, LBottom);
  try
    FRender.FillPath(LPath, AColor1);
  finally
    LPath.Free;
  end;
  LRect := R;
  LRect.Left := R.Right - ARadius - 2;
  LPath := RoundPath(LRect, 0, ARadius, LBottom, 0);
  try
    FRender.FillPath(LPath, AColor2);
  finally
    LPath.Free;
  end;
  FRender.FillRectangleByGradient(
    Rect(Round(R.Left + ARadius), Round(R.Top), Round(R.Right - ARadius), Round(R.Bottom)),
    AColor1, AColor2, False);
end;

procedure TACLFlowDiagram.DrawPolyline(const APoints: TACLFlowPointArray; AColor: TAlphaColor; AWidth: Single);
var
  LPath: TACL2DRenderPath;
  I: Integer;
begin
  if Length(APoints) < 2 then
    Exit;
  LPath := FRender.CreatePath;
  try
    LPath.FigureStart;
    for I := 0 to High(APoints) - 1 do
      LPath.AddLine(APoints[I].X, APoints[I].Y, APoints[I + 1].X, APoints[I + 1].Y);
    FRender.DrawPath(LPath, AColor, AWidth);
  finally
    LPath.Free;
  end;
end;

procedure TACLFlowDiagram.DrawText(const AText: string; const R: TRect;
  AColor: TAlphaColor; AFont: TFontId; AHorz: TAlignment; AFit: Boolean);
var
  LText: string;
begin
  if (AText = '') or (R.Width <= 0) then
    Exit;
  if AFit then
    LText := Fit(AText, AFont, R.Width)
  else
    LText := AText;
  if LText <> '' then
    FRender.DrawText(LText, R, AColor, FFonts[AFont], AHorz, taVerticalCenter, False);
end;

procedure TACLFlowDiagram.DrawGrid(const AWorldClip: TRectF);
var
  LPath: TACL2DRenderPath;
  LRadius: Single;
  LScale: Single;
  LStep: Integer;
  X, Y, X0, Y0: Integer;
begin
  LScale := GetScale;
  LStep := Max(FGridSize, 4);
  // Dots closer than 14 pixels are thinned out.
  while LStep * LScale < 14 do
    LStep := LStep * 2;
  LRadius := Max(0.75, 0.9 / LScale);
  X0 := Floor(AWorldClip.Left / LStep) * LStep;
  Y0 := Floor(AWorldClip.Top / LStep) * LStep;
  // All the dots go in one path: a call for each dot takes ten times longer.
  LPath := FRender.CreatePath;
  try
    Y := Y0;
    while Y <= AWorldClip.Bottom do
    begin
      X := X0;
      while X <= AWorldClip.Right do
      begin
        LPath.AddRect(TRectF.Create(X - LRadius, Y - LRadius, X + LRadius, Y + LRadius));
        Inc(X, LStep);
      end;
      Inc(Y, LStep);
    end;
    FRender.FillPath(LPath, FColors[fciGrid]);
  finally
    LPath.Free;
  end;
end;

procedure acFlowDrawKindGlyph(ARender: TACL2DRender; AKind: TACLFlowNodeKind; const R: TRectF; AColor: TAlphaColor);
var
  LUnit: Single;

  function PX(const AValue: Single): Single;
  begin
    Result := R.Left + AValue * LUnit;
  end;

  function PY(const AValue: Single): Single;
  begin
    Result := R.Top + AValue * LUnit;
  end;

  procedure Stroke(X1, Y1, X2, Y2: Single; AWidth: Single = 1.5);
  begin
    ARender.Line(PX(X1), PY(Y1), PX(X2), PY(Y2), AColor, AWidth * LUnit);
  end;

  procedure Fill(const APoints: array of Single);
  var
    LPath: TACL2DRenderPath;
    LLast: Integer;
    I: Integer;
  begin
    LPath := ARender.CreatePath;
    try
      LPath.FigureStart;
      LLast := Length(APoints) div 2 - 1;
      for I := 0 to LLast - 1 do
        LPath.AddLine(PX(APoints[2 * I]), PY(APoints[2 * I + 1]), PX(APoints[2 * I + 2]), PY(APoints[2 * I + 3]));
      LPath.FigureClose;
      ARender.FillPath(LPath, AColor);
    finally
      LPath.Free;
    end;
  end;

  procedure Arc(CX, CY, RX, RY, AStart, ASweep: Single; AFill: Boolean);
  var
    LPath: TACL2DRenderPath;
  begin
    LPath := ARender.CreatePath;
    try
      LPath.FigureStart;
      LPath.AddArc(PX(CX), PY(CY), RX * LUnit, RY * LUnit, AStart, ASweep);
      if AFill then
      begin
        LPath.FigureClose;
        ARender.FillPath(LPath, AColor);
      end
      else
        ARender.DrawPath(LPath, AColor, 1.4 * LUnit);
    finally
      LPath.Free;
    end;
  end;

var
  LAngle: Single;
  I: Integer;
begin
  LUnit := R.Width / 12;
  case AKind of
    fnkTrigger:
      Fill([7.4, 0, 2, 7, 5.4, 7, 4.4, 12, 10, 4.6, 6.6, 4.6]);
    fnkAgent:
      Fill([6, 0, 7.6, 4.4, 12, 6, 7.6, 7.6, 6, 12, 4.4, 7.6, 0, 6, 4.4, 4.4]);
    fnkTool:
      begin
        ARender.DrawEllipse(PX(3.4), PY(3.4), PX(8.6), PY(8.6), AColor, 1.5 * LUnit);
        for I := 0 to 5 do
        begin
          LAngle := I * Pi / 3;
          Stroke(6 + Cos(LAngle) * 3.6, 6 + Sin(LAngle) * 3.6, 6 + Cos(LAngle) * 5.8, 6 + Sin(LAngle) * 5.8, 2);
        end;
      end;
    fnkDataSource:
      begin
        ARender.DrawEllipse(PX(1.5), PY(0.6), PX(10.5), PY(4.4), AColor, 1.4 * LUnit);
        Stroke(1.5, 2.5, 1.5, 9.5, 1.4);
        Stroke(10.5, 2.5, 10.5, 9.5, 1.4);
        Arc(6, 6, 4.5, 1.9, 0, 180, False);
        Arc(6, 9.5, 4.5, 1.9, 0, 180, False);
      end;
    fnkRouter:
      begin
        Stroke(0, 6, 4, 6);
        Stroke(4, 6, 7.5, 2);
        Stroke(7.5, 2, 12, 2);
        Stroke(4, 6, 7.5, 10);
        Stroke(7.5, 10, 12, 10);
      end;
    fnkApproval:
      begin
        ARender.FillEllipse(PX(3.4), PY(0.3), PX(8.6), PY(5.5), AColor);
        Arc(6, 12, 5.2, 5.4, 180, 180, True);
      end;
    fnkGroup:
      begin
        ARender.DrawRectangle(PX(0.7), PY(0.7), PX(8), PY(8), AColor, 1.4 * LUnit);
        ARender.DrawRectangle(PX(4), PY(4), PX(11.3), PY(11.3), AColor, 1.4 * LUnit);
      end;
  else
    Stroke(0, 6, 8, 6);
    Stroke(5, 3, 8.2, 6);
    Stroke(5, 9, 8.2, 6);
    Stroke(11, 1, 11, 11, 1.8);
  end;
end;

procedure TACLFlowDiagram.DrawSpinner(const ACenter: TPointF; ARadius: Single; AColor: TAlphaColor);
var
  LAngle: Single;
  LPath: TACL2DRenderPath;
begin
  FRender.DrawEllipse(ACenter.X - ARadius, ACenter.Y - ARadius, ACenter.X + ARadius, ACenter.Y + ARadius,
    WithAlpha(AColor, 70), 2);
  // With the animations off the arc stands still.
  if AnimationsAllowed then
    LAngle := (acFlowTicks mod 900) / 900 * 360
  else
    LAngle := 290;
  LPath := FRender.CreatePath;
  try
    LPath.FigureStart;
    LPath.AddArc(ACenter.X, ACenter.Y, ARadius, ARadius, LAngle, 110);
    FRender.DrawPath(LPath, AColor, 2);
  finally
    LPath.Free;
  end;
end;

procedure TACLFlowDiagram.DrawNode(ANode: TACLFlowNode);

  procedure StateIcon(const C: TPointF; AState: TACLFlowNodeState);
  const
    Radius = 6.5;
  var
    LColor: TAlphaColor;
    LMark: TAlphaColor;
  begin
    LColor := StateColor(AState);
    LMark := FColors[fciCard];
    case AState of
      fnsRunning:
        DrawSpinner(C, Radius - 1, LColor);
      fnsDone:
        begin
          FRender.FillEllipse(C.X - Radius, C.Y - Radius, C.X + Radius, C.Y + Radius, LColor);
          FRender.Line(C.X - 3.2, C.Y + 0.2, C.X - 1, C.Y + 2.5, LMark, 1.7);
          FRender.Line(C.X - 1, C.Y + 2.5, C.X + 3.3, C.Y - 2.4, LMark, 1.7);
        end;
      fnsFailed:
        begin
          FRender.FillEllipse(C.X - Radius, C.Y - Radius, C.X + Radius, C.Y + Radius, LColor);
          FRender.Line(C.X - 2.6, C.Y - 2.6, C.X + 2.6, C.Y + 2.6, LMark, 1.7);
          FRender.Line(C.X + 2.6, C.Y - 2.6, C.X - 2.6, C.Y + 2.6, LMark, 1.7);
        end;
      fnsWaiting:
        begin
          FRender.FillEllipse(C.X - Radius, C.Y - Radius, C.X + Radius, C.Y + Radius, LColor);
          FRender.Line(C.X - 1.8, C.Y - 2.8, C.X - 1.8, C.Y + 2.8, LMark, 1.8);
          FRender.Line(C.X + 1.8, C.Y - 2.8, C.X + 1.8, C.Y + 2.8, LMark, 1.8);
        end;
      fnsQueued:
        begin
          FRender.DrawEllipse(C.X - Radius + 1, C.Y - Radius + 1, C.X + Radius - 1, C.Y + Radius - 1, LColor, 1.5);
          FRender.FillEllipse(C.X - 1.6, C.Y - 1.6, C.X + 1.6, C.Y + 1.6, LColor);
        end;
      fnsSkipped:
        begin
          FRender.DrawEllipse(C.X - Radius + 1, C.Y - Radius + 1, C.X + Radius - 1, C.Y + Radius - 1, LColor, 1.5);
          FRender.Line(C.X - 2.8, C.Y, C.X + 2.8, C.Y, LColor, 1.6);
        end;
    end;
  end;

var
  LAccent, LBorder, LCard: TAlphaColor;
  LBadgeWidth: Integer;
  LBounds: TRect;
  LBoundsF, LRectF: TRectF;
  LBorderWidth: Single;
  LCompact: Boolean;
  LField: TACLFlowField;
  LFooter: TRect;
  LHeader: Integer;
  LHot: Boolean;
  LPulse: Single;
  LRect: TRect;
  LRight: Integer;
  LText: string;
begin
  LBounds := ANode.Bounds;
  LBoundsF := RectFOf(LBounds);
  LAccent := KindColor(ANode.Kind);
  LCard := FColors[fciCard];
  LCompact := IsCompact;
  LHeader := ANode.HeaderHeight;
  LHot := (FHot.Node = ANode) and (FHot.Kind <> fhPort) and (FDragMode = dmNone);

  // Shadow: two soft layers.
  LRectF := LBoundsF;
  LRectF.Inflate(3, 3);
  LRectF.Offset(0, 5);
  FillRound(LRectF, CardRadius + 3, TAlphaColor(IfThen(FDark, $1A000000, $10000000)));
  LRectF := LBoundsF;
  LRectF.Inflate(1, 1);
  LRectF.Offset(0, 2);
  FillRound(LRectF, CardRadius + 1, TAlphaColor(IfThen(FDark, $40000000, $22000000)));

  if (ANode.State in [fnsRunning, fnsWaiting]) and AnimationsAllowed then
  begin
    LPulse := 0.5 + 0.5 * Sin(acFlowTicks / 260);
    LRectF := LBoundsF;
    LRectF.Inflate(3, 3);
    StrokeRound(LRectF, CardRadius + 3, WithAlpha(StateColor(ANode.State), Round(30 + 70 * LPulse)), 3);
  end;

  FillRound(LBoundsF, CardRadius, LCard);

  // Header: tinted with the accent of the kind, fading to the right.
  LRectF := LBoundsF;
  LRectF.Bottom := LRectF.Top + IfThen(ANode.Collapsed, ANode.Height, LHeader);
  FillRoundGradient(LRectF, CardRadius,
    acFlowBlend(LAccent, LCard, IfThen(FDark, 92, 72)), acFlowBlend(LAccent, LCard, 26), ANode.Collapsed);
  if not ANode.Collapsed then
    FRender.Line(LBounds.Left, LBounds.Top + LHeader, LBounds.Right, LBounds.Top + LHeader,
      acFlowBlend(LAccent, LCard, 80), 1);

  LRectF := TRectF.Create(LBounds.Left + 10, LBounds.Top + 8, LBounds.Left + 30, LBounds.Top + 28);
  FillRound(LRectF, 5, LAccent);
  LRectF.Inflate(-4, -4);
  if acFlowContrast(LCard, LAccent) >= 2.2 then
    acFlowDrawKindGlyph(FRender, ANode.Kind, LRectF, LCard)
  else
    acFlowDrawKindGlyph(FRender, ANode.Kind, LRectF, FColors[fciText]);

  // Buttons: collapse chevron, then the menu.
  LRect := NodeButtonRect(ANode, 0);
  if LHot and (FHot.Kind = fhNodeCollapse) then
    FillRound(RectFOf(LRect), 4, WithAlpha(FColors[fciText], 36));
  if ANode.Collapsed then
  begin
    FRender.Line(LRect.Left + 6, LRect.Top + 8, LRect.Left + 10, LRect.Top + 12, FColors[fciMuted], 1.6);
    FRender.Line(LRect.Left + 10, LRect.Top + 12, LRect.Left + 14, LRect.Top + 8, FColors[fciMuted], 1.6);
  end
  else
  begin
    FRender.Line(LRect.Left + 6, LRect.Top + 12, LRect.Left + 10, LRect.Top + 8, FColors[fciMuted], 1.6);
    FRender.Line(LRect.Left + 10, LRect.Top + 8, LRect.Left + 14, LRect.Top + 12, FColors[fciMuted], 1.6);
  end;
  LRect := NodeButtonRect(ANode, 1);
  if LHot and (FHot.Kind = fhNodeMenu) then
    FillRound(RectFOf(LRect), 4, WithAlpha(FColors[fciText], 36));
  FRender.FillEllipse(LRect.Left + 3.6, LRect.Top + 8.6, LRect.Left + 6.4, LRect.Top + 11.4, FColors[fciMuted]);
  FRender.FillEllipse(LRect.Left + 8.6, LRect.Top + 8.6, LRect.Left + 11.4, LRect.Top + 11.4, FColors[fciMuted]);
  FRender.FillEllipse(LRect.Left + 13.6, LRect.Top + 8.6, LRect.Left + 16.4, LRect.Top + 11.4, FColors[fciMuted]);
  LRight := LRect.Left - 4;

  // Status badge and the application's badge.
  if ANode.State <> fnsIdle then
  begin
    StateIcon(TPointF.Create(LRight - 8, LBounds.Top + 18), ANode.State);
    Dec(LRight, 20);
  end;
  if (ANode.Badge <> '') and not LCompact then
  begin
    LBadgeWidth := Min(HandlerMeasureText(ANode.Badge, True) + 12, ANode.Width div 3);
    LRect := Rect(LRight - LBadgeWidth, LBounds.Top + 10, LRight, LBounds.Top + 26);
    FillRound(RectFOf(LRect), 8, acFlowBlend(LAccent, LCard, 120));
    LRect.Inflate(-5, 0);
    DrawText(ANode.Badge, LRect, FColors[fciText], fiSmallBold, taCenter);
    Dec(LRight, LBadgeWidth + 4);
  end;

  if not ((FEditKind = ekTitle) and (FEditNode = ANode)) then
    DrawText(ANode.Title, Rect(LBounds.Left + 38, LBounds.Top + 8, LRight, LBounds.Top + 28),
      FColors[fciText], fiBold);
  if (ANode.Subtitle <> '') and not ANode.Collapsed and not LCompact then
    DrawText(ANode.Subtitle, Rect(LBounds.Left + 38, LBounds.Top + 27, LBounds.Right - 10,
      LBounds.Top + 27 + acFlowSubtitleHeight + 2), FColors[fciMuted], fiSmall);

  if not ANode.Collapsed then
  begin
    if LCompact then
    begin
      // Too small to read: a bar stands for each row.
      for LField in ANode.Fields do
        if not (LField.Kind in [ffkSeparator]) then
        begin
          LRect := OffsetRectOf(LField.ViewRect, ANode);
          FillRound(TRectF.Create(LRect.Left + 12, LRect.Top + 5,
            LRect.Left + 12 + (LRect.Width - 24) * (0.45 + 0.1 * (LField.Id.Length mod 5)),
            Min(LRect.Top + 17, LRect.Bottom - 4)), 4, FColors[fciInput]);
        end;
    end
    else
      for LField in ANode.Fields do
        DrawNodeField(ANode, LField, LAccent);

    if ANode.HasFooter then
    begin
      LFooter := Rect(LBounds.Left, LBounds.Bottom - acFlowFooterHeight, LBounds.Right, LBounds.Bottom);
      FRender.Line(LFooter.Left + 1, LFooter.Top, LFooter.Right - 1, LFooter.Top, WithAlpha(FColors[fciBorder], 150), 1);
      if not LCompact then
      begin
        LRect := Rect(LFooter.Left + acFlowPadding, LFooter.Top + 1, LFooter.Right - acFlowPadding, LFooter.Bottom - 1);
        LText := ANode.FooterText;
        if ANode.State <> fnsIdle then
        begin
          FRender.FillEllipse(LRect.Left, LFooter.Top + 9, LRect.Left + 7, LFooter.Top + 16, StateColor(ANode.State));
          Inc(LRect.Left, 12);
          if ANode.Elapsed > 0 then
          begin
            if LText <> '' then
              LText := FormatElapsed(ANode.Elapsed) + '  ' + #$00B7 + '  ' + LText
            else
              LText := FormatElapsed(ANode.Elapsed);
          end;
        end;
        if LText <> '' then
        begin
          LBadgeWidth := Min(HandlerMeasureText(LText, False) + 4, LRect.Width * 2 div 3);
          DrawText(LText, Rect(LRect.Right - LBadgeWidth, LRect.Top, LRect.Right, LRect.Bottom),
            FColors[fciMuted], fiSmall, taRightJustify);
          Dec(LRect.Right, LBadgeWidth + 6);
        end;
        if ANode.State <> fnsIdle then
        begin
          LText := ANode.StatusText;
          if LText = '' then
            LText := acFlowNodeStateNames[ANode.State];
          DrawText(LText, LRect, FColors[fciText], fiSmall);
        end;
      end;
    end;
  end;

  // Border: selection first, then the run state, then hover.
  LBorder := FColors[fciBorder];
  LBorderWidth := 1;
  case ANode.State of
    fnsFailed, fnsRunning, fnsWaiting:
      begin
        LBorder := StateColor(ANode.State);
        LBorderWidth := 1.5;
      end;
  else
    if LHot then
      LBorder := acFlowBlend(FColors[fciText], LCard, 130);
  end;
  StrokeRound(LBoundsF, CardRadius, LBorder, LBorderWidth);
  if ANode.Selected then
  begin
    LRectF := LBoundsF;
    LRectF.Inflate(2, 2);
    StrokeRound(LRectF, CardRadius + 2, FColors[fciAccent], 2);
    LRectF.Inflate(2.5, 2.5);
    StrokeRound(LRectF, CardRadius + 4.5, WithAlpha(FColors[fciAccent], 60), 3);
  end;
  if not ANode.Enabled then
    FillRound(LBoundsF, CardRadius, WithAlpha(FColors[fciCanvas], 150));

  DrawNodePorts(ANode, LAccent);
end;

procedure TACLFlowDiagram.DrawNodeField(ANode: TACLFlowNode; AField: TACLFlowField; AAccent: TAlphaColor);
var
  LCard: TAlphaColor;
  LHot: Boolean;

  procedure Box(const R: TRect);
  begin
    FillRound(RectFOf(R), 4, FColors[fciInput]);
    if LHot then
      StrokeRound(RectFOf(R), 4, WithAlpha(AAccent, 200), 1);
  end;

var
  LCaption, LRect, LRow, LSwitch, LValue: TRect;
  LLines: TACLFlowStringArray;
  LMid: Integer;
  LPos: Single;
  LTags: TACLFlowStringArray;
  LText: string;
  I: Integer;
begin
  LCard := FColors[fciCard];
  LRow := OffsetRectOf(AField.ViewRect, ANode);
  LValue := OffsetRectOf(AField.ValueRect, ANode);
  LHot := (FHot.Field = AField) and (FHot.Kind = fhField) and AField.IsEditable and
    not FReadOnly and (FDragMode = dmNone);
  if (FEditKind = ekField) and (FEditField = AField) and (AField.Kind <> ffkMemo) then
    LHot := False;
  LCaption := Rect(LRow.Left + acFlowPadding, LRow.Top, LValue.Left - 6, LRow.Bottom);
  LMid := (LRow.Top + LRow.Bottom) div 2;

  case AField.Kind of
    ffkSeparator:
      FRender.Line(LValue.Left, LValue.Top, LValue.Right, LValue.Top, WithAlpha(FColors[fciBorder], 170), 1);

    ffkSection:
      begin
        LText := UpperCase(AField.Caption);
        DrawText(LText, LValue, FColors[fciMuted], fiSmallBold);
        I := Min(HandlerMeasureText(LText, True) + 8, LValue.Width);
        if I < LValue.Width then
          FRender.Line(LValue.Left + I, LMid, LValue.Right, LMid, WithAlpha(FColors[fciBorder], 170), 1);
      end;

    ffkText:
      begin
        DrawText(AField.Caption, LCaption, FColors[fciMuted], fiSmall);
        DrawText(AField.Value, LValue, FColors[fciText], fiText);
      end;

    ffkEdit, ffkKeyValue, ffkChoice:
      begin
        DrawText(AField.Caption, LCaption, FColors[fciMuted], fiSmall);
        Box(LValue);
        LRect := LValue;
        LRect.Inflate(-6, 0);
        if AField.Kind = ffkChoice then
        begin
          FRender.Line(LValue.Right - 14, LMid - 2, LValue.Right - 10, LMid + 2, FColors[fciMuted], 1.5);
          FRender.Line(LValue.Right - 10, LMid + 2, LValue.Right - 6, LMid - 2, FColors[fciMuted], 1.5);
          Dec(LRect.Right, 12);
        end;
        if AField.Value <> '' then
          DrawText(AField.Value, LRect, FColors[fciText], fiText)
        else
          DrawText(#$2014, LRect, FColors[fciMuted], fiText);
      end;

    ffkNumber:
      begin
        DrawText(AField.Caption, LCaption, FColors[fciMuted], fiSmall);
        if AField.Slider then
        begin
          LRect := OffsetRectOf(SliderRect(AField), ANode);
          if AField.MaxValue > AField.MinValue then
            LPos := EnsureRange((AField.AsFloat - AField.MinValue) / (AField.MaxValue - AField.MinValue), 0, 1)
          else
            LPos := 0;
          LPos := LRect.Left + LRect.Width * LPos;
          FillRound(TRectF.Create(LRect.Left, LMid - 2, LRect.Right, LMid + 2), 2,
            acFlowBlend(FColors[fciText], LCard, 50));
          FillRound(TRectF.Create(LRect.Left, LMid - 2, LPos, LMid + 2), 2, AAccent);
          FRender.FillEllipse(LPos - 6, LMid - 6, LPos + 6, LMid + 6, AAccent);
          FRender.FillEllipse(LPos - 3.5, LMid - 3.5, LPos + 3.5, LMid + 3.5, LCard);
          DrawText(AField.DisplayValue, Rect(LValue.Right - 42, LValue.Top, LValue.Right, LValue.Bottom),
            FColors[fciText], fiText, taRightJustify);
        end
        else
        begin
          Box(LValue);
          LRect := LValue;
          LRect.Inflate(-6, 0);
          DrawText(AField.DisplayValue, LRect, FColors[fciText], fiText);
        end;
      end;

    ffkToggle:
      begin
        LSwitch := Rect(LValue.Right - 30, LMid - 8, LValue.Right, LMid + 8);
        LCaption.Right := LSwitch.Left - 6;
        DrawText(AField.Caption, LCaption, FColors[fciMuted], fiSmall);
        if AField.AsBoolean then
        begin
          FillRound(RectFOf(LSwitch), 8, AAccent);
          FRender.FillEllipse(LSwitch.Right - 14, LSwitch.Top + 2, LSwitch.Right - 2, LSwitch.Bottom - 2, LCard);
        end
        else
        begin
          FillRound(RectFOf(LSwitch), 8, acFlowBlend(FColors[fciText], LCard, 70));
          FRender.FillEllipse(LSwitch.Left + 2, LSwitch.Top + 2, LSwitch.Left + 14, LSwitch.Bottom - 2, LCard);
        end;
        if LHot then
          StrokeRound(RectFOf(LSwitch), 8, FColors[fciText], 1);
      end;

    ffkMemo:
      begin
        DrawText(AField.Caption, Rect(LRow.Left + acFlowPadding, LRow.Top, LRow.Right - acFlowPadding,
          LRow.Top + acFlowTextLineHeight + 2), FColors[fciMuted], fiSmall);
        Box(LValue);
        LLines := WrapText(AField, LValue.Width - 12);
        for I := 0 to High(LLines) do
          DrawText(LLines[I], Rect(LValue.Left + 6, LValue.Top + 4 + I * acFlowTextLineHeight,
            LValue.Right - 6, LValue.Top + 4 + (I + 1) * acFlowTextLineHeight), FColors[fciText], fiText, taLeftJustify, False);
      end;

    ffkTags:
      begin
        LTags := AField.Tags;
        DrawText(AField.Caption, Rect(LRow.Left + acFlowPadding, LRow.Top + 2, LRow.Right - acFlowPadding,
          LRow.Top + acFlowTextLineHeight + 4), FColors[fciMuted], fiSmall);
        for I := 0 to Min(High(LTags), High(AField.ViewChips)) do
        begin
          LRect := OffsetRectOf(AField.ViewChips[I], ANode);
          LHot := (FHot.Field = AField) and (FHot.Kind = fhFieldChip) and (FHot.ChipIndex = I) and
            AField.IsEditable and not FReadOnly;
          FillRound(RectFOf(LRect), 10, acFlowBlend(AAccent, LCard, IfThen(LHot, 110, 58)));
          if LHot then
          begin
            // A click removes the tag: the cross says so.
            FRender.Line(LRect.Right - 12, LRect.Top + 7, LRect.Right - 6, LRect.Top + 13, FColors[fciText], 1.4);
            FRender.Line(LRect.Right - 6, LRect.Top + 7, LRect.Right - 12, LRect.Top + 13, FColors[fciText], 1.4);
            DrawText(LTags[I], Rect(LRect.Left + 8, LRect.Top, LRect.Right - 14, LRect.Bottom), FColors[fciText], fiSmall);
          end
          else
            DrawText(LTags[I], Rect(LRect.Left + 8, LRect.Top, LRect.Right - 6, LRect.Bottom), FColors[fciText], fiSmall);
        end;
        if not AField.ViewChipAdd.IsEmpty and not ((FEditKind = ekTagAdd) and (FEditField = AField)) then
        begin
          LRect := OffsetRectOf(AField.ViewChipAdd, ANode);
          LHot := (FHot.Field = AField) and (FHot.Kind = fhFieldChipAdd) and not FReadOnly;
          if LHot then
            FillRound(RectFOf(LRect), 10, acFlowBlend(AAccent, LCard, 90));
          StrokeRound(RectFOf(LRect), 10, FColors[fciMuted], 1);
          LMid := (LRect.Top + LRect.Bottom) div 2;
          FRender.Line(LRect.Left + 6, LMid, LRect.Right - 6, LMid, FColors[fciMuted], 1.5);
          FRender.Line((LRect.Left + LRect.Right) / 2, LRect.Top + 6, (LRect.Left + LRect.Right) / 2,
            LRect.Bottom - 6, FColors[fciMuted], 1.5);
        end;
      end;
  end;
end;

procedure TACLFlowDiagram.DrawNodePorts(ANode: TACLFlowNode; AAccent: TAlphaColor);
var
  LCandidate: Boolean;
  LColor: TAlphaColor;
  LHot: Boolean;
  LPoint: TPointF;
  LPort: TACLFlowPort;
  LRadius: Single;
  LSource, LTarget: TACLFlowPort;
begin
  for LPort in ANode.Ports do
  begin
    LPoint := TPointF.Create(ANode.Left + LPort.ViewPos.X, ANode.Top + LPort.ViewPos.Y);
    LHot := ((FHot.Port = LPort) and (FDragMode = dmNone) and not FReadOnly) or (FLinkPort = LPort);
    LColor := AAccent;
    LRadius := acFlowPortRadius;
    LCandidate := False;
    if (FDragMode = dmLink) and (LPort <> FLinkPort) then
    begin
      // While a link is dragged, the ports that would accept it stand out.
      LCandidate := CanLinkPorts(FLinkPort, LPort, LSource, LTarget);
      if LPort = FLinkTarget then
      begin
        LHot := True;
        if LCandidate then
          LColor := FColors[fciDone]
        else
          LColor := FColors[fciFailed];
      end
      else if not LCandidate then
        LColor := acFlowBlend(AAccent, FColors[fciCard], 90);
    end;
    if LHot or LCandidate then
    begin
      LRadius := acFlowPortRadius + 1.5;
      FRender.FillEllipse(LPoint.X - LRadius - 4, LPoint.Y - LRadius - 4,
        LPoint.X + LRadius + 4, LPoint.Y + LRadius + 4, WithAlpha(LColor, IfThen(LHot, 80, 40)));
    end;
    FRender.FillEllipse(LPoint.X - LRadius, LPoint.Y - LRadius, LPoint.X + LRadius, LPoint.Y + LRadius, FColors[fciCard]);
    if LHot or (LPort.LinkCount > 0) then
      FRender.FillEllipse(LPoint.X - LRadius + 2.6, LPoint.Y - LRadius + 2.6,
        LPoint.X + LRadius - 2.6, LPoint.Y + LRadius - 2.6, LColor);
    FRender.DrawEllipse(LPoint.X - LRadius, LPoint.Y - LRadius, LPoint.X + LRadius, LPoint.Y + LRadius, LColor, 1.6);

    if (LPort.Field = nil) and (LPort.Caption <> '') and not ANode.Collapsed and not IsCompact and
      (LPort.ViewPos.Y > ANode.HeaderHeight) then
    begin
      if LPort.Kind = fpkInput then
        DrawText(LPort.Caption, Rect(ANode.Left + acFlowPadding, Round(LPoint.Y) - 10,
          ANode.Left + ANode.Width div 2 - 4, Round(LPoint.Y) + 10), FColors[fciText], fiSmall)
      else
        DrawText(LPort.Caption, Rect(ANode.Left + ANode.Width div 2 + 4, Round(LPoint.Y) - 10,
          ANode.Left + ANode.Width - acFlowPadding, Round(LPoint.Y) + 10), FColors[fciText], fiSmall, taRightJustify);
    end;
  end;
end;

function TACLFlowDiagram.LinkStops(ALink: TACLFlowLink): TACLFlowColorArray;

  function Valid(AColor: TAlphaColor): Boolean;
  begin
    Result := (AColor <> TAlphaColor.None) and (AColor <> TAlphaColor.Default);
  end;

var
  LStyle: TACLFlowLinkStyle;
begin
  LStyle := ALink.Style;
  if LStyle.Gradient then
  begin
    Result := Copy(LStyle.GradientStops);
    if Length(Result) < 2 then
    begin
      SetLength(Result, 2);
      if Valid(LStyle.GradientFrom) then
        Result[0] := LStyle.GradientFrom
      else
        Result[0] := KindColor(ALink.Source.Node.Kind);
      if Valid(LStyle.GradientTo) then
        Result[1] := LStyle.GradientTo
      else
        Result[1] := KindColor(ALink.Target.Node.Kind);
    end;
  end
  else
  begin
    SetLength(Result, 1);
    if Valid(LStyle.Color) then
      Result[0] := LStyle.Color
    else
      Result[0] := FColors[fciLink];
  end;
end;

procedure TACLFlowDiagram.DrawLinkStroke(const APoints: TACLFlowPointArray; const ALengths: array of Single;
  const AStops: TACLFlowColorArray; AWidth, AFrom, ATo, ADash, AGap, ADashPhase: Single;
  ABandPos, ABandLength: Single; ABandColor: TAlphaColor; ADim: Integer);
const
  // The render has no brush that follows a path: the stroke is cut in runs of one colour.
  // Each run is one call, and with GDI+ a call costs about 15 microseconds whatever its length:
  // one shade for each 20 units of length, and 6 across the band, keep a link under 30 calls.
  BandSteps = 6;
var
  LColorSteps: Integer;
  LRun: array of TPointF;
  LRunColor: TAlphaColor;
  LRunCount: Integer;
  LRunEnd: Single;
  LRunWidth: Single;
  LTotal: Single;

  procedure Flush;
  var
    LPath: TACL2DRenderPath;
    I: Integer;
  begin
    if LRunCount = 2 then
      FRender.Line(LRun[0].X, LRun[0].Y, LRun[1].X, LRun[1].Y, LRunColor, LRunWidth)
    else if LRunCount > 2 then
    begin
      // One call for the whole run: far cheaper than a call for each piece.
      LPath := FRender.CreatePath;
      try
        LPath.FigureStart;
        for I := 1 to LRunCount - 1 do
          LPath.AddLine(LRun[I - 1].X, LRun[I - 1].Y, LRun[I].X, LRun[I].Y);
        FRender.DrawPath(LPath, LRunColor, LRunWidth);
      finally
        LPath.Free;
      end;
    end;
    LRunCount := 0;
  end;

  procedure Piece(AIndex: Integer; D0, D1: Single);
  var
    A, B, P0, P1: TPointF;
    LColor, LFull: TAlphaColor;
    LDist, LLen, LMid, LWeight, LWidth, T0, T1: Single;
    LContinues: Boolean;
  begin
    if D1 <= D0 then
      Exit;
    A := APoints[AIndex];
    B := APoints[AIndex + 1];
    LLen := ALengths[AIndex + 1] - ALengths[AIndex];
    if LLen <= 0 then
      Exit;
    LMid := (D0 + D1) / 2;
    LFull := acFlowGradient(AStops, Round(LMid / LTotal * LColorSteps) / LColorSteps);
    LColor := LFull;
    LWidth := AWidth;
    if ADim < 255 then
      LColor := acFlowBlend(LColor, FColors[fciCanvas], ADim);
    if ABandLength > 0 then
    begin
      LDist := Abs(LMid - ABandPos);
      if LDist < ABandLength / 2 then
      begin
        LWeight := 0.5 + 0.5 * Cos(Pi * LDist / (ABandLength / 2));
        LWeight := Round(LWeight * BandSteps) / BandSteps;
        if (ABandColor <> TAlphaColor.None) and (ABandColor <> TAlphaColor.Default) then
          LFull := ABandColor
        else if FDark then
          LFull := acFlowLerp(LFull, TAlphaColor.White, 0.45);
        LColor := acFlowLerp(LColor, LFull, LWeight);
        LWidth := AWidth + 1.4 * LWeight;
      end;
    end;

    LContinues := (LRunCount > 0) and (LColor = LRunColor) and (LWidth = LRunWidth) and (Abs(D0 - LRunEnd) < 0.02);
    if not LContinues then
    begin
      Flush;
      // A little overlap hides the seam between two runs.
      T0 := Max(0, (D0 - ALengths[AIndex] - 0.25) / LLen);
      P0 := TPointF.Create(A.X + (B.X - A.X) * T0, A.Y + (B.Y - A.Y) * T0);
      LRun[0] := P0;
      LRunCount := 1;
      LRunColor := LColor;
      LRunWidth := LWidth;
    end;
    T1 := Min(1, (D1 - ALengths[AIndex] + 0.25) / LLen);
    P1 := TPointF.Create(A.X + (B.X - A.X) * T1, A.Y + (B.Y - A.Y) * T1);
    if LContinues then
      // The previous end was pushed a little further for the seam: back to the true corner.
      LRun[LRunCount - 1] := TPointF.Create(A.X + (B.X - A.X) * Max(0, (D0 - ALengths[AIndex]) / LLen),
        A.Y + (B.Y - A.Y) * Max(0, (D0 - ALengths[AIndex]) / LLen));
    if LRunCount > High(LRun) then
      SetLength(LRun, System.Length(LRun) * 2);
    LRun[LRunCount] := P1;
    Inc(LRunCount);
    LRunEnd := D1;
  end;

var
  LCursor, LEnd, LOffset, LPeriod, LStep, S0, S1: Single;
  I: Integer;
begin
  if (Length(APoints) < 2) or (ATo <= AFrom) then
    Exit;
  // Zoomed out, a link keeps the width of a pixel: thinner, Direct2D draws it too faint to follow.
  AWidth := Max(AWidth, 1.25 / GetScale);
  LTotal := Max(ALengths[High(ALengths)], 0.001);
  LColorSteps := EnsureRange(Round(LTotal / 20), 6, 24);
  LPeriod := ADash + AGap;
  SetLength(LRun, 64);
  LRunCount := 0;
  LRunColor := 0;
  LRunWidth := 0;
  LRunEnd := 0;
  // Across the band the shade changes fast: there the pieces are kept short.
  LStep := 0;
  if ABandLength > 0 then
    LStep := Max(2, ABandLength / (BandSteps * 3));
  for I := 0 to High(APoints) - 1 do
  begin
    S0 := Max(ALengths[I], AFrom);
    S1 := Min(ALengths[I + 1], ATo);
    if S1 <= S0 then
      Continue;
    if (ADash > 0) and (LPeriod > 0) then
    begin
      LCursor := S0;
      while LCursor < S1 - 0.01 do
      begin
        LOffset := LCursor - ADashPhase;
        LOffset := LOffset - Floor(LOffset / LPeriod) * LPeriod;
        if LOffset < ADash then
        begin
          LEnd := Min(S1, LCursor + (ADash - LOffset));
          Piece(I, LCursor, LEnd);
          LCursor := LEnd + 0.001;
          // The dash ends inside this piece: the run is over.
          if LEnd < S1 - 0.01 then
            Flush;
        end
        else
        begin
          Flush;
          LCursor := Min(S1, LCursor + (LPeriod - LOffset) + 0.001);
        end;
      end;
    end
    else if (LStep > 0) and (S1 - S0 > LStep) and (S0 < ABandPos + ABandLength / 2) and (S1 > ABandPos - ABandLength / 2) then
    begin
      LCursor := S0;
      while LCursor < S1 - 0.01 do
      begin
        LEnd := Min(S1, LCursor + LStep);
        Piece(I, LCursor, LEnd);
        LCursor := LEnd;
      end;
    end
    else
      Piece(I, S0, S1);
  end;
  Flush;
end;

procedure TACLFlowDiagram.DrawArrow(ALink: TACLFlowLink; AColor: TAlphaColor; AWidth: Single);
var
  LBase, LDir, LNormal, LTip: TPointF;
  LLength, LSize: Single;
  LPath: TACL2DRenderPath;
begin
  LSize := 8 + AWidth;
  LLength := ALink.Length;
  LTip := ALink.PointAt(LLength - acFlowPortRadius - 1.5);
  LBase := ALink.PointAt(LLength - acFlowPortRadius - 1.5 - LSize);
  LDir := TPointF.Create(LTip.X - LBase.X, LTip.Y - LBase.Y);
  if LDir.Length < 0.01 then
    Exit;
  LDir := LDir.Normalize;
  LBase := TPointF.Create(LTip.X - LDir.X * LSize, LTip.Y - LDir.Y * LSize);
  LNormal := TPointF.Create(-LDir.Y * LSize * 0.45, LDir.X * LSize * 0.45);
  case ALink.Style.Arrow of
    flhTriangle:
      begin
        LPath := FRender.CreatePath;
        try
          LPath.FigureStart;
          LPath.AddLine(LTip.X, LTip.Y, LBase.X + LNormal.X, LBase.Y + LNormal.Y);
          LPath.AddLine(LBase.X + LNormal.X, LBase.Y + LNormal.Y, LBase.X - LNormal.X, LBase.Y - LNormal.Y);
          LPath.FigureClose;
          FRender.FillPath(LPath, AColor);
        finally
          LPath.Free;
        end;
      end;
    flhOpen:
      begin
        FRender.Line(LTip.X, LTip.Y, LBase.X + LNormal.X, LBase.Y + LNormal.Y, AColor, AWidth);
        FRender.Line(LTip.X, LTip.Y, LBase.X - LNormal.X, LBase.Y - LNormal.Y, AColor, AWidth);
      end;
    flhDot:
      FRender.FillEllipse(LTip.X - 7, LTip.Y - 3.5, LTip.X, LTip.Y + 3.5, AColor);
  end;
end;

procedure TACLFlowDiagram.DrawLink(ALink: TACLFlowLink);

  function PosMod(const AValue, AModulus: Single): Single;
  begin
    if AModulus <= 0 then
      Exit(0);
    Result := AValue - Floor(AValue / AModulus) * AModulus;
  end;

var
  LAnimation: TACLFlowLinkAnimation;
  LBand, LBandPos, LDash, LFrom, LGap, LLength, LPhase, LReveal, LSize, LTo, LWidth: Single;
  LColor: TAlphaColor;
  LCount, LDim: Integer;
  LNow: Int64;
  LPoint: TPointF;
  LStops, LUnder: TACLFlowColorArray;
  LStyle: TACLFlowLinkStyle;
  I: Integer;
begin
  if Length(ALink.Points) < 2 then
    Exit;
  LStyle := ALink.Style;
  LStops := LinkStops(ALink);
  LLength := ALink.Length;
  LNow := acFlowTicks;
  LWidth := LStyle.Width;
  if ((FHot.Link = ALink) and (FDragMode = dmNone)) or ALink.Selected then
    LWidth := LWidth + 1;
  if LStyle.Opacity < 255 then
    for I := 0 to High(LStops) do
      LStops[I] := acFlowBlend(LStops[I], FColors[fciCanvas], EnsureRange(LStyle.Opacity, 0, 255));

  LFrom := acFlowPortRadius;
  LTo := LLength - acFlowPortRadius - 1;
  if LStyle.Arrow in [flhTriangle] then
    LTo := LTo - (8 + LWidth) * 0.7;
  LReveal := 1;
  if ALink.RevealStart <> 0 then
    LReveal := acFlowEase(feOutCubic, (LNow - ALink.RevealStart) / FRevealDuration);
  LTo := LFrom + (LTo - LFrom) * LReveal;
  if LTo <= LFrom then
    Exit;

  if IsLinkAnimated(ALink) then
    LAnimation := LStyle.Animation
  else
    LAnimation := flaNone;

  SetLength(LUnder, 1);
  if ALink.Selected then
  begin
    LUnder[0] := acFlowBlend(FColors[fciAccent], FColors[fciCanvas], 130);
    DrawLinkStroke(ALink.Points, ALink.Lengths, LUnder, LWidth + 6, LFrom, LTo, 0, 0, 0, 0, 0, TAlphaColor.None, 255);
  end;
  if LStyle.Glow then
  begin
    DrawLinkStroke(ALink.Points, ALink.Lengths, LStops, LWidth + 8, LFrom, LTo, 0, 0, 0, 0, 0, TAlphaColor.None, 34);
    DrawLinkStroke(ALink.Points, ALink.Lengths, LStops, LWidth + 4, LFrom, LTo, 0, 0, 0, 0, 0, TAlphaColor.None, 76);
  end;

  LDash := LStyle.DashLength;
  LGap := LStyle.GapLength;
  LPhase := 0;
  LBand := 0;
  LBandPos := 0;
  LDim := 255;
  // Dashes are a look as much as a motion: with the animations off they stay, and stand still.
  if LStyle.Animation = flaDashes then
  begin
    if LDash <= 0 then
      LDash := 8;
    LGap := Max(LGap, 5);
    LPhase := ALink.Phase;
  end;
  case LAnimation of
    flaGradient:
      begin
        // The path is dimmed, so that the band that travels along it stands out.
        LBand := Max(LStyle.BandLength, 10);
        LBandPos := PosMod(ALink.Phase, LLength + LBand) - LBand / 2;
        LDim := 120;
      end;
    flaParticles:
      LDim := 170;
  end;
  DrawLinkStroke(ALink.Points, ALink.Lengths, LStops, LWidth, LFrom, LTo, LDash, LGap, LPhase,
    LBandPos, LBand, TAlphaColor.None, LDim);

  if LReveal >= 1 then
  begin
    LColor := LStops[High(LStops)];
    if LDim < 255 then
      LColor := acFlowBlend(LColor, FColors[fciCanvas], LDim);
    DrawArrow(ALink, LColor, LWidth);
  end;

  if LAnimation = flaParticles then
  begin
    LCount := EnsureRange(LStyle.ParticleCount, 1, 24);
    LSize := Max(LStyle.ParticleSize, 2) / 2;
    for I := 0 to LCount - 1 do
    begin
      LPhase := PosMod(ALink.Phase + I * LLength / LCount, LLength);
      if (LPhase < LFrom) or (LPhase > LTo) then
        Continue;
      LPoint := ALink.PointAt(LPhase);
      LColor := LStyle.ParticleColor;
      if (LColor = TAlphaColor.None) or (LColor = TAlphaColor.Default) then
      begin
        LColor := acFlowGradient(LStops, LPhase / LLength);
        if FDark then
          LColor := acFlowLerp(LColor, TAlphaColor.White, 0.4);
      end;
      FRender.FillEllipse(LPoint.X - LSize - 2.5, LPoint.Y - LSize - 2.5,
        LPoint.X + LSize + 2.5, LPoint.Y + LSize + 2.5, WithAlpha(LColor, 70));
      FRender.FillEllipse(LPoint.X - LSize, LPoint.Y - LSize, LPoint.X + LSize, LPoint.Y + LSize, LColor);
    end;
  end;

  // One-shot pulse: a bright band and a dot, eased from the source to the target.
  if ALink.PulseStart <> 0 then
  begin
    LPhase := acFlowEase(feInOut, (LNow - ALink.PulseStart) / Max(ALink.PulseDuration, 1)) * LLength;
    LBand := Min(90, LLength * 0.6);
    DrawLinkStroke(ALink.Points, ALink.Lengths, LStops, LWidth + 0.6,
      Max(LFrom, LPhase - LBand / 2), Min(LTo, LPhase + LBand / 2), 0, 0, 0,
      LPhase, LBand, TAlphaColor.None, 255);
    if (LPhase >= LFrom) and (LPhase <= LTo) then
    begin
      LPoint := ALink.PointAt(LPhase);
      LColor := acFlowGradient(LStops, LPhase / LLength);
      if FDark then
        LColor := acFlowLerp(LColor, TAlphaColor.White, 0.5);
      LSize := LWidth + 2.5;
      FRender.FillEllipse(LPoint.X - LSize - 3, LPoint.Y - LSize - 3, LPoint.X + LSize + 3, LPoint.Y + LSize + 3,
        WithAlpha(LColor, 70));
      FRender.FillEllipse(LPoint.X - LSize, LPoint.Y - LSize, LPoint.X + LSize, LPoint.Y + LSize, LColor);
    end;
  end;
end;

procedure TACLFlowDiagram.DrawLinkCaption(ALink: TACLFlowLink);
var
  LPoint: TPointF;
  LRect: TRect;
  LStops: TACLFlowColorArray;
  LWidth: Integer;
begin
  if (Length(ALink.Points) < 2) or IsCompact then
    Exit;
  LPoint := ALink.PointAt(ALink.Length / 2);
  LWidth := HandlerMeasureText(ALink.Caption, False) + 16;
  LRect := Rect(Round(LPoint.X) - LWidth div 2, Round(LPoint.Y) - 9,
    Round(LPoint.X) - LWidth div 2 + LWidth, Round(LPoint.Y) + 9);
  LStops := LinkStops(ALink);
  FillRound(RectFOf(LRect), 9, FColors[fciCard]);
  StrokeRound(RectFOf(LRect), 9, acFlowGradient(LStops, 0.5), 1);
  DrawText(ALink.Caption, LRect, FColors[fciText], fiSmall, taCenter, False);
end;

procedure TACLFlowDiagram.DrawDragLink;
const
  Steps = 28;
var
  A, B: TPointF;
  LColor: TACLFlowColorArray;
  LHandle, T, U: Single;
  LLengths: array of Single;
  LPoints: TACLFlowPointArray;
  I: Integer;
begin
  if FLinkPort = nil then
    Exit;
  if FLinkPort.Kind = fpkOutput then
  begin
    A := FLinkPort.Position;
    B := FLinkPos;
  end
  else
  begin
    A := FLinkPos;
    B := FLinkPort.Position;
  end;
  LHandle := EnsureRange(Abs(B.X - A.X) * 0.5, 30, 160);
  SetLength(LPoints, Steps + 1);
  SetLength(LLengths, Steps + 1);
  for I := 0 to Steps do
  begin
    T := I / Steps;
    U := 1 - T;
    LPoints[I] := TPointF.Create(
      U * U * U * A.X + 3 * U * U * T * (A.X + LHandle) + 3 * U * T * T * (B.X - LHandle) + T * T * T * B.X,
      U * U * U * A.Y + 3 * U * U * T * A.Y + 3 * U * T * T * B.Y + T * T * T * B.Y);
    if I = 0 then
      LLengths[I] := 0
    else
      LLengths[I] := LLengths[I - 1] + LPoints[I].Distance(LPoints[I - 1]);
  end;
  SetLength(LColor, 1);
  if FLinkTarget = nil then
    LColor[0] := FColors[fciAccent]
  else if FLinkTargetValid then
    LColor[0] := FColors[fciDone]
  else
    LColor[0] := FColors[fciFailed];
  DrawLinkStroke(LPoints, LLengths, LColor, 2, 0, LLengths[Steps], 7, 5, 0, 0, 0, TAlphaColor.None, 255);
  FRender.FillEllipse(FLinkPos.X - 4, FLinkPos.Y - 4, FLinkPos.X + 4, FLinkPos.Y + 4, LColor[0]);
end;

procedure TACLFlowDiagram.DrawDying(ALink: TDyingLink);
var
  LLengths: array of Single;
  T: Single;
  I: Integer;
begin
  T := 1 - EnsureRange((acFlowTicks - ALink.Start) / FFadeDuration, 0, 1);
  SetLength(LLengths, Length(ALink.Points));
  for I := 1 to High(LLengths) do
    LLengths[I] := LLengths[I - 1] + ALink.Points[I].Distance(ALink.Points[I - 1]);
  DrawLinkStroke(ALink.Points, LLengths, ALink.Colors, ALink.Width, 0, LLengths[High(LLengths)],
    0, 0, 0, 0, 0, TAlphaColor.None, Round(255 * acFlowEase(feOutCubic, T)));
end;

procedure TACLFlowDiagram.DrawMinimap;
var
  LColor: TAlphaColor;
  LLink: TACLFlowLink;
  LMap: TRect;
  LNode: TACLFlowNode;
  LOffset: TPointF;
  LRect: TRectF;
  LScale: Single;
  LSource, LTarget: TPointF;
  LClipData: TACL2DRenderRawData;
begin
  LMap := MinimapRect;
  FillRound(RectFOf(LMap), 6, FColors[fciCard]);
  StrokeRound(RectFOf(LMap), 6, FColors[fciBorder], 1);
  MinimapWorld(LScale, LOffset);
  if not FRender.Clip(LMap, LClipData) then
    Exit;
  try
    for LLink in FData.Links do
    begin
      LSource := LLink.Source.Position;
      LTarget := LLink.Target.Position;
      FRender.Line(LSource.X * LScale + LOffset.X, LSource.Y * LScale + LOffset.Y,
        LTarget.X * LScale + LOffset.X, LTarget.Y * LScale + LOffset.Y, WithAlpha(FColors[fciLink], 150), 1);
    end;
    for LNode in FData.Nodes do
    begin
      LRect := RectFOf(LNode.Bounds);
      if LNode.State <> fnsIdle then
        LColor := StateColor(LNode.State)
      else
        LColor := KindColor(LNode.Kind);
      FRender.FillRectangle(LRect.Left * LScale + LOffset.X, LRect.Top * LScale + LOffset.Y,
        LRect.Right * LScale + LOffset.X, LRect.Bottom * LScale + LOffset.Y, LColor);
      if LNode.Selected then
        FRender.DrawRectangle(LRect.Left * LScale + LOffset.X - 1, LRect.Top * LScale + LOffset.Y - 1,
          LRect.Right * LScale + LOffset.X + 1, LRect.Bottom * LScale + LOffset.Y + 1, FColors[fciText], 1);
    end;
    LRect := ViewWorldRect;
    FRender.FillRectangle(LRect.Left * LScale + LOffset.X, LRect.Top * LScale + LOffset.Y,
      LRect.Right * LScale + LOffset.X, LRect.Bottom * LScale + LOffset.Y, WithAlpha(FColors[fciAccent], 34));
    FRender.DrawRectangle(LRect.Left * LScale + LOffset.X, LRect.Top * LScale + LOffset.Y,
      LRect.Right * LScale + LOffset.X, LRect.Bottom * LScale + LOffset.Y, FColors[fciAccent], 1.5);
  finally
    FRender.ClipRestore(LClipData);
  end;
end;

{$ENDREGION}

end.
