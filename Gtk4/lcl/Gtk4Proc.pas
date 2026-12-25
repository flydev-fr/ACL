unit Gtk4Proc;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Types, LCLType, gtk4;

{$IFDEF MSWINDOWS}
var
  Gtk4LogicalDpi: Integer = 96;
{$ELSE}
const
  Gtk4LogicalDpi = 96;
{$ENDIF}

function Gtk4SysColor(AIndex: Integer): TColorRef;
function Gtk4ColorToRGB(AColor: TColorRef): TColorRef;
procedure Gtk4SetSourceColor(ACairo: Pcairo_t; AColor: TColorRef; AAlpha: Double = 1);

function Gtk4KeyValToVK(AKeyVal, AKeyCode: Cardinal): Word;
function Gtk4ModifiersToShiftState(AState: Cardinal): TShiftState;
function Gtk4ModifiersToKeys(AState: Cardinal): PtrInt;

function Gtk4Connect(AInstance: Pointer; ASignal: PAnsiChar; AHandler: Pointer; AData: Pointer): PtrUInt;
function Gtk4DefaultFontName(out ASizeInPixels: Integer): string;
function Gtk4SettingInt(AName: PAnsiChar; ADefault: Integer): Integer;
function Gtk4IsInstanceOf(AInstance: Pointer; ATypeName: PAnsiChar): Boolean;

implementation

const
  SysColors: array[0..MAX_SYS_COLORS] of TColorRef = (
    $00C8C8C8, $00000000, $00D1B499, $00DBCDBF, $00F0F0F0, $00FFFFFF, $00646464, $00000000,
    $00000000, $00000000, $00B4B4B4, $00FCF7F4, $00ABABAB, $00D77800, $00FFFFFF, $00F0F0F0,
    $00A0A0A0, $006D6D6D, $00000000, $00000000, $00FFFFFF, $00696969, $00E3E3E3, $00000000,
    $00E1FFFF, $00000000, $00CC6600, $00EAD1B9, $00F2E4D7, $00D77800, $00F0F0F0, $00F0F0F0);

function Gtk4SysColor(AIndex: Integer): TColorRef;
begin
  if (AIndex >= 0) and (AIndex <= MAX_SYS_COLORS) then
    Result := SysColors[AIndex]
  else
    Result := 0;
end;

function Gtk4ColorToRGB(AColor: TColorRef): TColorRef;
begin
  if AColor and $FF000000 = $80000000 then
    Result := Gtk4SysColor(AColor and $FF)
  else
    Result := AColor and $FFFFFF;
end;

procedure Gtk4SetSourceColor(ACairo: Pcairo_t; AColor: TColorRef; AAlpha: Double);
var
  LColor: TColorRef;
begin
  LColor := Gtk4ColorToRGB(AColor);
  cairo_set_source_rgba(ACairo, (LColor and $FF) / 255, ((LColor shr 8) and $FF) / 255,
    ((LColor shr 16) and $FF) / 255, AAlpha);
end;

function Gtk4KeyValToVK(AKeyVal, AKeyCode: Cardinal): Word;
begin
  case AKeyVal of
    $61..$7A: Result := AKeyVal - $20;
    $41..$5A, $30..$39: Result := AKeyVal;
    $20: Result := VK_SPACE;
    GDK_KEY_BackSpace: Result := VK_BACK;
    GDK_KEY_Tab, GDK_KEY_ISO_Left_Tab, GDK_KEY_KP_Tab: Result := VK_TAB;
    GDK_KEY_Clear: Result := VK_CLEAR;
    GDK_KEY_Return, GDK_KEY_KP_Enter: Result := VK_RETURN;
    GDK_KEY_Pause: Result := VK_PAUSE;
    GDK_KEY_Scroll_Lock: Result := VK_SCROLL;
    GDK_KEY_Escape: Result := VK_ESCAPE;
    GDK_KEY_Delete, GDK_KEY_KP_Delete: Result := VK_DELETE;
    GDK_KEY_Home, GDK_KEY_KP_Home: Result := VK_HOME;
    GDK_KEY_Left, GDK_KEY_KP_Left: Result := VK_LEFT;
    GDK_KEY_Up, GDK_KEY_KP_Up: Result := VK_UP;
    GDK_KEY_Right, GDK_KEY_KP_Right: Result := VK_RIGHT;
    GDK_KEY_Down, GDK_KEY_KP_Down: Result := VK_DOWN;
    GDK_KEY_Page_Up, GDK_KEY_KP_Page_Up: Result := VK_PRIOR;
    GDK_KEY_Page_Down, GDK_KEY_KP_Page_Down: Result := VK_NEXT;
    GDK_KEY_End, GDK_KEY_KP_End: Result := VK_END;
    GDK_KEY_Insert, GDK_KEY_KP_Insert: Result := VK_INSERT;
    GDK_KEY_Print: Result := VK_SNAPSHOT;
    GDK_KEY_Menu: Result := VK_APPS;
    GDK_KEY_Help: Result := VK_HELP;
    GDK_KEY_Num_Lock: Result := VK_NUMLOCK;
    GDK_KEY_KP_Multiply: Result := VK_MULTIPLY;
    GDK_KEY_KP_Add: Result := VK_ADD;
    GDK_KEY_KP_Separator: Result := VK_SEPARATOR;
    GDK_KEY_KP_Subtract: Result := VK_SUBTRACT;
    GDK_KEY_KP_Decimal: Result := VK_DECIMAL;
    GDK_KEY_KP_Divide: Result := VK_DIVIDE;
    GDK_KEY_KP_0..GDK_KEY_KP_9: Result := VK_NUMPAD0 + (AKeyVal - GDK_KEY_KP_0);
    GDK_KEY_F1..GDK_KEY_F24: Result := VK_F1 + (AKeyVal - GDK_KEY_F1);
    GDK_KEY_Shift_L, GDK_KEY_Shift_R: Result := VK_SHIFT;
    GDK_KEY_Control_L, GDK_KEY_Control_R: Result := VK_CONTROL;
    GDK_KEY_Alt_L, GDK_KEY_Alt_R, GDK_KEY_Meta_L, GDK_KEY_Meta_R, GDK_KEY_ISO_Level3_Shift: Result := VK_MENU;
    GDK_KEY_Super_L: Result := VK_LWIN;
    GDK_KEY_Super_R: Result := VK_RWIN;
    GDK_KEY_Caps_Lock: Result := VK_CAPITAL;
    $3B, $3A: Result := VK_OEM_1;
    $3D, $2B: Result := VK_OEM_PLUS;
    $2C, $3C: Result := VK_OEM_COMMA;
    $2D, $5F: Result := VK_OEM_MINUS;
    $2E, $3E: Result := VK_OEM_PERIOD;
    $2F, $3F: Result := VK_OEM_2;
    $60, $7E: Result := VK_OEM_3;
    $5B, $7B: Result := VK_OEM_4;
    $5C, $7C: Result := VK_OEM_5;
    $5D, $7D: Result := VK_OEM_6;
    $27, $22: Result := VK_OEM_7;
  else
    case AKeyCode of
      10..18: Result := VK_1 + (AKeyCode - 10);
      19: Result := VK_0;
    else
      Result := VK_UNKNOWN;
    end;
  end;
