unit uWeb.Server;

interface

uses
  System.SysUtils, System.Classes, System.SyncObjs, System.JSON,
  IdHTTPServer, IdContext, IdCustomHTTPServer, IdGlobal,
  uFormatter.Config;

type
  TFormatterWebServer = class
  private
    FobjConfig: TFormatterConfig;
    FobjServer: TIdHTTPServer;
    FiPort: Integer;
    FCritSec: TCriticalSection;

    procedure OnCommandGet(AContext: TIdContext;
      ARequestInfo: TIdHTTPRequestInfo;
      AResponseInfo: TIdHTTPResponseInfo);

    function BuildHtml: string;
    function BuildSelectOption(const strId, strLabel: string): string;
    function HandleApiGet: string;
    function HandleApiPost(const strBody: string): string;

    procedure SetJsonResponse(AResponseInfo: TIdHTTPResponseInfo;
      const strJson: string);
    procedure SetHtmlResponse(AResponseInfo: TIdHTTPResponseInfo;
      const strHtml: string);
    function ReadPostBody(ARequestInfo: TIdHTTPRequestInfo): string;
  public
    constructor Create(const objConfig: TFormatterConfig; const iPort: Integer = 8080);
    destructor Destroy; override;

    procedure Start;
    procedure Stop;
    procedure OpenBrowser;

    property Port: Integer read FiPort;
  end;

implementation

uses
  Winapi.Windows, Winapi.ShellAPI;

{ TFormatterWebServer }

constructor TFormatterWebServer.Create(const objConfig: TFormatterConfig;
  const iPort: Integer);
begin
  FobjConfig := objConfig;
  FiPort := iPort;
  FCritSec := TCriticalSection.Create;
  FobjServer := TIdHTTPServer.Create(nil);
  FobjServer.DefaultPort := FiPort;
  FobjServer.OnCommandGet := OnCommandGet;
  FobjServer.OnCommandOther := OnCommandGet;
end;

destructor TFormatterWebServer.Destroy;
begin
  if FobjServer.Active then
    FobjServer.Active := False;
  FobjServer.Free;
  FCritSec.Free;
  inherited;
end;

procedure TFormatterWebServer.Start;
begin
  FobjServer.Active := True;
end;

procedure TFormatterWebServer.Stop;
begin
  FobjServer.Active := False;
end;

procedure TFormatterWebServer.OpenBrowser;
var
  strUrl: string;
begin
  strUrl := 'http://localhost:' + IntToStr(FiPort);
  ShellExecute(0, 'open', PChar(strUrl), nil, nil, SW_SHOWNORMAL);
end;

function TFormatterWebServer.ReadPostBody(ARequestInfo: TIdHTTPRequestInfo): string;
var
  objStream: TStringStream;
begin
  Result := '';
  if Assigned(ARequestInfo.PostStream) and (ARequestInfo.PostStream.Size > 0) then
  begin
    objStream := TStringStream.Create('', TEncoding.UTF8);
    try
      ARequestInfo.PostStream.Position := 0;
      objStream.CopyFrom(ARequestInfo.PostStream, ARequestInfo.PostStream.Size);
      Result := objStream.DataString;
    finally
      objStream.Free;
    end;
  end;
end;

procedure TFormatterWebServer.SetJsonResponse(AResponseInfo: TIdHTTPResponseInfo;
  const strJson: string);
begin
  AResponseInfo.ContentType := 'application/json; charset=utf-8';
  AResponseInfo.ContentText := strJson;
  AResponseInfo.ResponseNo := 200;
end;

procedure TFormatterWebServer.SetHtmlResponse(AResponseInfo: TIdHTTPResponseInfo;
  const strHtml: string);
begin
  AResponseInfo.ContentType := 'text/html; charset=utf-8';
  AResponseInfo.ContentText := strHtml;
  AResponseInfo.ResponseNo := 200;
end;

procedure TFormatterWebServer.OnCommandGet(AContext: TIdContext;
  ARequestInfo: TIdHTTPRequestInfo; AResponseInfo: TIdHTTPResponseInfo);
var
  strPath: string;
  strMethod: string;
  strBody: string;
  strJson: string;
