program ACLDemo;

{$IFNDEF FPC}
{$R ACLDemo.res}
{$ENDIF}
{$IF DEFINED(LCLGtk4) AND DEFINED(MSWINDOWS)}
{$APPTYPE GUI}
{$R ACLDemo.icon.res}
{$IFEND}

uses
{$IFDEF FPC}
  {$IFDEF UNIX}cthreads,{$ENDIF}
  Interfaces,
  ACL.SQLite3 in '../Base/ACL.SQLite3.pas',
{$ENDIF}
{$IFDEF LCLGtk4}
  Gtk4Frame,
{$ENDIF}
  {Vcl.}Forms,
  Demo.Pages in 'Demo.Pages.pas',
  Demo.Data in 'Demo.Data.pas',
  Demo.Page.Welcome in 'Demo.Page.Welcome.pas',
  Demo.Page.Media in 'Demo.Page.Media.pas',
  Demo.Page.Editors in 'Demo.Page.Editors.pas',
  Demo.Page.Graphics in 'Demo.Page.Graphics.pas',
  Demo.Page.Routing in 'Demo.Page.Routing.pas',
  Demo.Page.Tools in 'Demo.Page.Tools.pas',
  Demo.Page.Assistant in 'Demo.Page.Assistant.pas',
  Demo.Page.Orchestration in 'Demo.Page.Orchestration.pas',
  Demo.Page.Settings in 'Demo.Page.Settings.pas',
  Demo.Main in 'Demo.Main.pas';

begin
{$IFDEF LCLGtk4}
  if DemoHeaderBarLayout then
    Gtk4FrameMode := gfmHeaderBar
  {$IFDEF MSWINDOWS}
  else
    Gtk4FrameMode := gfmCustom
  {$ENDIF};
{$ENDIF}
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'ACL Demo';
  Application.CreateForm(TMainForm, MainForm);
  Application.Run;
end.