end;

function Gtk4ModifiersToShiftState(AState: Cardinal): TShiftState;
begin
  Result := [];
  if AState and Cardinal(GDK_SHIFT_MASK) <> 0 then Include(Result, ssShift);
  if AState and Cardinal(GDK_CONTROL_MASK) <> 0 then Include(Result, ssCtrl);
  if AState and Cardinal(GDK_ALT_MASK) <> 0 then Include(Result, ssAlt);
  if AState and Cardinal(GDK_LOCK_MASK) <> 0 then Include(Result, ssCaps);
  if AState and Cardinal(GDK_SUPER_MASK) <> 0 then Include(Result, ssSuper);
  if AState and Cardinal(GDK_BUTTON1_MASK) <> 0 then Include(Result, ssLeft);
  if AState and Cardinal(GDK_BUTTON2_MASK) <> 0 then Include(Result, ssMiddle);
  if AState and Cardinal(GDK_BUTTON3_MASK) <> 0 then Include(Result, ssRight);
end;

function Gtk4ModifiersToKeys(AState: Cardinal): PtrInt;
begin
  Result := 0;
  if AState and Cardinal(GDK_SHIFT_MASK) <> 0 then Result := Result or MK_SHIFT;
  if AState and Cardinal(GDK_CONTROL_MASK) <> 0 then Result := Result or MK_CONTROL;
  if AState and Cardinal(GDK_BUTTON1_MASK) <> 0 then Result := Result or MK_LBUTTON;
  if AState and Cardinal(GDK_BUTTON2_MASK) <> 0 then Result := Result or MK_MBUTTON;
  if AState and Cardinal(GDK_BUTTON3_MASK) <> 0 then Result := Result or MK_RBUTTON;
end;

function Gtk4Connect(AInstance: Pointer; ASignal: PAnsiChar; AHandler: Pointer; AData: Pointer): PtrUInt;
begin
  Result := g_signal_connect_data(AInstance, ASignal, GCallback(AHandler), AData, nil, GConnectFlags(0));
end;

function Gtk4DefaultFontName(out ASizeInPixels: Integer): string;
var
  LName: PAnsiChar;
  LDesc: PPangoFontDescription;
  LSettings: PGtkSettings;
begin
  Result := 'Sans';
  ASizeInPixels := 13;
  LSettings := gtk_settings_get_default;
  if LSettings = nil then
    Exit;
  LName := nil;
  g_object_get(LSettings, 'gtk-font-name', @LName, nil);
  if LName = nil then
    Exit;
  LDesc := pango_font_description_from_string(LName);
  g_free(LName);
  if LDesc = nil then
    Exit;
  if pango_font_description_get_family(LDesc) <> nil then
    Result := pango_font_description_get_family(LDesc);
  if pango_font_description_get_size(LDesc) > 0 then
  begin
    if pango_font_description_get_size_is_absolute(LDesc) <> 0 then
      ASizeInPixels := pango_font_description_get_size(LDesc) div PANGO_SCALE
    else
      ASizeInPixels := Round(pango_font_description_get_size(LDesc) / PANGO_SCALE * Gtk4LogicalDpi / 72);
  end;
  pango_font_description_free(LDesc);
end;

function Gtk4SettingInt(AName: PAnsiChar; ADefault: Integer): Integer;
var
  LSettings: PGtkSettings;
  LValue: Integer;
begin
  Result := ADefault;
  LSettings := gtk_settings_get_default;
  if LSettings = nil then
    Exit;
  LValue := ADefault;
  g_object_get(LSettings, AName, @LValue, nil);
  Result := LValue;
end;

function Gtk4IsInstanceOf(AInstance: Pointer; ATypeName: PAnsiChar): Boolean;
var
  LType: GType;
begin
  Result := False;
  if AInstance = nil then
    Exit;
  LType := g_type_from_name(ATypeName);
  if LType <> 0 then
    Result := g_type_check_instance_is_a(AInstance, LType) <> 0;
end;

end.