begin
  strPath := ARequestInfo.Document;
  strMethod := ARequestInfo.Command;

  if (strPath = '/') or (strPath = '') or (strPath = '/index.html') then
  begin
    SetHtmlResponse(AResponseInfo, BuildHtml);
  end
  else if strPath = '/api/config' then
  begin
    if strMethod = 'GET' then
    begin
      FCritSec.Enter;
      try
        strJson := HandleApiGet;
      finally
        FCritSec.Leave;
      end;
      SetJsonResponse(AResponseInfo, strJson);
    end
    else if strMethod = 'POST' then
    begin
      strBody := ReadPostBody(ARequestInfo);
      FCritSec.Enter;
      try
        strJson := HandleApiPost(strBody);
      finally
        FCritSec.Leave;
      end;
      SetJsonResponse(AResponseInfo, strJson);
    end;
  end
  else
  begin
    AResponseInfo.ResponseNo := 404;
    AResponseInfo.ContentText := '{"error":"not found"}';
    AResponseInfo.ContentType := 'application/json';
  end;
end;

function TFormatterWebServer.HandleApiGet: string;
var
  objJson: TJSONObject;
begin
  objJson := FobjConfig.ToJson;
  try
    Result := objJson.ToString;
  finally
    objJson.Free;
  end;
end;

function TFormatterWebServer.HandleApiPost(const strBody: string): string;
var
  objJson: TJSONObject;
  objVal: TJSONValue;
begin
  Result := '{"ok":false,"error":"parse error"}';
  if strBody = '' then
  begin
    Result := '{"ok":false,"error":"empty body"}';
    Exit;
  end;

  objVal := TJSONObject.ParseJSONValue(strBody);
  if not Assigned(objVal) then Exit;
  try
    if not (objVal is TJSONObject) then Exit;
    objJson := TJSONObject(objVal);
    FobjConfig.FromJson(objJson);
    FobjConfig.Save;
    Result := '{"ok":true}';
  finally
    objVal.Free;
  end;
end;

function TFormatterWebServer.BuildHtml: string;
var
  objSB: TStringBuilder;

  procedure AL(const strLine: string);
  begin
    objSB.Append(strLine);
    objSB.AppendLine;
  end;

