////////////////////////////////////////////////////////////////////////////////
//
//  Project:   Artem's Controls Library aka ACL
//             v7.0
//
//  Purpose:   ChatView - a conversation with an assistant or an agent:
//             messages, thinking block, tool calls, task list, markdown
//
//  FPC:       Not tested
//
unit ACL.UI.Controls.ChatView;

{$I ACL.Config.inc}

interface

uses
  Messages,{$IFDEF ACL_FPC_WINDOWS} ACL.Utils.Messages,{$ENDIF}
{$IFDEF FPC}
  LCLIntf,
  LCLType,
{$ELSE}
  {Winapi.}Windows,
{$ENDIF}
  // System
  {System.}Classes,
  {System.}Generics.Collections,
  {System.}Math,
  {System.}SysUtils,
  {System.}Types,
  System.UITypes,
  // Vcl
  {Vcl.}Clipbrd,
  {Vcl.}Controls,
  {Vcl.}Graphics,
  {Vcl.}Forms,
  {Vcl.}Menus,
  {Vcl.}StdCtrls,
  // ACL
  ACL.Classes,
  ACL.Geometry,
  ACL.Geometry.Utils,
  ACL.Graphics,
  ACL.Graphics.Ex,
  ACL.Graphics.TextLayout,
  ACL.Timers,
  ACL.UI.Application,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.ScrollBar,
  ACL.UI.Menus,
  ACL.UI.Resources,
  ACL.Utils.Clipboard,
  ACL.Utils.Common,
  ACL.Utils.DPIAware,
  ACL.Utils.Shell,
  ACL.Utils.Strings;

type
  TACLChatView = class;
  TACLChatMessage = class;

  TACLChatRole = (crUser, crAssistant, crNotice, crError);
  TACLChatToolCallState = (ctsRunning, ctsDone, ctsFailed);
  TACLChatTodoState = (tdsPending, tdsInProgress, tdsDone);

{$REGION ' Markdown '}

  // The view does not parse the text of an assistant message itself: a provider does,
  // and tells the builder what it found. An application plugs its own parser by
  // implementing IACLChatMarkdownProvider (see TACLChatView.MarkdownProvider).

  TACLChatMarkdownBlockKind = (
    mbkParagraph,
    mbkHeading,   // ALevel: 1..6
    mbkListItem,  // ALevel: nesting from 0; AParam: the marker ("1." for a numbered item), empty for a bullet
    mbkCode,      // AParam: the language, may be empty. The text is taken as it is, styles are ignored
    mbkQuote,     // ALevel: nesting from 0
    mbkRule       // no text
  );
  TACLChatMarkdownStyle = (misBold, misItalic, misCode, misStrike);
  TACLChatMarkdownStyles = set of TACLChatMarkdownStyle;

  IACLChatMarkdownBuilder = interface
  ['{5B0A6C0E-7C55-4B5E-9D6B-3D0B8C0F4A11}']
    // Blocks do not nest: a list item of a deeper list is a block with a higher level.
    procedure BeginBlock(AKind: TACLChatMarkdownBlockKind; ALevel: Integer = 0; const AParam: string = '');
    // A run of text of the current block. ALink makes the run a hyperlink.
    procedure AddText(const AText: string; AStyles: TACLChatMarkdownStyles = []; const ALink: string = '');
    procedure AddLineBreak;
    procedure EndBlock;
  end;

  IACLChatMarkdownProvider = interface
  ['{0E5D3C0B-64A7-4B3F-A0C2-7E0C3A5B9D22}']
    // Called every time the text of a message changes, so also with a text that is still arriving.
    procedure Parse(const AText: string; const ABuilder: IACLChatMarkdownBuilder);
  end;

  { TACLChatMarkdownParser }

  // The default provider: paragraphs, # headings, - and 1. lists, > quotes, --- rules,
  // fenced code, **bold**, *italic*, `code`, [text](link).
  TACLChatMarkdownParser = class(TInterfacedObject, IACLChatMarkdownProvider)
  strict private
    class procedure ParseInline(const S: string; const ABuilder: IACLChatMarkdownBuilder);
  public
    procedure Parse(const AText: string; const ABuilder: IACLChatMarkdownBuilder);
  end;

{$ENDREGION}

  { TACLStyleChatView }

  // A colour that the skin does not define (empty value) is derived from
  // the text and background colours, so the view follows the dark and light themes.
  TACLStyleChatView = class(TACLStyleContent)
  protected
    procedure InitializeResources; override;
  published
    property ColorAccent: TACLResourceColor index 6 read GetColor write SetColor stored IsColorStored;
    property ColorCodeBackground: TACLResourceColor index 7 read GetColor write SetColor stored IsColorStored;
    property ColorCodeText: TACLResourceColor index 8 read GetColor write SetColor stored IsColorStored;
    property ColorError: TACLResourceColor index 9 read GetColor write SetColor stored IsColorStored;
    property ColorErrorBackground: TACLResourceColor index 10 read GetColor write SetColor stored IsColorStored;
    property ColorSuccess: TACLResourceColor index 11 read GetColor write SetColor stored IsColorStored;
    property ColorTextMuted: TACLResourceColor index 12 read GetColor write SetColor stored IsColorStored;
    property ColorUserBubble: TACLResourceColor index 13 read GetColor write SetColor stored IsColorStored;
    property ColorUserText: TACLResourceColor index 14 read GetColor write SetColor stored IsColorStored;
    property FontCaption: TACLResourceFont index 0 read GetFont write SetFont stored IsFontStored;
    property FontCode: TACLResourceFont index 1 read GetFont write SetFont stored IsFontStored;
    property FontText: TACLResourceFont index 2 read GetFont write SetFont stored IsFontStored;
    property FontTitle: TACLResourceFont index 3 read GetFont write SetFont stored IsFontStored;
  end;

  { TACLChatThinking }

  // The reasoning of the agent, above its answer. One line until the user opens it.
  TACLChatThinking = class
  strict private
    FActive: Boolean;
    FExpanded: Boolean;
    FMessage: TACLChatMessage;
    FSeconds: Integer;
    FSince: Int64;
    FText: string;

    procedure SetActive(AValue: Boolean);
    procedure SetExpanded(AValue: Boolean);
    procedure SetSeconds(AValue: Integer);
    procedure SetText(const AValue: string);
  private
    FHeaderRect: TRect;
    FLayout: TACLTextLayout;
    FTextRect: TRect;
  public
    constructor Create(AMessage: TACLChatMessage);
    destructor Destroy; override;
    procedure AppendText(const AChunk: string);
    function IsEmpty: Boolean;
    // True while the agent is thinking: the line glows and the seconds are counted.
    property Active: Boolean read FActive write SetActive;
    property Expanded: Boolean read FExpanded write SetExpanded;
    // Set when Active turns False; may be set by hand.
    property Seconds: Integer read FSeconds write SetSeconds;
    property Text: string read FText write SetText;
  end;

  { TACLChatToolCall }

  // One call of a tool by the agent: "read_file  src/main.pas  0.4 s".
  TACLChatToolCall = class
  strict private
    FDuration: Integer;
    FExpanded: Boolean;
    FInput: string;
    FMessage: TACLChatMessage;
    FName: string;
    FOutput: string;
    FShowAll: Boolean;
    FSince: Int64;
    FState: TACLChatToolCallState;
    FSummary: string;

    function GetDuration: Integer;
    procedure SetDuration(AValue: Integer);
    procedure SetExpanded(AValue: Boolean);
    procedure SetInput(const AValue: string);
    procedure SetName(const AValue: string);
    procedure SetOutput(const AValue: string);
    procedure SetShowAll(AValue: Boolean);
    procedure SetState(AValue: TACLChatToolCallState);
    procedure SetSummary(const AValue: string);
  private
    // 0 is the input, 1 the result.
    FBoxes: array[0..1] of TRect;
    FLabels: array[0..1] of TRect;
    FLayouts: array[0..1] of TACLTextLayout;
    FMoreRect: TRect;
    FRect: TRect;
    // A run of similar calls belongs to its first call, which does not change while the run grows.
    FRunCount: Integer;
    FRunExpanded: Boolean;
    FRunRect: TRect;
    procedure ReleaseLayouts;
  public
    constructor Create(AMessage: TACLChatMessage; const AName, ASummary: string);
    destructor Destroy; override;
    function CanExpand: Boolean;
    // Milliseconds. Counted from the creation of the call until its state leaves ctsRunning.
    property Duration: Integer read GetDuration write SetDuration;
    // Shows the input and the result under the line.
    property Expanded: Boolean read FExpanded write SetExpanded;
    property Input: string read FInput write SetInput;
    property Message: TACLChatMessage read FMessage;
    property Name: string read FName write SetName;
    property Output: string read FOutput write SetOutput;
    // False: a long input or result is cut after a few lines, with a "Show more" button.
    property ShowAll: Boolean read FShowAll write SetShowAll;
    property State: TACLChatToolCallState read FState write SetState;
    // The arguments in a few words, after the name.
    property Summary: string read FSummary write SetSummary;
  end;

  { TACLChatToolCallGroup }

  // The tool calls of one message. Once the message is no longer busy, two calls
  // or more fold into one line: "5 tool calls, 1 failed - 38 s" (with a middle dot).
  // More than TACLChatView.SimilarToolCallsThreshold calls in a row with the same name
  // show as one line, "read_file x 7" (with a multiplication sign), that the user can open.
  TACLChatToolCallGroup = class
  strict private
    FExpanded: Boolean;
    FItems: TObjectList<TACLChatToolCall>;
    FMessage: TACLChatMessage;

    function GetCount: Integer;
    function GetItem(AIndex: Integer): TACLChatToolCall;
    function GetRunExpanded(AIndex: Integer): Boolean;
    procedure SetExpanded(AValue: Boolean);
    procedure SetRunExpanded(AIndex: Integer; AValue: Boolean);
  private
    FHeaderRect: TRect;
    // The summed duration and the worst state of ACount calls from AFirst.
    procedure GetSummary(AFirst, ACount: Integer; out ADuration: Integer; out AState: TACLChatToolCallState);
    // AFirst must be the first call of its run. 1 when the call has a line of its own.
    function RunLength(AFirst: Integer): Integer;
  public
    constructor Create(AMessage: TACLChatMessage);
    destructor Destroy; override;
    function Add(const AName: string; const ASummary: string = ''): TACLChatToolCall;
    procedure Clear;
    function FailedCount: Integer;
    // The run of similar calls the call AIndex is in. False when the call has a line of its own:
    // AFirst is then AIndex and ACount is 1.
    function GetRun(AIndex: Integer; out AFirst, ACount: Integer): Boolean;
    function IndexOf(ACall: TACLChatToolCall): Integer;
    // True when the calls show as one line that the user can open.
    function IsCollapsible: Boolean;
    // True when each call has its own line.
    function ItemsVisible: Boolean;
    // Milliseconds: the sum of the durations of the calls.
    function TotalDuration: Integer;
    property Count: Integer read GetCount;
    property Expanded: Boolean read FExpanded write SetExpanded;
    property Items[Index: Integer]: TACLChatToolCall read GetItem; default;
    // Index is any call of a run: True shows the calls of the run under its line.
    property RunExpanded[Index: Integer]: Boolean read GetRunExpanded write SetRunExpanded;
  end;

  { TACLChatTodoItem }

  TACLChatTodoItem = class
  strict private
    FCaption: string;
    FMessage: TACLChatMessage;
    FState: TACLChatTodoState;

    procedure SetCaption(const AValue: string);
    procedure SetState(AValue: TACLChatTodoState);
  private
    FRect: TRect;
  public
    constructor Create(AMessage: TACLChatMessage; const ACaption: string; AState: TACLChatTodoState);
    property Caption: string read FCaption write SetCaption;
    property State: TACLChatTodoState read FState write SetState;
  end;

  { TACLChatTodoList }

  // The task list of the agent: "Tasks  2 of 5" and one line per task, updated in place.
  TACLChatTodoList = class
  strict private
    FItems: TObjectList<TACLChatTodoItem>;
    FMessage: TACLChatMessage;

    function GetCount: Integer;
    function GetItem(AIndex: Integer): TACLChatTodoItem;
  private
    FHeaderRect: TRect;
  public
    constructor Create(AMessage: TACLChatMessage);
    destructor Destroy; override;
    function Add(const ACaption: string; AState: TACLChatTodoState = tdsPending): TACLChatTodoItem;
    procedure Clear;
    function DoneCount: Integer;
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TACLChatTodoItem read GetItem; default;
  end;

  { TACLChatBlock }

  TACLChatBlockKind = (cbkText, cbkListItem, cbkCode, cbkQuote, cbkRule);

  // A piece of a message's text. The rectangles are relative to the top-left corner of the message.
  TACLChatBlock = class
  public
    Bounds: TRect;
    Box: TRect;
    CopyRect: TRect;
    Kind: TACLChatBlockKind;
    Layout: TACLTextLayout;
    Marker: string;
    MarkerRect: TRect;
    Source: string;
    destructor Destroy; override;
  end;

  { TACLChatMessage }

  TACLChatMessage = class
  strict private
    FBusy: Boolean;
    FBusySince: Int64;
    FCanRetry: Boolean;
    FCaption: string;
    FOwner: TACLChatView;
    FRole: TACLChatRole;
    FStatus: string;
    FTag: NativeInt;
    FText: string;
    FThinking: TACLChatThinking;
    FTodo: TACLChatTodoList;
    FToolCalls: TACLChatToolCallGroup;

    procedure SetBusy(AValue: Boolean);
    procedure SetCanRetry(AValue: Boolean);
    procedure SetCaption(const AValue: string);
    procedure SetStatus(const AValue: string);
    procedure SetText(const AValue: string);
  private
    FBlocks: TObjectList<TACLChatBlock>;
    FBoxRect: TRect;
    FBusyRect: TRect;
    FCaptionRect: TRect;
    FCopyRect: TRect;
    FHeight: Integer;
    FRetryRect: TRect;
    FTop: Integer;
    FValid: Boolean;

    procedure Changed(ALayout: Boolean = True);
    function HasAnimation: Boolean;
  public
    constructor Create(AOwner: TACLChatView; ARole: TACLChatRole);
    destructor Destroy; override;
    procedure AppendText(const AChunk: string);
    // Seconds since Busy was set.
    function ElapsedSeconds: Integer;
    //# Properties
    // While True the message shows the typing indicator, the glowing Status and the elapsed time.
    property Busy: Boolean read FBusy write SetBusy;
    // Error messages only: shows the "Retry" button.
    property CanRetry: Boolean read FCanRetry write SetCanRetry;
    // Assistant messages only: the small line above the text, such as "Claude Code".
    property Caption: string read FCaption write SetCaption;
    property Owner: TACLChatView read FOwner;
    property Role: TACLChatRole read FRole;
    property Status: string read FStatus write SetStatus;
    property Tag: NativeInt read FTag write FTag;
    property Text: string read FText write SetText;
    // Assistant messages only: shown in this order above the text.
    property Thinking: TACLChatThinking read FThinking;
    property ToolCalls: TACLChatToolCallGroup read FToolCalls;
    property Todo: TACLChatTodoList read FTodo;
  end;

  { TACLChatHitTest }

  TACLChatHitKind = (chkNone, chkMessage, chkCopy, chkCopyCode, chkRetry, chkThinkingToggle,
    chkGroupToggle, chkToolToggle, chkToolMore, chkLink, chkSuggestion, chkJump, chkToolRunToggle);

  TACLChatHitTest = record
    Kind: TACLChatHitKind;
    Message: TACLChatMessage;
    // The block of the text, the tool call (for chkToolRunToggle the first call of the run)
    // or the suggestion, by Kind; -1 if none.
    Index: Integer;
    Link: string;
    function IsClickable: Boolean;
    procedure Reset;
    function SameAs(const AValue: TACLChatHitTest): Boolean;
  end;

  // The texts the view shows by itself: assign Captions[...] to translate them.
  TACLChatCaption = (
    ccpCopied,          // Copied
    ccpCopy,            // Copy
    ccpCopyAll,         // Copy the conversation
    ccpCopyCode,        // Copy the code
    ccpInput,           // Input
    ccpNewMessages,     // New messages
    ccpResult,          // Result
    ccpRetry,           // Retry
    ccpShowLess,        // Show less
    ccpShowMore,        // Show more
    ccpThinking,        // Thinking...
    ccpThought,         // Thought
    ccpThoughtFor,      // Thought for %d s
    ccpTodo,            // Tasks
    ccpTodoSummary,     // %d of %d
    ccpToolCalls,       // %d tool calls
    ccpToolCallsFailed  // %d failed
  );

  TACLChatMessageEvent = procedure (Sender: TObject; AMessage: TACLChatMessage) of object;
  TACLChatCopyEvent = procedure (Sender: TObject; AMessage: TACLChatMessage; var AText: string) of object;
  // Called with the filled context menu right before it is shown: restyle it or add items.
  TACLChatPopupMenuEvent = procedure (Sender: TObject; AMenu: TACLPopupMenu) of object;
  TACLChatLinkEvent = procedure (Sender: TObject; const ALink: string; var AHandled: Boolean) of object;
  TACLChatSuggestionEvent = procedure (Sender: TObject; AIndex: Integer; const AText: string) of object;

  { TACLChatView }

  TACLChatView = class(TACLCustomControl)
  protected type
    TColorId = (ccBackground, ccText, ccMuted, ccAccent, ccUserBubble, ccUserText,
      ccCodeBack, ccCodeText, ccInlineCode, ccError, ccErrorBack, ccSuccess, ccBorder, ccHover);
    TFontId = (cfText, cfUser, cfNotice, cfError, cfCode, cfSmall, cfTitle);
    TDrawPass = (dpShapes, dpText);
  public const
    DefaultCaptions: array[TACLChatCaption] of string = ('Copied', 'Copy', 'Copy the conversation',
      'Copy the code', 'Input', 'New messages', 'Result', 'Retry', 'Show less', 'Show more',
      'Thinking...', 'Thought', 'Thought for %d s', 'Tasks', '%d of %d', '%d tool calls', '%d failed');
    // Lines of an input or a result shown before "Show more".
    ToolCallPreviewLines = 6;
    DefaultSimilarToolCallsThreshold = 3;
  strict private const
    AnimationInterval = 40;
    BubbleMaxWidthPercent = 80;
    CopiedFeedbackTime = 1500;
    ElapsedDelay = 3;
  strict private
    FBorders: TACLBorders;
    FCaptions: array[TACLChatCaption] of string;
    FColors: array[TColorId] of TAlphaColor;
    FContentHeight: Integer;
    FCopied: TACLChatHitTest;
    FCopiedUntil: Int64;
    FEmptyChips: array of TRect;
    FEmptyHint: string;
    FEmptyHintRect: TRect;
    FEmptyTitle: string;
    FEmptyTitleRect: TRect;
    FFocusedMessage: TACLChatMessage;
    FFonts: array[TFontId] of TFont;
    FGroupSimilarToolCalls: Boolean;
    FHasNewContent: Boolean;
    FHot: TACLChatHitTest;
    FInLayout: Boolean;
    FLayoutPending: Boolean;
    FLayoutWidth: Integer;
    FMarkdownProvider: IACLChatMarkdownProvider;
    FMenu: TACLPopupMenu;
    FMenuTarget: TACLChatHitTest;
    FMessages: TObjectList<TACLChatMessage>;
    FPressed: TACLChatHitTest;
    FScrollBar: TACLScrollBar;
    FScrollPos: Integer;
    FSimilarToolCallsThreshold: Integer;
    FStickToBottom: Boolean;
    FStyle: TACLStyleChatView;
    FStyleScrollBox: TACLStyleScrollBox;
    FSuggestions: TStringList;
    FTimer: TACLTimer;
    FUpdateCount: Integer;

    FOnCopy: TACLChatCopyEvent;
    FOnPopupMenu: TACLChatPopupMenuEvent;
    FOnLinkClick: TACLChatLinkEvent;
    FOnRetry: TACLChatMessageEvent;
    FOnSuggestionClick: TACLChatSuggestionEvent;

    function GetCaption(AIndex: TACLChatCaption): string;
    function GetMessage(AIndex: Integer): TACLChatMessage;
    function GetMessageCount: Integer;
    function GetSuggestions: TStrings;
    procedure SetBorders(AValue: TACLBorders);
    procedure SetCaption(AIndex: TACLChatCaption; const AValue: string);
    procedure SetEmptyHint(const AValue: string);
    procedure SetEmptyTitle(const AValue: string);
    procedure SetFocusedMessage(AValue: TACLChatMessage);
    procedure SetGroupSimilarToolCalls(AValue: Boolean);
    procedure SetSimilarToolCallsThreshold(AValue: Integer);
    procedure SetMarkdownProvider(const AValue: IACLChatMarkdownProvider);
    procedure SetStyle(AValue: TACLStyleChatView);
    procedure SetStyleScrollBox(AValue: TACLStyleScrollBox);
    procedure SetSuggestions(AValue: TStrings);
    //# Handlers
    procedure HandlerMenuClick(Sender: TObject);
    procedure HandlerScroll(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: Integer);
    procedure HandlerSuggestionsChanged(Sender: TObject);
    procedure HandlerTimer(Sender: TObject);
    //# Messages
    procedure CMHintShow(var Message: TCMHintShow); message CM_HINTSHOW;
    procedure CMMouseLeave(var Message: TMessage); message CM_MOUSELEAVE;
    procedure WMGetDlgCode(var Message: TWMGetDlgCode); message WM_GETDLGCODE;
  protected
    //# Layout
    procedure CalculateEmptyState(const AView: TRect);
    procedure CalculateMessage(AMessage: TACLChatMessage; AWidth: Integer);
    function ButtonSize(const ACaption: string): TSize;
    function CopyButtonSize: TSize;
    function GetContentRect: TRect;
    function GetGroupCaption(AGroup: TACLChatToolCallGroup): string;
    function GetJumpRect: TRect;
    function GetMaxScrollPos: Integer;
    function GetMessageOrigin(AMessage: TACLChatMessage): TPoint;
    function GetMessageRect(AMessage: TACLChatMessage): TRect;
    function GetThinkingCaption(AThinking: TACLChatThinking): string;
    function IsCopyVisible(AMessage: TACLChatMessage): Boolean;
    function IsJumpVisible: Boolean;
    procedure InvalidateLayout;
    procedure MessageChanged(AMessage: TACLChatMessage; ALayout: Boolean);
    function RowHeight: Integer;
    function Scale(AValue: Integer): Integer;
    procedure SetScrollPos(AValue: Integer; AByUser: Boolean);
    procedure UpdateAnimation;
    procedure UpdateLayout;
    procedure UpdateResources;
    procedure UpdateScrollBar;
    //# Drawing
    procedure DrawBusy(AMessage: TACLChatMessage; const AOrigin: TPoint; APass: TDrawPass);
    procedure DrawButton(const R: TRect; const ACaption: string;
      const AHitTest: TACLChatHitTest; ABordered: Boolean; APass: TDrawPass);
    procedure DrawChevron(const R: TRect; AExpanded: Boolean);
    procedure DrawEmptyState(APass: TDrawPass);
    procedure DrawJumpButton(APass: TDrawPass);
    procedure DrawLayout(ALayout: TACLTextLayout; const R: TRect);
    procedure DrawMessage(AMessage: TACLChatMessage; APass: TDrawPass);
    procedure DrawRoundRect(const R: TRect; ARadius: Integer; AFill, AStroke: TAlphaColor);
    procedure DrawCopyButton(const R: TRect; const AHitTest: TACLChatHitTest; APass: TDrawPass);
    procedure DrawStateIcon(const R: TRect; AState: TACLChatToolCallState; AAnimated: Boolean);
    procedure DrawTextLine(const S: string; const R: TRect; AFont: TFontId;
      AColor: TColorId; AAlignment: TAlignment = taLeftJustify);
    procedure DrawThinking(AMessage: TACLChatMessage; const AOrigin: TPoint; APass: TDrawPass);
    procedure DrawTodo(AMessage: TACLChatMessage; const AOrigin: TPoint; APass: TDrawPass);
    procedure DrawToolCalls(AMessage: TACLChatMessage; const AOrigin: TPoint; APass: TDrawPass);
    function PenWidth: Single;
    //# Actions
    function CalculateHitTest(const P: TPoint): TACLChatHitTest;
    procedure DoClick(const AHitTest: TACLChatHitTest);
    procedure DoLinkClick(const ALink: string); virtual;
    procedure DoRetry(AMessage: TACLChatMessage); virtual;
    procedure DoSuggestionClick(AIndex: Integer); virtual;
    procedure SetCopied(const AHitTest: TACLChatHitTest);
    procedure ShowContextMenu(const AScreenPoint: TPoint; const AHitTest: TACLChatHitTest);
    procedure UpdateHotTrack; overload;
    procedure UpdateHotTrack(const P: TPoint); overload;
    //# TACLCustomControl
    procedure BoundsChanged; override;
    function CreatePadding: TACLPadding; override;
    procedure DoContextPopup(MousePos: TPoint; var Handled: Boolean); override;
    procedure FocusChanged; override;
    function GetContentOffset: TRect; override;
    procedure KeyDown(var Key: Word; Shift: TShiftState); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    function MouseWheel(Direction: TACLMouseWheelDirection;
      Shift: TShiftState; const MousePos: TPoint): Boolean; override;
    procedure Paint; override;
    procedure ResourceChanged; override;
    procedure SetTargetDPI(AValue: Integer); override;
    procedure UpdateTransparency; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    //# Messages
    function AddMessage(ARole: TACLChatRole; const AText: string = '';
      const ACaption: string = ''): TACLChatMessage;
    procedure Clear;
    procedure DeleteMessage(AMessage: TACLChatMessage);
    function IndexOf(AMessage: TACLChatMessage): Integer;
    function LastMessage: TACLChatMessage;
    //# Streaming: shortcuts to the message and its parts
    procedure AppendText(AMessage: TACLChatMessage; const AChunk: string);
    function AddToolCall(AMessage: TACLChatMessage; const AName: string;
      const ASummary: string = ''): TACLChatToolCall;
    procedure SetToolCallState(ACall: TACLChatToolCall;
      AState: TACLChatToolCallState; const AOutput: string = '');
    procedure SetBusy(AMessage: TACLChatMessage; ABusy: Boolean; const AStatus: string = '');
    //# Updates
    procedure BeginUpdate;
    procedure EndUpdate;
    //# Clipboard
    procedure CopyAll;
    procedure CopyCode(AMessage: TACLChatMessage; ABlockIndex: Integer);
    procedure CopyMessage(AMessage: TACLChatMessage);
    function GetConversationText: string;
    //# Scrolling
    function IsAtBottom: Boolean;
    procedure MakeVisible(AMessage: TACLChatMessage);
    procedure ScrollToBottom;
    //# Properties
    function HitTest(const P: TPoint): TACLChatHitTest;
    property Captions[Index: TACLChatCaption]: string read GetCaption write SetCaption;
    property FocusedMessage: TACLChatMessage read FFocusedMessage write SetFocusedMessage;
    // nil: the built-in TACLChatMarkdownParser.
    property MarkdownProvider: IACLChatMarkdownProvider read FMarkdownProvider write SetMarkdownProvider;
    property MessageCount: Integer read GetMessageCount;
    property Messages[Index: Integer]: TACLChatMessage read GetMessage; default;
  published
    property Borders: TACLBorders read FBorders write SetBorders default acAllBorders;
    // Shown while there is no message.
    property EmptyHint: string read FEmptyHint write SetEmptyHint;
    property EmptyTitle: string read FEmptyTitle write SetEmptyTitle;
    property FocusOnClick default True;
    // More than SimilarToolCallsThreshold calls in a row with the same name show as one line.
    property GroupSimilarToolCalls: Boolean read FGroupSimilarToolCalls
      write SetGroupSimilarToolCalls default True;
    property Padding;
    property ResourceCollection;
    property SimilarToolCallsThreshold: Integer read FSimilarToolCallsThreshold
      write SetSimilarToolCallsThreshold default DefaultSimilarToolCallsThreshold;
    property Style: TACLStyleChatView read FStyle write SetStyle;
    property StyleScrollBox: TACLStyleScrollBox read FStyleScrollBox write SetStyleScrollBox;
    // Shown as buttons while there is no message.
    property Suggestions: TStrings read GetSuggestions write SetSuggestions;
    property TabStop default True;
    property Transparent;
    //# Events
    property OnCopy: TACLChatCopyEvent read FOnCopy write FOnCopy;
    property OnLinkClick: TACLChatLinkEvent read FOnLinkClick write FOnLinkClick;
    property OnPopupMenu: TACLChatPopupMenuEvent read FOnPopupMenu write FOnPopupMenu;
    property OnRetry: TACLChatMessageEvent read FOnRetry write FOnRetry;
    property OnSuggestionClick: TACLChatSuggestionEvent read FOnSuggestionClick write FOnSuggestionClick;
  end;

