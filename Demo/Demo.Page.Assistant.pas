unit Demo.Page.Assistant;

interface

uses
{$IFDEF FPC}
  LCLIntf,
  LCLType,
{$ELSE}
  {Winapi.}Windows,
{$ENDIF}
  {System.}Classes,
  {System.}Math,
  {System.}SysUtils,
  {System.}Types,
  {Vcl.}Controls,
  {Vcl.}Forms,
  ACL.Timers,
  ACL.UI.Application,
  ACL.UI.Controls.Base,
  ACL.UI.Controls.Buttons,
  ACL.UI.Controls.ChatControls,
  ACL.UI.Controls.ChatView,
  ACL.UI.Controls.Labels,
  ACL.UI.Controls.Panel,
  Demo.Pages;

type

  { TAssistantPage }

  // A conversation with an agent, built from the chat parts of ACL:
  //   TACLChatView        messages, thinking block, tool calls, task list, markdown
  //   TACLPromptInput     the composer, with a TACLModelPicker in its bottom line
  //   TACLTypingIndicator and TACLThinkingState, also usable on their own (second strip)
  // The agent is a fake: a timer that thinks, calls two tools and writes a prepared answer.
  // "Seven calls" makes it call the same tool seven times in a row between the two.
  TAssistantPage = class(TDemoPage)
  strict private type
    TPhase = (phIdle, phThinking, phReading, phBatch, phWriting);
  strict private
    FAnswer: TACLChatMessage;
    FBar: TACLPanel;
    FBatch: Boolean;
    FBatchCount: Integer;
    FChat: TACLChatView;
    FCustomMarkdown: TACLCheckBox;
    FDisabled: TACLCheckBox;
    FFailNext: TACLCheckBox;
    FLastQuestion: string;
    FOptions: TACLPanel;
    FParts: TACLPanel;
    FPhase: TPhase;
    FPhaseStart: Cardinal;
    FPicker: TACLModelPicker;
    FPrompt: TACLPromptInput;
    FState: TACLThinkingState;
    FTimer: TACLTimer;
    FToolAlbum: TACLChatToolCall;
    FToolRead: TACLChatToolCall;
    FToolRatings: TACLChatToolCall;
    FTyping: TACLTypingIndicator;
    FWillFail: Boolean;
    FWordIndex: Integer;
    FWords: TStringList;

    function NewButton(const ACaption: string; AOnClick: TNotifyEvent; AWidth: Integer): TACLButton;
    function NewCheckBox(const ACaption: string; AOnClick: TNotifyEvent): TACLCheckBox;
    procedure Ask(const AQuestion: string; ABatch: Boolean = False);
    procedure Finish(AFailed: Boolean);
    procedure SetPhase(APhase: TPhase);
    procedure SetStatus(const AStatus: string);
    //# Handlers
    procedure HandlerAsk(Sender: TObject);
    procedure HandlerBatch(Sender: TObject);
    procedure HandlerClear(Sender: TObject);
    procedure HandlerCustomMarkdown(Sender: TObject);
    procedure HandlerDisabled(Sender: TObject);
    procedure HandlerLinkClick(Sender: TObject; const ALink: string; var AHandled: Boolean);
    procedure HandlerLong(Sender: TObject);
    procedure HandlerNotice(Sender: TObject);
    procedure HandlerParentheses(Sender: TObject);
    procedure HandlerPickerChange(Sender: TObject);
    procedure HandlerRetry(Sender: TObject; AMessage: TACLChatMessage);
    procedure HandlerSend(Sender: TObject; const AText: string);
    procedure HandlerStop(Sender: TObject);
    procedure HandlerSuggestion(Sender: TObject; AIndex: Integer; const AText: string);
    procedure HandlerTimer(Sender: TObject);
  protected
    procedure Build; override;
  public
    destructor Destroy; override;
    class function Title: string; override;
  end;

implementation

