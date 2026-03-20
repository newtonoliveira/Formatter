program Formatter;

{$APPTYPE CONSOLE}

{$R *.res}

uses
  System.SysUtils,
  uFormatter.Main in 'uFormatter.Main.pas',
  uFormatter.Config in 'Model\uFormatter.Config.pas',
  uDelphi.Lexer in 'Controller\uDelphi.Lexer.pas',
  uDelphi.Formatter in 'Controller\uDelphi.Formatter.pas',
  uFormatter.Config.View in 'View\uFormatter.Config.View.pas';

begin
  try
    TFormatterApp.Run;
  except
    on E: Exception do
    begin
      Writeln('[FATAL] ' + E.ClassName + ': ' + E.Message);
      ExitCode := 1;
    end;
  end;
end.
