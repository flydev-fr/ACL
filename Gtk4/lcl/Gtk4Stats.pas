unit Gtk4Stats;

{$mode objfpc}{$H+}

interface

uses
  {$IFDEF MSWINDOWS}Windows,{$ENDIF}
  SysUtils, gtk4;

type
  TGtk4Counter = (gcFrames, gcPaints, gcPixels, gcInvalidates, gcLayouts, gcSurfaces, gcSurfacePixels, gcContexts,
    gcMotionIn, gcMotionOut, gcEvents, gcTimers, gcCaptures, gcBlits, gcPartial, gcTiles);
  TGtk4Clock = (gkHandler, gkSnapshot, gkFrame, gkEvent, gkTimer);

var
  Gtk4StatsOn: Boolean;

procedure Gtk4Count(ACounter: TGtk4Counter; AAmount: Int64 = 1); inline;
function Gtk4Tick: Int64; inline;
procedure Gtk4Tock(AClock: TGtk4Clock; AStart: Int64); inline;
procedure Gtk4StatsWatchClock(AClock: PGdkFrameClock);
procedure Gtk4StatsStart;
procedure Gtk4Log(const ALine: string);

implementation

const
  CounterNames: array[TGtk4Counter] of string = ('frames', 'paints', 'px', 'inval', 'layouts', 'surf', 'surfpx', 'dc',
    'motion_in', 'motion_out', 'events', 'timers', 'captures', 'blits', 'partial', 'tiles');
  ClockNames: array[TGtk4Clock] of string = ('handler_us', 'snapshot_us', 'frame_us', 'event_us', 'timer_us');

var
  FCounters: array[TGtk4Counter] of Int64;
  FClocks: array[TGtk4Clock] of Int64;
  FLastCounters: array[TGtk4Counter] of Int64;
  FLastClocks: array[TGtk4Clock] of Int64;
  FFrameStart: Int64;
  FFirstFrame: Boolean;
  FProcessStart: Int64;

{$IFDEF MSWINDOWS}
var
  FLogHandle: THandle;
  FLogChecked: Boolean;

procedure Gtk4Log(const ALine: string);
var
  LText: string;
  LWritten: DWORD;
begin
  if not FLogChecked then
  begin
    FLogChecked := True;
    FLogHandle := GetStdHandle(STD_ERROR_HANDLE);
    if (FLogHandle = INVALID_HANDLE_VALUE) or (GetFileType(FLogHandle) = FILE_TYPE_UNKNOWN) then
      FLogHandle := 0;
  end;
  if FLogHandle = 0 then
    Exit;
  LText := ALine + LineEnding;
  LWritten := 0;
  WriteFile(FLogHandle, PChar(LText)^, Length(LText), LWritten, nil);
end;
{$ELSE}
procedure Gtk4Log(const ALine: string);
begin
  {$I-}
  WriteLn(StdErr, ALine);
  Flush(StdErr);
  {$I+}
  InOutRes := 0;
end;
{$ENDIF}

procedure Gtk4Count(ACounter: TGtk4Counter; AAmount: Int64);
begin
  if Gtk4StatsOn then
    Inc(FCounters[ACounter], AAmount);
end;

function Gtk4Tick: Int64;
begin
  if Gtk4StatsOn then
    Result := g_get_monotonic_time
  else
    Result := 0;
end;

procedure Gtk4Tock(AClock: TGtk4Clock; AStart: Int64);
begin
  if Gtk4StatsOn then
    Inc(FClocks[AClock], g_get_monotonic_time - AStart);
end;

procedure PrintLine(const ATag: string; ATotal: Boolean);
var
  LClock: TGtk4Clock;
  LCounter: TGtk4Counter;
  LLine: string;
begin
  LLine := ATag + ' t=' + IntToStr(g_get_real_time div 1000);
  for LCounter := Low(TGtk4Counter) to High(TGtk4Counter) do
    if ATotal then
      LLine := LLine + ' ' + CounterNames[LCounter] + '=' + IntToStr(FCounters[LCounter])
    else
      LLine := LLine + ' ' + CounterNames[LCounter] + '=' + IntToStr(FCounters[LCounter] - FLastCounters[LCounter]);
  for LClock := Low(TGtk4Clock) to High(TGtk4Clock) do
    if ATotal then
      LLine := LLine + ' ' + ClockNames[LClock] + '=' + IntToStr(FClocks[LClock])
    else
      LLine := LLine + ' ' + ClockNames[LClock] + '=' + IntToStr(FClocks[LClock] - FLastClocks[LClock]);
  Gtk4Log(LLine);
  FLastCounters := FCounters;
  FLastClocks := FClocks;
end;

function StatsTimer(AData: gpointer): gboolean; cdecl;
begin
  Result := 1;
  if (FCounters[gcFrames] <> FLastCounters[gcFrames]) or (FCounters[gcEvents] <> FLastCounters[gcEvents]) or
    (FCounters[gcTimers] <> FLastCounters[gcTimers]) then
    PrintLine('lclgtk4', False);
end;

procedure ClockBeforePaint(AClock: PGdkFrameClock; AData: gpointer); cdecl;
begin
  FFrameStart := g_get_monotonic_time;
end;

procedure ClockAfterPaint(AClock: PGdkFrameClock; AData: gpointer); cdecl;
begin
  if FFrameStart = 0 then
    Exit;
  Inc(FCounters[gcFrames]);
  Inc(FClocks[gkFrame], g_get_monotonic_time - FFrameStart);
  FFrameStart := 0;
  if not FFirstFrame then
  begin
    FFirstFrame := True;
    Gtk4Log('lclgtk4-first-frame ms=' + IntToStr((g_get_monotonic_time - FProcessStart) div 1000));
  end;
end;

procedure Gtk4StatsWatchClock(AClock: PGdkFrameClock);
begin
  if not Gtk4StatsOn or (AClock = nil) or (g_object_get_data(PGObject(AClock), 'lclgtk4-stats') <> nil) then
    Exit;
  g_object_set_data(PGObject(AClock), 'lclgtk4-stats', AClock);
  g_signal_connect_data(AClock, 'before-paint', GCallback(@ClockBeforePaint), nil, nil, GConnectFlags(0));
  g_signal_connect_data(AClock, 'after-paint', GCallback(@ClockAfterPaint), nil, nil, GConnectFlags(0));
end;

procedure Gtk4StatsStart;
begin
  if Gtk4StatsOn then
    g_timeout_add(StrToIntDef(GetEnvironmentVariable('LCLGTK4_STATS_MS'), 1000), @StatsTimer, nil);
end;

initialization
  Gtk4StatsOn := GetEnvironmentVariable('LCLGTK4_STATS') = '1';
  if Gtk4StatsOn then
    FProcessStart := g_get_monotonic_time;

finalization
  if Gtk4StatsOn then
    PrintLine('lclgtk4-total', True);

end.