const
  // The prepared answer, with the marks the built-in markdown parser understands.
  Answer =
    'Here is what your library holds from **Belye Nochi**.'#13#10 +
    #13#10 +
    'The artist has **637 tracks** on 40 albums, about 49 hours of music, and the album `Sever 4` ' +
    'is the largest with 26 tracks.'#13#10 +
    #13#10 +
    '- **Ambient**: 334 tracks'#13#10 +
    '- **Electronic**: 303 tracks'#13#10 +
    '- **Ratings**: 109 tracks rated 5, *106 others* not rated yet'#13#10 +
    #13#10 +
    '> The figures were counted in the sample library of the Library page.'#13#10 +
    #13#10 +
    '```sql'#13#10 +
    'SELECT genre, COUNT(*) AS tracks'#13#10 +
    'FROM   tracks'#13#10 +
    'WHERE  artist = ''Belye Nochi'''#13#10 +
    'GROUP  BY genre;'#13#10 +
    '```'#13#10 +
    #13#10 +
    'Tell me if you want the same view for another artist, or read ' +
    '[how ratings are stored](https://example.com/ratings).';

  // The answer of "Seven calls": French, with words in parentheses and in brackets,
  // some of them bold or links. A "(" must stay with the word that follows it.
  BatchAnswer =
    'Les sept albums de **Belye Nochi** ont '#$00E9't'#$00E9' lus. L''album Sever 4 (le plus fourni, ' +
    '26 titres) et l''album Tayga 3 (22 titres, pochette '#$00E0' ' +
    'retrouver) sont complets, ainsi que Rassvet 4 (21 titres) et le coffret ' +
    'Volna 1 (**20 titres**, deux disques, [livret](https://example.com/livret)). ' +
    'Deux albums [voir la liste (compl'#$00E8'te)] restent '#$00E0' noter (Zima 1, ' +
    'Ogni 4).';
  BatchCalls = 7;

  Reasoning =
    'The question is about one artist, Belye Nochi. I need its identifier first, so I read the ' +
    'artist list. Then the counts come from the tracks table, and the ratings service ' +
    'tells me which tracks were never rated.';

  ReadInput = '{ "fields": ["id", "name", "tracks"], "limit": 9 }';
  ReadOutput =
    '[ { "id": 1, "name": "Belye Nochi", "tracks": 637 },'#13#10 +
    '  { "id": 2, "name": "Nevsky Prospekt", "tracks": 622 },'#13#10 +
    '  { "id": 3, "name": "Severny Veter", "tracks": 622 },'#13#10 +
    '  { "id": 4, "name": "Taiga Radio", "tracks": 638 },'#13#10 +
    '  { "id": 5, "name": "Baikal Sound", "tracks": 632 },'#13#10 +
    '  { "id": 6, "name": "Volga Ensemble", "tracks": 633 },'#13#10 +
    '  { "id": 7, "name": "Samovar Trio", "tracks": 630 },'#13#10 +
    '  { "id": 8, "name": "Kometa 9", "tracks": 624 },'#13#10 +
    '  { "id": 9, "name": "Ladoga", "tracks": 613 } ]';

type

  { TDemoMarkdownProvider }

  // What an application writes to plug its own markdown parser into the view: one class
  // with one method, which reports blocks and runs of text to the builder. This one is
  // deliberately simple: "# " starts a heading, a blank line ends a paragraph, and nothing
  // is read inside a line, so the ** and ` marks stay visible. A real adapter walks the
  // tree of its parser and makes the same calls.
  TDemoMarkdownProvider = class(TInterfacedObject, IACLChatMarkdownProvider)
  public
    procedure Parse(const AText: string; const ABuilder: IACLChatMarkdownBuilder);
  end;

procedure TDemoMarkdownProvider.Parse(const AText: string; const ABuilder: IACLChatMarkdownBuilder);
var
  LLines: TStringList;
  LOpen: Boolean;
  I: Integer;
begin
  LOpen := False;
  LLines := TStringList.Create;
  try
    LLines.Text := AText;
    for I := 0 to LLines.Count - 1 do
    begin
      if Trim(LLines[I]) = '' then
      begin
        if LOpen then
          ABuilder.EndBlock;
        LOpen := False;
      end
      else if Copy(LLines[I], 1, 2) = '# ' then
      begin
        ABuilder.BeginBlock(mbkHeading, 1);
        ABuilder.AddText(Copy(LLines[I], 3, MaxInt));
        ABuilder.EndBlock;
        LOpen := False;
      end
      else
      begin
        if LOpen then
          ABuilder.AddLineBreak
        else
          ABuilder.BeginBlock(mbkParagraph);
        LOpen := True;
        ABuilder.AddText(LLines[I]);
      end;
    end;
    if LOpen then
      ABuilder.EndBlock;
  finally
    LLines.Free;
  end;
end;

{ TAssistantPage }

destructor TAssistantPage.Destroy;
begin
  // The timer handler touches the chat view: it goes first.
  FreeAndNil(FTimer);
  FreeAndNil(FWords);
  inherited;
