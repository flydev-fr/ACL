unit Interfaces;

{$mode objfpc}{$H+}

interface

uses
  {$IFDEF UNIX}cwstring,{$ENDIF}
  InterfaceBase;

implementation

uses
  Gtk4Int, Gtk4WSFactory, Forms;

initialization
  CreateWidgetset(TGtk4WidgetSet);

finalization
  FreeWidgetSet;

end.
