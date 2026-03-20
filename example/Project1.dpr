program Project1;

{$APPTYPE CONSOLE}

{$R *.RES}

uses System.SysUtils,       System.IOUtils,   fmx.AcceleratorKey;

begin

  try
    { TODO -oUser -cConsole Main : Insert code here }
  except
    on E:  Exception do
    Writeln(E.ClassName,  ': ',  E.Message);

  end;

end.