begin
  objSB := TStringBuilder.Create;
  try
    AL('<!DOCTYPE html>');
    AL('<html lang="pt-BR">');
    AL('<head>');
    AL('  <meta charset="UTF-8">');
    AL('  <meta name="viewport" content="width=device-width, initial-scale=1.0">');
    AL('  <title>Delphi Formatter &mdash; Configura&ccedil;&atilde;o</title>');
    AL('  <style>');
    AL('    * { box-sizing: border-box; margin: 0; padding: 0; }');
    AL('    body { font-family: -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;');
    AL('           background: #f0f2f5; color: #1a1a2e; }');
    AL('    .header { background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);');
    AL('              color: white; padding: 24px 32px; display: flex; align-items: center; gap: 16px; }');
    AL('    .header h1 { font-size: 1.5rem; font-weight: 700; }');
    AL('    .header p { font-size: 0.85rem; opacity: 0.85; margin-top: 4px; }');
    AL('    .header-icon { width: 48px; height: 48px; background: rgba(255,255,255,0.2);');
    AL('                  border-radius: 12px; display: flex; align-items: center;');
    AL('                  justify-content: center; font-size: 24px; }');
    AL('    .container { max-width: 960px; margin: 32px auto; padding: 0 16px; }');
    AL('    .tabs { display: flex; gap: 4px; margin-bottom: 0; }');
    AL('    .tab-btn { padding: 10px 20px; border: none; border-radius: 8px 8px 0 0;');
    AL('               cursor: pointer; font-size: 0.9rem; font-weight: 500;');
    AL('               background: #e2e8f0; color: #64748b; transition: all 0.2s; }');
    AL('    .tab-btn:hover { background: #cbd5e1; }');
    AL('    .tab-btn.active { background: white; color: #667eea; border-bottom: 2px solid #667eea; }');
    AL('    .card { background: white; border-radius: 0 8px 8px 8px; padding: 28px;');
    AL('            box-shadow: 0 2px 8px rgba(0,0,0,0.08); }');
    AL('    .tab-content { display: none; }');
    AL('    .tab-content.active { display: block; }');
    AL('    .section-title { font-size: 0.75rem; font-weight: 600; text-transform: uppercase;');
    AL('                     letter-spacing: 0.08em; color: #94a3b8; margin: 20px 0 12px; }');
    AL('    .section-title:first-child { margin-top: 0; }');
    AL('    .option-grid { display: grid; grid-template-columns: 1fr 1fr; gap: 12px; }');
    AL('    @media (max-width: 600px) { .option-grid { grid-template-columns: 1fr; } }');
    AL('    .option-row { display: flex; flex-direction: column; gap: 4px; }');
    AL('    .option-row label { font-size: 0.85rem; font-weight: 500; color: #475569; }');
    AL('    .option-row input[type=number], .option-row select {');
    AL('      padding: 8px 12px; border: 1.5px solid #e2e8f0; border-radius: 6px;');
    AL('      font-size: 0.9rem; color: #1e293b; background: #f8fafc;');
    AL('      transition: border-color 0.2s; }');
    AL('    .option-row input[type=number]:focus, .option-row select:focus {');
    AL('      outline: none; border-color: #667eea; background: white; }');
    AL('    .checkbox-row { display: flex; align-items: center; gap: 10px; padding: 6px 0; }');
    AL('    .checkbox-row input[type=checkbox] { width: 18px; height: 18px;');
    AL('      accent-color: #667eea; cursor: pointer; }');
    AL('    .checkbox-row label { font-size: 0.875rem; color: #475569; cursor: pointer; }');
    AL('    .save-bar { position: sticky; bottom: 0; background: white;');
    AL('               border-top: 1px solid #e2e8f0; padding: 16px 28px;');
    AL('               margin-top: 24px; display: flex; gap: 12px; align-items: center; }');
    AL('    .btn-save { background: #667eea; color: white; border: none;');
    AL('               padding: 10px 28px; border-radius: 8px; font-size: 0.95rem;');
    AL('               font-weight: 600; cursor: pointer; transition: background 0.2s; }');
    AL('    .btn-save:hover { background: #5a6fd6; }');
    AL('    .btn-save:active { background: #4f63c4; }');
    AL('    .status-msg { font-size: 0.875rem; font-weight: 500; }');
    AL('    .status-ok  { color: #10b981; }');
    AL('    .status-err { color: #ef4444; }');
    AL('    .divider { border: none; border-top: 1px solid #f1f5f9; margin: 16px 0; }');
    AL('  </style>');
    AL('</head>');
    AL('<body>');
    AL('  <div class="header">');
    AL('    <div class="header-icon">&#9881;</div>');
    AL('    <div>');
    AL('      <h1>Delphi Formatter &mdash; Configura&ccedil;&atilde;o</h1>');
    AL('      <p>Edite as op&ccedil;&otilde;es de formata&ccedil;&atilde;o e clique em Salvar</p>');
    AL('    </div>');
    AL('  </div>');
    AL('');
    AL('  <div class="container">');
    AL('    <div class="tabs">');
    AL('      <button class="tab-btn active" onclick="showTab(''editor'')">Editor</button>');
    AL('      <button class="tab-btn" onclick="showTab(''indent'')">Indenta&ccedil;&atilde;o</button>');
    AL('      <button class="tab-btn" onclick="showTab(''spaces'')">Espa&ccedil;amento</button>');
    AL('      <button class="tab-btn" onclick="showTab(''linebreaks'')">Quebras de Linha</button>');
    AL('      <button class="tab-btn" onclick="showTab(''caps'')">Capitaliza&ccedil;&atilde;o</button>');
    AL('      <button class="tab-btn" onclick="showTab(''align'')">Alinhamento</button>');
    AL('    </div>');
    AL('');
    AL('    <div class="card">');

    // Tab: Editor (Category: DelphiEditor)
    AL('      <div id="tab-editor" class="tab-content active">');
    AL('        <div class="section-title">Tamanho de Indenta&ccedil;&atilde;o</div>');
    AL('        <div class="option-grid">');
    AL('          <div class="option-row"><label>Tab Size</label>');
    AL('            <input type="number" id="TabSize" min="1" max="8"></div>');
    AL('          <div class="option-row"><label>Indent Size</label>');
    AL('            <input type="number" id="IndentSize" min="1" max="8"></div>');
    AL('        </div>');
    AL('        <div class="section-title">Uso de Tabs</div>');
    AL('        <div class="checkbox-row"><input type="checkbox" id="UseTabs">');
    AL('          <label for="UseTabs">Usar tabs em vez de espa&ccedil;os (UseTabs)</label></div>');
    AL('      </div>'); // tab-editor

    // Tab: Indentation (Category: DelphiIndentation)
    AL('      <div id="tab-indent" class="tab-content">');
    AL('        <div class="section-title">Geral</div>');
    AL('        <div class="option-grid">');
    AL('          <div class="option-row"><label>Continuation Indent</label>');
    AL('            <input type="number" id="ContinuationIndent" min="0" max="8"></div>');
    AL('          <div class="option-row"><label>Do Not Indent After Pos</label>');
    AL('            <input type="number" id="DoNotIndentAfterPos" min="0" max="120"></div>');
    AL('        </div>');
    AL('        <div class="section-title">Comportamento de Indenta&ccedil;&atilde;o</div>');
    AL('        <div class="option-grid">');
    AL('          <div class="checkbox-row"><input type="checkbox" id="IndentAsm">');
    AL('            <label for="IndentAsm">Indentar ASM</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="IndentCompilerDirectives">');
    AL('            <label for="IndentCompilerDirectives">Indentar Diretivas do Compilador</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="IndentBlockContents">');
    AL('            <label for="IndentBlockContents">Indentar Conte&uacute;do de Blocos</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="IndentBrackets">');
    AL('            <label for="IndentBrackets">Indentar Colchetes</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="IndentBeginAndEnd">');
    AL('            <label for="IndentBeginAndEnd">Indentar Begin/End</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="IndentFunctionImplementationBody">');
    AL('            <label for="IndentFunctionImplementationBody">Indentar Corpo de Fun&ccedil;&otilde;es</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="IndentInnerFunctionImplementation">');
    AL('            <label for="IndentInnerFunctionImplementation">Indentar Fun&ccedil;&otilde;es Internas</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="IndentAfterSections">');
    AL('            <label for="IndentAfterSections">Indentar Ap&oacute;s Se&ccedil;&otilde;es</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="IndentClassDefinitionBody">');
    AL('            <label for="IndentClassDefinitionBody">Indentar Corpo de Classes</label></div>');
    AL('        </div>');
    AL('        <div class="section-title">Case</div>');
    AL('        <div class="option-grid">');
    AL('          <div class="checkbox-row"><input type="checkbox" id="IndentCaseContents">');
    AL('            <label for="IndentCaseContents">Indentar Conte&uacute;do do Case</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="IndentCaseLabels">');
    AL('            <label for="IndentCaseLabels">Indentar Labels do Case</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="ExtraIndentAfterElseInCase">');
    AL('            <label for="ExtraIndentAfterElseInCase">Indent Extra Ap&oacute;s Else em Case</label></div>');
    AL('        </div>');
    AL('        <hr class="divider">');
    AL('        <div class="option-grid">');
    AL('          <div class="option-row"><label>Indentar Coment&aacute;rios</label>');
    AL('            <select id="IndentComments">');
    AL('              <option value="Yes">Sim</option>');
    AL('              <option value="No">N&atilde;o</option>');
    AL('              <option value="AsIs">Como Est&aacute;</option>');
    AL('            </select></div>');
    AL('          <div class="option-row"><label>Decrease Labels Indent</label>');
    AL('            <select id="DecreaseLabelsIndent">');
    AL('              <option value="ToOneIndent">ToOneIndent</option>');
    AL('              <option value="ToZero">ToZero</option>');
    AL('              <option value="None">None</option>');
    AL('            </select></div>');
    AL('        </div>');
    AL('      </div>'); // tab-indent

    // Tab: Spaces
    AL('      <div id="tab-spaces" class="tab-content">');
    AL('        <div class="section-title">Operadores</div>');
    AL('        <div class="option-grid">');
    AL(BuildSelectOption('AssignSpaces', 'Atribui&ccedil;&atilde;o (:=)'));
    AL(BuildSelectOption('MathOperatorSpaces', 'Operadores Matem&aacute;ticos'));
    AL(BuildSelectOption('UnaryPreOperatorSpaces', 'Operadores Un&aacute;rios'));
    AL(BuildSelectOption('ColonSpaces', 'Dois Pontos (:)'));
    AL(BuildSelectOption('ColonInFormatSpaces', 'Dois Pontos em Format'));
    AL(BuildSelectOption('CommaSpaces', 'V&iacute;rgula (,)'));
    AL(BuildSelectOption('SemicolonSpaces', 'Ponto e V&iacute;rgula (;)'));
    AL(BuildSelectOption('SpaceAfterFunction', 'Espa&ccedil;o Ap&oacute;s Fun&ccedil;&atilde;o'));
    AL(BuildSelectOption('ResolveSpaceConflictAs', 'Resolver Conflito'));
    AL('        </div>');
    AL('        <div class="section-title">Par&ecirc;nteses e Colchetes</div>');
    AL('        <div class="option-grid">');
    AL('          <div class="checkbox-row"><input type="checkbox" id="BracketSpaces">');
    AL('            <label for="BracketSpaces">Espa&ccedil;os Internos em ()</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="SquareBracketSpaces">');
    AL('            <label for="SquareBracketSpaces">Espa&ccedil;os Internos em []</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="TemplateBracketSpaces">');
    AL('            <label for="TemplateBracketSpaces">Espa&ccedil;os em &lt;&gt; (Templates)</label></div>');
    AL('        </div>');
    AL('        <div class="section-title">Coment&aacute;rios</div>');
    AL('        <div class="option-grid">');
    AL(BuildSelectOption('CommentStartInlineSpaces', 'Espa&ccedil;o Antes do Coment&aacute;rio Inline'));
    AL(BuildSelectOption('CommentBracesSpaces', 'Espa&ccedil;o Interno { }'));
    AL('        </div>');
    AL('      </div>'); // tab-spaces

    // Tab: Linebreaks
    AL('      <div id="tab-linebreaks" class="tab-content">');
    AL('        <div class="section-title">Ap&oacute;s Ponto e V&iacute;rgula</div>');
    AL('        <div class="checkbox-row"><input type="checkbox" id="NewLineAfterSemicolon">');
    AL('          <label for="NewLineAfterSemicolon">Nova linha ap&oacute;s ponto e v&iacute;rgula</label></div>');
    AL('        <div class="section-title">Begin / End</div>');
    AL('        <div class="option-grid">');
    AL(BuildSelectOption('NewLineBeforeBeginInControlBlock', 'Nova Linha Antes do Begin (Bloco)'));
    AL(BuildSelectOption('NewLineAfterBeginInControlBlock', 'Nova Linha Ap&oacute;s Begin (Bloco)'));
    AL(BuildSelectOption('NewLineAfterBeginInMethodDefinition', 'Nova Linha Ap&oacute;s Begin (M&eacute;todo)'));
    AL(BuildSelectOption('NewLineAfterOtherBegin', 'Nova Linha Ap&oacute;s Outros Begin'));
    AL(BuildSelectOption('NewLineBeforeSimpleInstructionInControlBlock', 'Nova Linha Antes de Instru&ccedil;&atilde;o Simples'));
    AL(BuildSelectOption('NewLineBeforeSimpleInstructionInTryCatchBlock', 'Nova Linha Antes de Instru&ccedil;&atilde;o em Try'));
    AL('        </div>');
    AL('        <div class="section-title">If / Else / Then</div>');
    AL('        <div class="option-grid">');
    AL('          <div class="checkbox-row"><input type="checkbox" id="NewLineBeforeThen">');
    AL('            <label for="NewLineBeforeThen">Nova Linha Antes do Then</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="NewLineBetweenElseAndIf">');
    AL('            <label for="NewLineBetweenElseAndIf">Nova Linha Entre Else e If</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="RemoveNewLinesInEndElseBegin">');
    AL('            <label for="RemoveNewLinesInEndElseBegin">Remover Linhas em End/Else/Begin</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="RemoveNewLinesInEndElseIf">');
    AL('            <label for="RemoveNewLinesInEndElseIf">Remover Linhas em End/Else/If</label></div>');
    AL('        </div>');
    AL('        <div class="section-title">Declara&ccedil;&otilde;es</div>');
    AL('        <div class="option-grid">');
    AL(BuildSelectOption('NewLineForEachVarAndConstElement', 'Nova Linha p/ Cada Var/Const'));
    AL(BuildSelectOption('NewLineForEachUseElement', 'Nova Linha p/ Cada Uses'));
    AL(BuildSelectOption('NewLineAfterUses', 'Nova Linha Ap&oacute;s Uses'));
    AL(BuildSelectOption('NewLineAfterLabel', 'Nova Linha Ap&oacute;s Label'));
    AL(BuildSelectOption('NewLineForEachLabelElement', 'Nova Linha p/ Cada Label'));
    AL(BuildSelectOption('NewLineInClassInheritances', 'Nova Linha em Heran&ccedil;as'));
    AL(BuildSelectOption('NewLineParamTypesInFunction', 'Nova Linha p/ Tipos de Par&acirc;metros'));
    AL(BuildSelectOption('NewLineParamValuesInFunction', 'Nova Linha p/ Valores de Par&acirc;metros'));
    AL(BuildSelectOption('NewLineFunctionType', 'Nova Linha p/ Tipo de Retorno'));
    AL('        </div>');
    AL('        <div class="section-title">Outros</div>');
    AL('        <div class="option-grid">');
    AL('          <div class="checkbox-row"><input type="checkbox" id="NewLineInPropertyDeclaration">');
    AL('            <label for="NewLineInPropertyDeclaration">Nova Linha em Declara&ccedil;&atilde;o de Property</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="NewLineFunctionAnonym1">');
    AL('            <label for="NewLineFunctionAnonym1">Nova Linha em Fun&ccedil;&atilde;o An&ocirc;nima 1</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="NewLineFunctionAnonym2">');
    AL('            <label for="NewLineFunctionAnonym2">Nova Linha em Fun&ccedil;&atilde;o An&ocirc;nima 2</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="TrimSource">');
    AL('            <label for="TrimSource">Remover Espa&ccedil;os no Final das Linhas</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="KeepUserLinebreaks">');
    AL('            <label for="KeepUserLinebreaks">Preservar Quebras do Usu&aacute;rio</label></div>');
    AL('        </div>');
    AL('        <div class="section-title">Linhas em Branco</div>');
    AL('        <div class="option-grid">');
    AL('          <div class="option-row"><label>M&aacute;x. Linhas Vazias Consecutivas</label>');
    AL('            <input type="number" id="MaxNumOfEmptyLines" min="0" max="5"></div>');
    AL('          <div class="option-row"><label>Linhas Vazias (Interface)</label>');
    AL('            <input type="number" id="NumOfEmptyLinesAsSeparatorInInterfaceSection" min="0" max="5"></div>');
    AL('          <div class="option-row"><label>Linhas Vazias (Implementation)</label>');
    AL('            <input type="number" id="NumOfEmptyLinesAsSeparatorInImplementationSection" min="0" max="5"></div>');
    AL('          <div class="option-row"><label>Linhas Vazias Antes de Visibilidade</label>');
    AL('            <input type="number" id="NumOfEmptyLinesBeforeVisibility" min="0" max="5"></div>');
    AL('          <div class="option-row"><label>Linhas Vazias Antes de Subse&ccedil;&atilde;o</label>');
    AL('            <input type="number" id="NumOfEmptyLinesBeforeSubsection" min="0" max="5"></div>');
    AL('          <div class="option-row"><label>Linhas Vazias Antes de Type</label>');
    AL('            <input type="number" id="NumOfEmptyLinesBeforeTypeKeyword" min="0" max="5"></div>');
    AL('          <div class="option-row"><label>Linhas Vazias em Torno de Se&ccedil;&otilde;es</label>');
    AL('            <input type="number" id="NumOfEmptyLinesAroundSectionKeyword" min="0" max="5"></div>');
    AL('          <div class="option-row"><label>Linhas Vazias em Torno de Diretivas</label>');
    AL('            <input type="number" id="NumOfEmptyLinesAroundCompilerDirectives" min="0" max="5"></div>');
    AL('          <div class="option-row"><label>Margem Direita</label>');
    AL('            <input type="number" id="RightMargin" min="40" max="200"></div>');
    AL('        </div>');
    AL('        <div class="section-title">Tipo de Quebra de Linha</div>');
    AL('        <div class="option-row" style="max-width:240px">');
    AL('          <select id="LineBreak">');
    AL('            <option value="SystemDefault">Padr&atilde;o do Sistema</option>');
    AL('            <option value="CRLF">CRLF (Windows)</option>');
    AL('            <option value="LF">LF (Unix)</option>');
    AL('            <option value="CR">CR (Mac antigo)</option>');
    AL('          </select></div>');
    AL('        <div class="section-title">Arrays</div>');
    AL('        <div class="option-row" style="max-width:240px"><label>Formato de Inicializa&ccedil;&atilde;o de Arrays</label>');
    AL('          <select id="FormatArrayInitialization">');
    AL('            <option value="Yes">Sim</option>');
    AL('            <option value="No">N&atilde;o</option>');
    AL('            <option value="AsIs">Como Est&aacute;</option>');
    AL('          </select></div>');
    AL('      </div>'); // tab-linebreaks

    // Tab: Capitalization
    AL('      <div id="tab-caps" class="tab-content">');
    AL('        <div class="section-title">Regras de Capitaliza&ccedil;&atilde;o</div>');
    AL('        <div class="option-grid">');
    AL('          <div class="option-row"><label>Palavras-chave</label>');
    AL('            <select id="KeywordsCapitalization">');
    AL('              <option value="AsIs">Como Est&aacute; (AsIs)</option>');
    AL('              <option value="UPPERCASE">Mai&uacute;sculas</option>');
    AL('              <option value="lowercase">min&uacute;sculas</option>');
    AL('            </select></div>');
    AL('          <div class="option-row"><label>Diretivas do Compilador</label>');
    AL('            <select id="CompilerDirectivesCapitalization">');
    AL('              <option value="UPPERCASE">Mai&uacute;sculas</option>');
    AL('              <option value="lowercase">min&uacute;sculas</option>');
    AL('              <option value="AsIs">Como Est&aacute; (AsIs)</option>');
    AL('            </select></div>');
    AL('          <div class="option-row"><label>N&uacute;meros (Hex)</label>');
    AL('            <select id="NumbersCapitalization">');
    AL('              <option value="UPPERCASE">Mai&uacute;sculas ($FF)</option>');
    AL('              <option value="lowercase">min&uacute;sculas ($ff)</option>');
    AL('              <option value="AsIs">Como Est&aacute;</option>');
    AL('            </select></div>');
    AL('          <div class="option-row"><label>Outros Identificadores</label>');
    AL('            <select id="OtherWordsCapitalization">');
    AL('              <option value="AsFirstOccurence">Primeira Ocorr&ecirc;ncia</option>');
    AL('              <option value="AsIs">Como Est&aacute;</option>');
    AL('              <option value="UPPERCASE">Mai&uacute;sculas</option>');
    AL('              <option value="lowercase">min&uacute;sculas</option>');
    AL('            </select></div>');
    AL('        </div>');
    AL('      </div>'); // tab-caps

    // Tab: Alignment
    AL('      <div id="tab-align" class="tab-content">');
    AL('        <div class="section-title">Alinhamento</div>');
    AL('        <div class="option-grid">');
    AL('          <div class="checkbox-row"><input type="checkbox" id="AlignAssignments">');
    AL('            <label for="AlignAssignments">Alinhar Atribui&ccedil;&otilde;es (:=)</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="AlignTypeNames">');
    AL('            <label for="AlignTypeNames">Alinhar Nomes de Tipos</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="AlignConst">');
    AL('            <label for="AlignConst">Alinhar Constantes</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="AlignInitializations">');
    AL('            <label for="AlignInitializations">Alinhar Inicializa&ccedil;&otilde;es</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="AlignTypeDefs">');
    AL('            <label for="AlignTypeDefs">Alinhar Typedefs</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="AlignParameterTypes">');
    AL('            <label for="AlignParameterTypes">Alinhar Tipos de Par&acirc;metros</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="AlignEndOfLineComments">');
    AL('            <label for="AlignEndOfLineComments">Alinhar Coment&aacute;rios no Final</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="AlignProperties">');
    AL('            <label for="AlignProperties">Alinhar Properties</label></div>');
    AL('          <div class="checkbox-row"><input type="checkbox" id="AlignTypeColon">');
    AL('            <label for="AlignTypeColon">Alinhar Dois Pontos de Tipo</label></div>');
    AL('        </div>');
    AL('        <div class="section-title">Limites</div>');
    AL('        <div class="option-grid">');
    AL('          <div class="option-row"><label>Coluna M&aacute;xima de Alinhamento</label>');
    AL('            <input type="number" id="AlignMaxColumn" min="20" max="120"></div>');
    AL('          <div class="option-row"><label>M&aacute;x. Linhas N&atilde;o Alinhadas</label>');
    AL('            <input type="number" id="AlignMaxUnalignedLines" min="0" max="20"></div>');
    AL('        </div>');
    AL('      </div>'); // tab-align

    // Save bar
    AL('      <div class="save-bar">');
    AL('        <button class="btn-save" onclick="saveConfig()">&#10003; Salvar Configura&ccedil;&atilde;o</button>');
    AL('        <span id="statusMsg" class="status-msg"></span>');
    AL('      </div>');
    AL('    </div>'); // card
    AL('  </div>'); // container

    // JavaScript
    AL('  <script>');
    AL('    function showTab(id) {');
    AL('      document.querySelectorAll(".tab-content").forEach(el => el.classList.remove("active"));');
    AL('      document.querySelectorAll(".tab-btn").forEach(el => el.classList.remove("active"));');
    AL('      document.getElementById("tab-" + id).classList.add("active");');
    AL('      event.target.classList.add("active");');
    AL('    }');
    AL('');
    AL('    async function loadConfig() {');
    AL('      const res = await fetch("/api/config");');
    AL('      const cfg = await res.json();');
    AL('      Object.entries(cfg).forEach(([k, v]) => {');
    AL('        const el = document.getElementById(k);');
    AL('        if (!el) return;');
    AL('        if (el.type === "checkbox") el.checked = (v === true || v === "True");');
    AL('        else el.value = v;');
    AL('      });');
    AL('    }');
    AL('');
    AL('    async function saveConfig() {');
    AL('      const cfg = {};');
    AL('      document.querySelectorAll("input, select").forEach(el => {');
    AL('        if (!el.id) return;');
    AL('        if (el.type === "checkbox") cfg[el.id] = el.checked;');
    AL('        else if (el.type === "number") cfg[el.id] = parseInt(el.value, 10) || 0;');
    AL('        else cfg[el.id] = el.value;');
    AL('      });');
    AL('      const msgEl = document.getElementById("statusMsg");');
    AL('      try {');
    AL('        const res = await fetch("/api/config", {');
    AL('          method: "POST", headers: {"Content-Type": "application/json"},');
    AL('          body: JSON.stringify(cfg)');
    AL('        });');
    AL('        const data = await res.json();');
    AL('        if (data.ok) {');
    AL('          msgEl.className = "status-msg status-ok";');
    AL('          msgEl.textContent = "\u2713 Configuração salva com sucesso!";');
    AL('        } else {');
    AL('          msgEl.className = "status-msg status-err";');
    AL('          msgEl.textContent = "\u2717 Erro: " + (data.error || "desconhecido");');
    AL('        }');
    AL('      } catch(e) {');
    AL('        msgEl.className = "status-msg status-err";');
    AL('        msgEl.textContent = "\u2717 Falha na conexão: " + e.message;');
    AL('      }');
    AL('      setTimeout(() => { msgEl.textContent = ""; }, 4000);');
    AL('    }');
    AL('');
    AL('    loadConfig();');
    AL('  </script>');
    AL('</body>');
    AL('</html>');

    Result := objSB.ToString;
  finally
    objSB.Free;
  end;
end;

function TFormatterWebServer.BuildSelectOption(const strId, strLabel: string): string;
begin
  Result :=
    '          <div class="option-row"><label>' + strLabel + '</label>' + sLineBreak +
    '            <select id="' + strId + '">' + sLineBreak +
    '              <option value="BeforeAndAfter">Antes e Depois</option>' + sLineBreak +
    '              <option value="AfterOnly">Apenas Depois</option>' + sLineBreak +
    '              <option value="BeforeOnly">Apenas Antes</option>' + sLineBreak +
    '              <option value="None">Nenhum</option>' + sLineBreak +
    '              <option value="Yes">Sim</option>' + sLineBreak +
    '              <option value="No">N&atilde;o</option>' + sLineBreak +
    '              <option value="AsIs">Como Est&aacute;</option>' + sLineBreak +
    '              <option value="Space">Espa&ccedil;o</option>' + sLineBreak +
    '              <option value="InnerAndOuter">Interno e Externo</option>' + sLineBreak +
    '            </select></div>';
end;

end.