// Drawing shared with the standalone controls (ACL.UI.Controls.ChatControls).

// False when the user turned the animations of the system off (SPI_GETCLIENTAREAANIMATION).
function acChatAnimationsEnabled: Boolean;
function acChatBlend(AColor, ABackground: TAlphaColor; AWeight: Byte): TAlphaColor;
// A clock in milliseconds: animations are computed from it, not from the number of timer ticks.
function acChatTicks: Int64;
// Three dots that swell and rise in turn. The render must be between BeginPaint and EndPaint.
procedure acChatDrawTypingDots(ARender: TACL2DRender; const R: TRect;
  AColor, ABackground: TAlphaColor; ATargetDpi: Integer; ATime: Int64; AAnimated: Boolean);
function acChatTypingDotsWidth(ATargetDpi: Integer): Integer;
// One line of text with a soft highlight that sweeps from left to right.
// Returns the width of the text.
function acChatDrawGlowText(ACanvas: TCanvas; const S: string; const R: TRect;
  AFont: TFont; ABase, AGlow: TColor; ATime: Int64; AAnimated: Boolean): Integer;

implementation

const
  LayoutMaxHeight = 1 shl 24;
  // "[" starts a tag for TACLTextLayout and there is no escape sequence. A second "[" right
  // after it ends the scan for the tag, and an empty pair of tags changes nothing.
  BracketEscaped = '[[s][/s]';
  BracketEscapedInStrike = '[[/s][s]';
  // The sources are ASCII: a middle dot and a multiplication sign.
  DurationSeparator = ' '#$00B7' ';
  RunCountPrefix = #$00D7' ';

type
  TChatLayoutAccess = class(TACLTextLayout);
  TChatSpanAccess = class(TACLTextLayoutBlockSpan);

  TMarkdownItem = record
    Kind: TACLChatMarkdownBlockKind;
    Level: Integer;
    Param: string;
    Text: string;
  end;

  { TChatMarkdownBuilder }

  // Collects the blocks a provider reports; the runs of text become the tags of TACLTextLayout.
  TChatMarkdownBuilder = class(TInterfacedObject, IACLChatMarkdownBuilder)
  strict private
    FCodeTag: string;
    FCurrent: TMarkdownItem;
    FOpen: Boolean;
  public
    Items: TList<TMarkdownItem>;
    constructor Create(ACodeBackground: TAlphaColor);
    destructor Destroy; override;
    // IACLChatMarkdownBuilder
    procedure BeginBlock(AKind: TACLChatMarkdownBlockKind; ALevel: Integer = 0; const AParam: string = '');
    procedure AddText(const AText: string; AStyles: TACLChatMarkdownStyles = []; const ALink: string = '');
    procedure AddLineBreak;
    procedure EndBlock;
  end;

function acChatAnimationsEnabled: Boolean;
{$IFDEF MSWINDOWS}
var
  LValue: LongBool;
begin
  LValue := True;
  // SPI_GETCLIENTAREAANIMATION
  if not SystemParametersInfo($1042, 0, @LValue, 0) then
    LValue := True;
  Result := LValue;
end;
{$ELSE}
begin
  Result := True;
end;
{$ENDIF}

function acChatBlend(AColor, ABackground: TAlphaColor; AWeight: Byte): TAlphaColor;
begin
  Result := TAlphaColor.FromARGB(MaxByte,
    (AColor.R * AWeight + ABackground.R * (MaxByte - AWeight)) div MaxByte,
    (AColor.G * AWeight + ABackground.G * (MaxByte - AWeight)) div MaxByte,
    (AColor.B * AWeight + ABackground.B * (MaxByte - AWeight)) div MaxByte);
end;

function acChatTicks: Int64;
begin
  Result := Round(Now * MSecsPerDay);
end;

function acChatTypingDotsWidth(ATargetDpi: Integer): Integer;
begin
  Result := 3 * dpiApply(6, ATargetDpi) + 2 * dpiApply(4, ATargetDpi);
end;

procedure acChatDrawTypingDots(ARender: TACL2DRender; const R: TRect;
  AColor, ABackground: TAlphaColor; ATargetDpi: Integer; ATime: Int64; AAnimated: Boolean);
const
  Period = 1200;
var
  LCenter: Integer;
  LDot: Integer;
  LLeft: Integer;
  LLevel: Single;
  LRise: Single;
  I: Integer;
begin
  LDot := dpiApply(6, ATargetDpi);
  LCenter := (R.Top + R.Bottom) div 2;
  for I := 0 to 2 do
  begin
    if AAnimated then
      LLevel := Max(0, Sin(2 * Pi * Frac((ATime mod Period) / Period - I * 0.16 + 1)))
    else
      LLevel := 0.5;
    LRise := 0;
    if AAnimated then
      LRise := LLevel * dpiApply(3, ATargetDpi);
    LLeft := R.Left + I * (LDot + dpiApply(4, ATargetDpi));
    ARender.FillEllipse(LLeft, LCenter - LDot / 2 - LRise, LLeft + LDot, LCenter + LDot / 2 - LRise,
      acChatBlend(AColor, ABackground, 90 + Round(165 * LLevel)));
  end;
end;

function acChatDrawGlowText(ACanvas: TCanvas; const S: string; const R: TRect;
  AFont: TFont; ABase, AGlow: TColor; ATime: Int64; AAnimated: Boolean): Integer;
const
  Period = 1800;
  Steps = 3;
var
  LBand: TRect;
  LBandWidth: Integer;
  LBase, LGlow: TAlphaColor;
  LRegion: TRegionHandle;
  LSize: TSize;
  LText: TRect;
  I, X: Integer;
begin
  Result := 0;
  if (S = '') or R.IsEmpty then
    Exit;
  ACanvas.SetScaledFont(AFont);
  ACanvas.Brush.Style := bsClear;
  ACanvas.Font.Color := ABase;
  acTextDraw(ACanvas, S, R, taLeftJustify, taVerticalCenter, True);
  LSize := acTextSize(ACanvas, S);
  Result := Min(LSize.cx, R.Width);
  if not AAnimated then
    Exit;

  // The same text is drawn again in brighter colours, each time through a narrower
  // window: three plain calls give a highlight with soft edges.
  LText := R;
  LText.Right := LText.Left + Result;
  LBandWidth := Max(LText.Width div 2, 3 * LSize.cy);
  X := LText.Left - LBandWidth + MulDiv(LText.Width + LBandWidth, ATime mod Period, Period);
  LBase := TAlphaColor.FromColor(ABase);
  LGlow := TAlphaColor.FromColor(AGlow);
  for I := 1 to Steps do
  begin
    LBand := Rect(X + (I - 1) * LBandWidth div (2 * Steps), LText.Top,
      X + LBandWidth - (I - 1) * LBandWidth div (2 * Steps), LText.Bottom);
    LBand.Intersect(LText);
    if acStartClippedDraw(ACanvas, LBand, LRegion) then
    try
      ACanvas.Font.Color := acChatBlend(LGlow, LBase, MaxByte * I div Steps).ToColor;
      acTextDraw(ACanvas, S, R, taLeftJustify, taVerticalCenter, True);
    finally
      acEndClippedDraw(ACanvas, LRegion);
    end;
  end;
end;

function ChatIsDark(AColor: TAlphaColor): Boolean;
begin
  Result := (AColor.R * 299 + AColor.G * 587 + AColor.B * 114) div 1000 < 128;
end;

function ChatShift(const R: TRect; const P: TPoint): TRect;
begin
  Result := Rect(R.Left + P.X, R.Top + P.Y, R.Right + P.X, R.Bottom + P.Y);
end;

function ChatPos(AChar: Char; const S: string; AOffset: Integer): Integer;
var
  I: Integer;