end;

class function TAssistantPage.Title: string;
begin
  Result := 'Assistant';
end;

procedure TAssistantPage.Ask(const AQuestion: string; ABatch: Boolean);
begin
  if (FPhase <> phIdle) or (Trim(AQuestion) = '') then
    Exit;
  FLastQuestion := AQuestion;
  FBatch := ABatch;
  FBatchCount := 0;
  // One entry per word; the line breaks stay with the word they follow.
  if ABatch then
    FWords.DelimitedText := BatchAnswer
  else
    FWords.DelimitedText := Answer;
  FWillFail := FFailNext.Checked;
  FFailNext.Checked := False;

  // Several changes, one layout.
  FChat.BeginUpdate;
  try
    FChat.AddMessage(crUser, AQuestion);
    FAnswer := FChat.AddMessage(crAssistant, '', FPicker.Selected.Caption);
    FAnswer.Busy := True;
    FAnswer.Thinking.Active := True;
  finally
    FChat.EndUpdate;
  end;
  FToolAlbum := nil;
  FToolRead := nil;
  FToolRatings := nil;
  FWordIndex := 0;
  SetStatus('Thinking...');
  // The thinking block of the message already says it.
  FAnswer.Status := '';
  SetPhase(phThinking);
  FTimer.Enabled := True;
  FPrompt.Busy := True;
end;

procedure TAssistantPage.Build;
var
  LLabel: TACLLabel;
begin
  FWords := TStringList.Create;
  FWords.Delimiter := ' ';
  FWords.StrictDelimiter := True;

  FBar := TACLPanel.Create(Self);
  FBar.Height := Scale(34);
  FBar.Borders := [];
  AlignTop(FBar, Host);
  NewButton('Ask a question', HandlerAsk, 110);
  NewButton('Seven calls', HandlerBatch, 85);
  NewButton('Long conversation', HandlerLong, 125);
  NewButton('Parentheses', HandlerParentheses, 90);
  NewButton('Add a notice', HandlerNotice, 95);
  NewButton('Clear', HandlerClear, 60);
  FOptions := TACLPanel.Create(Self);
  FOptions.Height := Scale(26);
  FOptions.Borders := [];
  AlignTop(FOptions, Host);
  FFailNext := NewCheckBox('Next answer fails', nil);
  FCustomMarkdown := NewCheckBox('Own markdown provider', HandlerCustomMarkdown);
  FDisabled := NewCheckBox('Input disabled', HandlerDisabled);

  // The two indicators as controls of their own, outside the chat view.
  FParts := TACLPanel.Create(Self);
  FParts.Height := Scale(28);
  FParts.Borders := [];
  AlignTop(FParts, Host);

  LLabel := TACLLabel.Create(Self);
  LLabel.Caption := 'TACLTypingIndicator';
  LLabel.AutoSize := False;
  LLabel.Width := Scale(125);
  LLabel.Left := 0;
  LLabel.Parent := FParts;
  LLabel.Align := alLeft;
  LLabel.AlignWithMargins := True;
  LLabel.AlignmentVert := taVerticalCenter;

  FTyping := TACLTypingIndicator.Create(Self);
  FTyping.Left := 1000;
  FTyping.Parent := FParts;
  FTyping.Align := alLeft;
  FTyping.AlignWithMargins := True;
  FTyping.Active := True;

  LLabel := TACLLabel.Create(Self);
  LLabel.Caption := 'TACLThinkingState';
  LLabel.AutoSize := False;
  LLabel.Width := Scale(125);
  LLabel.Left := 2000;
  LLabel.Parent := FParts;
  LLabel.Align := alLeft;
  LLabel.AlignWithMargins := True;
  LLabel.AlignmentVert := taVerticalCenter;

  FState := TACLThinkingState.Create(Self);
  FState.Caption := 'Waiting for a question';
  FState.Left := 3000;
  FState.Width := Scale(260);
  FState.Parent := FParts;
  FState.Align := alLeft;
  FState.AlignWithMargins := True;

  // The composer sets its own height: it is docked to the bottom and grows upwards.
  FPrompt := TACLPromptInput.Create(Self);
  FPrompt.Parent := Host;
  FPrompt.Align := alBottom;
  FPrompt.AlignWithMargins := True;
  FPrompt.HintText := 'Enter sends, Shift+Enter starts a new line';
  FPrompt.DisabledReason := 'Sign in to ask a question';
  FPrompt.OnSend := HandlerSend;
  FPrompt.OnStop := HandlerStop;

  FPicker := TACLModelPicker.Create(Self);
  FPicker.AddItem('Claude Code', 'claude-work', 'The work account');
  FPicker.AddItem('Claude Code', 'claude-personal', 'The personal account');
  FPicker.AddItem('Codex', '', 'not installed').Available := False;
  FPicker.OnChange := HandlerPickerChange;
  FPrompt.Accessory := FPicker;

  FChat := TACLChatView.Create(Self);
  FChat.Parent := Host;
  FChat.Align := alClient;
  FChat.AlignWithMargins := True;
  FChat.EmptyTitle := 'How can I help?';
  FChat.EmptyHint := 'Ask about an artist, an album or a genre of the Library page. The answers here are prepared: no agent is running.';
  FChat.Suggestions.Add('What do I have from Belye Nochi?');
  FChat.Suggestions.Add('Which artists play jazz?');
  FChat.Suggestions.Add('List the tracks nobody rated');
  FChat.OnSuggestionClick := HandlerSuggestion;
  FChat.OnRetry := HandlerRetry;
  FChat.OnLinkClick := HandlerLinkClick;

  FTimer := TACLTimer.CreateEx(HandlerTimer, 90);
  FTimer.Enabled := False;
