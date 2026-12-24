unit Demo.Data;

interface

uses
  System.Classes,
  System.Generics.Collections,
  System.SysUtils,
  ACL.FileFormats.CSV,
  ACL.SQLite3;

type
  TTrackField = (tfTitle, tfArtist, tfAlbum, tfGenre, tfYear, tfDuration, tfRating);

  { TTrack }

  TTrack = class
  public
    Id: Int64;
    Title: string;
    Artist: string;
    Album: string;
    Genre: string;
    Year: Integer;
    Duration: Integer; // seconds
    Rating: Integer; // 0..5
    function GetText(AField: TTrackField): string;
    function Matches(const AUpperCasedText: string): Boolean;
    // Returns False and changes nothing when the text is not valid for the field.
    function SetText(AField: TTrackField; const AText: string): Boolean;
  end;

  TTrackList = TObjectList<TTrack>;

  TTrackProgressProc = reference to procedure (APosition, ATotal: Integer);
  TTrackCancelFunc = reference to function: Boolean;

  { TTrackStore }

  // The tracks table, in SQLite. Every method may be called from a worker thread.
  TTrackStore = class
  strict private
    FDb: TACLSQLiteBase;
    procedure InsertCore(ATrack: TTrack);
  public
    constructor Create(const AFileName: string);
    destructor Destroy; override;
    procedure Add(ATracks: TTrackList);
    procedure Clear;
    function Count: Integer;
    procedure Delete(const AIds: TArray<Int64>);
    // Fills the table with made-up tracks. Returns the number of tracks added.
    function Generate(ACount: Integer;
      const AProgress: TTrackProgressProc; const ACanceled: TTrackCancelFunc): Integer;
    procedure Load(ATracks: TTrackList);
    procedure Update(ATrack: TTrack);
  end;

  { TTrackFiles }

  TTrackFiles = class
  public
    class procedure ExportCsv(const AFileName: string; ATracks: TEnumerable<TTrack>);
    // Reads the tracks of a CSV file written by ExportCsv (header row, 7 columns).
    class procedure ImportCsv(const AFileName: string; ATracks: TTrackList);
    // Makes one track from a file's name: "Artist - Title.ext" or "Title.ext".
    class function FromFileName(const AFileName: string): TTrack;
  end;

const
  TrackFieldNames: array[TTrackField] of string = (
    'Title', 'Artist', 'Album', 'Genre', 'Year', 'Duration', 'Rating');

implementation

const
  SqlCreate =
    'CREATE TABLE IF NOT EXISTS tracks (id INTEGER PRIMARY KEY AUTOINCREMENT, ' +
    'title TEXT, artist TEXT, album TEXT, genre TEXT, ' +
    'year INTEGER, duration INTEGER, rating INTEGER);';
  SqlInsert =
    'INSERT INTO tracks (title, artist, album, genre, year, duration, rating) ' +
    'VALUES (%s, %s, %s, %s, %d, %d, %d);';
  SqlUpdate =
    'UPDATE tracks SET title = %s, artist = %s, album = %s, genre = %s, ' +
    'year = %d, duration = %d, rating = %d WHERE id = %d;';

  Artists: array[0..15] of string = (
    'Amber Lanes', 'Blue Harbour', 'Cedar & Stone', 'Delta Nine', 'Echo Garden',
    'Fable Motel', 'Glass Animals Club', 'Hollow Pines', 'Ivory Coastline',
    'Juniper Sky', 'Kite Season', 'Lantern Parade', 'Marble Arcade',
    'Northern Rooms', 'Opal Transit', 'Paper Satellites');
  Genres: array[0..7] of string = (
    'Ambient', 'Electronic', 'Folk', 'Indie Rock', 'Jazz', 'Pop', 'Post-Rock', 'Soul');
  AlbumWords: array[0..9] of string = (
    'Atlas', 'Bloom', 'Currents', 'Daylight', 'Embers',
    'Fathoms', 'Gravity', 'Horizons', 'Islands', 'Journals');
  TitleFirst: array[0..11] of string = (
    'Silver', 'Quiet', 'Midnight', 'Paper', 'Golden', 'Hidden',
    'Electric', 'Slow', 'Distant', 'Broken', 'Summer', 'Winter');
  TitleSecond: array[0..11] of string = (
    'River', 'Letters', 'Signal', 'Machines', 'Gardens', 'Echoes',
    'Windows', 'Trains', 'Shoreline', 'Lights', 'Rooms', 'Maps');

{ TTrack }