begin
  // The search stops at the end of the line.
  Result := 0;
  for I := AOffset to Length(S) do
  begin
    if (S[I] = #13) or (S[I] = #10) then
      Exit;
    if S[I] = AChar then
      Exit(I);
  end;
end;

function ChatDuration(AMilliseconds: Integer): string;
begin
  if AMilliseconds < 10000 then
    Result := Format('%.1f s', [AMilliseconds / 1000])
  else
    Result := Format('%d s', [AMilliseconds div 1000]);
end;

// The first lines of a text; ATruncated tells whether something was left out.
function ChatPreview(const S: string; AMaxLines: Integer; out ATruncated: Boolean): string;
const
  MaxLineLength = 400;
var
  LCount: Integer;
  I: Integer;
begin
  LCount := 1;
  for I := 1 to Length(S) do
  begin
    if S[I] = #10 then
      Inc(LCount);
    if (LCount > AMaxLines) or (I > AMaxLines * MaxLineLength) then
    begin
      ATruncated := True;
      Exit(TrimRight(Copy(S, 1, I - 1)));
    end;
  end;
  ATruncated := False;
  Result := S;
end;

// TACLTextLayout makes a block of its own of each "(", ")", "[" and "]" and may start a new
// line before any block, so a "(" could end a line and a ")" start one. A span is kept on one
// line: this joins each bracket with what touches it into one span. Call it after SetText.
procedure ChatGlueBrackets(ALayout: TACLTextLayout);
var
  LBlocks: TACLTextLayoutBlockList;

  function IsContent(AIndex: Integer): Boolean;
  begin
    Result := (LBlocks[AIndex] is TACLTextLayoutBlockText) or (LBlocks[AIndex] is TACLTextLayoutBlockSpan);
  end;

  function IsBracket(AIndex: Integer): Boolean;
  var
    LBlock: TACLTextLayoutBlock;
  begin
    LBlock := LBlocks[AIndex];
    Result := (LBlock is TACLTextLayoutBlockText) and (LBlock.Length = 1) and
      CharInSet(LBlock.PositionInText^, ['(', ')', '[', ']']);
  end;

var
  LBlock: TACLTextLayoutBlock;
  LChild: TACLTextLayoutBlock;
  LGroup: TACLTextLayoutBlockList;
  LLast: Integer;
  I, J: Integer;
begin
  LBlocks := TChatLayoutAccess(ALayout).FBlocks;
  LGroup := TACLTextLayoutBlockList.Create(False);
  try
    I := 0;
    while I < LBlocks.Count do
    begin
      if not IsContent(I) then
      begin
        Inc(I);
        Continue;
      end;
      // From I to LLast: texts and spans with nothing but style marks between them,
      // where each pair has a bracket on one side.
      LLast := I;
      repeat
        J := LLast + 1;
        while (J < LBlocks.Count) and (LBlocks[J] is TACLTextLayoutBlockStyle) do
          Inc(J);
        if (J >= LBlocks.Count) or not IsContent(J) or not (IsBracket(LLast) or IsBracket(J)) then
          Break;
        LLast := J;
      until False;

      if LLast > I then
      begin
        for J := I to LLast do
        begin
          LBlock := LBlocks.ExtractAt(I);
          if LBlock is TACLTextLayoutBlockSpan then
          begin
            // A span in a span is not something the layout makes: its blocks move up.
            for LChild in TACLTextLayoutBlockSpan(LBlock).Blocks do
              LGroup.Add(LChild);
            TChatSpanAccess(LBlock).FBlocks := nil;
            LBlock.Free;
          end
          else
            LGroup.Add(LBlock);
        end;
        LBlocks.Insert(I, TACLTextLayoutBlockSpan.Create(LGroup));
        LGroup.Count := 0;
      end;
      Inc(I);
    end;
  finally
    LGroup.Free;
  end;
end;

{ TChatMarkdownBuilder }

constructor TChatMarkdownBuilder.Create(ACodeBackground: TAlphaColor);
begin
  Items := TList<TMarkdownItem>.Create;
  FCodeTag := Format('[backcolor=#%.2x%.2x%.2x]',
    [ACodeBackground.R, ACodeBackground.G, ACodeBackground.B]);
end;

destructor TChatMarkdownBuilder.Destroy;
begin
  FreeAndNil(Items);
  inherited;
end;

procedure TChatMarkdownBuilder.AddLineBreak;
begin
  if FOpen then
    FCurrent.Text := FCurrent.Text + sLineBreak;
end;

procedure TChatMarkdownBuilder.AddText(const AText: string;
  AStyles: TACLChatMarkdownStyles; const ALink: string);
var
  LText: string;
begin
  // Text outside a block is a paragraph of its own.
  if not FOpen then
    BeginBlock(mbkParagraph);
  if FCurrent.Kind = mbkCode then
  begin
    FCurrent.Text := FCurrent.Text + AText;
    Exit;
  end;
  if misStrike in AStyles then
    LText := '[s]' + StringReplace(AText, '[', BracketEscapedInStrike, [rfReplaceAll]) + '[/s]'
  else
    LText := StringReplace(AText, '[', BracketEscaped, [rfReplaceAll]);
  if misCode in AStyles then
    LText := FCodeTag + LText + '[/backcolor]';
  if misBold in AStyles then
    LText := '[b]' + LText + '[/b]';
  if misItalic in AStyles then
    LText := '[i]' + LText + '[/i]';
  if (ALink <> '') and (Pos(']', ALink) = 0) and (Pos('[', ALink) = 0) then
    LText := '[url=' + ALink + ']' + LText + '[/url]';
  FCurrent.Text := FCurrent.Text + LText;
end;

procedure TChatMarkdownBuilder.BeginBlock(AKind: TACLChatMarkdownBlockKind;
  ALevel: Integer; const AParam: string);
begin
  EndBlock;
  FCurrent.Kind := AKind;
  FCurrent.Level := Max(ALevel, 0);
  FCurrent.Param := AParam;
  FCurrent.Text := '';
  FOpen := True;
end;

procedure TChatMarkdownBuilder.EndBlock;
begin
  if FOpen then
  begin
    FOpen := False;
    if (FCurrent.Text <> '') or (FCurrent.Kind in [mbkRule, mbkCode]) then
      Items.Add(FCurrent);
  end;
end;

{ TACLChatMarkdownParser }

procedure TACLChatMarkdownParser.Parse(const AText: string; const ABuilder: IACLChatMarkdownBuilder);
var
  LCode: string;
  LLine: string;
  LLines: TStringList;
  LParagraph: string;
  LTrimmed: string;
  I, J: Integer;

  procedure Add(AKind: TACLChatMarkdownBlockKind; const AValue: string;
    ALevel: Integer = 0; const AParam: string = '');
  begin
    ABuilder.BeginBlock(AKind, ALevel, AParam);
    ParseInline(AValue, ABuilder);
    ABuilder.EndBlock;
  end;

  procedure FlushParagraph;
  begin
    if LParagraph <> '' then
      Add(mbkParagraph, LParagraph);
    LParagraph := '';
  end;

begin
  LParagraph := '';
  LLines := TStringList.Create;
  try
    LLines.Text := AText;
    I := 0;
    while I < LLines.Count do
    begin
      LLine := LLines[I];
      LTrimmed := TrimLeft(LLine);
      Inc(I);

      if Copy(LTrimmed, 1, 3) = '```' then
      begin
        FlushParagraph;
        LCode := '';
        // No closing fence yet (the text is still arriving): the rest is code.
        J := I;
        while (I < LLines.Count) and (Copy(TrimLeft(LLines[I]), 1, 3) <> '```') do
        begin
          if I > J then
            LCode := LCode + sLineBreak;
          LCode := LCode + LLines[I];
          Inc(I);
        end;
        Inc(I);
        ABuilder.BeginBlock(mbkCode, 0, Trim(Copy(LTrimmed, 4, MaxInt)));
        ABuilder.AddText(LCode);
        ABuilder.EndBlock;
        Continue;
      end;

      if LTrimmed = '' then
      begin
        FlushParagraph;
        Continue;
      end;

      if (LTrimmed = '---') or (LTrimmed = '***') or (LTrimmed = '___') then
      begin
        FlushParagraph;
        ABuilder.BeginBlock(mbkRule);
        ABuilder.EndBlock;
        Continue;
      end;

      if LTrimmed[1] = '>' then
      begin
        FlushParagraph;
        Add(mbkQuote, TrimLeft(Copy(LTrimmed, 2, MaxInt)));
        Continue;
      end;

      if (Length(LTrimmed) > 2) and CharInSet(LTrimmed[1], ['-', '*', '+']) and (LTrimmed[2] = ' ') then
      begin
        FlushParagraph;
        Add(mbkListItem, Copy(LTrimmed, 3, MaxInt), (Length(LLine) - Length(LTrimmed)) div 2);
        Continue;
      end;

      J := 1;
      while (J <= Length(LTrimmed)) and CharInSet(LTrimmed[J], ['0'..'9']) do
        Inc(J);
      if (J > 1) and (J <= 4) and (J < Length(LTrimmed)) and
        CharInSet(LTrimmed[J], ['.', ')']) and (LTrimmed[J + 1] = ' ') then
      begin
        FlushParagraph;
        Add(mbkListItem, Copy(LTrimmed, J + 2, MaxInt),
          (Length(LLine) - Length(LTrimmed)) div 2, Copy(LTrimmed, 1, J - 1) + '.');
        Continue;
      end;

      if LTrimmed[1] = '#' then
      begin
        J := 1;
        while (J <= Length(LTrimmed)) and (LTrimmed[J] = '#') do
          Inc(J);
        if (J <= 7) and (J <= Length(LTrimmed)) and (LTrimmed[J] = ' ') then
        begin
          FlushParagraph;
          Add(mbkHeading, Copy(LTrimmed, J + 1, MaxInt), J - 1);
          Continue;
        end;
      end;

      if LParagraph <> '' then
        LParagraph := LParagraph + #10;
      LParagraph := LParagraph + LLine;
    end;
    FlushParagraph;
  finally
    LLines.Free;
  end;
end;

class procedure TACLChatMarkdownParser.ParseInline(const S: string; const ABuilder: IACLChatMarkdownBuilder);
var
  LRun: string;
  LStyles: TACLChatMarkdownStyles;
  I, J, K, N: Integer;

  procedure Flush;
  begin
    if LRun <> '' then
      ABuilder.AddText(LRun, LStyles);
    LRun := '';
  end;

  function IsWordChar(AIndex: Integer): Boolean;
  begin
    Result := (AIndex >= 1) and (AIndex <= N) and
      (CharInSet(S[AIndex], ['0'..'9', 'A'..'Z', 'a'..'z']) or (Ord(S[AIndex]) > 127));
  end;

begin
  LRun := '';
  LStyles := [];
  N := Length(S);
  I := 1;
  while I <= N do
  begin
    case S[I] of
      #13:
        begin
          Inc(I);
          Continue;
        end;
      #10:
        begin
          Flush;
          ABuilder.AddLineBreak;
          Inc(I);
          Continue;
        end;
      '`':
        begin
          J := ChatPos('`', S, I + 1);
          if J > I + 1 then
          begin
            Flush;
            ABuilder.AddText(Copy(S, I + 1, J - I - 1), LStyles + [misCode]);
            I := J + 1;
            Continue;
          end;
        end;
      '*', '_':
        if (I < N) and (S[I + 1] = S[I]) then
        begin
          if misBold in LStyles then
          begin
            Flush;
            Exclude(LStyles, misBold);
            Inc(I, 2);
            Continue;
          end;
          // While the text is arriving the closing mark is not there yet: bold runs to the end.
          if (I + 2 <= N) and (S[I + 2] > ' ') then
          begin
            Flush;
            Include(LStyles, misBold);
            Inc(I, 2);
            Continue;
          end;
        end
        else
          if misItalic in LStyles then
          begin
            if not IsWordChar(I + 1) then
            begin
              Flush;
              Exclude(LStyles, misItalic);
              Inc(I);
              Continue;
            end;
          end
          else
            // Italic needs its closing mark on the line, and no letter before the opening one:
            // snake_case is not italic.
            if (I < N) and (S[I + 1] > ' ') and not IsWordChar(I - 1) and (ChatPos(S[I], S, I + 2) > 0) then
            begin
              Flush;
              Include(LStyles, misItalic);
              Inc(I);
              Continue;
            end;
      '[':
        begin
          J := ChatPos(']', S, I + 1);
          if (J > I + 1) and (J < N) and (S[J + 1] = '(') then
          begin
            K := ChatPos(')', S, J + 2);
            if (K > J + 2) and (Pos(' ', Copy(S, J + 2, K - J - 2)) = 0) then
            begin
              Flush;
              ABuilder.AddText(Copy(S, I + 1, J - I - 1), LStyles, Copy(S, J + 2, K - J - 2));
              I := K + 1;
              Continue;
            end;
          end;
        end;
    end;
    LRun := LRun + S[I];
    Inc(I);
  end;
  Flush;
end;

{ TACLStyleChatView }

procedure TACLStyleChatView.InitializeResources;
begin
  inherited;
  ColorAccent.InitailizeDefaults('Labels.Colors.TextHyperlink');
  ColorCodeBackground.InitailizeDefaults('ChatView.Colors.CodeBackground');
  ColorCodeText.InitailizeDefaults('ChatView.Colors.CodeText');
  ColorError.InitailizeDefaults('ChatView.Colors.Error');
  ColorErrorBackground.InitailizeDefaults('ChatView.Colors.ErrorBackground');
  ColorSuccess.InitailizeDefaults('ChatView.Colors.Success');
  ColorTextMuted.InitailizeDefaults('ChatView.Colors.TextMuted');
  ColorUserBubble.InitailizeDefaults('ChatView.Colors.UserBubble');
  ColorUserText.InitailizeDefaults('ChatView.Colors.UserText');
  FontCaption.InitailizeDefaults('ChatView.Fonts.Caption');
  FontCode.InitailizeDefaults('ChatView.Fonts.Code');
  FontText.InitailizeDefaults('ChatView.Fonts.Text');
  FontTitle.InitailizeDefaults('ChatView.Fonts.Title');
end;

{ TACLChatThinking }

constructor TACLChatThinking.Create(AMessage: TACLChatMessage);
begin
  FMessage := AMessage;
end;

destructor TACLChatThinking.Destroy;
begin
  FreeAndNil(FLayout);
  inherited;
end;

procedure TACLChatThinking.AppendText(const AChunk: string);
begin
  if AChunk <> '' then
  begin
    FText := FText + AChunk;
    FMessage.Changed(Expanded or (Length(FText) = Length(AChunk)));
  end;
end;

function TACLChatThinking.IsEmpty: Boolean;
begin
  // An agent may open a thinking block and send no text for it: the busy row already says it is working.
  Result := FText = '';
end;

procedure TACLChatThinking.SetActive(AValue: Boolean);
begin
  if FActive <> AValue then
  begin
    FActive := AValue;
    if AValue then
      FSince := acChatTicks
    else
      FSeconds := Round((acChatTicks - FSince) / 1000);
    FMessage.Changed;
  end;
end;

procedure TACLChatThinking.SetExpanded(AValue: Boolean);
begin
  if FExpanded <> AValue then
  begin
    FExpanded := AValue;
    FMessage.Changed;
  end;
end;

procedure TACLChatThinking.SetSeconds(AValue: Integer);
begin
  if FSeconds <> AValue then
  begin
    FSeconds := AValue;
    FMessage.Changed;
  end;
end;

procedure TACLChatThinking.SetText(const AValue: string);
begin
  if FText <> AValue then
  begin
    FText := AValue;
    FMessage.Changed;
  end;
end;

{ TACLChatToolCall }

constructor TACLChatToolCall.Create(AMessage: TACLChatMessage; const AName, ASummary: string);
begin
  FMessage := AMessage;
  FName := AName;
  FSummary := ASummary;
  FSince := acChatTicks;
  FDuration := -1;
end;

destructor TACLChatToolCall.Destroy;
begin
  ReleaseLayouts;
  inherited;
end;

function TACLChatToolCall.CanExpand: Boolean;
begin
  Result := (FInput <> '') or (FOutput <> '');
end;

function TACLChatToolCall.GetDuration: Integer;
begin
  if FDuration >= 0 then
    Result := FDuration
  else
    Result := acChatTicks - FSince;
end;

procedure TACLChatToolCall.ReleaseLayouts;
begin
  FreeAndNil(FLayouts[0]);
  FreeAndNil(FLayouts[1]);
end;

procedure TACLChatToolCall.SetDuration(AValue: Integer);
begin
  FDuration := AValue;
  // The summary line of the group shows the total.
  FMessage.Changed(not FMessage.ToolCalls.ItemsVisible);
end;

procedure TACLChatToolCall.SetExpanded(AValue: Boolean);
begin
  if FExpanded <> AValue then
  begin
    FExpanded := AValue;
    FMessage.Changed;
  end;
end;

procedure TACLChatToolCall.SetInput(const AValue: string);
begin
  if FInput <> AValue then
  begin
    FInput := AValue;
    FMessage.Changed(Expanded);
  end;
end;

procedure TACLChatToolCall.SetName(const AValue: string);
begin
  if FName <> AValue then
  begin
    FName := AValue;
    // The name decides which calls make a run.
    FMessage.Changed;
  end;
end;

procedure TACLChatToolCall.SetOutput(const AValue: string);
begin
  if FOutput <> AValue then
  begin
    FOutput := AValue;
    FMessage.Changed(Expanded);
  end;
end;

procedure TACLChatToolCall.SetShowAll(AValue: Boolean);
begin
  if FShowAll <> AValue then
  begin
    FShowAll := AValue;
    FMessage.Changed;
  end;
end;

procedure TACLChatToolCall.SetState(AValue: TACLChatToolCallState);
begin
  if FState <> AValue then
  begin
    if (FState = ctsRunning) and (FDuration < 0) then
      FDuration := acChatTicks - FSince;
    FState := AValue;
    // The summary line of the group counts the failed calls.
    FMessage.Changed(not FMessage.ToolCalls.ItemsVisible);
  end;
end;

procedure TACLChatToolCall.SetSummary(const AValue: string);
begin
  if FSummary <> AValue then
  begin
    FSummary := AValue;
    FMessage.Changed(False);
  end;
end;

{ TACLChatToolCallGroup }

constructor TACLChatToolCallGroup.Create(AMessage: TACLChatMessage);
begin
  FMessage := AMessage;
  FItems := TObjectList<TACLChatToolCall>.Create;
end;

destructor TACLChatToolCallGroup.Destroy;
begin
  FreeAndNil(FItems);
  inherited;
end;

function TACLChatToolCallGroup.Add(const AName, ASummary: string): TACLChatToolCall;
begin
  Result := TACLChatToolCall.Create(FMessage, AName, ASummary);
  FItems.Add(Result);
  FMessage.Changed;
end;

procedure TACLChatToolCallGroup.Clear;
begin
  if FItems.Count > 0 then
  begin
    FItems.Clear;
    FMessage.Changed;
  end;
end;

function TACLChatToolCallGroup.FailedCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to FItems.Count - 1 do
    if FItems[I].State = ctsFailed then
      Inc(Result);
end;

function TACLChatToolCallGroup.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TACLChatToolCallGroup.GetItem(AIndex: Integer): TACLChatToolCall;
begin
  Result := FItems[AIndex];
end;

function TACLChatToolCallGroup.GetRun(AIndex: Integer; out AFirst, ACount: Integer): Boolean;
begin
  AFirst := AIndex;
  ACount := 1;
  if (AIndex < 0) or (AIndex >= FItems.Count) then
    Exit(False);
  while (AFirst > 0) and (FItems[AFirst - 1].Name = FItems[AIndex].Name) do
    Dec(AFirst);
  ACount := RunLength(AFirst);
  Result := ACount > 1;
  if not Result then
    AFirst := AIndex;
end;

function TACLChatToolCallGroup.GetRunExpanded(AIndex: Integer): Boolean;
var
  LCount: Integer;
  LFirst: Integer;
begin
  Result := GetRun(AIndex, LFirst, LCount) and FItems[LFirst].FRunExpanded;
end;

procedure TACLChatToolCallGroup.GetSummary(AFirst, ACount: Integer;
  out ADuration: Integer; out AState: TACLChatToolCallState);
var
  LCall: TACLChatToolCall;
  I: Integer;
begin
  ADuration := 0;
  AState := ctsDone;
  for I := AFirst to Min(AFirst + ACount, FItems.Count) - 1 do
  begin
    LCall := FItems[I];
    // A call left running by a message that is over has no duration: its line shows none either.
    if (LCall.State <> ctsRunning) or FMessage.Busy then
      Inc(ADuration, LCall.Duration);
    if LCall.State = ctsFailed then
      AState := ctsFailed
    else if (LCall.State = ctsRunning) and (AState = ctsDone) then
      AState := ctsRunning;
  end;
end;

function TACLChatToolCallGroup.IndexOf(ACall: TACLChatToolCall): Integer;
begin
  Result := FItems.IndexOf(ACall);
end;

function TACLChatToolCallGroup.RunLength(AFirst: Integer): Integer;
begin
  Result := 1;
  if not FMessage.Owner.GroupSimilarToolCalls then
    Exit;
  while (AFirst + Result < FItems.Count) and (FItems[AFirst + Result].Name = FItems[AFirst].Name) do
    Inc(Result);
  if Result <= FMessage.Owner.SimilarToolCallsThreshold then
    Result := 1;
end;

procedure TACLChatToolCallGroup.SetRunExpanded(AIndex: Integer; AValue: Boolean);
var
  LCount: Integer;
  LFirst: Integer;
begin
  if GetRun(AIndex, LFirst, LCount) and (FItems[LFirst].FRunExpanded <> AValue) then
  begin
    FItems[LFirst].FRunExpanded := AValue;
    FMessage.Changed;
  end;
end;

function TACLChatToolCallGroup.TotalDuration: Integer;
var
  LState: TACLChatToolCallState;
begin
  GetSummary(0, FItems.Count, Result, LState);
end;

function TACLChatToolCallGroup.IsCollapsible: Boolean;
begin
  Result := not FMessage.Busy and (Count > 1);
end;

function TACLChatToolCallGroup.ItemsVisible: Boolean;
begin
  Result := Expanded or not IsCollapsible;
end;

procedure TACLChatToolCallGroup.SetExpanded(AValue: Boolean);
begin
  if FExpanded <> AValue then
  begin
    FExpanded := AValue;
    FMessage.Changed;
  end;
end;

{ TACLChatTodoItem }

constructor TACLChatTodoItem.Create(AMessage: TACLChatMessage;
  const ACaption: string; AState: TACLChatTodoState);
begin
  FMessage := AMessage;
  FCaption := ACaption;
  FState := AState;
end;

procedure TACLChatTodoItem.SetCaption(const AValue: string);
begin
  if FCaption <> AValue then
  begin
    FCaption := AValue;
    FMessage.Changed(False);
  end;
end;

procedure TACLChatTodoItem.SetState(AValue: TACLChatTodoState);
begin
  if FState <> AValue then
  begin
    FState := AValue;
    FMessage.Changed(False);
  end;
end;

{ TACLChatTodoList }

constructor TACLChatTodoList.Create(AMessage: TACLChatMessage);
begin
  FMessage := AMessage;
  FItems := TObjectList<TACLChatTodoItem>.Create;
end;

destructor TACLChatTodoList.Destroy;
begin
  FreeAndNil(FItems);
  inherited;
end;

function TACLChatTodoList.Add(const ACaption: string; AState: TACLChatTodoState): TACLChatTodoItem;
begin
  Result := TACLChatTodoItem.Create(FMessage, ACaption, AState);
  FItems.Add(Result);
  FMessage.Changed;
end;

procedure TACLChatTodoList.Clear;
begin
  if FItems.Count > 0 then
  begin
    FItems.Clear;
    FMessage.Changed;
  end;
end;

function TACLChatTodoList.DoneCount: Integer;
var
  I: Integer;
begin
  Result := 0;
  for I := 0 to FItems.Count - 1 do
    if FItems[I].State = tdsDone then
      Inc(Result);
end;

function TACLChatTodoList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TACLChatTodoList.GetItem(AIndex: Integer): TACLChatTodoItem;
begin
  Result := FItems[AIndex];
end;

{ TACLChatBlock }

destructor TACLChatBlock.Destroy;
begin
  FreeAndNil(Layout);
  inherited;
end;

{ TACLChatMessage }

constructor TACLChatMessage.Create(AOwner: TACLChatView; ARole: TACLChatRole);
begin
  FOwner := AOwner;
  FRole := ARole;
  FBlocks := TObjectList<TACLChatBlock>.Create;
  FThinking := TACLChatThinking.Create(Self);
  FToolCalls := TACLChatToolCallGroup.Create(Self);
  FTodo := TACLChatTodoList.Create(Self);
end;

destructor TACLChatMessage.Destroy;
begin
  FreeAndNil(FTodo);
  FreeAndNil(FToolCalls);
  FreeAndNil(FThinking);
  FreeAndNil(FBlocks);
  inherited;
end;

procedure TACLChatMessage.AppendText(const AChunk: string);
begin
  if AChunk <> '' then
  begin
    FText := FText + AChunk;
    Changed;
  end;
end;

procedure TACLChatMessage.Changed(ALayout: Boolean);
begin
  FOwner.MessageChanged(Self, ALayout);
end;

function TACLChatMessage.ElapsedSeconds: Integer;
begin
  if Busy then
    Result := (acChatTicks - FBusySince) div 1000
  else
    Result := 0;
end;

function TACLChatMessage.HasAnimation: Boolean;
begin
  // The parts of a message that is no longer busy do not move.
  Result := Busy or Thinking.Active;
end;

procedure TACLChatMessage.SetBusy(AValue: Boolean);
begin
  if FBusy <> AValue then
  begin
    FBusy := AValue;
    if AValue then
      FBusySince := acChatTicks;
    Changed;
  end;
end;

procedure TACLChatMessage.SetCanRetry(AValue: Boolean);
begin
  if FCanRetry <> AValue then
  begin
    FCanRetry := AValue;
    Changed;
  end;
end;

procedure TACLChatMessage.SetCaption(const AValue: string);
begin
  if FCaption <> AValue then
  begin
    FCaption := AValue;
    Changed;
  end;
end;

procedure TACLChatMessage.SetStatus(const AValue: string);
begin
  if FStatus <> AValue then
  begin
    FStatus := AValue;
    Changed(False);
  end;
end;

procedure TACLChatMessage.SetText(const AValue: string);
begin
  if FText <> AValue then
  begin
    FText := AValue;
    Changed;
  end;
end;

{ TACLChatHitTest }

function TACLChatHitTest.IsClickable: Boolean;
begin
  Result := Kind in [chkCopy, chkCopyCode, chkRetry, chkThinkingToggle, chkGroupToggle,
    chkToolToggle, chkToolMore, chkLink, chkSuggestion, chkJump, chkToolRunToggle];
end;

procedure TACLChatHitTest.Reset;
begin
  Kind := chkNone;
  Message := nil;
  Index := -1;
  Link := '';
end;

function TACLChatHitTest.SameAs(const AValue: TACLChatHitTest): Boolean;
begin
  Result := (Kind = AValue.Kind) and (Message = AValue.Message) and
    (Index = AValue.Index) and (Link = AValue.Link);
end;

{ TACLChatView }

destructor TACLChatView.Destroy;
var
  LFont: TFontId;
begin
  FreeAndNil(FTimer);
  inherited;
  FreeAndNil(FMessages);
  FreeAndNil(FSuggestions);
  FreeAndNil(FStyleScrollBox);
  FreeAndNil(FStyle);
  for LFont := Low(TFontId) to High(TFontId) do
    FreeAndNil(FFonts[LFont]);
end;

function TACLChatView.AddMessage(ARole: TACLChatRole;
  const AText, ACaption: string): TACLChatMessage;
begin
  Result := TACLChatMessage.Create(Self, ARole);
  FMessages.Add(Result);
  BeginUpdate;
  try
    Result.Text := AText;
    Result.Caption := ACaption;
    // What the user has just sent must be seen, wherever the view was scrolled to.
    if ARole = crUser then
    begin
      FStickToBottom := True;
      FHasNewContent := False;
    end;
    FLayoutPending := True;
  finally
    EndUpdate;
  end;
end;

procedure TACLChatView.AppendText(AMessage: TACLChatMessage; const AChunk: string);
begin
  AMessage.AppendText(AChunk);
end;

procedure TACLChatView.BeginUpdate;
begin
  Inc(FUpdateCount);
end;

procedure TACLChatView.BoundsChanged;
begin
  inherited;
  UpdateLayout;
end;

function TACLChatView.ButtonSize(const ACaption: string): TSize;
begin
  Result := acTextSize(FFonts[cfSmall], ACaption);
  Inc(Result.cx, 2 * Scale(8));
  Inc(Result.cy, 2 * Scale(3));
end;

procedure TACLChatView.CalculateEmptyState(const AView: TRect);
var
  LGap: Integer;
  LHeight: Integer;
  LRow: Integer;
  LRowStart: Integer;
  LSize: TSize;
  LTop: Integer;
  LWidth: Integer;
  I, X, Y: Integer;

  procedure CenterRow(AFirst, ALast, ARowWidth: Integer);
  var
    LShift: Integer;
    K: Integer;
  begin
    LShift := (LWidth - ARowWidth) div 2;
    for K := AFirst to ALast do
      FEmptyChips[K].Offset(LShift, 0);
  end;

begin
  LGap := Scale(8);
  LWidth := AView.Width;
  SetLength(FEmptyChips, FSuggestions.Count);

  // The chips flow from left to right and wrap; each row is centred afterwards.
  X := 0;
  Y := 0;
  LRow := 0;
  LRowStart := 0;
  for I := 0 to FSuggestions.Count - 1 do
  begin
    LSize := acTextSize(FFonts[cfText], FSuggestions[I]);
    LSize.cx := Min(LSize.cx + 2 * Scale(12), LWidth);
    LSize.cy := LSize.cy + 2 * Scale(6);
    if (X > 0) and (X + LSize.cx > LWidth) then
    begin
      CenterRow(LRowStart, I - 1, X - LGap);
      LRowStart := I;
      X := 0;
      Inc(Y, LRow + LGap);
      LRow := 0;
    end;
    FEmptyChips[I] := Bounds(X, Y, LSize.cx, LSize.cy);
    Inc(X, LSize.cx + LGap);
    LRow := Max(LRow, LSize.cy);
  end;
  if FSuggestions.Count > 0 then
    CenterRow(LRowStart, FSuggestions.Count - 1, X - LGap);

  LHeight := Y + LRow;
  FEmptyTitleRect := NullRect;
  FEmptyHintRect := NullRect;
  LTop := 0;
  if FEmptyTitle <> '' then
  begin
    FEmptyTitleRect := Bounds(0, LTop, LWidth, acFontHeight(FFonts[cfTitle]) + Scale(4));
    LTop := FEmptyTitleRect.Bottom + Scale(4);
  end;
  if FEmptyHint <> '' then
  begin
    MeasureCanvas.SetScaledFont(FFonts[cfNotice]);
    LSize := acTextSizeMultiline(MeasureCanvas, FEmptyHint, LWidth);
    FEmptyHintRect := Bounds(0, LTop, LWidth, LSize.cy);
    LTop := FEmptyHintRect.Bottom;
  end;
  if (LTop > 0) and (LHeight > 0) then
    Inc(LTop, Scale(16));
  Inc(LHeight, LTop);

  // The whole group sits a little above the middle of the view.
  Y := AView.Top + Max(0, (AView.Height - LHeight) * 2 div 5);
  FEmptyTitleRect.Offset(AView.Left, Y);
  FEmptyHintRect.Offset(AView.Left, Y);
  for I := 0 to High(FEmptyChips) do
    FEmptyChips[I].Offset(AView.Left, Y + LTop);
end;

procedure TACLChatView.Clear;
begin
  FHot.Reset;
  FPressed.Reset;
  FCopied.Reset;
  FMenuTarget.Reset;
  FFocusedMessage := nil;
  FMessages.Clear;
  FScrollPos := 0;
  FStickToBottom := True;
  FHasNewContent := False;
  UpdateLayout;
  UpdateAnimation;
end;

procedure TACLChatView.CMHintShow(var Message: TCMHintShow);
begin
  // The icon buttons have no caption: their name is shown as a hint.
  case FHot.Kind of
    chkCopy:
      Message.HintInfo^.HintStr := FCaptions[ccpCopy];
    chkCopyCode:
      Message.HintInfo^.HintStr := FCaptions[ccpCopyCode];
  else
    inherited;
  end;
end;

procedure TACLChatView.CMMouseLeave(var Message: TMessage);
begin
  inherited;
  UpdateHotTrack(Point(-1, -1));
end;

procedure TACLChatView.CopyAll;
begin
  Clipboard.AsPlainText := GetConversationText;
end;

function TACLChatView.CopyButtonSize: TSize;
var
  LSize: TSize;
begin
  // An icon button: a square as high as the text buttons.
  LSize := ButtonSize(FCaptions[ccpCopy]);
  Result.cy := LSize.cy;
  Result.cx := LSize.cy;
end;

procedure TACLChatView.CopyCode(AMessage: TACLChatMessage; ABlockIndex: Integer);
var
  LHitTest: TACLChatHitTest;
begin
  if (AMessage <> nil) and InRange(ABlockIndex, 0, AMessage.FBlocks.Count - 1) then
  begin
    Clipboard.AsPlainText := AMessage.FBlocks[ABlockIndex].Source;
    LHitTest.Reset;
    LHitTest.Kind := chkCopyCode;
    LHitTest.Message := AMessage;
    LHitTest.Index := ABlockIndex;
    SetCopied(LHitTest);
  end;
end;

procedure TACLChatView.CopyMessage(AMessage: TACLChatMessage);
var
  LHitTest: TACLChatHitTest;
  LText: string;
begin
  if AMessage = nil then
    Exit;
  LText := AMessage.Text;
  if Assigned(OnCopy) then
    OnCopy(Self, AMessage, LText);
  Clipboard.AsPlainText := LText;
  LHitTest.Reset;
  LHitTest.Kind := chkCopy;
  LHitTest.Message := AMessage;
  SetCopied(LHitTest);
end;

function TACLChatView.CreatePadding: TACLPadding;
begin
  Result := TACLPadding.Create(12);
end;

procedure TACLChatView.DeleteMessage(AMessage: TACLChatMessage);
begin
  if FMessages.Contains(AMessage) then
  begin
    FHot.Reset;
    FPressed.Reset;
    FCopied.Reset;
    FMenuTarget.Reset;
    if FFocusedMessage = AMessage then
      FFocusedMessage := nil;
    FMessages.Remove(AMessage);
    UpdateLayout;
    UpdateAnimation;
  end;
end;

procedure TACLChatView.DoContextPopup(MousePos: TPoint; var Handled: Boolean);
var
  LHitTest: TACLChatHitTest;
begin
  inherited;
  if Handled or (PopupMenu <> nil) or (FMessages.Count = 0) then
    Exit;
  if (MousePos.X < 0) and (MousePos.Y < 0) then
  begin
    // Opened from the keyboard: the menu is for the focused message.
    LHitTest.Reset;
    LHitTest.Kind := chkMessage;
    LHitTest.Message := FFocusedMessage;
    MousePos := GetContentRect.TopLeft;
    if FFocusedMessage <> nil then
      MousePos.Y := EnsureRange(GetMessageOrigin(FFocusedMessage).Y, MousePos.Y, GetContentRect.Bottom);
  end
  else
    LHitTest := CalculateHitTest(MousePos);
  Handled := True;
  ShowContextMenu(ClientToScreen(MousePos), LHitTest);
end;

procedure TACLChatView.DoLinkClick(const ALink: string);
var
  LHandled: Boolean;
begin
  LHandled := False;
  if Assigned(OnLinkClick) then
    OnLinkClick(Self, ALink, LHandled);
  // The text comes from an agent: only web and mail addresses are opened without a handler.
  if not LHandled then
  begin
    if acBeginsWith(ALink, 'https://') or acBeginsWith(ALink, 'http://') or acBeginsWith(ALink, 'mailto:') then
      ShellExecuteURL(ALink);
  end;
end;

procedure TACLChatView.DoRetry(AMessage: TACLChatMessage);
begin
  if Assigned(OnRetry) then
    OnRetry(Self, AMessage);
end;

procedure TACLChatView.DoSuggestionClick(AIndex: Integer);
begin
  if Assigned(OnSuggestionClick) and InRange(AIndex, 0, FSuggestions.Count - 1) then
    OnSuggestionClick(Self, AIndex, FSuggestions[AIndex]);
end;

procedure TACLChatView.DrawButton(const R: TRect; const ACaption: string;
  const AHitTest: TACLChatHitTest; ABordered: Boolean; APass: TDrawPass);
var
  LFill: TAlphaColor;
  LHot: Boolean;
  LStroke: TAlphaColor;
begin
  LHot := FHot.SameAs(AHitTest);
  if APass = dpShapes then
  begin
    LStroke := TAlphaColor.None;
    if ABordered then
      LStroke := FColors[ccBorder];
    if LHot and FPressed.SameAs(AHitTest) then
      LFill := acChatBlend(FColors[ccText], FColors[ccBackground], 46)
    else if LHot then
      LFill := FColors[ccHover]
    else
      LFill := FColors[ccBackground];
    DrawRoundRect(R, Scale(4), LFill, LStroke);
  end
  else
    if LHot or ABordered then
      DrawTextLine(ACaption, R, cfSmall, ccText, taCenter)
    else
      DrawTextLine(ACaption, R, cfSmall, ccMuted, taCenter);
end;

procedure TACLChatView.DrawEmptyState(APass: TDrawPass);
var
  LHitTest: TACLChatHitTest;
  LRect: TRect;
  I: Integer;
begin
  LHitTest.Reset;
  LHitTest.Kind := chkSuggestion;
  for I := 0 to High(FEmptyChips) do
  begin
    LHitTest.Index := I;
    LRect := FEmptyChips[I];
    if APass = dpShapes then
    begin
      if FHot.SameAs(LHitTest) then
        DrawRoundRect(LRect, LRect.Height div 2, FColors[ccHover], FColors[ccAccent])
      else
        DrawRoundRect(LRect, LRect.Height div 2, FColors[ccBackground], FColors[ccBorder]);
    end
    else
    begin
      LRect.Inflate(-Scale(12), 0);
      DrawTextLine(FSuggestions[I], LRect, cfText, ccText, taCenter);
    end;
  end;
  if APass = dpText then
  begin
    if not FEmptyTitleRect.IsEmpty then
      DrawTextLine(FEmptyTitle, FEmptyTitleRect, cfTitle, ccText, taCenter);
    if not FEmptyHintRect.IsEmpty then
    begin
      Canvas.SetScaledFont(FFonts[cfNotice]);
      Canvas.Brush.Style := bsClear;
      acTextDraw(Canvas, FEmptyHint, FEmptyHintRect, taCenter, taAlignTop, False, False, True);
    end;
  end;
end;

procedure TACLChatView.DrawJumpButton(APass: TDrawPass);
var
  LArrow: TRect;
  LCenter: TPoint;
  LColor: TAlphaColor;
  LRect: TRect;
  LSize: Integer;
begin
  LRect := GetJumpRect;
  LArrow := LRect;
  LArrow.Left := LArrow.Right - LRect.Height;
  if APass = dpShapes then
  begin
    if FHot.Kind = chkJump then
      LColor := acChatBlend(FColors[ccText], FColors[ccBackground], 46)
    else
      LColor := acChatBlend(FColors[ccText], FColors[ccBackground], 20);
    DrawRoundRect(LRect, LRect.Height div 2, LColor, FColors[ccBorder]);
    LCenter := LArrow.CenterPoint;
    LSize := Scale(4);
    ExPainter.Line(LCenter.X, LCenter.Y - LSize - 1, LCenter.X, LCenter.Y + LSize, FColors[ccText], PenWidth);
    ExPainter.Line(LCenter.X - LSize, LCenter.Y, LCenter.X, LCenter.Y + LSize, FColors[ccText], PenWidth);
    ExPainter.Line(LCenter.X + LSize, LCenter.Y, LCenter.X, LCenter.Y + LSize, FColors[ccText], PenWidth);
  end
  else
    if FHasNewContent then
    begin
      LRect.Left := LRect.Left + Scale(12);
      LRect.Right := LArrow.Left;
      DrawTextLine(FCaptions[ccpNewMessages], LRect, cfSmall, ccText);
    end;
end;

procedure TACLChatView.DrawRoundRect(const R: TRect; ARadius: Integer; AFill, AStroke: TAlphaColor);
var
  LPath: TACL2DRenderPath;
  LRadius: Single;
  LRect: TRect;
begin
  if R.IsEmpty then
    Exit;
  LRect := R;
  if AStroke <> TAlphaColor.None then
  begin
    Dec(LRect.Right);
    Dec(LRect.Bottom);
  end;
  LPath := ExPainter.CreatePath;
  try
    // AddRoundRect limits a radius to a third of the side: a pill builds its own path.
    if ARadius * 3 > Min(LRect.Width, LRect.Height) then
    begin
      LRadius := Min(ARadius, Min(LRect.Width, LRect.Height) / 2);
      LPath.FigureStart;
      try
        LPath.AddLine(LRect.Left + LRadius, LRect.Top, LRect.Right - LRadius, LRect.Top);
        LPath.AddArc(LRect.Right - LRadius, LRect.Top + LRadius, LRadius, LRadius, 270, 90);
        LPath.AddLine(LRect.Right, LRect.Top + LRadius, LRect.Right, LRect.Bottom - LRadius);
        LPath.AddArc(LRect.Right - LRadius, LRect.Bottom - LRadius, LRadius, LRadius, 0, 90);
        LPath.AddLine(LRect.Right - LRadius, LRect.Bottom, LRect.Left + LRadius, LRect.Bottom);
        LPath.AddArc(LRect.Left + LRadius, LRect.Bottom - LRadius, LRadius, LRadius, 90, 90);
        LPath.AddLine(LRect.Left, LRect.Bottom - LRadius, LRect.Left, LRect.Top + LRadius);
        LPath.AddArc(LRect.Left + LRadius, LRect.Top + LRadius, LRadius, LRadius, 180, 90);
      finally
        LPath.FigureClose;
      end;
    end
    else
      LPath.AddRoundRect(LRect, ARadius, ARadius);
    if AFill <> TAlphaColor.None then
      ExPainter.FillPath(LPath, AFill);
    if AStroke <> TAlphaColor.None then
      ExPainter.DrawPath(LPath, AStroke);
  finally
    LPath.Free;
  end;
end;

procedure TACLChatView.DrawTextLine(const S: string; const R: TRect;
  AFont: TFontId; AColor: TColorId; AAlignment: TAlignment);
begin
  if (S = '') or R.IsEmpty then
    Exit;
  Canvas.SetScaledFont(FFonts[AFont]);
  Canvas.Font.Color := FColors[AColor].ToColor;
  Canvas.Brush.Style := bsClear;
  acTextDraw(Canvas, S, R, AAlignment, taVerticalCenter, True);
end;

procedure TACLChatView.EndUpdate;
begin
  Dec(FUpdateCount);
  if (FUpdateCount = 0) and FLayoutPending then
    UpdateLayout;
end;

procedure TACLChatView.FocusChanged;
begin
  inherited;
  Invalidate;
end;

function TACLChatView.GetContentOffset: TRect;
begin
  Result := acBorderOffsets * Borders;
end;

function TACLChatView.GetContentRect: TRect;
begin
  Result := ClientRect;
  Result.Content(GetContentOffset);
  if (FScrollBar <> nil) and FScrollBar.Visible then
    Dec(Result.Right, FScrollBar.Width);
end;

function TACLChatView.GetConversationText: string;
const
  Prefix: array[TACLChatRole] of string = ('> ', '', '', '! ');
var
  LBuffer: TStringBuilder;
  I: Integer;
begin
  LBuffer := TStringBuilder.Create;
  try
    for I := 0 to FMessages.Count - 1 do
    begin
      if FMessages[I].Text = '' then
        Continue;
      if LBuffer.Length > 0 then
        LBuffer.Append(sLineBreak).Append(sLineBreak);
      LBuffer.Append(Prefix[FMessages[I].Role]).Append(FMessages[I].Text);
    end;
    Result := LBuffer.ToString;
  finally
    LBuffer.Free;
  end;
end;

function TACLChatView.GetJumpRect: TRect;
var
  LHeight: Integer;
  LView: TRect;
  LWidth: Integer;
begin
  LView := GetContentRect;
  LHeight := Max(acFontHeight(FFonts[cfSmall]) + Scale(10), Scale(26));
  LWidth := LHeight;
  if FHasNewContent then
    Inc(LWidth, acTextSize(FFonts[cfSmall], FCaptions[ccpNewMessages]).cx + Scale(16));
  Result := Bounds((LView.Left + LView.Right - LWidth) div 2, LView.Bottom - LHeight - Scale(10), LWidth, LHeight);
end;

function TACLChatView.GetMaxScrollPos: Integer;
begin
  Result := Max(0, FContentHeight - GetContentRect.Height);
end;

function TACLChatView.GetMessage(AIndex: Integer): TACLChatMessage;
begin
  Result := FMessages[AIndex];
end;

function TACLChatView.GetMessageCount: Integer;
begin
  Result := FMessages.Count;
end;

function TACLChatView.GetMessageOrigin(AMessage: TACLChatMessage): TPoint;
var
  LView: TRect;
begin
  LView := GetContentRect;
  Result.X := LView.Left + Padding.GetScaledMargins(FCurrentPPI).Left;
  Result.Y := LView.Top + AMessage.FTop - FScrollPos;
end;

function TACLChatView.GetMessageRect(AMessage: TACLChatMessage): TRect;
var
  LView: TRect;
begin
  LView := GetContentRect;
  Result := Bounds(LView.Left, LView.Top + AMessage.FTop - FScrollPos, LView.Width, AMessage.FHeight);
end;

function TACLChatView.GetSuggestions: TStrings;
begin
  Result := FSuggestions;
end;

procedure TACLChatView.HandlerMenuClick(Sender: TObject);
begin
  case TComponent(Sender).Tag of
    0: CopyMessage(FMenuTarget.Message);
    1: CopyCode(FMenuTarget.Message, FMenuTarget.Index);
    2: CopyAll;
    3: DoRetry(FMenuTarget.Message);
  end;
end;

procedure TACLChatView.HandlerScroll(Sender: TObject; ScrollCode: TScrollCode; var ScrollPos: Integer);
begin
  SetScrollPos(ScrollPos, True);
  ScrollPos := FScrollPos;
end;

procedure TACLChatView.HandlerSuggestionsChanged(Sender: TObject);
begin
  if FMessages.Count = 0 then
    UpdateLayout;
end;

procedure TACLChatView.HandlerTimer(Sender: TObject);
var
  LMessage: TACLChatMessage;
  LRect: TRect;
  LView: TRect;
  I: Integer;
begin
  if (FCopied.Kind <> chkNone) and (acChatTicks >= FCopiedUntil) then
  begin
    FCopied.Reset;
    Invalidate;
    UpdateAnimation;
  end;
  if not HandleAllocated or not Showing then
    Exit;
  // Only the animated parts are redrawn: the indicator and the steps of the busy messages.
  LView := GetContentRect;
  for I := FMessages.Count - 1 downto 0 do
  begin
    LMessage := FMessages[I];
    if not LMessage.HasAnimation then
      Continue;
    LRect := GetMessageRect(LMessage);
    if LRect.Top >= LView.Bottom then
      Continue;
    if LRect.Bottom <= LView.Top then
      Break;
    LRect.Intersect(LView);
    InvalidateRect(LRect);
  end;
end;

function TACLChatView.HitTest(const P: TPoint): TACLChatHitTest;
begin
  Result := CalculateHitTest(P);
end;

function TACLChatView.IndexOf(AMessage: TACLChatMessage): Integer;
begin
  Result := FMessages.IndexOf(AMessage);
end;

procedure TACLChatView.InvalidateLayout;
var
  I: Integer;
begin
  for I := 0 to FMessages.Count - 1 do
    FMessages[I].FValid := False;
  UpdateLayout;
end;

function TACLChatView.IsAtBottom: Boolean;
begin
  Result := FStickToBottom;
end;

function TACLChatView.IsCopyVisible(AMessage: TACLChatMessage): Boolean;
begin
  Result := (AMessage.Role <> crNotice) and ((AMessage = FHot.Message) or
    (AMessage = FCopied.Message) or (AMessage = FFocusedMessage) and Focused);
end;

function TACLChatView.IsJumpVisible: Boolean;
begin
  Result := not FStickToBottom and (GetMaxScrollPos - FScrollPos > Scale(24));
end;

procedure TACLChatView.KeyDown(var Key: Word; Shift: TShiftState);
var
  LIndex: Integer;
  LPage: Integer;
begin
  inherited;
  LPage := Max(GetContentRect.Height - Scale(40), Scale(40));
  case Key of
    VK_PRIOR:
      SetScrollPos(FScrollPos - LPage, True);
    VK_NEXT:
      SetScrollPos(FScrollPos + LPage, True);
    VK_HOME:
      SetScrollPos(0, True);
    VK_END:
      ScrollToBottom;
    VK_UP, VK_DOWN:
      if ssCtrl in Shift then
      begin
        // Ctrl+arrows move the focus from one message to the next.
        LIndex := FMessages.IndexOf(FFocusedMessage);
        if LIndex < 0 then
          LIndex := FMessages.Count - 1
        else
          LIndex := EnsureRange(LIndex + IfThen(Key = VK_UP, -1, 1), 0, FMessages.Count - 1);
        if LIndex >= 0 then
        begin
          FocusedMessage := FMessages[LIndex];
          MakeVisible(FFocusedMessage);
        end;
      end
      else
        SetScrollPos(FScrollPos + IfThen(Key = VK_UP, -1, 1) * Scale(40), True);
    Ord('C'), VK_INSERT:
      if Shift = [ssCtrl] then
      begin
        if FFocusedMessage <> nil then
          CopyMessage(FFocusedMessage)
        else
          CopyMessage(LastMessage);
      end
      else
        Exit;
  else
    Exit;
  end;
  Key := 0;
end;

function TACLChatView.LastMessage: TACLChatMessage;
begin
  if FMessages.Count > 0 then
    Result := FMessages.Last
  else
    Result := nil;
end;

procedure TACLChatView.MakeVisible(AMessage: TACLChatMessage);
var
  LHeight: Integer;
begin
  if (AMessage = nil) or not AMessage.FValid then
    Exit;
  LHeight := GetContentRect.Height;
  if AMessage.FTop < FScrollPos + Scale(8) then
    SetScrollPos(AMessage.FTop - Scale(8), True)
  else if AMessage.FTop + AMessage.FHeight > FScrollPos + LHeight then
    SetScrollPos(Min(AMessage.FTop - Scale(8), AMessage.FTop + AMessage.FHeight + Scale(8) - LHeight), True);
end;

procedure TACLChatView.MessageChanged(AMessage: TACLChatMessage; ALayout: Boolean);
begin
  if csDestroying in ComponentState then
    Exit;
  if ALayout then
  begin
    AMessage.FValid := False;
    UpdateLayout;
  end
  else
    if HandleAllocated and AMessage.FValid then
      InvalidateRect(GetMessageRect(AMessage));
  UpdateAnimation;
end;

procedure TACLChatView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  UpdateHotTrack(Point(X, Y));
  if Button = mbLeft then
  begin
    FPressed := FHot;
    if FHot.Message <> nil then
      FocusedMessage := FHot.Message;
    Invalidate;
  end;
end;

procedure TACLChatView.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  inherited;
  UpdateHotTrack(Point(X, Y));
end;

procedure TACLChatView.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  LPressed: TACLChatHitTest;
begin
  inherited;
  UpdateHotTrack(Point(X, Y));
  if Button = mbLeft then
  begin
    LPressed := FPressed;
    FPressed.Reset;
    Invalidate;
    if LPressed.IsClickable and LPressed.SameAs(FHot) then
      DoClick(LPressed);
  end;
end;

function TACLChatView.MouseWheel(Direction: TACLMouseWheelDirection;
  Shift: TShiftState; const MousePos: TPoint): Boolean;
begin
  Result := inherited;
  if not Result then
  begin
    SetScrollPos(FScrollPos - TACLMouseWheel.DirectionToInteger[Direction] *
      TACLMouseWheel.GetScrollLines(Shift) * Scale(32), True);
    Result := True;
  end;
end;

procedure TACLChatView.Paint;
var
  LFirst, LLast: Integer;
  LPass: TDrawPass;
  LRegion: TRegionHandle;
  LView: TRect;
  I: Integer;
begin
  Style.Draw(Canvas, ClientRect, Transparent, Borders);
  LView := GetContentRect;
  if not acStartClippedDraw(Canvas, LView, LRegion) then
    Exit;
  try
    LFirst := 0;
    LLast := -1;
    for I := 0 to FMessages.Count - 1 do
    begin
      if not FMessages[I].FValid or (FMessages[I].FTop - FScrollPos >= LView.Height) then
        Break;
      if FMessages[I].FTop + FMessages[I].FHeight - FScrollPos <= 0 then
        LFirst := I + 1
      else
        LLast := I;
    end;

    // The shapes go through the 2D render (smooth edges), the text through the canvas.
    for LPass := Low(TDrawPass) to High(TDrawPass) do
    begin
      if LPass = dpShapes then
      begin
        ExPainter.BeginPaint(Canvas);
        ExPainter.SetGeometrySmoothing(TACLBoolean.True);
      end;
      try
        if FMessages.Count = 0 then
          DrawEmptyState(LPass)
        else
          for I := LFirst to LLast do
            DrawMessage(FMessages[I], LPass);
      finally
        if LPass = dpShapes then
          ExPainter.EndPaint;
      end;
    end;

    if IsJumpVisible then
    begin
      ExPainter.BeginPaint(Canvas);
      try
        ExPainter.SetGeometrySmoothing(TACLBoolean.True);
        DrawJumpButton(dpShapes);
      finally
        ExPainter.EndPaint;
      end;
      DrawJumpButton(dpText);
    end;
  finally
    acEndClippedDraw(Canvas, LRegion);
  end;
end;

function TACLChatView.PenWidth: Single;
begin
  Result := 1.6 * FCurrentPPI / acDefaultDPI;
end;

procedure TACLChatView.ResourceChanged;
begin
  if (FTimer <> nil) and not (csDestroying in ComponentState) then
  begin
    UpdateResources;
    InvalidateLayout;
  end;
  inherited;
end;

function TACLChatView.Scale(AValue: Integer): Integer;
begin
  Result := dpiApply(AValue, FCurrentPPI);
end;

procedure TACLChatView.ScrollToBottom;
begin
  FStickToBottom := True;
  FHasNewContent := False;
  SetScrollPos(GetMaxScrollPos, False);
  Invalidate;
end;

procedure TACLChatView.SetBorders(AValue: TACLBorders);
begin
  if FBorders <> AValue then
  begin
    FBorders := AValue;
    UpdateLayout;
  end;
end;

procedure TACLChatView.SetBusy(AMessage: TACLChatMessage; ABusy: Boolean; const AStatus: string);
begin
  BeginUpdate;
  try
    AMessage.Status := AStatus;
    AMessage.Busy := ABusy;
  finally
    EndUpdate;
  end;
  if HandleAllocated then
    InvalidateRect(GetMessageRect(AMessage));
end;

procedure TACLChatView.SetCopied(const AHitTest: TACLChatHitTest);
begin
  FCopied := AHitTest;
  FCopiedUntil := acChatTicks + CopiedFeedbackTime;
  UpdateAnimation;
  Invalidate;
end;

procedure TACLChatView.SetEmptyHint(const AValue: string);
begin
  if FEmptyHint <> AValue then
  begin
    FEmptyHint := AValue;
    UpdateLayout;
  end;
end;

procedure TACLChatView.SetEmptyTitle(const AValue: string);
begin
  if FEmptyTitle <> AValue then
  begin
    FEmptyTitle := AValue;
    UpdateLayout;
  end;
end;

procedure TACLChatView.SetFocusedMessage(AValue: TACLChatMessage);
begin
  if FFocusedMessage <> AValue then
  begin
    FFocusedMessage := AValue;
    Invalidate;
  end;
end;

procedure TACLChatView.SetScrollPos(AValue: Integer; AByUser: Boolean);
var
  LMax: Integer;
begin
  LMax := GetMaxScrollPos;
  AValue := EnsureRange(AValue, 0, LMax);
  if AByUser then
  begin
    // The view follows the new text only while the user stays at the end.
    FStickToBottom := AValue >= LMax - Scale(4);
    if FStickToBottom then
      FHasNewContent := False;
  end;
  if FScrollPos <> AValue then
  begin
    FScrollPos := AValue;
    UpdateScrollBar;
    UpdateHotTrack;
  end;
  Invalidate;
end;

procedure TACLChatView.SetStyle(AValue: TACLStyleChatView);
begin
  FStyle.Assign(AValue);
end;

procedure TACLChatView.SetStyleScrollBox(AValue: TACLStyleScrollBox);
begin
  FStyleScrollBox.Assign(AValue);
end;

procedure TACLChatView.SetSuggestions(AValue: TStrings);
begin
  FSuggestions.Assign(AValue);
end;

procedure TACLChatView.SetTargetDPI(AValue: Integer);
begin
  inherited SetTargetDPI(AValue);
  FStyle.TargetDPI := AValue;
  FStyleScrollBox.TargetDPI := AValue;
  if FScrollBar <> nil then
    FScrollBar.SmallChange := dpiApply(32, AValue);
  UpdateResources;
  InvalidateLayout;
end;

procedure TACLChatView.ShowContextMenu(const AScreenPoint: TPoint; const AHitTest: TACLChatHitTest);

  procedure Add(const ACaption: string; ATag: Integer);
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
  FMenuTarget := AHitTest;
  if FMenu = nil then
    FMenu := TACLPopupMenu.Create(Self);
  FMenu.Items.Clear;
  if (AHitTest.Message <> nil) and (AHitTest.Message.Text <> '') then
  begin
    Add(FCaptions[ccpCopy], 0);
    if InRange(AHitTest.Index, 0, AHitTest.Message.FBlocks.Count - 1) and
      (AHitTest.Message.FBlocks[AHitTest.Index].Kind = cbkCode)
    then
      Add(FCaptions[ccpCopyCode], 1);
  end;
  Add(FCaptions[ccpCopyAll], 2);
  if (AHitTest.Message <> nil) and AHitTest.Message.CanRetry and (AHitTest.Message.Role = crError) then
  begin
    Add('-', -1);
    Add(FCaptions[ccpRetry], 3);
  end;
  if Assigned(FOnPopupMenu) then
    FOnPopupMenu(Self, FMenu);
  FMenu.Popup(AScreenPoint.X, AScreenPoint.Y);
end;

procedure TACLChatView.UpdateAnimation;
var
  LActive: Boolean;
  I: Integer;
begin
  if FTimer = nil then
    Exit;
  LActive := FCopied.Kind <> chkNone;
  if not LActive then
    for I := FMessages.Count - 1 downto 0 do
      if FMessages[I].HasAnimation then
      begin
        LActive := True;
        Break;
      end;
  FTimer.Enabled := LActive;
end;

procedure TACLChatView.UpdateHotTrack;
begin
  if HandleAllocated then
    UpdateHotTrack(ScreenToClient(Mouse.CursorPos));
end;

procedure TACLChatView.UpdateHotTrack(const P: TPoint);
var
  LHot: TACLChatHitTest;
begin
  if (P.X < 0) or (csDesigning in ComponentState) then
    LHot.Reset
  else
    LHot := CalculateHitTest(P);
  if not LHot.SameAs(FHot) then
  begin
    FHot := LHot;
    Application.CancelHint;
    if LHot.IsClickable then
      Cursor := crHandPoint
    else
      Cursor := crDefault;
    Invalidate;
  end;
end;

procedure TACLChatView.UpdateLayout;
var
  LMessage: TACLChatMessage;
  LOldHeight: Integer;
  LOldMax: Integer;
  LPadding: TRect;
  LPass: Integer;
  LView: TRect;
  LWidth: Integer;
  I, Y: Integer;
begin
  // The timer is the last thing the constructor creates and the first the destructor frees.
  if FTimer = nil then
    Exit;
  if (FUpdateCount > 0) or FInLayout or (csDestroying in ComponentState) then
  begin
    FLayoutPending := True;
    Exit;
  end;
  FLayoutPending := False;
  FInLayout := True;
  try
    LOldHeight := FContentHeight;
    LOldMax := GetMaxScrollPos;
    LPadding := Padding.GetScaledMargins(FCurrentPPI);
    // The second pass runs only when the scroll bar has just appeared and taken some width.
    for LPass := 0 to 1 do
    begin
      LView := ClientRect;
      LView.Content(GetContentOffset);
      // The bar takes its thickness from the skin on the first call; the second one places it.
      FScrollBar.SetBounds(LView.Right - FScrollBar.Width, LView.Top, FScrollBar.Width, LView.Height);
      FScrollBar.SetBounds(LView.Right - FScrollBar.Width, LView.Top, FScrollBar.Width, LView.Height);

      LView := GetContentRect;
      LWidth := LView.Width - LPadding.Left - LPadding.Right;
      if LWidth <> FLayoutWidth then
      begin
        FLayoutWidth := LWidth;
        for I := 0 to FMessages.Count - 1 do
          FMessages[I].FValid := False;
      end;
      if LWidth <= 0 then
        Break;

      Y := LPadding.Top;
      for I := 0 to FMessages.Count - 1 do
      begin
        LMessage := FMessages[I];
        if not LMessage.FValid then
          CalculateMessage(LMessage, LWidth);
        LMessage.FTop := Y;
        Inc(Y, LMessage.FHeight + Scale(16));
      end;
      if FMessages.Count > 0 then
        FContentHeight := Y - Scale(16) + LPadding.Bottom
      else
        FContentHeight := 0;

      if FMessages.Count = 0 then
      begin
        LView.Inflate(-LPadding.Left, -LPadding.Top);
        CalculateEmptyState(LView);
      end;

      if FScrollBar.Visible = (FContentHeight > GetContentRect.Height) then
        Break;
      // Hiding the bar gives the text more room and may make it fit: it stays for this pass.
      if FScrollBar.Visible and (LPass > 0) then
        Break;
      FScrollBar.Visible := not FScrollBar.Visible;
    end;

    if FStickToBottom then
      FScrollPos := GetMaxScrollPos
    else
    begin
      FScrollPos := EnsureRange(FScrollPos, 0, GetMaxScrollPos);
      if (FContentHeight > LOldHeight) and (GetMaxScrollPos > LOldMax) then
        FHasNewContent := True;
    end;
    UpdateScrollBar;
  finally
    FInLayout := False;
  end;
  UpdateHotTrack;
  Invalidate;
end;

procedure TACLChatView.UpdateResources;

  function Pick(AResource: TACLResourceColor; AFallback: TAlphaColor): TAlphaColor;
  begin
    Result := AResource.Value;
    if (Result = TAlphaColor.None) or (Result = TAlphaColor.Default) then
      Result := AFallback
    else
      Result.A := MaxByte;
  end;

var
  LBackground: TAlphaColor;
  LDark: Boolean;
  LHeight: Integer;
  LText: TAlphaColor;
begin
  if FStyle = nil then
    Exit;

  LDark := TACLApplication.IsDarkMode;
  if LDark then
    LBackground := Pick(Style.ColorContent1, TAlphaColor($FF202020))
  else
    LBackground := Pick(Style.ColorContent1, TAlphaColor($FFFFFFFF));
  LDark := ChatIsDark(LBackground);
  if LDark then
    LText := Pick(Style.ColorText, TAlphaColor($FFE8E8E8))
  else
    LText := Pick(Style.ColorText, TAlphaColor($FF1E1E1E));

  FColors[ccBackground] := LBackground;
  FColors[ccText] := LText;
  FColors[ccMuted] := Pick(Style.ColorTextMuted, acChatBlend(LText, LBackground, 150));
  if LDark then
    FColors[ccAccent] := Pick(Style.ColorAccent, TAlphaColor($FF6CB2F0))
  else
    FColors[ccAccent] := Pick(Style.ColorAccent, TAlphaColor($FF1F6FBF));
  FColors[ccUserBubble] := Pick(Style.ColorUserBubble, acChatBlend(FColors[ccAccent], LBackground, 56));
  FColors[ccUserText] := Pick(Style.ColorUserText, LText);
  FColors[ccCodeBack] := Pick(Style.ColorCodeBackground, acChatBlend(LText, LBackground, 20));
  FColors[ccCodeText] := Pick(Style.ColorCodeText, LText);
  FColors[ccInlineCode] := acChatBlend(LText, LBackground, 34);
  if LDark then
  begin
    FColors[ccError] := Pick(Style.ColorError, TAlphaColor($FFFF7B72));
    FColors[ccSuccess] := Pick(Style.ColorSuccess, TAlphaColor($FF56D364));
  end
  else
  begin
    FColors[ccError] := Pick(Style.ColorError, TAlphaColor($FFC62828));
    FColors[ccSuccess] := Pick(Style.ColorSuccess, TAlphaColor($FF2E7D32));
  end;
  FColors[ccErrorBack] := Pick(Style.ColorErrorBackground, acChatBlend(FColors[ccError], LBackground, 36));
  FColors[ccBorder] := acChatBlend(LText, LBackground, 64);
  FColors[ccHover] := acChatBlend(LText, LBackground, 28);

  FFonts[cfText].Assign(Style.FontText);
  FFonts[cfText].Color := FColors[ccText].ToColor;
  LHeight := FFonts[cfText].Height;

  FFonts[cfUser].Assign(FFonts[cfText]);
  FFonts[cfUser].Color := FColors[ccUserText].ToColor;
  FFonts[cfNotice].Assign(FFonts[cfText]);
  FFonts[cfNotice].Color := FColors[ccMuted].ToColor;
  FFonts[cfError].Assign(FFonts[cfText]);
  // The bar and the background carry the alert; the text keeps the reading colour, so it stays legible.
  FFonts[cfError].Color := LText.ToColor;

  // A font that the skin does not define comes back as the default one:
  // the code then gets a fixed-pitch face, the caption a smaller size, the title a larger one.
  FFonts[cfCode].Assign(Style.FontCode);
  if SameText(FFonts[cfCode].Name, FFonts[cfText].Name) then
    FFonts[cfCode].Name := 'Consolas';
  FFonts[cfCode].Color := FColors[ccCodeText].ToColor;

  FFonts[cfSmall].Assign(Style.FontCaption);
  if FFonts[cfSmall].Height = LHeight then
    FFonts[cfSmall].Height := MulDiv(LHeight, 9, 10);
  FFonts[cfSmall].Color := FColors[ccMuted].ToColor;

  FFonts[cfTitle].Assign(Style.FontTitle);
  if (FFonts[cfTitle].Height = LHeight) and (FFonts[cfTitle].Style = FFonts[cfText].Style) then
  begin
    FFonts[cfTitle].Height := MulDiv(LHeight, 14, 10);
    FFonts[cfTitle].Style := [fsBold];
  end;
  FFonts[cfTitle].Color := FColors[ccText].ToColor;
end;

procedure TACLChatView.UpdateScrollBar;
begin
  if FScrollBar.Visible then
    FScrollBar.SetScrollParams(0, FContentHeight - 1, FScrollPos, GetContentRect.Height);
end;

procedure TACLChatView.UpdateTransparency;
begin
  if Transparent or Style.IsTransparentBackground then
    ControlStyle := ControlStyle - [csOpaque]
  else
    ControlStyle := ControlStyle + [csOpaque];
end;

procedure TACLChatView.WMGetDlgCode(var Message: TWMGetDlgCode);
begin
  Message.Result := DLGC_WANTARROWS;
end;

constructor TACLChatView.Create(AOwner: TComponent);
var
  LCaption: TACLChatCaption;
  LFont: TFontId;
begin
  inherited Create(AOwner);
  ControlStyle := ControlStyle + [csOpaque, csCaptureMouse] - [csAcceptsControls];
  FDefaultSize := TSize.Create(320, 400);
  FBorders := acAllBorders;
  ShowHint := True;
  for LCaption := Low(TACLChatCaption) to High(TACLChatCaption) do
    FCaptions[LCaption] := DefaultCaptions[LCaption];
  FCopied.Reset;
  FHot.Reset;
  FPressed.Reset;
  FMenuTarget.Reset;
  FLayoutWidth := -1;
  FGroupSimilarToolCalls := True;
  FSimilarToolCallsThreshold := DefaultSimilarToolCallsThreshold;
  FStickToBottom := True;
  for LFont := Low(TFontId) to High(TFontId) do
    FFonts[LFont] := TFont.Create;
  FMessages := TObjectList<TACLChatMessage>.Create;
  FSuggestions := TStringList.Create;
  FSuggestions.OnChange := HandlerSuggestionsChanged;
  FStyle := TACLStyleChatView.Create(Self);
  FStyleScrollBox := TACLStyleScrollBox.Create(Self);
  FScrollBar := TACLScrollBar.CreateEx(Self, sbVertical, FStyleScrollBox, soReference);
  FScrollBar.Visible := False;
  FScrollBar.Parent := Self;
  FScrollBar.OnScroll := HandlerScroll;
  FTimer := TACLTimer.CreateEx(HandlerTimer, AnimationInterval);
  FTimer.Enabled := False;
  DoubleBuffered := True;
  FocusOnClick := True;
  TabStop := True;
  UpdateResources;
end;

function TACLChatView.AddToolCall(AMessage: TACLChatMessage;
  const AName, ASummary: string): TACLChatToolCall;
begin
  Result := AMessage.ToolCalls.Add(AName, ASummary);
end;

function TACLChatView.CalculateHitTest(const P: TPoint): TACLChatHitTest;
var
  LBlock: TACLChatBlock;
  LCall: TACLChatToolCall;
  LLink: TACLTextLayoutBlockHyperlink;
  LLocal: TPoint;
  LMessage: TACLChatMessage;
  LOrigin: TPoint;
  I, J: Integer;
begin
  Result.Reset;
  if not GetContentRect.Contains(P) then
    Exit;

  if IsJumpVisible and GetJumpRect.Contains(P) then
  begin
    Result.Kind := chkJump;
    Exit;
  end;

  if FMessages.Count = 0 then
  begin
    for I := 0 to High(FEmptyChips) do
      if FEmptyChips[I].Contains(P) then
      begin
        Result.Kind := chkSuggestion;
        Result.Index := I;
        Exit;
      end;
    Exit;
  end;

  for I := 0 to FMessages.Count - 1 do
  begin
    LMessage := FMessages[I];
    LOrigin := GetMessageOrigin(LMessage);
    if P.Y < LOrigin.Y then
      Exit;
    if P.Y >= LOrigin.Y + LMessage.FHeight then
      Continue;

    LLocal := Point(P.X - LOrigin.X, P.Y - LOrigin.Y);
    Result.Kind := chkMessage;
    Result.Message := LMessage;
    if LMessage.FCopyRect.Contains(LLocal) then
      Result.Kind := chkCopy
    else if LMessage.FRetryRect.Contains(LLocal) then
      Result.Kind := chkRetry
    else if LMessage.Thinking.FHeaderRect.Contains(LLocal) then
    begin
      if LMessage.Thinking.Text <> '' then
        Result.Kind := chkThinkingToggle;
    end
    else if LMessage.ToolCalls.FHeaderRect.Contains(LLocal) then
      Result.Kind := chkGroupToggle
    else
    begin
      for J := 0 to LMessage.ToolCalls.Count - 1 do
      begin
        LCall := LMessage.ToolCalls[J];
        if LCall.FRunRect.Contains(LLocal) then
        begin
          Result.Kind := chkToolRunToggle;
          Result.Index := J;
          Exit;
        end;
        if LCall.FMoreRect.Contains(LLocal) then
        begin
          Result.Kind := chkToolMore;
          Result.Index := J;
          Exit;
        end;
        if LCall.FRect.Contains(LLocal) then
        begin
          if LCall.CanExpand then
          begin
            Result.Kind := chkToolToggle;
            Result.Index := J;
          end;
          Exit;
        end;
      end;

      for J := 0 to LMessage.FBlocks.Count - 1 do
      begin
        LBlock := LMessage.FBlocks[J];
        if LBlock.CopyRect.Contains(LLocal) then
        begin
          Result.Kind := chkCopyCode;
          Result.Index := J;
          Break;
        end;
        if (LBlock.Kind = cbkCode) and LBlock.Box.Contains(LLocal) then
          Result.Index := J;
        if (LBlock.Layout <> nil) and LBlock.Bounds.Contains(LLocal) then
        begin
          if LBlock.Layout.FindHyperlink(Point(LLocal.X - LBlock.Bounds.Left,
            LLocal.Y - LBlock.Bounds.Top), LLink) then
          begin
            Result.Kind := chkLink;
            Result.Link := LLink.Hyperlink;
          end;
          Break;
        end;
      end;
    end;
    Exit;
  end;
end;

procedure TACLChatView.CalculateMessage(AMessage: TACLChatMessage; AWidth: Integer);
var
  LCopySize: TSize;
  LGap: Integer;
  LY: Integer;

  function NewLayout(const AText: string; AFont: TFontId; AFormatted: Boolean): TACLTextLayout;
  var
    LSettings: TACLTextFormatSettings;
  begin
    Result := TACLTextLayout.Create(FFonts[AFont]);
    Result.SetOption(atoWordWrap, True);
    Result.SetOption(atoAutoHeight, True);
    // A long word, a path or a line of code must not run out of the view.
    Result.SetOption(atoCharBreak, True);
    if AFormatted then
    begin
      LSettings := TACLTextFormatSettings.Formatted;
      LSettings.AllowAutoURLDetect := True;
    end
    else
      LSettings := TACLTextFormatSettings.PlainText;
    Result.SetText(AText, LSettings);
    ChatGlueBrackets(Result);
  end;

  function Measure(ALayout: TACLTextLayout; AMaxWidth: Integer): TSize;
  begin
    ALayout.Bounds := Rect(0, 0, Max(AMaxWidth, Scale(24)), LayoutMaxHeight);
    ALayout.Calculate(MeasureCanvas);
    Result := ALayout.MeasureSize;
    Result.cy := Max(Result.cy, acFontHeight(ALayout.Font));
  end;

  function NewBlock(AKind: TACLChatBlockKind; const AText: string;
    AFont: TFontId; AFormatted: Boolean): TACLChatBlock;
  begin
    Result := TACLChatBlock.Create;
    Result.Kind := AKind;
    if AKind <> cbkRule then
      Result.Layout := NewLayout(AText, AFont, AFormatted);
    AMessage.FBlocks.Add(Result);
  end;

  procedure CalculateBubble;
  var
    LBlock: TACLChatBlock;
    LMaxWidth: Integer;
    LPadX, LPadY: Integer;
    LSize: TSize;
  begin
    LPadX := Scale(12);
    LPadY := Scale(7);
    LMaxWidth := Min(AWidth * BubbleMaxWidthPercent div 100, AWidth - LCopySize.cx - LGap);
    LMaxWidth := Max(LMaxWidth, Scale(60));
    // The text of the user is never read as markup.
    LBlock := NewBlock(cbkText, AMessage.Text, cfUser, False);
    LSize := Measure(LBlock.Layout, LMaxWidth - 2 * LPadX);
    AMessage.FBoxRect := Bounds(AWidth - LSize.cx - 2 * LPadX, 0, LSize.cx + 2 * LPadX, LSize.cy + 2 * LPadY);
    LBlock.Bounds := Bounds(AMessage.FBoxRect.Left + LPadX, LPadY, LSize.cx, LSize.cy);
    AMessage.FCopyRect := Bounds(Max(0, AMessage.FBoxRect.Left - LGap - LCopySize.cx),
      (acFontHeight(FFonts[cfUser]) + 2 * LPadY - LCopySize.cy) div 2, LCopySize.cx, LCopySize.cy);
    LY := AMessage.FBoxRect.Bottom;
  end;

  procedure CalculateNotice;
  var
    LBlock: TACLChatBlock;
    LSize: TSize;
  begin
    LBlock := NewBlock(cbkText, AMessage.Text, cfNotice, False);
    LBlock.Layout.HorzAlignment := taCenter;
    LSize := Measure(LBlock.Layout, AWidth);
    LBlock.Bounds := Bounds(0, 0, AWidth, LSize.cy);
    LY := LSize.cy;
  end;

  procedure CalculateError;
  var
    LBlock: TACLChatBlock;
    LPad: Integer;
    LSize: TSize;
  begin
    LPad := Scale(10);
    LBlock := NewBlock(cbkText, AMessage.Text, cfError, False);
    LSize := Measure(LBlock.Layout, AWidth - 2 * LPad - Scale(3) - LCopySize.cx - LGap);
    LBlock.Bounds := Bounds(LPad + Scale(3), LPad, LSize.cx, LSize.cy);
    LY := LBlock.Bounds.Bottom;
    if AMessage.CanRetry then
    begin
      LSize := ButtonSize(FCaptions[ccpRetry]);
      AMessage.FRetryRect := Bounds(LBlock.Bounds.Left, LY + Scale(8), LSize.cx, LSize.cy);
      LY := AMessage.FRetryRect.Bottom;
    end;
    Inc(LY, LPad);
    AMessage.FBoxRect := Rect(0, 0, AWidth, LY);
    AMessage.FCopyRect := Bounds(AWidth - LCopySize.cx - Scale(6), Scale(6), LCopySize.cx, LCopySize.cy);
  end;

  function HeaderWidth(const ACaption: string): Integer;
  begin
    Result := Min(AWidth, acTextSize(FFonts[cfSmall], ACaption).cx + Scale(14 + 6 + 8));
  end;

  procedure CalculateThinking;
  var
    LSize: TSize;
    LThinking: TACLChatThinking;
  begin
    LThinking := AMessage.Thinking;
    FreeAndNil(LThinking.FLayout);
    LThinking.FHeaderRect := NullRect;
    LThinking.FTextRect := NullRect;
    if LThinking.IsEmpty then
      Exit;
    LThinking.FHeaderRect := Bounds(0, LY, HeaderWidth(GetThinkingCaption(LThinking)), RowHeight);
    Inc(LY, RowHeight);
    if LThinking.Expanded and (LThinking.Text <> '') then
    begin
      LThinking.FLayout := NewLayout(LThinking.Text, cfNotice, False);
      LSize := Measure(LThinking.FLayout, AWidth - Scale(20));
      LThinking.FTextRect := Bounds(Scale(20), LY + Scale(2), AWidth - Scale(20), LSize.cy);
      LY := LThinking.FTextRect.Bottom + Scale(4);
    end;
    Inc(LY, Scale(2));
  end;

  procedure CalculateToolCalls;
  var
    LCall: TACLChatToolCall;
    LGroup: TACLChatToolCallGroup;
    LIndent: Integer;
    LMore: Boolean;
    LPreview: string;
    LSize: TSize;
    LText: string;
    LTruncated: Boolean;
    I, K: Integer;
    // The calls of the run that starts at LRunFirst are still to come.
    LRunFirst, LRunLeft: Integer;
    LRunIndent: Integer;
  begin
    LGroup := AMessage.ToolCalls;
    LGroup.FHeaderRect := NullRect;
    if LGroup.Count = 0 then
      Exit;
    if LGroup.IsCollapsible then
    begin
      LGroup.FHeaderRect := Bounds(0, LY, HeaderWidth(GetGroupCaption(LGroup)), RowHeight);
      Inc(LY, RowHeight);
    end;
    LRunFirst := 0;
    LRunLeft := 0;
    for I := 0 to LGroup.Count - 1 do
    begin
      LCall := LGroup[I];
      LCall.ReleaseLayouts;
      LCall.FRect := NullRect;
      LCall.FMoreRect := NullRect;
      LCall.FRunCount := 0;
      LCall.FRunRect := NullRect;
      for K := 0 to 1 do
      begin
        LCall.FBoxes[K] := NullRect;
        LCall.FLabels[K] := NullRect;
      end;
      if not LGroup.ItemsVisible then
        Continue;

      LRunIndent := 0;
      if LRunLeft = 0 then
      begin
        LRunFirst := I;
        LRunLeft := LGroup.RunLength(I);
        if LRunLeft > 1 then
        begin
          // One line for the run; its calls come under it once the user opens it.
          LCall.FRunCount := LRunLeft;
          LCall.FRunRect := Bounds(0, LY, AWidth, RowHeight);
          Inc(LY, RowHeight);
        end;
      end;
      Dec(LRunLeft);
      if LGroup[LRunFirst].FRunCount > 1 then
      begin
        if not LGroup[LRunFirst].FRunExpanded then
          Continue;
        LRunIndent := Scale(20);
      end;

      LCall.FRect := Bounds(LRunIndent, LY, AWidth - LRunIndent, RowHeight);
      Inc(LY, RowHeight);
      if not (LCall.Expanded and LCall.CanExpand) then
        Continue;

      LIndent := LRunIndent + Scale(20);
      LMore := False;
      for K := 0 to 1 do
      begin
        if K = 0 then
          LText := LCall.Input
        else
          LText := LCall.Output;
        if LText = '' then
          Continue;
        LPreview := ChatPreview(LText, ToolCallPreviewLines, LTruncated);
        LMore := LMore or LTruncated;
        if not LCall.ShowAll then
          LText := LPreview;
        LCall.FLabels[K] := Bounds(LIndent, LY, AWidth - LIndent, acFontHeight(FFonts[cfSmall]) + Scale(4));
        LY := LCall.FLabels[K].Bottom;
        LCall.FLayouts[K] := NewLayout(LText, cfCode, False);
        LSize := Measure(LCall.FLayouts[K], AWidth - LIndent - 2 * Scale(8));
        LCall.FBoxes[K] := Bounds(LIndent, LY, AWidth - LIndent, LSize.cy + 2 * Scale(6));
        LY := LCall.FBoxes[K].Bottom + Scale(4);
      end;
      if LMore then
      begin
        if LCall.ShowAll then
          LSize := ButtonSize(FCaptions[ccpShowLess])
        else
          LSize := ButtonSize(FCaptions[ccpShowMore]);
        LCall.FMoreRect := Bounds(LIndent, LY, LSize.cx, LSize.cy);
        LY := LCall.FMoreRect.Bottom + Scale(6);
      end;
    end;
    Inc(LY, Scale(2));
  end;

  procedure CalculateTodo;
  var
    LList: TACLChatTodoList;
    I: Integer;
  begin
    LList := AMessage.Todo;
    LList.FHeaderRect := NullRect;
    if LList.Count = 0 then
      Exit;
    LList.FHeaderRect := Bounds(0, LY, AWidth, RowHeight);
    Inc(LY, RowHeight);
    for I := 0 to LList.Count - 1 do
    begin
      LList[I].FRect := Bounds(0, LY, AWidth, RowHeight);
      Inc(LY, RowHeight);
    end;
    Inc(LY, Scale(4));
  end;

  procedure CalculateBlocks;
  var
    LBlock: TACLChatBlock;
    LBuilder: TChatMarkdownBuilder;
    LBuilderIntf: IACLChatMarkdownBuilder;
    LHeader: Integer;
    LIndent: Integer;
    LItem: TMarkdownItem;
    LPad: Integer;
    LProvider: IACLChatMarkdownProvider;
    LSize: TSize;
    LText: string;
    I: Integer;
  begin
    if AMessage.Text = '' then
      Exit;
    LBuilder := TChatMarkdownBuilder.Create(FColors[ccInlineCode]);
    LBuilderIntf := LBuilder;
    LProvider := FMarkdownProvider;
    if LProvider = nil then
      LProvider := TACLChatMarkdownParser.Create;
    LProvider.Parse(AMessage.Text, LBuilderIntf);
    LBuilderIntf.EndBlock;

    for I := 0 to LBuilder.Items.Count - 1 do
    begin
      LItem := LBuilder.Items[I];
      if I > 0 then
      begin
        if (LItem.Kind = mbkListItem) and (LBuilder.Items[I - 1].Kind = mbkListItem) then
          Inc(LY, Scale(3))
        else if LItem.Kind = mbkHeading then
          Inc(LY, Scale(12))
        else
          Inc(LY, Scale(8));
      end;
      case LItem.Kind of
        mbkCode:
          begin
            LPad := Scale(10);
            LHeader := 0;
            if LItem.Param <> '' then
              LHeader := acFontHeight(FFonts[cfSmall]) + Scale(4);
            LBlock := NewBlock(cbkCode, LItem.Text, cfCode, False);
            LBlock.Source := LItem.Text;
            LBlock.Marker := LItem.Param;
            LSize := Measure(LBlock.Layout, AWidth - 2 * LPad);
            LBlock.Box := Bounds(0, LY, AWidth, LSize.cy + 2 * LPad + LHeader);
            LBlock.MarkerRect := Bounds(LPad, LY + Scale(6), AWidth - 2 * LPad - LCopySize.cx, LHeader);
            LBlock.Bounds := Bounds(LPad, LY + LPad + LHeader, AWidth - 2 * LPad, LSize.cy);
            LBlock.CopyRect := Bounds(AWidth - LCopySize.cx - Scale(4), LY + Scale(4), LCopySize.cx, LCopySize.cy);
            LY := LBlock.Box.Bottom;
          end;

        mbkListItem:
          begin
            LIndent := Scale(8) + LItem.Level * Scale(16);
            LBlock := NewBlock(cbkListItem, LItem.Text, cfText, True);
            LBlock.Marker := LItem.Param;
            if LBlock.Marker = '' then
              LBlock.Marker := #$2022;
            LSize := acTextSize(FFonts[cfText], LBlock.Marker);
            LBlock.MarkerRect := Bounds(LIndent, LY, Max(LSize.cx, Scale(10)), LSize.cy);
            LIndent := LBlock.MarkerRect.Right + Scale(6);
            LSize := Measure(LBlock.Layout, AWidth - LIndent);
            LBlock.Bounds := Bounds(LIndent, LY, AWidth - LIndent, LSize.cy);
            LY := LBlock.Bounds.Bottom;
          end;

        mbkQuote:
          begin
            LIndent := Scale(12) * (LItem.Level + 1);
            LBlock := NewBlock(cbkQuote, LItem.Text, cfNotice, True);
            LSize := Measure(LBlock.Layout, AWidth - LIndent);
            LBlock.Bounds := Bounds(LIndent, LY, AWidth - LIndent, LSize.cy);
            LBlock.Box := Bounds(LIndent - Scale(12), LY, Scale(3), LSize.cy);
            LY := LBlock.Bounds.Bottom;
          end;

        mbkRule:
          begin
            LBlock := NewBlock(cbkRule, '', cfText, False);
            LBlock.Box := Bounds(0, LY + Scale(2), AWidth, Max(1, Scale(1)));
            LY := LBlock.Box.Bottom + Scale(2);
          end;

      else
        LText := LItem.Text;
        if LItem.Kind = mbkHeading then
        begin
          LText := '[b]' + LText + '[/b]';
          if LItem.Level <= 2 then
            LText := '[big]' + LText + '[/big]';
        end;
        LBlock := NewBlock(cbkText, LText, cfText, True);
        LSize := Measure(LBlock.Layout, AWidth);
        LBlock.Bounds := Bounds(0, LY, AWidth, LSize.cy);
        LY := LBlock.Bounds.Bottom;
      end;
    end;
  end;

  procedure CalculateAssistant;
  var
    LHeader: Integer;
  begin
    LHeader := Max(acFontHeight(FFonts[cfSmall]), LCopySize.cy);
    AMessage.FCopyRect := Bounds(AWidth - LCopySize.cx, 0, LCopySize.cx, LCopySize.cy);
    if AMessage.Caption <> '' then
    begin
      AMessage.FCaptionRect := Bounds(0, 0, AWidth - LCopySize.cx - LGap, LHeader);
      LY := LHeader + Scale(4);
    end;
    CalculateThinking;
    CalculateToolCalls;
    CalculateTodo;
    CalculateBlocks;
    if AMessage.Busy then
    begin
      if AMessage.FBlocks.Count > 0 then
        Inc(LY, Scale(8));
      AMessage.FBusyRect := Bounds(0, LY, AWidth, RowHeight);
      LY := AMessage.FBusyRect.Bottom;
    end;
    // Nothing to copy yet.
    if AMessage.Text = '' then
      AMessage.FCopyRect := NullRect;
    LY := Max(LY, LHeader);
  end;

begin
  AMessage.FBlocks.Clear;
  AMessage.FBoxRect := NullRect;
  AMessage.FBusyRect := NullRect;
  AMessage.FCaptionRect := NullRect;
  AMessage.FCopyRect := NullRect;
  AMessage.FRetryRect := NullRect;
  LCopySize := CopyButtonSize;
  LGap := Scale(6);
  LY := 0;
  case AMessage.Role of
    crUser:
      CalculateBubble;
    crNotice:
      CalculateNotice;
    crError:
      CalculateError;
  else
    CalculateAssistant;
  end;
  AMessage.FHeight := LY;
  AMessage.FValid := True;
end;

procedure TACLChatView.DoClick(const AHitTest: TACLChatHitTest);
var
  LCall: TACLChatToolCall;
  LHadNewContent: Boolean;
begin
  LHadNewContent := FHasNewContent;
  case AHitTest.Kind of
    chkCopy:
      CopyMessage(AHitTest.Message);
    chkCopyCode:
      CopyCode(AHitTest.Message, AHitTest.Index);
    chkRetry:
      DoRetry(AHitTest.Message);
    chkThinkingToggle:
      AHitTest.Message.Thinking.Expanded := not AHitTest.Message.Thinking.Expanded;
    chkGroupToggle:
      AHitTest.Message.ToolCalls.Expanded := not AHitTest.Message.ToolCalls.Expanded;
    chkToolRunToggle:
      AHitTest.Message.ToolCalls.RunExpanded[AHitTest.Index] :=
        not AHitTest.Message.ToolCalls.RunExpanded[AHitTest.Index];
    chkToolToggle, chkToolMore:
      if InRange(AHitTest.Index, 0, AHitTest.Message.ToolCalls.Count - 1) then
      begin
        LCall := AHitTest.Message.ToolCalls[AHitTest.Index];
        if AHitTest.Kind = chkToolMore then
          LCall.ShowAll := not LCall.ShowAll
        else
          LCall.Expanded := not LCall.Expanded;
      end;
    chkLink:
      DoLinkClick(AHitTest.Link);
    chkSuggestion:
      DoSuggestionClick(AHitTest.Index);
    chkJump:
      ScrollToBottom;
  else;
  end;
  // What the user opened by hand is not a new message.
  if AHitTest.Kind in [chkThinkingToggle, chkGroupToggle, chkToolToggle, chkToolMore, chkToolRunToggle] then
  begin
    if FHasNewContent <> LHadNewContent then
    begin
      FHasNewContent := LHadNewContent;
      Invalidate;
    end;
  end;
end;

procedure TACLChatView.DrawBusy(AMessage: TACLChatMessage; const AOrigin: TPoint; APass: TDrawPass);
var
  LRect: TRect;
  LSeconds: Integer;
  LWidth: Integer;
begin
  if AMessage.FBusyRect.IsEmpty then
    Exit;
  LRect := ChatShift(AMessage.FBusyRect, AOrigin);
  if APass = dpShapes then
    acChatDrawTypingDots(ExPainter, LRect, FColors[ccAccent], FColors[ccBackground],
      FCurrentPPI, acChatTicks, acChatAnimationsEnabled)
  else
  begin
    LRect.Left := LRect.Left + acChatTypingDotsWidth(FCurrentPPI) + Scale(8);
    LWidth := acChatDrawGlowText(Canvas, AMessage.Status, LRect, FFonts[cfSmall],
      FColors[ccMuted].ToColor, FColors[ccText].ToColor, acChatTicks, acChatAnimationsEnabled);
    LSeconds := AMessage.ElapsedSeconds;
    if LSeconds >= ElapsedDelay then
    begin
      if LWidth > 0 then
        LRect.Left := LRect.Left + LWidth + Scale(10);
      DrawTextLine(Format('%d s', [LSeconds]), LRect, cfSmall, ccMuted);
    end;
  end;
end;

procedure TACLChatView.DrawChevron(const R: TRect; AExpanded: Boolean);
var
  LCenter: TPoint;
  LHalf: Integer;
  LSize: Integer;
begin
  // It points right while the part is folded, down once it is shown.
  LCenter := R.CenterPoint;
  LSize := Scale(3);
  LHalf := LSize div 2;
  if AExpanded then
  begin
    ExPainter.Line(LCenter.X - LSize, LCenter.Y - LHalf, LCenter.X, LCenter.Y + LSize - LHalf, FColors[ccMuted], PenWidth);
    ExPainter.Line(LCenter.X + LSize, LCenter.Y - LHalf, LCenter.X, LCenter.Y + LSize - LHalf, FColors[ccMuted], PenWidth);
  end
  else
  begin
    ExPainter.Line(LCenter.X - LHalf, LCenter.Y - LSize, LCenter.X + LSize - LHalf, LCenter.Y, FColors[ccMuted], PenWidth);
    ExPainter.Line(LCenter.X - LHalf, LCenter.Y + LSize, LCenter.X + LSize - LHalf, LCenter.Y, FColors[ccMuted], PenWidth);
  end;
end;

procedure TACLChatView.DrawLayout(ALayout: TACLTextLayout; const R: TRect);
var
  LClip: TRect;
begin
  LClip := R;
  LClip.Intersect(GetContentRect);
  if not LClip.IsEmpty then
    ALayout.DrawTo(Canvas, LClip, R.TopLeft);
end;

procedure TACLChatView.DrawMessage(AMessage: TACLChatMessage; APass: TDrawPass);
var
  LBlock: TACLChatBlock;
  LClip: TRect;
  LHitTest: TACLChatHitTest;
  LOrigin: TPoint;
  LRect: TRect;
  I: Integer;
begin
  LOrigin := GetMessageOrigin(AMessage);
  LClip := GetContentRect;

  if APass = dpShapes then
  begin
    if (AMessage = FFocusedMessage) and Focused then
    begin
      ExPainter.FillRectangle(Bounds(LOrigin.X - Scale(7), LOrigin.Y, Scale(2), AMessage.FHeight),
        FColors[ccAccent]);
    end;
    case AMessage.Role of
      crUser:
        DrawRoundRect(ChatShift(AMessage.FBoxRect, LOrigin), Scale(10), FColors[ccUserBubble], TAlphaColor.None);
      crError:
        begin
          LRect := ChatShift(AMessage.FBoxRect, LOrigin);
          DrawRoundRect(LRect, Scale(4), FColors[ccErrorBack], TAlphaColor.None);
          LRect.Right := LRect.Left + Scale(3);
          ExPainter.FillRectangle(LRect, FColors[ccError]);
        end;
    else;
    end;
  end
  else
    if not AMessage.FCaptionRect.IsEmpty then
      DrawTextLine(AMessage.Caption, ChatShift(AMessage.FCaptionRect, LOrigin), cfSmall, ccMuted);

  DrawThinking(AMessage, LOrigin, APass);
  DrawToolCalls(AMessage, LOrigin, APass);
  DrawTodo(AMessage, LOrigin, APass);

  for I := 0 to AMessage.FBlocks.Count - 1 do
  begin
    LBlock := AMessage.FBlocks[I];
    LRect := ChatShift(LBlock.Bounds, LOrigin);
    if LBlock.Kind in [cbkCode, cbkRule] then
      LRect := ChatShift(LBlock.Box, LOrigin);
    if (LRect.Top >= LClip.Bottom) or (LRect.Bottom <= LClip.Top) then
      Continue;
    if APass = dpShapes then
      case LBlock.Kind of
        cbkCode:
          DrawRoundRect(LRect, Scale(6), FColors[ccCodeBack], TAlphaColor.None);
        cbkQuote, cbkRule:
          ExPainter.FillRectangle(ChatShift(LBlock.Box, LOrigin), FColors[ccBorder]);
      else;
      end
    else
    begin
      if LBlock.Marker <> '' then
      begin
        if LBlock.Kind = cbkCode then
          DrawTextLine(LBlock.Marker, ChatShift(LBlock.MarkerRect, LOrigin), cfSmall, ccMuted)
        else
          DrawTextLine(LBlock.Marker, ChatShift(LBlock.MarkerRect, LOrigin), cfText, ccMuted, taRightJustify);
      end;
      if LBlock.Layout <> nil then
        DrawLayout(LBlock.Layout, ChatShift(LBlock.Bounds, LOrigin));
    end;
  end;

  DrawBusy(AMessage, LOrigin, APass);

  if not AMessage.FRetryRect.IsEmpty then
  begin
    LHitTest.Reset;
    LHitTest.Kind := chkRetry;
    LHitTest.Message := AMessage;
    DrawButton(ChatShift(AMessage.FRetryRect, LOrigin), FCaptions[ccpRetry], LHitTest, True, APass);
  end;

  // The buttons come last: they may lie over the text.
  if IsCopyVisible(AMessage) then
  begin
    LHitTest.Reset;
    LHitTest.Message := AMessage;
    for I := 0 to AMessage.FBlocks.Count - 1 do
    begin
      LBlock := AMessage.FBlocks[I];
      if LBlock.CopyRect.IsEmpty then
        Continue;
      LHitTest.Kind := chkCopyCode;
      LHitTest.Index := I;
      if FCopied.SameAs(LHitTest) or (AMessage = FHot.Message) then
        DrawCopyButton(ChatShift(LBlock.CopyRect, LOrigin), LHitTest, APass);
    end;

    if not AMessage.FCopyRect.IsEmpty then
    begin
      LHitTest.Kind := chkCopy;
      LHitTest.Index := -1;
      DrawCopyButton(ChatShift(AMessage.FCopyRect, LOrigin), LHitTest, APass);
    end;
  end;
end;

procedure TACLChatView.DrawCopyButton(const R: TRect; const AHitTest: TACLChatHitTest; APass: TDrawPass);
var
  LColor: TAlphaColor;
  LFill: TAlphaColor;
  LHot: Boolean;
  LOffset: Integer;
  LRect: TRect;
  LSize: Integer;
begin
  if APass <> dpShapes then
    Exit;
  // Two sheets, one over the other; a check mark for a moment once the text is copied.
  LHot := FHot.SameAs(AHitTest);
  if LHot and FPressed.SameAs(AHitTest) then
    LFill := acChatBlend(FColors[ccText], FColors[ccBackground], 46)
  else if LHot then
    LFill := FColors[ccHover]
  else
    LFill := FColors[ccBackground];
  DrawRoundRect(R, Scale(4), LFill, FColors[ccBorder]);
  if FCopied.SameAs(AHitTest) then
  begin
    DrawStateIcon(R, ctsDone, False);
    Exit;
  end;
  if LHot then
    LColor := FColors[ccText]
  else
    LColor := FColors[ccMuted];
  LSize := Scale(8);
  LOffset := Scale(3);
  LRect.Left := R.CenterPoint.X - (LSize + LOffset) div 2;
  LRect.Top := R.CenterPoint.Y - (LSize + LOffset) div 2;
  LRect.Right := LRect.Left + LSize;
  LRect.Bottom := LRect.Top + LSize;
  DrawRoundRect(LRect, Scale(1), TAlphaColor.None, LColor);
  LRect.Offset(LOffset, LOffset);
  DrawRoundRect(LRect, Scale(1), LFill, LColor);
end;

procedure TACLChatView.DrawStateIcon(const R: TRect; AState: TACLChatToolCallState; AAnimated: Boolean);
const
  Period = 900;
var
  LAngle: Single;
  LCenter: TPoint;
  LPath: TACL2DRenderPath;
  LSize: Single;
begin
  LCenter := R.CenterPoint;
  LSize := R.Width / 2 - Scale(3);
  case AState of
    ctsDone:
      begin
        ExPainter.Line(LCenter.X - LSize, LCenter.Y, LCenter.X - LSize * 0.25, LCenter.Y + LSize * 0.7,
          FColors[ccSuccess], PenWidth);
        ExPainter.Line(LCenter.X - LSize * 0.25, LCenter.Y + LSize * 0.7, LCenter.X + LSize, LCenter.Y - LSize * 0.7,
          FColors[ccSuccess], PenWidth);
      end;
    ctsFailed:
      begin
        LSize := LSize * 0.8;
        ExPainter.Line(LCenter.X - LSize, LCenter.Y - LSize, LCenter.X + LSize, LCenter.Y + LSize,
          FColors[ccError], PenWidth);
        ExPainter.Line(LCenter.X + LSize, LCenter.Y - LSize, LCenter.X - LSize, LCenter.Y + LSize,
          FColors[ccError], PenWidth);
      end;
  else
    if AAnimated then
    begin
      LAngle := 0;
      if acChatAnimationsEnabled then
        LAngle := (acChatTicks mod Period) * 360 / Period;
      LPath := ExPainter.CreatePath;
      try
        LPath.FigureStart;
        LPath.AddArc(LCenter.X, LCenter.Y, LSize, LSize, LAngle, 270);
        ExPainter.DrawPath(LPath, FColors[ccAccent], PenWidth);
      finally
        LPath.Free;
      end;
    end
    else
      // The agent stopped before the end: no result to show, and nothing spins.
      ExPainter.DrawEllipse(LCenter.X - LSize, LCenter.Y - LSize, LCenter.X + LSize, LCenter.Y + LSize,
        FColors[ccMuted], PenWidth);
  end;
end;

procedure TACLChatView.DrawThinking(AMessage: TACLChatMessage; const AOrigin: TPoint; APass: TDrawPass);
var
  LIcon: TRect;
  LRect: TRect;
  LThinking: TACLChatThinking;
begin
  LThinking := AMessage.Thinking;
  if LThinking.FHeaderRect.IsEmpty then
    Exit;
  LRect := ChatShift(LThinking.FHeaderRect, AOrigin);
  LIcon := LRect;
  LIcon.Right := LIcon.Left + Scale(14);
  if APass = dpShapes then
  begin
    if (FHot.Kind = chkThinkingToggle) and (FHot.Message = AMessage) then
      DrawRoundRect(LRect, Scale(4), FColors[ccHover], TAlphaColor.None);
    if LThinking.Text <> '' then
      DrawChevron(LIcon, LThinking.Expanded);
    if LThinking.FLayout <> nil then
    begin
      LRect := ChatShift(LThinking.FTextRect, AOrigin);
      ExPainter.FillRectangle(Bounds(AOrigin.X + Scale(6), LRect.Top, Scale(2), LRect.Height), FColors[ccBorder]);
    end;
  end
  else
  begin
    LRect.Left := LIcon.Right + Scale(6);
    if LThinking.Active then
      acChatDrawGlowText(Canvas, GetThinkingCaption(LThinking), LRect, FFonts[cfSmall],
        FColors[ccMuted].ToColor, FColors[ccText].ToColor, acChatTicks, acChatAnimationsEnabled)
    else
      DrawTextLine(GetThinkingCaption(LThinking), LRect, cfSmall, ccMuted);
    if LThinking.FLayout <> nil then
      DrawLayout(LThinking.FLayout, ChatShift(LThinking.FTextRect, AOrigin));
  end;
end;

procedure TACLChatView.DrawTodo(AMessage: TACLChatMessage; const AOrigin: TPoint; APass: TDrawPass);
var
  LCenter: TPoint;
  LIcon: TRect;
  LItem: TACLChatTodoItem;
  LList: TACLChatTodoList;
  LRect: TRect;
  LSize: Single;
  LWidth: Integer;
  I: Integer;
begin
  LList := AMessage.Todo;
  if LList.FHeaderRect.IsEmpty then
    Exit;
  if APass = dpText then
  begin
    LRect := ChatShift(LList.FHeaderRect, AOrigin);
    LWidth := acTextSize(FFonts[cfSmall], FCaptions[ccpTodo]).cx;
    DrawTextLine(FCaptions[ccpTodo], LRect, cfSmall, ccText);
    LRect.Left := LRect.Left + LWidth + Scale(8);
    DrawTextLine(Format(FCaptions[ccpTodoSummary], [LList.DoneCount, LList.Count]), LRect, cfSmall, ccMuted);
  end;
  for I := 0 to LList.Count - 1 do
  begin
    LItem := LList[I];
    LRect := ChatShift(LItem.FRect, AOrigin);
    LIcon := LRect;
    LIcon.Right := LIcon.Left + Scale(14);
    LIcon.Top := LRect.CenterPoint.Y - Scale(7);
    LIcon.Bottom := LIcon.Top + Scale(14);
    if APass = dpShapes then
    begin
      LCenter := LIcon.CenterPoint;
      LSize := LIcon.Width / 2 - Scale(3);
      case LItem.State of
        tdsDone:
          DrawStateIcon(LIcon, ctsDone, False);
        tdsInProgress:
          if AMessage.Busy then
            DrawStateIcon(LIcon, ctsRunning, True)
          else
          begin
            ExPainter.DrawEllipse(LCenter.X - LSize, LCenter.Y - LSize, LCenter.X + LSize, LCenter.Y + LSize,
              FColors[ccAccent], PenWidth);
            ExPainter.FillEllipse(LCenter.X - LSize / 2, LCenter.Y - LSize / 2,
              LCenter.X + LSize / 2, LCenter.Y + LSize / 2, FColors[ccAccent]);
          end;
      else
        ExPainter.DrawEllipse(LCenter.X - LSize, LCenter.Y - LSize, LCenter.X + LSize, LCenter.Y + LSize,
          FColors[ccMuted], PenWidth);
      end;
    end
    else
    begin
      LRect.Left := LIcon.Right + Scale(6);
      if LItem.State = tdsDone then
        DrawTextLine(LItem.Caption, LRect, cfSmall, ccMuted)
      else
        DrawTextLine(LItem.Caption, LRect, cfSmall, ccText);
    end;
  end;
end;

procedure TACLChatView.DrawToolCalls(AMessage: TACLChatMessage; const AOrigin: TPoint; APass: TDrawPass);
var
  LCall: TACLChatToolCall;
  LCaption: string;
  LDuration: Integer;
  LGroup: TACLChatToolCallGroup;
  LHitTest: TACLChatHitTest;
  LIcon: TRect;
  LRect: TRect;
  LState: TACLChatToolCallState;
  LWidth: Integer;
  I, K: Integer;
begin
  LGroup := AMessage.ToolCalls;
  if LGroup.Count = 0 then
    Exit;

  if not LGroup.FHeaderRect.IsEmpty then
  begin
    LRect := ChatShift(LGroup.FHeaderRect, AOrigin);
    LIcon := LRect;
    LIcon.Right := LIcon.Left + Scale(14);
    if APass = dpShapes then
    begin
      if (FHot.Kind = chkGroupToggle) and (FHot.Message = AMessage) then
        DrawRoundRect(LRect, Scale(4), FColors[ccHover], TAlphaColor.None);
      DrawChevron(LIcon, LGroup.Expanded);
    end
    else
    begin
      LRect.Left := LIcon.Right + Scale(6);
      DrawTextLine(GetGroupCaption(LGroup), LRect, cfSmall, ccMuted);
    end;
  end;

  LHitTest.Reset;
  LHitTest.Message := AMessage;
  for I := 0 to LGroup.Count - 1 do
  begin
    LCall := LGroup[I];
    LHitTest.Index := I;
    if not LCall.FRunRect.IsEmpty then
    begin
      // The line of a run: the worst state, "name x 7", the summed duration, the chevron.
      LGroup.GetSummary(I, LCall.FRunCount, LDuration, LState);
      LRect := ChatShift(LCall.FRunRect, AOrigin);
      LIcon := LRect;
      LIcon.Right := LIcon.Left + Scale(14);
      LIcon.Top := LRect.CenterPoint.Y - Scale(7);
      LIcon.Bottom := LIcon.Top + Scale(14);
      if APass = dpShapes then
      begin
        LHitTest.Kind := chkToolRunToggle;
        if FHot.SameAs(LHitTest) then
          DrawRoundRect(LRect, Scale(4), FColors[ccHover], TAlphaColor.None);
        DrawStateIcon(LIcon, LState, AMessage.Busy);
        DrawChevron(Rect(LRect.Right - Scale(16), LRect.Top, LRect.Right - Scale(2), LRect.Bottom), LCall.FRunExpanded);
      end
      else
      begin
        LRect.Right := LRect.Right - Scale(20);
        if (LState <> ctsRunning) or AMessage.Busy then
        begin
          LCaption := ChatDuration(LDuration);
          LWidth := acTextSize(FFonts[cfSmall], LCaption).cx;
          DrawTextLine(LCaption, Rect(LRect.Right - LWidth, LRect.Top, LRect.Right, LRect.Bottom), cfSmall, ccMuted);
          LRect.Right := LRect.Right - LWidth - Scale(10);
        end;
        LRect.Left := LIcon.Right + Scale(6);
        LWidth := Min(LRect.Width, acTextSize(FFonts[cfSmall], LCall.Name).cx);
        if LState = ctsFailed then
          DrawTextLine(LCall.Name, LRect, cfSmall, ccError)
        else
          DrawTextLine(LCall.Name, LRect, cfSmall, ccText);
        LRect.Left := LRect.Left + LWidth + acTextSize(FFonts[cfSmall], ' ').cx;
        LCaption := RunCountPrefix + IntToStr(LCall.FRunCount);
        if LRect.Width > Scale(16) then
          DrawTextLine(LCaption, LRect, cfSmall, ccMuted);
        // While the run grows, what its last call is doing.
        LRect.Left := LRect.Left + acTextSize(FFonts[cfSmall], LCaption).cx + Scale(8);
        K := Min(I + LCall.FRunCount, LGroup.Count) - 1;
        if (LState = ctsRunning) and (LGroup[K].Summary <> '') and (LRect.Width > Scale(16)) then
          DrawTextLine(LGroup[K].Summary, LRect, cfSmall, ccMuted);
      end;
    end;
    if LCall.FRect.IsEmpty then
      Continue;
    LRect := ChatShift(LCall.FRect, AOrigin);
    LIcon := LRect;
    LIcon.Right := LIcon.Left + Scale(14);
    LIcon.Top := LRect.CenterPoint.Y - Scale(7);
    LIcon.Bottom := LIcon.Top + Scale(14);
    if APass = dpShapes then
    begin
      LHitTest.Kind := chkToolToggle;
      if FHot.SameAs(LHitTest) then
        DrawRoundRect(LRect, Scale(4), FColors[ccHover], TAlphaColor.None);
      DrawStateIcon(LIcon, LCall.State, AMessage.Busy);
      if LCall.CanExpand then
        DrawChevron(Rect(LRect.Right - Scale(16), LRect.Top, LRect.Right - Scale(2), LRect.Bottom), LCall.Expanded);
      for K := 0 to 1 do
        if not LCall.FBoxes[K].IsEmpty then
          DrawRoundRect(ChatShift(LCall.FBoxes[K], AOrigin), Scale(4), FColors[ccCodeBack], TAlphaColor.None);
    end
    else
    begin
      // From right to left: the chevron, the duration, then the name and what is left for the summary.
      LRect.Right := LRect.Right - Scale(20);
      if (LCall.State <> ctsRunning) or AMessage.Busy then
      begin
        LCaption := ChatDuration(LCall.Duration);
        LWidth := acTextSize(FFonts[cfSmall], LCaption).cx;
        DrawTextLine(LCaption, Rect(LRect.Right - LWidth, LRect.Top, LRect.Right, LRect.Bottom), cfSmall, ccMuted);
        LRect.Right := LRect.Right - LWidth - Scale(10);
      end;
      LRect.Left := LIcon.Right + Scale(6);
      LWidth := Min(LRect.Width, acTextSize(FFonts[cfSmall], LCall.Name).cx);
      if LCall.State = ctsFailed then
        DrawTextLine(LCall.Name, LRect, cfSmall, ccError)
      else
        DrawTextLine(LCall.Name, LRect, cfSmall, ccText);
      LRect.Left := LRect.Left + LWidth + Scale(8);
      if (LCall.Summary <> '') and (LRect.Width > Scale(16)) then
        DrawTextLine(LCall.Summary, LRect, cfSmall, ccMuted);

      for K := 0 to 1 do
        if LCall.FLayouts[K] <> nil then
        begin
          if K = 0 then
            LCaption := FCaptions[ccpInput]
          else
            LCaption := FCaptions[ccpResult];
          DrawTextLine(LCaption, ChatShift(LCall.FLabels[K], AOrigin), cfSmall, ccMuted);
          LRect := ChatShift(LCall.FBoxes[K], AOrigin);
          LRect.Inflate(-Scale(8), -Scale(6));
          DrawLayout(LCall.FLayouts[K], LRect);
        end;
    end;

    if not LCall.FMoreRect.IsEmpty then
    begin
      LHitTest.Kind := chkToolMore;
      if LCall.ShowAll then
        LCaption := FCaptions[ccpShowLess]
      else
        LCaption := FCaptions[ccpShowMore];
      DrawButton(ChatShift(LCall.FMoreRect, AOrigin), LCaption, LHitTest, True, APass);
    end;
  end;
end;

function TACLChatView.GetCaption(AIndex: TACLChatCaption): string;
begin
  Result := FCaptions[AIndex];
end;

function TACLChatView.GetGroupCaption(AGroup: TACLChatToolCallGroup): string;
var
  LDuration: Integer;
  LFailed: Integer;
begin
  Result := Format(FCaptions[ccpToolCalls], [AGroup.Count]);
  LFailed := AGroup.FailedCount;
  if LFailed > 0 then
    Result := Result + ', ' + Format(FCaptions[ccpToolCallsFailed], [LFailed]);
  // The view adds the total itself: the captions an application translated stay as they are.
  LDuration := AGroup.TotalDuration;
  if LDuration >= 1000 then
    Result := Result + DurationSeparator + ChatDuration(LDuration);
end;

function TACLChatView.GetThinkingCaption(AThinking: TACLChatThinking): string;
begin
  if AThinking.Active then
    Result := FCaptions[ccpThinking]
  else if AThinking.Seconds > 0 then
    Result := Format(FCaptions[ccpThoughtFor], [AThinking.Seconds])
  else
    Result := FCaptions[ccpThought];
end;

function TACLChatView.RowHeight: Integer;
begin
  Result := Max(acFontHeight(FFonts[cfSmall]), Scale(14)) + Scale(6);
end;

procedure TACLChatView.SetCaption(AIndex: TACLChatCaption; const AValue: string);
begin
  if FCaptions[AIndex] <> AValue then
  begin
    FCaptions[AIndex] := AValue;
    InvalidateLayout;
  end;
end;

procedure TACLChatView.SetGroupSimilarToolCalls(AValue: Boolean);
begin
  if FGroupSimilarToolCalls <> AValue then
  begin
    FGroupSimilarToolCalls := AValue;
    InvalidateLayout;
  end;
end;

procedure TACLChatView.SetSimilarToolCallsThreshold(AValue: Integer);
begin
  AValue := Max(AValue, 1);
  if FSimilarToolCallsThreshold <> AValue then
  begin
    FSimilarToolCallsThreshold := AValue;
    InvalidateLayout;
  end;
end;

procedure TACLChatView.SetMarkdownProvider(const AValue: IACLChatMarkdownProvider);
begin
  if FMarkdownProvider <> AValue then
  begin
    FMarkdownProvider := AValue;
    InvalidateLayout;
  end;
end;

procedure TACLChatView.SetToolCallState(ACall: TACLChatToolCall;
  AState: TACLChatToolCallState; const AOutput: string);
begin
  BeginUpdate;
  try
    if AOutput <> '' then
      ACall.Output := AOutput;
    ACall.State := AState;
  finally
    EndUpdate;
  end;
end;

end.