end;

procedure TAssistantPage.Finish(AFailed: Boolean);
var
  LError: TACLChatMessage;
  I: Integer;
begin
  FTimer.Enabled := False;
  FChat.BeginUpdate;
  try
    if FAnswer <> nil then
    begin
      FAnswer.Thinking.Active := False;
      if not AFailed then
        for I := 0 to FAnswer.Todo.Count - 1 do
          FAnswer.Todo[I].State := tdsDone;
      FAnswer.Busy := False;
    end;
    if AFailed then
    begin
      LError := FChat.AddMessage(crError,
        'The agent stopped before the end: the ratings service did not answer (timeout after 30 s).');
      LError.CanRetry := True;
    end;
  finally
    FChat.EndUpdate;
  end;
  FAnswer := nil;
  SetPhase(phIdle);
  FState.Active := False;
  FState.Caption := 'Waiting for a question';
  FPrompt.Busy := False;
end;

function TAssistantPage.NewButton(const ACaption: string; AOnClick: TNotifyEvent; AWidth: Integer): TACLButton;
begin
  Result := TACLButton.Create(Self);
  Result.Caption := ACaption;
  Result.Width := Scale(AWidth);
  // alLeft controls are ordered by their Left until the parent has a window.
  Result.Left := FBar.ControlCount * 1000;
  Result.Parent := FBar;
  Result.Align := alLeft;
  Result.AlignWithMargins := True;
  Result.OnClick := AOnClick;
end;

function TAssistantPage.NewCheckBox(const ACaption: string; AOnClick: TNotifyEvent): TACLCheckBox;
begin
  Result := TACLCheckBox.Create(Self);
  Result.Caption := ACaption;
  Result.Left := FOptions.ControlCount * 1000;
  Result.Parent := FOptions;
  Result.Align := alLeft;
  Result.AlignWithMargins := True;
  Result.OnClick := AOnClick;
end;

procedure TAssistantPage.SetPhase(APhase: TPhase);
begin
  FPhase := APhase;
  FPhaseStart := GetTickCount;
end;

procedure TAssistantPage.SetStatus(const AStatus: string);
begin
  // The same text in the message and in the standalone status line.
  if FAnswer <> nil then
    FAnswer.Status := AStatus;
  FState.Caption := AStatus;
  FState.Active := True;
end;

procedure TAssistantPage.HandlerAsk(Sender: TObject);
begin
  Ask('What do I have from Belye Nochi?');
end;

procedure TAssistantPage.HandlerBatch(Sender: TObject);
begin
  Ask('Are the albums of Belye Nochi complete?', True);
end;

procedure TAssistantPage.HandlerClear(Sender: TObject);
begin
  if FPhase <> phIdle then
    Finish(False);
  FChat.Clear;
end;

procedure TAssistantPage.HandlerCustomMarkdown(Sender: TObject);
begin
  // nil gives the built-in parser back.
  if FCustomMarkdown.Checked then
    FChat.MarkdownProvider := TDemoMarkdownProvider.Create
  else
    FChat.MarkdownProvider := nil;
end;

