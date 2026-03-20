unit uFormatter.Main;

interface

type
  TFormatterApp = class
  public
    class procedure Run;
  private
    class procedure ShowBanner;
    class procedure ShowUsage;
    class procedure Log(const strTag, strMsg: string);
    class function FindConfigFile: string;
    class procedure RunFormatter(const strPath: string);
    class procedure RunFMXConfig(const strConfigPath: string);
  end;

implementation

uses
  System.SysUtils, System.IOUtils, System.Types, System.Classes,
  Winapi.Windows, FMX.Forms,
  uFormatter.Config, uDelphi.Formatter, uFormatter.Config.View;

const
  BANNER_LINE = '================================================================';
  APP_NAME    = '  Delphi Code Formatter v1.0';
  APP_DESC    = '  Formata arquivos .pas de acordo com Formatter.config';

{ TFormatterApp }

class procedure TFormatterApp.ShowBanner;
begin
  Writeln(BANNER_LINE);
  Writeln(APP_NAME);
  Writeln(APP_DESC);
  Writeln(BANNER_LINE);
  Writeln;
end;

class procedure TFormatterApp.ShowUsage;
begin
  Writeln('USO:');
  Writeln('  Formatter.exe <arquivo>    - Formata um arquivo (.pas, .dpr ou .inc)');
  Writeln('  Formatter.exe <diretorio>  - Formata todos .pas/.dpr/.inc no dir');
  Writeln('  Formatter.exe <dir> /config - Configura (GUI) e depois formata');
  Writeln('  Formatter.exe /config      - Apenas abre configuracao (GUI)');
  Writeln;
  Writeln('EXEMPLOS:');
  Writeln('  Formatter.exe C:\Projetos\MeuApp\MeuApp.dpr');
  Writeln('  Formatter.exe C:\Projetos\MeuApp\src\uUser.pas');
  Writeln('  Formatter.exe C:\Projetos\MeuApp\src\uGlobals.inc');
  Writeln('  Formatter.exe C:\Projetos\MeuApp');
  Writeln;
  Writeln('OPCOES:');
  Writeln('  /config    Abre janela grafica de configuracao');
  Writeln;
  Writeln('CONFIG:');
  Writeln('  O arquivo Formatter.config deve estar no mesmo diretorio do exe');
  Writeln('  ou no diretorio de trabalho atual.');
end;

class procedure TFormatterApp.Log(const strTag, strMsg: string);
var
  strTagFmt: string;
begin
  strTagFmt := '[' + strTag + ']';
  Writeln(strTagFmt.PadRight(10) + strMsg);
end;

class function TFormatterApp.FindConfigFile: string;
var
  strExeDir: string;
  strCurDir: string;
begin
  strExeDir := ExtractFilePath(ParamStr(0));
  strCurDir := TDirectory.GetCurrentDirectory;

  // Try exe directory first
  Result := TPath.Combine(strExeDir, 'Formatter.config');
  if TFile.Exists(Result) then Exit;

  // Try current directory
  Result := TPath.Combine(strCurDir, 'Formatter.config');
  if TFile.Exists(Result) then Exit;

  // Default to exe directory (will be created or flagged as missing)
  Result := TPath.Combine(strExeDir, 'Formatter.config');
end;

class procedure TFormatterApp.RunFMXConfig(const strConfigPath: string);
var
  frmConfig: TfrmFormatterConfig;
begin
  Log('GUI', 'Iniciando interface de configuracao...');
  Log('GUI', 'Config: ' + strConfigPath);

  // Initialize FMX Application
  Application.Initialize;
  Application.CreateForm(TfrmFormatterConfig, frmConfig);
  // Re-create the form with the specific config path
  frmConfig.Free;
  frmConfig := TfrmFormatterConfig.Create(Application, strConfigPath);
  Application.MainForm := frmConfig;
  
  Application.Run;
  
  Log('GUI', 'Configuracao encerrada.');
end;

class procedure TFormatterApp.RunFormatter(const strPath: string);
const
  SUPPORTED_EXTS: array[0..2] of string = ('*.pas', '*.dpr', '*.inc');
var
  strConfigPath: string;
  objConfig: TFormatterConfig;
  objFormatter: TDelphiCodeFormatter;
  lstrFiles: TStringDynArray;
  lstrPart: TStringDynArray;
  strFile: string;
  strSource: string;
  strFormatted: string;
  iTotal: Integer;
  iChanged: Integer;
  iErrors: Integer;
  iIdx: Integer;
  iBase: Integer;
  strName: string;
  strResult: string;
  strExt: string;
  iNameW: Integer;
