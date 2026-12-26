---
name: acl-nonvisual
description: The non-visual units of ACL for Delphi and Lazarus - background tasks and main-thread callbacks (ACL.Threading, ACL.Threading.Pool), HTTP requests (ACL.Web.Http), SQLite (ACL.SQLite3), INI, CSV and XML files, formula evaluation (ACL.Expressions.Math), hashes (ACL.Hashes), folder change notification, undo and redo (ACL.UndoRedo), messages between running copies of a program (ACL.SimpleIPC) and translation files (ACL.MUI). Use when code built on ACL must run work off the main thread, fetch, store, parse, hash, watch, undo, or localize. Read acl-basics first.
---

# ACL non-visual units

Working code: `Demo/Demo.Page.Tools.pas` (one section per unit), `Demo/Demo.Data.pas` (SQLite, CSV), `Demo/Demo.Page.Media.pas` (tasks with progress and cancel), `Demo/Demo.Main.pas` (INI, XML).

A rule for all of them: callbacks that take a `TProc`, a `reference to` type or a method pointer want a typed local variable when the method is overloaded (acl-basics). Whatever starts in the background must be cancelled or released in the destructor of the object the callback touches.

## Main thread and tasks

```pascal
// Later, in the main thread. The second argument is the receiver, used to cancel.
TACLMainThread.RunPostponed(Method, Self);
TACLMainThread.Unsubscribe(Self);            // in the destructor

// A worker task, with a completion method called in the main thread.
var LTask: TACLTaskProc;
LTask := procedure (CheckCanceled: TACLTaskCancelCallback) begin ... end;
FTask := TaskDispatcher.Run(LTask, TaskFinished, tmcmSync);
TaskDispatcher.Cancel(FTask, True);          // in the destructor: cancel and wait
```

Report progress from the worker with `RunPostponed`; never touch a control from the worker. `Random` is not safe to share between threads.

## HTTP

```pascal
var
  LAccept: THttpAcceptProc;
  LComplete: TProc<TACLWebErrorInfo>;
begin
  LAccept := function (const AResponse: THttpResponse): Boolean
    begin FStatus := AResponse.StatusCode; Result := True; end;
  LComplete := procedure (AInfo: TACLWebErrorInfo)
    begin if AInfo.Succeeded then Show(FBody) else Log(AInfo.ToString); end;
  FTask := TACLHttp.Get(Url).OnAccept(LAccept, True).OnData(FBody).OnComplete(LComplete, True).Run;
end;
```

`True` asks for the callback in the main thread. `OnData` takes a stream you own; `Post(Url).OnPost(...)` sends a body; `RunNoThread` runs in the calling thread. The status code and content type are only in the `OnAccept` response. Units: `ACL.Web`, `ACL.Web.Http`.

## SQLite

`ACL.SQLite3` needs `sqlite3.dll` beside the executable.

```pascal
FDb := TACLSQLiteBase.Create(FileName);
FDb.Exec('CREATE TABLE IF NOT EXISTS t (id INTEGER PRIMARY KEY, title TEXT);');
FDb.Exec('INSERT INTO t (title) VALUES (%s);', [PrepareData(Title)]);   // PrepareData quotes text
Count := FDb.ExecInt('SELECT COUNT(*) FROM t;');
FDb.Transaction(procedure begin {many Exec calls} end);                  // far faster for bulk writes
if FDb.Exec('SELECT id, title FROM t;', LTable) then                     // False when no row
try
  repeat
    Id := LTable.ReadInt(0); Title := LTable.ReadStr(1);
  until not LTable.NextRecord;
finally
  LTable.Free;
end;
```

## Files

- INI (`ACL.FileFormats.INI`): `TACLIniFile.Create(FileName)`; `ReadBool / WriteBool`, `ReadRect / WriteRect`, `ReadString`, `ExistsKey(section, key)`; `UpdateFile` writes it.
- CSV (`ACL.FileFormats.CSV`): write with `TACLCSVDocumentWriter.Create(FileName, TACLCSVDocumentSettings.Default)`, `PutValue`, `NewRow`; read with `TACLCSVDocument.Read(FileName, RowProc, ValueProc)`, where the value callback gets `(const AValue: string; AIsString: Boolean; AValueIndex: Integer)` and index 0 starts a row.
- XML (`ACL.FileFormats.XML`): `TACLXMLDocument`; the docking layout saves to and loads from one.

## Formulas

`TACLMathExpressionFactory.Instance.Evaluate('2 + 2 * Power(3, 2)', nil)` returns a Variant and raises on a bad formula. Operators: `+ - * / ^ div mod`, comparisons, `and or xor not`. Functions: `Abs Cos Exp If Ln Log10 LogN Max Min Power Random Round Sin Trunc`. `Compile` keeps a parsed expression for repeated use. Units: `ACL.Expressions`, `ACL.Expressions.Math`.

## Hashes

Class methods, no instance: `TACLHashMD5.Calculate(Bytes)`, also `TACLHashSHA1`, `TACLHashSHA256`, `TACLHashCRC32`; overloads take a string, a stream or `CalculateFromFile`. The result is a Variant: a number for CRC32, lower-case hexadecimal text for the others.

## Folder changes

```pascal
FWatch := TACLFileSystemWatcher.Add(Folder, HandlerChanged, False);   // False: not recursive
procedure TPage.HandlerChanged(ATask: IACLFileSystemWatcherTask);     // called in the main thread
// ATask.GetChanges is a set of fscContent, fscAttributes, fscSubElements
TACLFileSystemWatcher.Remove(FWatch);                                  // in the destructor
```

It tells that something changed, not which file. Unit `ACL.Utils.FileSystem.Watcher`.

## Undo and redo

Subclass `TACLHistoryCommand`: set `FName` in the constructor and override the protected `DoIt(AAction)`, undoing when `AAction = hcaUndo` and applying otherwise. `History.Run(Command)` applies and records it (the manager owns the command); `Undo`, `Redo`, `CanUndo`, `CanRedo`, `UndoActionCount`. `TACLHistoryManager.Create(Capacity)`. To refresh buttons, list `IACLHistoryListener` on your class, implement `Changed`, and call `History.Listeners.Add(Self)`. Inside `DoIt`, change the model without recording a new command.

## Messages between running copies

```pascal
TACLIPCHub.Initialize('MyAppId', []);
FCmd := TACLIPCHub.RegisterCmd('MyApp.Open');
TACLIPCHub.Register(HandlerIpc);         // procedure (ACmd: Cardinal; const AData: string) of object
TACLIPCHub.Send(FCmd, 'text');           // every running copy, this one included
TACLIPCHub.Unregister(HandlerIpc);       // in the destructor
```

## Translation

A language file is an INI file: sections and `Key=Text`, plus a `[File]` section with `Name` and `LangId`. `LangFile.LoadFromFile(Name)` or `LoadFromStream` (UTF-16 with a BOM works) loads it and calls `LangChanged` on every `IACLLocalizationListener` registered with `TACLLocalization.ListenerAdd(Self)` (remove it in the destructor). Read a text with `LangGet(Section, Key, Default)`. Unit `ACL.MUI`.