function TTrack.GetText(AField: TTrackField): string;
begin
  case AField of
    tfTitle:
      Result := Title;
    tfArtist:
      Result := Artist;
    tfAlbum:
      Result := Album;
    tfGenre:
      Result := Genre;
    tfYear:
      Result := IntToStr(Year);
    tfDuration:
      Result := Format('%.2d:%.2d', [Duration div 60, Duration mod 60]);
  else
    Result := IntToStr(Rating);
  end;
end;

function TTrack.Matches(const AUpperCasedText: string): Boolean;
begin
  Result := (AUpperCasedText = '') or
    (Pos(AUpperCasedText, AnsiUpperCase(Title)) > 0) or
    (Pos(AUpperCasedText, AnsiUpperCase(Artist)) > 0) or
    (Pos(AUpperCasedText, AnsiUpperCase(Album)) > 0) or
    (Pos(AUpperCasedText, AnsiUpperCase(Genre)) > 0);
end;

function TTrack.SetText(AField: TTrackField; const AText: string): Boolean;
var
  LMinutes, LSeconds, LValue, LPos: Integer;
begin
  Result := True;
  case AField of
    tfTitle:
      Title := AText;
    tfArtist:
      Artist := AText;
    tfAlbum:
      Album := AText;
    tfGenre:
      Genre := AText;
    tfYear:
      begin
        Result := TryStrToInt(Trim(AText), LValue) and (LValue >= 0) and (LValue <= 9999);
        if Result then
          Year := LValue;
      end;
    tfDuration:
      begin
        LPos := Pos(':', AText);
        if LPos > 0 then
          Result := TryStrToInt(Trim(Copy(AText, 1, LPos - 1)), LMinutes) and
            TryStrToInt(Trim(Copy(AText, LPos + 1)), LSeconds) and
            (LMinutes >= 0) and (LSeconds >= 0) and (LSeconds < 60)
        else
        begin
          LMinutes := 0;
          Result := TryStrToInt(Trim(AText), LSeconds) and (LSeconds >= 0);
        end;
        if Result then
          Duration := LMinutes * 60 + LSeconds;
      end;
  else
    Result := TryStrToInt(Trim(AText), LValue) and (LValue >= 0) and (LValue <= 5);
    if Result then
      Rating := LValue;
  end;
end;

{ TTrackStore }

constructor TTrackStore.Create(const AFileName: string);
begin
  FDb := TACLSQLiteBase.Create(AFileName);
  FDb.Exec(SqlCreate);
end;

destructor TTrackStore.Destroy;
begin
  FreeAndNil(FDb);
  inherited;
end;

procedure TTrackStore.Add(ATracks: TTrackList);
begin
  FDb.Transaction(
    procedure
    var
      LTrack: TTrack;
    begin
      for LTrack in ATracks do
        InsertCore(LTrack);
    end);
end;

procedure TTrackStore.Clear;
begin
  FDb.Exec('DELETE FROM tracks;');
end;

function TTrackStore.Count: Integer;
begin
  Result := FDb.ExecInt('SELECT COUNT(*) FROM tracks;');
end;

procedure TTrackStore.Delete(const AIds: TArray<Int64>);
var
  LIds: TArray<Int64>;
begin
  LIds := AIds;
  FDb.Transaction(
    procedure
    var
      LId: Int64;
    begin
      for LId in LIds do
        FDb.Exec('DELETE FROM tracks WHERE id = %d;', [LId]);
    end);
end;

function TTrackStore.Generate(ACount: Integer;
  const AProgress: TTrackProgressProc; const ACanceled: TTrackCancelFunc): Integer;
var
  LAdded: Integer;
begin
  LAdded := 0;
  FDb.Transaction(
    procedure
    var
      LArtist, LSeed: Integer;
      LTrack: TTrack;
      I: Integer;
    begin
      LSeed := 20260101; // own generator: Random is not safe to share between threads
      LTrack := TTrack.Create;
      try
        for I := 0 to ACount - 1 do
        begin
          if (I and 127 = 0) and ACanceled then
            Break;
          LSeed := (LSeed * 1103515245 + 12345) and $7FFFFFFF;
          LArtist := (LSeed shr 8) mod Length(Artists);
          LTrack.Artist := Artists[LArtist];
          LTrack.Album := AlbumWords[(LSeed shr 12) mod Length(AlbumWords)] +
            ' ' + IntToStr(1 + (LSeed shr 16) mod 4);
          LTrack.Genre := Genres[(LArtist * 3 + (LSeed shr 20) mod 2) mod Length(Genres)];
          LTrack.Title := TitleFirst[(LSeed shr 4) mod Length(TitleFirst)] + ' ' +
            TitleSecond[(LSeed shr 10) mod Length(TitleSecond)];
          LTrack.Year := 1990 + (LSeed shr 6) mod 36;
          LTrack.Duration := 120 + (LSeed shr 3) mod 300;
          LTrack.Rating := (LSeed shr 14) mod 6;
          InsertCore(LTrack);
          Inc(LAdded);
          if I and 255 = 0 then
            AProgress(I, ACount);
        end;
      finally
        LTrack.Free;
      end;
    end);
  Result := LAdded;