procedure TAssistantPage.HandlerDisabled(Sender: TObject);
begin
  FPrompt.Enabled := not FDisabled.Checked;
end;

procedure TAssistantPage.HandlerLinkClick(Sender: TObject; const ALink: string; var AHandled: Boolean);
begin
  // The demo opens nothing: it only reports the link.
  Log('Link: ' + ALink);
  AHandled := True;
end;

procedure TAssistantPage.HandlerLong(Sender: TObject);
const
  Questions: array[0..5] of string = (
    'Which artists play jazz?',
    'And soul?',
    'How many tracks does Ladoga have?',
    'List the tracks nobody rated',
    'Which albums have a single track?',
    'Summarize the library for a friend');
var
  LAnswer: TACLChatMessage;
  LCall: TACLChatToolCall;
  I: Integer;
begin
  if FPhase <> phIdle then
    Exit;
  FChat.BeginUpdate;
  try
    for I := Low(Questions) to High(Questions) do
    begin
      FChat.AddMessage(crUser, Questions[I]);
      LAnswer := FChat.AddMessage(crAssistant, '', FPicker.Selected.Caption);
      LAnswer.Thinking.Text := 'The tracks table has what is needed; one query per page is enough.';
      LAnswer.Thinking.Seconds := 4 + I;
      LCall := LAnswer.ToolCalls.Add('read_tracks', Format('page=%d', [I + 1]));
      LCall.Input := Format('{ "page": %d, "size": 500 }', [I + 1]);
      LCall.Output := Format('%d rows', [120 + I * 37]);
      LCall.Duration := 420 + I * 150;
      LCall.State := ctsDone;
      LCall := LAnswer.ToolCalls.Add('get_ratings', 'artist=Ladoga');
      LCall.Duration := 30000;
      if I = 2 then
      begin
        LCall.Output := 'timeout after 30 s';
        LCall.State := ctsFailed;
      end
      else
        LCall.State := ctsDone;
      LAnswer.Text := Format(
        'Answer **%d**. Page `%d` holds %d tracks that match, all of them with a rating.'#13#10 +
        #13#10 +
        '- rated 5: %d'#13#10 +
        '- rated 4: %d'#13#10 +
        #13#10 +
        'Nothing is missing on this page.', [I + 1, I + 1, I + 2, I + 1, 1]);
    end;
    // The last answer shows the other blocks: heading, numbered list, rule.
    LAnswer.Text :=
      '# Library'#13#10 +
      #13#10 +
      '## Jazz'#13#10 +
      #13#10 +
      '1. 1255 tracks by four artists'#13#10 +
      '2. Nevsky Prospekt and Baikal Sound lead with 318 tracks each'#13#10 +
      #13#10 +
      '---'#13#10 +
      #13#10 +
      'Nothing else to report.';
  finally
    FChat.EndUpdate;
  end;
end;

procedure TAssistantPage.HandlerNotice(Sender: TObject);
begin
  FChat.AddMessage(crNotice, 'The agent was restarted at ' + FormatDateTime('hh:nn:ss', Now));
end;

procedure TAssistantPage.HandlerParentheses(Sender: TObject);
var
  I: Integer;
begin
  if FPhase <> phIdle then
    Exit;
  // The same sentence with a longer and longer first word: the line breaks move along the text
  // and some of them fall next to a parenthesis or a bracket.
  FChat.BeginUpdate;
  try
    for I := 0 to 5 do
      FChat.AddMessage(crAssistant, StringOfChar('a', 1 + 4 * I) + ' ' + BatchAnswer);
  finally
    FChat.EndUpdate;
  end;
end;

procedure TAssistantPage.HandlerPickerChange(Sender: TObject);
begin
  if FPicker.Selected <> nil then
    Log('Model: ' + FPicker.Selected.Caption + ' ' + FPicker.Selected.SubCaption);
end;

procedure TAssistantPage.HandlerRetry(Sender: TObject; AMessage: TACLChatMessage);
begin
  FChat.DeleteMessage(AMessage);
  Ask(FLastQuestion, FBatch);
end;

procedure TAssistantPage.HandlerSend(Sender: TObject; const AText: string);
begin
  Ask(AText);
end;

procedure TAssistantPage.HandlerStop(Sender: TObject);
begin
  if FPhase <> phIdle then
  begin
    Finish(False);
    FChat.AddMessage(crNotice, 'Stopped.');
  end;
end;

procedure TAssistantPage.HandlerSuggestion(Sender: TObject; AIndex: Integer; const AText: string);
begin
  Ask(AText);
