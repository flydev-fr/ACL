unit Gtk4Shell;

{$mode objfpc}{$H+}

interface

uses
  {$IFDEF MSWINDOWS}Windows, ShellApi,{$ENDIF}
  SysUtils, gtk4;

function Gtk4FileIconKey(const APath: string; AGeneric: Boolean): string;
function Gtk4FileIconPixels(const APath: string; ASize: Integer; AGeneric: Boolean; out APixels: TBytes): Boolean;

implementation

{$IFDEF MSWINDOWS}
function QueryIcon(const APath: string; AGeneric: Boolean; AFlags: UINT; out AInfo: TSHFileInfoW): Boolean;
var
  LAttributes: DWORD;
  LPath: UnicodeString;
begin
  FillChar(AInfo, SizeOf(AInfo), 0);
  LAttributes := 0;
  LPath := UTF8Decode(APath);
  if AGeneric then
  begin
    LPath := 'C:\Folder\';
    LAttributes := FILE_ATTRIBUTE_DIRECTORY;
    AFlags := AFlags or SHGFI_USEFILEATTRIBUTES;
  end;
  Result := SHGetFileInfoW(PWideChar(LPath), LAttributes, AInfo, SizeOf(AInfo), AFlags) <> 0;
end;

function Gtk4FileIconKey(const APath: string; AGeneric: Boolean): string;
var
  LInfo: TSHFileInfoW;
begin
  if QueryIcon(APath, AGeneric, SHGFI_SYSICONINDEX or SHGFI_SMALLICON, LInfo) then
    Result := 'shell:' + IntToStr(LInfo.iIcon)
  else
    Result := '';
end;

function Gtk4FileIconPixels(const APath: string; ASize: Integer; AGeneric: Boolean; out APixels: TBytes): Boolean;
var
  I: Integer;
  LAlpha: Boolean;
  LBitmap: HBITMAP;
  LBits: PByte;
  LDC: HDC;
  LFlags: UINT;
  LHeader: TBitmapInfo;
  LInfo: TSHFileInfoW;
  LOld: HGDIOBJ;
begin
  Result := False;
  APixels := nil;
  if ASize <= 0 then
    Exit;
  LFlags := SHGFI_ICON;
  if ASize <= GetSystemMetrics(SM_CXSMICON) then
    LFlags := LFlags or SHGFI_SMALLICON
  else
    LFlags := LFlags or SHGFI_LARGEICON;
  if not QueryIcon(APath, AGeneric, LFlags, LInfo) or (LInfo.hIcon = 0) then
    Exit;
  FillChar(LHeader, SizeOf(LHeader), 0);
  LHeader.bmiHeader.biSize := SizeOf(LHeader.bmiHeader);
  LHeader.bmiHeader.biWidth := ASize;
  LHeader.bmiHeader.biHeight := -ASize;
  LHeader.bmiHeader.biPlanes := 1;
  LHeader.bmiHeader.biBitCount := 32;
  LHeader.bmiHeader.biCompression := BI_RGB;
  LBits := nil;
  LDC := CreateCompatibleDC(0);
  LBitmap := CreateDIBSection(LDC, LHeader, DIB_RGB_COLORS, Pointer(LBits), 0, 0);
  if (LBitmap <> 0) and (LBits <> nil) then
  begin
    LOld := SelectObject(LDC, LBitmap);
    FillChar(LBits^, ASize * ASize * 4, 0);
    Result := DrawIconEx(LDC, 0, 0, LInfo.hIcon, ASize, ASize, 0, 0, DI_NORMAL);
    GdiFlush;
    SelectObject(LDC, LOld);
    if Result then
    begin
      SetLength(APixels, ASize * ASize * 4);
      Move(LBits^, APixels[0], Length(APixels));
      LAlpha := False;
      I := 3;
      while (I < Length(APixels)) and not LAlpha do
      begin
        LAlpha := APixels[I] <> 0;
        Inc(I, 4);
      end;
      if not LAlpha then
      begin
        I := 0;
        while I < Length(APixels) do
        begin
          if (APixels[I] <> 0) or (APixels[I + 1] <> 0) or (APixels[I + 2] <> 0) then
            APixels[I + 3] := 255;
          Inc(I, 4);
        end;
      end;
    end;
    DeleteObject(LBitmap);
  end;
  DeleteDC(LDC);
  DestroyIcon(LInfo.hIcon);