end;

procedure TTrackStore.InsertCore(ATrack: TTrack);
begin
  FDb.Exec(SqlInsert, [PrepareData(ATrack.Title), PrepareData(ATrack.Artist),
    PrepareData(ATrack.Album), PrepareData(ATrack.Genre),
    ATrack.Year, ATrack.Duration, ATrack.Rating]);
end;

procedure TTrackStore.Load(ATracks: TTrackList);
var
  LTable: TACLSQLiteTable;
  LTrack: TTrack;
begin
  ATracks.Clear;
  if FDb.Exec('SELECT id, title, artist, album, genre, year, duration, rating ' +
    'FROM tracks ORDER BY id;', LTable) then
  try
    repeat
      LTrack := TTrack.Create;
      LTrack.Id := LTable.ReadInt(0);
      LTrack.Title := LTable.ReadStr(1);
      LTrack.Artist := LTable.ReadStr(2);
      LTrack.Album := LTable.ReadStr(3);
      LTrack.Genre := LTable.ReadStr(4);
      LTrack.Year := LTable.ReadInt(5);
      LTrack.Duration := LTable.ReadInt(6);
      LTrack.Rating := LTable.ReadInt(7);
      ATracks.Add(LTrack);
    until not LTable.NextRecord;
  finally
    LTable.Free;
  end;
end;

procedure TTrackStore.Update(ATrack: TTrack);
begin
  FDb.Exec(SqlUpdate, [PrepareData(ATrack.Title), PrepareData(ATrack.Artist),
    PrepareData(ATrack.Album), PrepareData(ATrack.Genre),
    ATrack.Year, ATrack.Duration, ATrack.Rating, ATrack.Id]);
end;

{ TTrackFiles }

class procedure TTrackFiles.ExportCsv(const AFileName: string; ATracks: TEnumerable<TTrack>);
var
  LField: TTrackField;
  LTrack: TTrack;
  LWriter: TACLCSVDocumentWriter;
begin
  LWriter := TACLCSVDocumentWriter.Create(AFileName, TACLCSVDocumentSettings.Default);
  try
    for LField := Low(TTrackField) to High(TTrackField) do
      LWriter.PutValue(TrackFieldNames[LField]);
    for LTrack in ATracks do
    begin
      LWriter.NewRow;
      for LField := Low(TTrackField) to High(TTrackField) do
        LWriter.PutValue(LTrack.GetText(LField));
    end;
  finally
    LWriter.Free;
  end;
end;

class function TTrackFiles.FromFileName(const AFileName: string): TTrack;
var
  LName: string;
  LPos: Integer;
begin
  LName := ChangeFileExt(ExtractFileName(AFileName), '');
  Result := TTrack.Create;
  Result.Album := ExtractFileName(ExcludeTrailingPathDelimiter(ExtractFilePath(AFileName)));
  Result.Genre := 'Imported';
  LPos := Pos(' - ', LName);
  if LPos > 0 then
  begin
    Result.Artist := Trim(Copy(LName, 1, LPos - 1));
    Result.Title := Trim(Copy(LName, LPos + 3));
  end
  else
  begin
    Result.Artist := 'Unknown artist';
    Result.Title := LName;
  end;
end;

class procedure TTrackFiles.ImportCsv(const AFileName: string; ATracks: TTrackList);
var
  LRow: Integer;
  LTrack: TTrack;
begin
  LRow := -1;
  LTrack := nil;
  TACLCSVDocument.Read(AFileName,
    procedure (ARowIndex: Integer)
    begin
    end,
    procedure (const AValue: string; AIsString: Boolean; AValueIndex: Integer)
    begin
      // A value with index 0 starts a new row; the first row holds the column names.
      if AValueIndex = 0 then
      begin
        Inc(LRow);
        if LRow > 0 then
        begin
          LTrack := TTrack.Create;
          ATracks.Add(LTrack);
        end;
      end;
      if (LTrack <> nil) and (AValueIndex <= Ord(High(TTrackField))) then
        LTrack.SetText(TTrackField(AValueIndex), AValue);
    end);
end;

end.