end;

procedure TAssistantPage.HandlerTimer(Sender: TObject);
var
  LElapsed: Cardinal;
  LLength: Integer;
begin
  if FAnswer = nil then
    Exit;
  LElapsed := GetTickCount - FPhaseStart;
  case FPhase of
    phThinking:
      begin
        // The reasoning arrives piece by piece, like the answer.
        LLength := Min(Length(Reasoning), MulDiv(Length(Reasoning), LElapsed, 1500));
        if LLength > Length(FAnswer.Thinking.Text) then
          FAnswer.Thinking.AppendText(Copy(Reasoning, Length(FAnswer.Thinking.Text) + 1,
            LLength - Length(FAnswer.Thinking.Text)));
        if LElapsed > 1800 then
        begin
          FChat.BeginUpdate;
          try
            FAnswer.Thinking.Active := False;
            FAnswer.Todo.Add('Find the artist', tdsInProgress);
            FAnswer.Todo.Add('Check the ratings');
            FAnswer.Todo.Add('Write the summary');
            FToolRead := FChat.AddToolCall(FAnswer, 'read_artists', 'limit=9');
            FToolRead.Input := ReadInput;
          finally
            FChat.EndUpdate;
          end;
          SetStatus('Reading the artists...');
          SetPhase(phReading);
        end;
      end;

    phReading:
      if LElapsed > 1800 then
      begin
        FChat.SetToolCallState(FToolRead, ctsDone, ReadOutput);
        FAnswer.Todo[0].State := tdsDone;
        FAnswer.Todo[1].State := tdsInProgress;
        if FBatch then
        begin
          SetStatus('Reading the albums...');
          SetPhase(phBatch);
        end
        else
        begin
          SetStatus('Writing...');
          SetPhase(phWriting);
        end;
      end;

    phBatch:
      // The same tool, once per album: from the fourth call on the view shows one line for the run.
      if (FToolAlbum = nil) or (LElapsed > 700) then
      begin
        FChat.BeginUpdate;
        try
          if FToolAlbum <> nil then
            FChat.SetToolCallState(FToolAlbum, ctsDone, Format('{ "album": %d, "complete": true }', [FBatchCount]));
          FToolAlbum := nil;
          if FBatchCount < BatchCalls then
          begin
            Inc(FBatchCount);
            FToolAlbum := FChat.AddToolCall(FAnswer, 'read_album', Format('album=%d', [FBatchCount]));
            FToolAlbum.Input := Format('{ "artist_id": 1, "album": %d }', [FBatchCount]);
          end;
        finally
          FChat.EndUpdate;
        end;
        if FToolAlbum <> nil then
          SetPhase(phBatch)
        else
        begin
          SetStatus('Writing...');
          SetPhase(phWriting);
        end;
      end;

    phWriting:
      begin
        // The second tool runs while the text arrives, as with a real agent.
        if (FToolRatings = nil) and (FWordIndex >= 12) then
        begin
          FToolRatings := FChat.AddToolCall(FAnswer, 'get_ratings', 'artist_id=1');
          FToolRatings.Input := '{ "artist_id": 1 }';
          SetStatus('Checking the ratings...');
        end;
        if (FToolRatings <> nil) and (FToolRatings.State = ctsRunning) and (FWordIndex >= 40) then
        begin
          if FWillFail then
          begin
            FChat.SetToolCallState(FToolRatings, ctsFailed, 'timeout after 30 s');
            Finish(True);
            Exit;
          end;
          FChat.SetToolCallState(FToolRatings, ctsDone, '{ "rated_5": 109, "unrated": 106 }');
          FAnswer.Todo[1].State := tdsDone;
          FAnswer.Todo[2].State := tdsInProgress;
          SetStatus('Writing...');
        end;
        if FWordIndex < FWords.Count then
        begin
          if FWordIndex > 0 then
            FChat.AppendText(FAnswer, ' ');
          FChat.AppendText(FAnswer, FWords[FWordIndex]);
          Inc(FWordIndex);
        end
        else
        begin
          // A short answer may end before the second tool does.
          if (FToolRatings <> nil) and (FToolRatings.State = ctsRunning) then
            FChat.SetToolCallState(FToolRatings, ctsDone, '{ "rated_5": 109, "unrated": 106 }');
          Finish(False);
        end;
      end;
  else;
  end;
end;

initialization
  TDemoPages.Register(TAssistantPage);
end.