begin
  strConfigPath := FindConfigFile;
  Log('CONFIG', 'Carregando: ' + strConfigPath);

  if not TFile.Exists(strConfigPath) and not TFile.Exists(strConfigPath + '.json') then
  begin
    Log('AVISO', 'Arquivo Formatter.config(.json) nao encontrado. Usando valores padrao.');
  end;

  objConfig := TFormatterConfig.Create(strConfigPath);
  try
    objConfig.Load;
    Log('CONFIG', 'Configuracao Delphi carregada com sucesso');
    Writeln;

    // Determine files to process
    if TDirectory.Exists(strPath) then
    begin
      Log('SCAN', 'Diretorio: ' + strPath);
      // Collect .pas, .dpr and .dpk
      SetLength(lstrFiles, 0);
      for strExt in SUPPORTED_EXTS do
      begin
        lstrPart := TDirectory.GetFiles(strPath, strExt,
          TSearchOption.soAllDirectories);
        if Length(lstrPart) > 0 then
        begin
          iBase := Length(lstrFiles);
          SetLength(lstrFiles, iBase + Length(lstrPart));
          for iIdx := 0 to High(lstrPart) do
            lstrFiles[iBase + iIdx] := lstrPart[iIdx];
        end;
      end;
      Log('SCAN', 'Encontrados ' + IntToStr(Length(lstrFiles)) +
        ' arquivo(s) Delphi (.pas/.dpr/.inc)');
      Writeln;
    end
    else if TFile.Exists(strPath) then
    begin
      strExt := LowerCase(ExtractFileExt(strPath));
      if (strExt <> '.pas') and (strExt <> '.dpr') and (strExt <> '.inc') then
      begin
        Log('ERRO', 'Extensao nao suportada: "' + strExt +
          '". Use .pas, .dpr ou .inc');
        Exit;
      end;
      SetLength(lstrFiles, 1);
      lstrFiles[0] := strPath;
    end
    else
    begin
      Log('ERRO', 'Caminho nao encontrado: ' + strPath);
      Exit;
    end;

    if Length(lstrFiles) = 0 then
    begin
      Log('AVISO', 'Nenhum arquivo Delphi encontrado em: ' + strPath);
      Exit;
    end;

    iTotal := Length(lstrFiles);
    iChanged := 0;
    iErrors := 0;

    objFormatter := TDelphiCodeFormatter.Create(objConfig.DelphiConfig);
    try
      // Determine padding width for counter
      iNameW := 0;
      for strFile in lstrFiles do
      begin
        strName := ExtractFileName(strFile);
        if Length(strName) > iNameW then
          iNameW := Length(strName);
      end;
      if iNameW > 40 then iNameW := 40;

      for iIdx := 0 to iTotal - 1 do
      begin
        strFile := lstrFiles[iIdx];
        strName := ExtractFileName(strFile);

        // Console: [  1/ 12] Formatando: arquivo.pas ...
        Write('[' +
          Format('%*d', [Length(IntToStr(iTotal)), iIdx + 1]) + '/' +
          IntToStr(iTotal) + '] ' +
          'Formatando: ' + strName.PadRight(iNameW) + ' ... ');

        try
          strSource := TFile.ReadAllText(strFile, TEncoding.UTF8);
          strFormatted := objFormatter.Format(strSource);

          if strFormatted <> strSource then
          begin
            TFile.WriteAllText(strFile, strFormatted, TEncoding.UTF8);
            Writeln('ALTERADO');
            Inc(iChanged);
          end
          else
            Writeln('sem alteracoes');

        except
          on E: Exception do
          begin
            Writeln('ERRO: ' + E.Message);
            Inc(iErrors);
          end;
        end;
      end;
    finally
      objFormatter.Free;
    end;

    Writeln;
    Writeln(BANNER_LINE);
    strResult := '  Concluido: ' + IntToStr(iChanged) + ' arquivo(s) alterado(s)';
    if iErrors > 0 then
      strResult := strResult + ', ' + IntToStr(iErrors) + ' erro(s)';
    strResult := strResult + ' de ' + IntToStr(iTotal) + ' total';
    Writeln(strResult);
    Writeln(BANNER_LINE);

  finally
    objConfig.Free;
  end;
end;

class procedure TFormatterApp.Run;
var
  iIdx: Integer;
  strArg: string;
  bConfigMode: Boolean;
  lstrPaths: TArray<string>;
  iPathCount: Integer;
  strConfigPath: string;
begin
  ShowBanner;

  if ParamCount = 0 then
  begin
    ShowUsage;
    Exit;
  end;

  bConfigMode := False;
  SetLength(lstrPaths, ParamCount);
  iPathCount := 0;

  // Parse arguments
  for iIdx := 1 to ParamCount do
  begin
    strArg := ParamStr(iIdx);
    if SameText(strArg, '/config') or SameText(strArg, '--config') or
       SameText(strArg, '-config') then
      bConfigMode := True
    else
    begin
      lstrPaths[iPathCount] := strArg;
      Inc(iPathCount);
    end;
  end;

  strConfigPath := FindConfigFile;

  // Mode: /config only
  if bConfigMode and (iPathCount = 0) then
  begin
    RunFMXConfig(strConfigPath);
    Exit;
  end;

  // Mode: files + optional /config
  if iPathCount > 0 then
  begin
    if bConfigMode then
    begin
      // Run GUI first, wait for close, then format
      RunFMXConfig(strConfigPath);
      Writeln;
    end;

    // Format files
    for iIdx := 0 to iPathCount - 1 do
      RunFormatter(lstrPaths[iIdx]);
  end;
end;

end.