end;
{$ELSE}
function FileIcon(const APath: string; out AInfo: PGFileInfo): PGIcon;
var
  LError: PGError;
  LFile: PGFile;
begin
  Result := nil;
  AInfo := nil;
  LFile := g_file_new_for_path(PAnsiChar(APath));
  if LFile = nil then
    Exit;
  LError := nil;
  AInfo := g_file_query_info(LFile, 'standard::icon', GFileQueryInfoFlags(0), nil, @LError);
  if LError <> nil then
    g_error_free(LError);
  g_object_unref(LFile);
  if AInfo <> nil then
    Result := g_file_info_get_icon(AInfo);
end;

function Gtk4FileIconKey(const APath: string; AGeneric: Boolean): string;
var
  LIcon: PGIcon;
  LInfo: PGFileInfo;
  LText: Pgchar;
begin
  Result := '';
  LIcon := FileIcon(APath, LInfo);
  if LIcon <> nil then
  begin
    LText := g_icon_to_string(LIcon);
    if LText <> nil then
    begin
      Result := LText;
      g_free(LText);
    end;
  end;
  if LInfo <> nil then
    g_object_unref(LInfo);
end;

function Gtk4FileIconPixels(const APath: string; ASize: Integer; AGeneric: Boolean; out APixels: TBytes): Boolean;
var
  LCairo: Pcairo_t;
  LData: PByte;
  LDisplay: PGdkDisplay;
  LIcon: PGIcon;
  LInfo: PGFileInfo;
  LNode: PGskRenderNode;
  LPaintable: PGtkIconPaintable;
  LSnapshot: PGtkSnapshot;
  LStride: Integer;
  LSurface: Pcairo_surface_t;
  Y: Integer;
begin
  Result := False;
  APixels := nil;
  LDisplay := gdk_display_get_default;
  if (ASize <= 0) or (LDisplay = nil) then
    Exit;
  LIcon := FileIcon(APath, LInfo);
  if LIcon <> nil then
  begin
    LPaintable := gtk_icon_theme_lookup_by_gicon(gtk_icon_theme_get_for_display(LDisplay), LIcon, ASize, 1,
      GTK_TEXT_DIR_NONE, GtkIconLookupFlags(0));
    if LPaintable <> nil then
    begin
      LSnapshot := gtk_snapshot_new;
      gdk_paintable_snapshot(PGdkPaintable(LPaintable), PGdkSnapshot(LSnapshot), ASize, ASize);
      LNode := gtk_snapshot_free_to_node(LSnapshot);
      if LNode <> nil then
      begin
        LSurface := cairo_image_surface_create(CAIRO_FORMAT_ARGB32, ASize, ASize);
        LCairo := cairo_create(LSurface);
        gsk_render_node_draw(LNode, LCairo);
        cairo_destroy(LCairo);
        cairo_surface_flush(LSurface);
        LData := cairo_image_surface_get_data(LSurface);
        LStride := cairo_image_surface_get_stride(LSurface);
        if LData <> nil then
        begin
          SetLength(APixels, ASize * ASize * 4);
          for Y := 0 to ASize - 1 do
            Move((LData + Y * LStride)^, APixels[Y * ASize * 4], ASize * 4);
          Result := True;
        end;
        cairo_surface_destroy(LSurface);
        gsk_render_node_unref(LNode);
      end;
      g_object_unref(LPaintable);
    end;
  end;
  if LInfo <> nil then
    g_object_unref(LInfo);
end;
{$ENDIF}

end.
