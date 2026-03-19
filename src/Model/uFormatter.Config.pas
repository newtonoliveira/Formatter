unit uFormatter.Config;

interface

uses
  System.SysUtils, System.StrUtils, System.Classes, System.JSON, System.IOUtils;

type
  TDelphiFormatterConfig = record
    // Editor
    iTabSize: Integer;
    iIndentSize: Integer;
    bUseTabs: Boolean;
    // Indentation
    bIndentAsm: Boolean;
    bIndentCompilerDirectives: Boolean;
    strIndentComments: string;
    bIndentBlockContents: Boolean;
    bIndentBrackets: Boolean;
    bIndentBeginAndEnd: Boolean;
    bIndentFunctionImplementationBody: Boolean;
    bIndentInnerFunctionImplementation: Boolean;
    bIndentAfterSections: Boolean;
    bIndentClassDefinitionBody: Boolean;
    bIndentCaseContents: Boolean;
    bIndentCaseLabels: Boolean;
    strDecreaseLabelsIndent: string;
    iContinuationIndent: Integer;
    bExtraIndentAfterElseInCase: Boolean;
    iDoNotIndentAfterPos: Integer;
    // Spaces
    strAssignSpaces: string;
    strMathOperatorSpaces: string;
    strUnaryPreOperatorSpaces: string;
    strColonSpaces: string;
    strColonInFormatSpaces: string;
    strCommaSpaces: string;
    strSemicolonSpaces: string;
    bBracketSpaces: Boolean;
    bSquareBracketSpaces: Boolean;
    bTemplateBracketSpaces: Boolean;
    strCommentStartInlineSpaces: string;
    strCommentBracesSpaces: string;
    strResolveSpaceConflictAs: string;
    strSpaceAfterFunction: string;
    // Linebreaks
    strNewLineAfterLabel: string;
    strNewLineForEachVarAndConstElement: string;
    strNewLineForEachUseElement: string;
    strNewLineAfterUses: string;
    strNewLineForEachLabelElement: string;
    strNewLineBeforeBeginInControlBlock: string;
    strNewLineBeforeSimpleInstructionInControlBlock: string;
    strNewLineBeforeSimpleInstructionInTryCatchBlock: string;
    strNewLineAfterBeginInMethodDefinition: string;
    strNewLineAfterBeginInControlBlock: string;
    strNewLineAfterOtherBegin: string;
    bNewLineAfterSemicolon: Boolean;
    bNewLineBetweenElseAndIf: Boolean;
    bRemoveNewLinesInEndElseBegin: Boolean;
    bRemoveNewLinesInEndElseIf: Boolean;
    bNewLineInPropertyDeclaration: Boolean;
    bNewLineFunctionAnonym1: Boolean;
    bNewLineFunctionAnonym2: Boolean;
    bNewLineBeforeThen: Boolean;
    strNewLineInClassInheritances: string;
    strNewLineParamTypesInFunction: string;
    strNewLineParamValuesInFunction: string;
    strNewLineFunctionType: string;
    iMaxNumOfEmptyLines: Integer;
    iNumOfEmptyLinesAsSeparatorInInterfaceSection: Integer;
    iNumOfEmptyLinesAsSeparatorInImplementationSection: Integer;
    iNumOfEmptyLinesBeforeVisibility: Integer;
    iNumOfEmptyLinesBeforeSubsection: Integer;
    iNumOfEmptyLinesBeforeTypeKeyword: Integer;
    iNumOfEmptyLinesAroundSectionKeyword: Integer;
    iNumOfEmptyLinesAroundCompilerDirectives: Integer;
    strLineBreak: string;
    iRightMargin: Integer;
    bTrimSource: Boolean;
    strFormatArrayInitialization: string;
    bKeepUserLinebreaks: Boolean;
    // Capitalization
    strKeywordsCapitalization: string;
    strCompilerDirectivesCapitalization: string;
    strNumbersCapitalization: string;
    strOtherWordsCapitalization: string;
    // Align
    bAlignAssignments: Boolean;
    bAlignTypeNames: Boolean;
    bAlignConst: Boolean;
    bAlignInitializations: Boolean;
    bAlignTypeDefs: Boolean;
    bAlignParameterTypes: Boolean;
    bAlignEndOfLineComments: Boolean;
    bAlignProperties: Boolean;
    bAlignTypeColon: Boolean;
    iAlignMaxColumn: Integer;
    iAlignMaxUnalignedLines: Integer;
  end;

  TFormatterConfig = class
  private
    FstrConfigPath: string;
    FobjConfig: TDelphiFormatterConfig;

    procedure LoadDefaults;
    function ExtractOptionValue(const strXml, strOptionName: string): string;
    function SetOptionValue(const strXml, strOptionName, strNewValue: string): string;
    function BoolStr(const bVal: Boolean): string;
    function StrBool(const strVal: string; const bDefault: Boolean): Boolean;
    function StrInt(const strVal: string; const iDefault: Integer): Integer;
  public
    constructor Create(const strConfigPath: string);
    procedure Load;
    procedure Save;
    function ToJson: TJSONObject;
    procedure FromJson(const objJson: TJSONObject);

    property DelphiConfig: TDelphiFormatterConfig read FobjConfig write FobjConfig;
    property ConfigPath: string read FstrConfigPath;
  end;

implementation

{ TFormatterConfig }

constructor TFormatterConfig.Create(const strConfigPath: string);
begin
  FstrConfigPath := strConfigPath;
  LoadDefaults;
end;

function TFormatterConfig.BoolStr(const bVal: Boolean): string;
begin
  if bVal then Result := 'True' else Result := 'False';
end;

function TFormatterConfig.StrBool(const strVal: string; const bDefault: Boolean): Boolean;
var
  strLow: string;
begin
  strLow := LowerCase(Trim(strVal));
  if strLow = '' then
    Result := bDefault
  else
    Result := (strLow = 'true') or (strLow = '1') or (strLow = 'yes');
end;

function TFormatterConfig.StrInt(const strVal: string; const iDefault: Integer): Integer;
begin
  Result := StrToIntDef(Trim(strVal), iDefault);
end;

function TFormatterConfig.ExtractOptionValue(const strXml, strOptionName: string): string;
var
  strSearch: string;
  iNamePos, iTagStart, iTagEnd: Integer;
  iValueStart, iValueEnd: Integer;
  strTag: string;
begin
  Result := '';
  strSearch := 'Name="' + strOptionName + '"';
  iNamePos := Pos(strSearch, strXml);
  if iNamePos = 0 then Exit;

  // Find the full tag boundaries (from '<' backwards to '/>' forwards)
  iTagStart := iNamePos;
  while (iTagStart > 1) and (strXml[iTagStart] <> '<') do
    Dec(iTagStart);

  iTagEnd := PosEx('/>', strXml, iNamePos);
  if iTagEnd = 0 then Exit;

  // Extract the complete tag text (including the closing "/>")
  strTag := Copy(strXml, iTagStart, iTagEnd - iTagStart + 2);

  // Filter: only process options that have Levels="Formatter"
  if Pos('Levels="Formatter"', strTag) = 0 then Exit;

  // Extract the Value attribute from within the tag
  iValueStart := Pos('Value="', strTag);
  if iValueStart = 0 then Exit;
  Inc(iValueStart, 7); // skip past 'Value="'
  iValueEnd := PosEx('"', strTag, iValueStart);
  if iValueEnd = 0 then Exit;

  Result := Copy(strTag, iValueStart, iValueEnd - iValueStart);
end;

function TFormatterConfig.SetOptionValue(const strXml, strOptionName, strNewValue: string): string;
var
  strSearch: string;
  iTagStart, iTagEnd: Integer;
  strOldTag, strNewTag: string;
  iNamePos, iValueStart, iValueEnd: Integer;
begin
  Result := strXml;
  strSearch := 'Name="' + strOptionName + '"';
  iNamePos := Pos(strSearch, strXml);
  if iNamePos = 0 then Exit;

  // Find the start of this Option tag
  iTagStart := iNamePos;
  while (iTagStart > 1) and (strXml[iTagStart] <> '<') do
    Dec(iTagStart);

  // Find the end of the tag
  iTagEnd := PosEx('/>', strXml, iNamePos);
  if iTagEnd = 0 then Exit;
  Inc(iTagEnd, 1);

  strOldTag := Copy(strXml, iTagStart, iTagEnd - iTagStart + 1);

  // Replace value in the tag
  iValueStart := Pos('Value="', strOldTag);
  if iValueStart = 0 then Exit;
  Inc(iValueStart, 7);
  iValueEnd := PosEx('"', strOldTag, iValueStart);
  if iValueEnd = 0 then Exit;

  strNewTag := Copy(strOldTag, 1, iValueStart - 1) +
               strNewValue +
               Copy(strOldTag, iValueEnd, MaxInt);

  Result := StringReplace(strXml, strOldTag, strNewTag, []);
end;

procedure TFormatterConfig.LoadDefaults;
begin
  FobjConfig.iTabSize := 2;
  FobjConfig.iIndentSize := 2;
  FobjConfig.bUseTabs := False;
  FobjConfig.bIndentAsm := True;
  FobjConfig.bIndentCompilerDirectives := False;
  FobjConfig.strIndentComments := 'Yes';
  FobjConfig.bIndentBlockContents := True;
  FobjConfig.bIndentBrackets := False;
  FobjConfig.bIndentBeginAndEnd := False;
  FobjConfig.bIndentFunctionImplementationBody := False;
  FobjConfig.bIndentInnerFunctionImplementation := True;
  FobjConfig.bIndentAfterSections := False;
  FobjConfig.bIndentClassDefinitionBody := False;
  FobjConfig.bIndentCaseContents := True;
  FobjConfig.bIndentCaseLabels := True;
  FobjConfig.strDecreaseLabelsIndent := 'ToOneIndent';
  FobjConfig.iContinuationIndent := 2;
  FobjConfig.bExtraIndentAfterElseInCase := False;
  FobjConfig.iDoNotIndentAfterPos := 40;
  FobjConfig.strAssignSpaces := 'BeforeAndAfter';
  FobjConfig.strMathOperatorSpaces := 'BeforeAndAfter';
  FobjConfig.strUnaryPreOperatorSpaces := 'None';
  FobjConfig.strColonSpaces := 'AfterOnly';
  FobjConfig.strColonInFormatSpaces := 'None';
  FobjConfig.strCommaSpaces := 'AfterOnly';
  FobjConfig.strSemicolonSpaces := 'AfterOnly';
  FobjConfig.bBracketSpaces := False;
  FobjConfig.bSquareBracketSpaces := False;
  FobjConfig.bTemplateBracketSpaces := False;
  FobjConfig.strCommentStartInlineSpaces := 'BeforeAndAfter';
  FobjConfig.strCommentBracesSpaces := 'InnerAndOuter';
  FobjConfig.strResolveSpaceConflictAs := 'Space';
  FobjConfig.strSpaceAfterFunction := 'No';
  FobjConfig.strNewLineAfterLabel := 'Yes';
  FobjConfig.strNewLineForEachVarAndConstElement := 'Yes';
  FobjConfig.strNewLineForEachUseElement := 'AsIs';
  FobjConfig.strNewLineAfterUses := 'AsIs';
  FobjConfig.strNewLineForEachLabelElement := 'AsIs';
  FobjConfig.strNewLineBeforeBeginInControlBlock := 'Yes';
  FobjConfig.strNewLineBeforeSimpleInstructionInControlBlock := 'Yes';
  FobjConfig.strNewLineBeforeSimpleInstructionInTryCatchBlock := 'Yes';
  FobjConfig.strNewLineAfterBeginInMethodDefinition := 'Yes';
  FobjConfig.strNewLineAfterBeginInControlBlock := 'Yes';
  FobjConfig.strNewLineAfterOtherBegin := 'Yes';
  FobjConfig.bNewLineAfterSemicolon := True;
  FobjConfig.bNewLineBetweenElseAndIf := False;
  FobjConfig.bRemoveNewLinesInEndElseBegin := False;
  FobjConfig.bRemoveNewLinesInEndElseIf := False;
  FobjConfig.bNewLineInPropertyDeclaration := False;
  FobjConfig.bNewLineFunctionAnonym1 := False;
  FobjConfig.bNewLineFunctionAnonym2 := True;
  FobjConfig.bNewLineBeforeThen := False;
  FobjConfig.strNewLineInClassInheritances := 'No';
  FobjConfig.strNewLineParamTypesInFunction := 'No';
  FobjConfig.strNewLineParamValuesInFunction := 'No';
  FobjConfig.strNewLineFunctionType := 'No';
  FobjConfig.iMaxNumOfEmptyLines := 1;
  FobjConfig.iNumOfEmptyLinesAsSeparatorInInterfaceSection := 1;
  FobjConfig.iNumOfEmptyLinesAsSeparatorInImplementationSection := 1;
  FobjConfig.iNumOfEmptyLinesBeforeVisibility := 0;
  FobjConfig.iNumOfEmptyLinesBeforeSubsection := 1;
  FobjConfig.iNumOfEmptyLinesBeforeTypeKeyword := 1;
  FobjConfig.iNumOfEmptyLinesAroundSectionKeyword := 1;
  FobjConfig.iNumOfEmptyLinesAroundCompilerDirectives := 0;
  FobjConfig.strLineBreak := 'SystemDefault';
  FobjConfig.iRightMargin := 80;
  FobjConfig.bTrimSource := True;
  FobjConfig.strFormatArrayInitialization := 'Yes';
  FobjConfig.bKeepUserLinebreaks := False;
  FobjConfig.strKeywordsCapitalization := 'AsIs';
  FobjConfig.strCompilerDirectivesCapitalization := 'UPPERCASE';
  FobjConfig.strNumbersCapitalization := 'UPPERCASE';
  FobjConfig.strOtherWordsCapitalization := 'AsFirstOccurence';
  FobjConfig.bAlignAssignments := False;
  FobjConfig.bAlignTypeNames := False;
  FobjConfig.bAlignConst := False;
  FobjConfig.bAlignInitializations := False;
  FobjConfig.bAlignTypeDefs := False;
  FobjConfig.bAlignParameterTypes := False;
  FobjConfig.bAlignEndOfLineComments := False;
  FobjConfig.bAlignProperties := False;
  FobjConfig.bAlignTypeColon := False;
  FobjConfig.iAlignMaxColumn := 60;
  FobjConfig.iAlignMaxUnalignedLines := 0;
end;

procedure TFormatterConfig.Load;
var
  strXml: string;

  function GetStr(const strName, strDefault: string): string;
  var
    strVal: string;
  begin
    strVal := ExtractOptionValue(strXml, 'DelphiFormatter.' + strName);
    if strVal = '' then Result := strDefault else Result := strVal;
  end;

  function GetBool(const strName: string; const bDefault: Boolean): Boolean;
  begin
    Result := StrBool(GetStr(strName, ''), bDefault);
  end;

  function GetInt(const strName: string; const iDefault: Integer): Integer;
  begin
    Result := StrInt(GetStr(strName, ''), iDefault);
  end;

begin
  if not TFile.Exists(FstrConfigPath) then Exit;

  strXml := TFile.ReadAllText(FstrConfigPath, TEncoding.UTF8);

  FobjConfig.iTabSize := GetInt('TabSize', 2);
  FobjConfig.iIndentSize := GetInt('IndentSize', 2);
  FobjConfig.bUseTabs := GetBool('UseTabs', False);
  FobjConfig.bIndentAsm := GetBool('IndentAsm', True);
  FobjConfig.bIndentCompilerDirectives := GetBool('IndentCompilerDirectives', False);
  FobjConfig.strIndentComments := GetStr('IndentComments', 'Yes');
  FobjConfig.bIndentBlockContents := GetBool('IndentBlockContents', True);
  FobjConfig.bIndentBrackets := GetBool('IndentBrackets', False);
  FobjConfig.bIndentBeginAndEnd := GetBool('IndentBeginAndEnd', False);
  FobjConfig.bIndentFunctionImplementationBody := GetBool('IndentFunctionImplementationBody', False);
  FobjConfig.bIndentInnerFunctionImplementation := GetBool('IndentInnerFunctionImplementation', True);
  FobjConfig.bIndentAfterSections := GetBool('IndentAfterSections', False);
  FobjConfig.bIndentClassDefinitionBody := GetBool('IndentClassDefinitionBody', False);
  FobjConfig.bIndentCaseContents := GetBool('IndentCaseContents', True);
  FobjConfig.bIndentCaseLabels := GetBool('IndentCaseLabels', True);
  FobjConfig.strDecreaseLabelsIndent := GetStr('DecreaseLabelsIndent', 'ToOneIndent');
  FobjConfig.iContinuationIndent := GetInt('ContinuationIndent', 2);
  FobjConfig.bExtraIndentAfterElseInCase := GetBool('ExtraIndentAfterElseInCase', False);
  FobjConfig.iDoNotIndentAfterPos := GetInt('DoNotIndentAfterPos', 40);
  FobjConfig.strAssignSpaces := GetStr('AssignSpaces', 'BeforeAndAfter');
  FobjConfig.strMathOperatorSpaces := GetStr('MathOperatorSpaces', 'BeforeAndAfter');
  FobjConfig.strUnaryPreOperatorSpaces := GetStr('UnaryPreOperatorSpaces', 'None');
  FobjConfig.strColonSpaces := GetStr('ColonSpaces', 'AfterOnly');
  FobjConfig.strColonInFormatSpaces := GetStr('ColonInFormatSpaces', 'None');
  FobjConfig.strCommaSpaces := GetStr('CommaSpaces', 'AfterOnly');
  FobjConfig.strSemicolonSpaces := GetStr('SemicolonSpaces', 'AfterOnly');
  FobjConfig.bBracketSpaces := GetBool('BracketSpaces', False);
  FobjConfig.bSquareBracketSpaces := GetBool('SquareBracketSpaces', False);
  FobjConfig.bTemplateBracketSpaces := GetBool('TemplateBracketSpaces', False);
  FobjConfig.strCommentStartInlineSpaces := GetStr('CommentStartInlineSpaces', 'BeforeAndAfter');
  FobjConfig.strCommentBracesSpaces := GetStr('CommentBracesSpaces', 'InnerAndOuter');
  FobjConfig.strResolveSpaceConflictAs := GetStr('ResolveSpaceConflictAs', 'Space');
  FobjConfig.strSpaceAfterFunction := GetStr('SpaceAfterFunction', 'No');
  FobjConfig.strNewLineAfterLabel := GetStr('NewLineAfterLabel', 'Yes');
  FobjConfig.strNewLineForEachVarAndConstElement := GetStr('NewLineForEachVarAndConstElement', 'Yes');
  FobjConfig.strNewLineForEachUseElement := GetStr('NewLineForEachUseElement', 'AsIs');
  FobjConfig.strNewLineAfterUses := GetStr('NewLineAfterUses', 'AsIs');
  FobjConfig.strNewLineForEachLabelElement := GetStr('NewLineForEachLabelElement', 'AsIs');
  FobjConfig.strNewLineBeforeBeginInControlBlock := GetStr('NewLineBeforeBeginInControlBlock', 'Yes');
  FobjConfig.strNewLineBeforeSimpleInstructionInControlBlock := GetStr('NewLineBeforeSimpleInstructionInControlBlock', 'Yes');
  FobjConfig.strNewLineBeforeSimpleInstructionInTryCatchBlock := GetStr('NewLineBeforeSimpleInstructionInTryCatchBlock', 'Yes');
  FobjConfig.strNewLineAfterBeginInMethodDefinition := GetStr('NewLineAfterBeginInMethodDefinition', 'Yes');
  FobjConfig.strNewLineAfterBeginInControlBlock := GetStr('NewLineAfterBeginInControlBlock', 'Yes');
  FobjConfig.strNewLineAfterOtherBegin := GetStr('NewLineAfterOtherBegin', 'Yes');
  FobjConfig.bNewLineAfterSemicolon := GetBool('NewLineAfterSemicolon', True);
  FobjConfig.bNewLineBetweenElseAndIf := GetBool('NewLineBetweenElseAndIf', False);
  FobjConfig.bRemoveNewLinesInEndElseBegin := GetBool('RemoveNewLinesInEndElseBegin', False);
  FobjConfig.bRemoveNewLinesInEndElseIf := GetBool('RemoveNewLinesInEndElseIf', False);
  FobjConfig.bNewLineInPropertyDeclaration := GetBool('NewLineInPropertyDeclaration', False);
  FobjConfig.bNewLineFunctionAnonym1 := GetBool('NewLineFunctionAnonym1', False);
  FobjConfig.bNewLineFunctionAnonym2 := GetBool('NewLineFunctionAnonym2', True);
  FobjConfig.bNewLineBeforeThen := GetBool('NewLineBeforeThen', False);
  FobjConfig.strNewLineInClassInheritances := GetStr('NewLineInClassInheritances', 'No');
  FobjConfig.strNewLineParamTypesInFunction := GetStr('NewLineParamTypesInFunction', 'No');
  FobjConfig.strNewLineParamValuesInFunction := GetStr('NewLineParamValuesInFunction', 'No');
  FobjConfig.strNewLineFunctionType := GetStr('NewLineFunctionType', 'No');
  FobjConfig.iMaxNumOfEmptyLines := GetInt('MaxNumOfEmptyLines', 1);
  FobjConfig.iNumOfEmptyLinesAsSeparatorInInterfaceSection := GetInt('NumOfEmptyLinesAsSeparatorInInterfaceSection', 1);
  FobjConfig.iNumOfEmptyLinesAsSeparatorInImplementationSection := GetInt('NumOfEmptyLinesAsSeparatorInImplementationSection', 1);
  FobjConfig.iNumOfEmptyLinesBeforeVisibility := GetInt('NumOfEmptyLinesBeforeVisibility', 0);
  FobjConfig.iNumOfEmptyLinesBeforeSubsection := GetInt('NumOfEmptyLinesBeforeSubsection', 1);
  FobjConfig.iNumOfEmptyLinesBeforeTypeKeyword := GetInt('NumOfEmptyLinesBeforeTypeKeyword', 1);
  FobjConfig.iNumOfEmptyLinesAroundSectionKeyword := GetInt('NumOfEmptyLinesAroundSectionKeyword', 1);
  FobjConfig.iNumOfEmptyLinesAroundCompilerDirectives := GetInt('NumOfEmptyLinesAroundCompilerDirectives', 0);
  FobjConfig.strLineBreak := GetStr('LineBreak', 'SystemDefault');
  FobjConfig.iRightMargin := GetInt('RightMargin', 80);
  FobjConfig.bTrimSource := GetBool('TrimSource', True);
  FobjConfig.strFormatArrayInitialization := GetStr('FormatArrayInitialization', 'Yes');
  FobjConfig.bKeepUserLinebreaks := GetBool('KeepUserLinebreaks', False);
  FobjConfig.strKeywordsCapitalization := GetStr('KeywordsCapitalization', 'AsIs');
  FobjConfig.strCompilerDirectivesCapitalization := GetStr('CompilerDirectivesCapitalization', 'UPPERCASE');
  FobjConfig.strNumbersCapitalization := GetStr('NumbersCapitalization', 'UPPERCASE');
  FobjConfig.strOtherWordsCapitalization := GetStr('OtherWordsCapitalization', 'AsFirstOccurence');
  FobjConfig.bAlignAssignments := GetBool('AlignAssignments', False);
  FobjConfig.bAlignTypeNames := GetBool('AlignTypeNames', False);
  FobjConfig.bAlignConst := GetBool('AlignConst', False);
  FobjConfig.bAlignInitializations := GetBool('AlignInitializations', False);
  FobjConfig.bAlignTypeDefs := GetBool('AlignTypeDefs', False);
  FobjConfig.bAlignParameterTypes := GetBool('AlignParameterTypes', False);
  FobjConfig.bAlignEndOfLineComments := GetBool('AlignEndOfLineComments', False);
  FobjConfig.bAlignProperties := GetBool('AlignProperties', False);
  FobjConfig.bAlignTypeColon := GetBool('AlignTypeColon', False);
  FobjConfig.iAlignMaxColumn := GetInt('AlignMaxColumn', 60);
  FobjConfig.iAlignMaxUnalignedLines := GetInt('AlignMaxUnalignedLines', 0);
end;

procedure TFormatterConfig.Save;
var
  strXml: string;

  procedure SetVal(const strName, strValue: string);
  begin
    strXml := SetOptionValue(strXml, 'DelphiFormatter.' + strName, strValue);
  end;

  procedure SetBool(const strName: string; const bVal: Boolean);
  begin
    SetVal(strName, BoolStr(bVal));
  end;

  procedure SetInt(const strName: string; const iVal: Integer);
  begin
    SetVal(strName, IntToStr(iVal));
  end;

begin
  if not TFile.Exists(FstrConfigPath) then Exit;

  strXml := TFile.ReadAllText(FstrConfigPath, TEncoding.UTF8);

  SetInt('TabSize', FobjConfig.iTabSize);
  SetInt('IndentSize', FobjConfig.iIndentSize);
  SetBool('UseTabs', FobjConfig.bUseTabs);
  SetBool('IndentAsm', FobjConfig.bIndentAsm);
  SetBool('IndentCompilerDirectives', FobjConfig.bIndentCompilerDirectives);
  SetVal('IndentComments', FobjConfig.strIndentComments);
  SetBool('IndentBlockContents', FobjConfig.bIndentBlockContents);
  SetBool('IndentBrackets', FobjConfig.bIndentBrackets);
  SetBool('IndentBeginAndEnd', FobjConfig.bIndentBeginAndEnd);
  SetBool('IndentFunctionImplementationBody', FobjConfig.bIndentFunctionImplementationBody);
  SetBool('IndentInnerFunctionImplementation', FobjConfig.bIndentInnerFunctionImplementation);
  SetBool('IndentAfterSections', FobjConfig.bIndentAfterSections);
  SetBool('IndentClassDefinitionBody', FobjConfig.bIndentClassDefinitionBody);
  SetBool('IndentCaseContents', FobjConfig.bIndentCaseContents);
  SetBool('IndentCaseLabels', FobjConfig.bIndentCaseLabels);
  SetVal('DecreaseLabelsIndent', FobjConfig.strDecreaseLabelsIndent);
  SetInt('ContinuationIndent', FobjConfig.iContinuationIndent);
  SetBool('ExtraIndentAfterElseInCase', FobjConfig.bExtraIndentAfterElseInCase);
  SetInt('DoNotIndentAfterPos', FobjConfig.iDoNotIndentAfterPos);
  SetVal('AssignSpaces', FobjConfig.strAssignSpaces);
  SetVal('MathOperatorSpaces', FobjConfig.strMathOperatorSpaces);
  SetVal('UnaryPreOperatorSpaces', FobjConfig.strUnaryPreOperatorSpaces);
  SetVal('ColonSpaces', FobjConfig.strColonSpaces);
  SetVal('ColonInFormatSpaces', FobjConfig.strColonInFormatSpaces);
  SetVal('CommaSpaces', FobjConfig.strCommaSpaces);
  SetVal('SemicolonSpaces', FobjConfig.strSemicolonSpaces);
  SetBool('BracketSpaces', FobjConfig.bBracketSpaces);
  SetBool('SquareBracketSpaces', FobjConfig.bSquareBracketSpaces);
  SetBool('TemplateBracketSpaces', FobjConfig.bTemplateBracketSpaces);
  SetVal('CommentStartInlineSpaces', FobjConfig.strCommentStartInlineSpaces);
  SetVal('CommentBracesSpaces', FobjConfig.strCommentBracesSpaces);
  SetVal('ResolveSpaceConflictAs', FobjConfig.strResolveSpaceConflictAs);
  SetVal('SpaceAfterFunction', FobjConfig.strSpaceAfterFunction);
  SetVal('NewLineAfterLabel', FobjConfig.strNewLineAfterLabel);
  SetVal('NewLineForEachVarAndConstElement', FobjConfig.strNewLineForEachVarAndConstElement);
  SetVal('NewLineForEachUseElement', FobjConfig.strNewLineForEachUseElement);
  SetVal('NewLineAfterUses', FobjConfig.strNewLineAfterUses);
  SetVal('NewLineForEachLabelElement', FobjConfig.strNewLineForEachLabelElement);
  SetVal('NewLineBeforeBeginInControlBlock', FobjConfig.strNewLineBeforeBeginInControlBlock);
  SetVal('NewLineBeforeSimpleInstructionInControlBlock', FobjConfig.strNewLineBeforeSimpleInstructionInControlBlock);
  SetVal('NewLineBeforeSimpleInstructionInTryCatchBlock', FobjConfig.strNewLineBeforeSimpleInstructionInTryCatchBlock);
  SetVal('NewLineAfterBeginInMethodDefinition', FobjConfig.strNewLineAfterBeginInMethodDefinition);
  SetVal('NewLineAfterBeginInControlBlock', FobjConfig.strNewLineAfterBeginInControlBlock);
  SetVal('NewLineAfterOtherBegin', FobjConfig.strNewLineAfterOtherBegin);
  SetBool('NewLineAfterSemicolon', FobjConfig.bNewLineAfterSemicolon);
  SetBool('NewLineBetweenElseAndIf', FobjConfig.bNewLineBetweenElseAndIf);
  SetBool('RemoveNewLinesInEndElseBegin', FobjConfig.bRemoveNewLinesInEndElseBegin);
  SetBool('RemoveNewLinesInEndElseIf', FobjConfig.bRemoveNewLinesInEndElseIf);
  SetBool('NewLineInPropertyDeclaration', FobjConfig.bNewLineInPropertyDeclaration);
  SetBool('NewLineFunctionAnonym1', FobjConfig.bNewLineFunctionAnonym1);
  SetBool('NewLineFunctionAnonym2', FobjConfig.bNewLineFunctionAnonym2);
  SetBool('NewLineBeforeThen', FobjConfig.bNewLineBeforeThen);
  SetVal('NewLineInClassInheritances', FobjConfig.strNewLineInClassInheritances);
  SetVal('NewLineParamTypesInFunction', FobjConfig.strNewLineParamTypesInFunction);
  SetVal('NewLineParamValuesInFunction', FobjConfig.strNewLineParamValuesInFunction);
  SetVal('NewLineFunctionType', FobjConfig.strNewLineFunctionType);
  SetInt('MaxNumOfEmptyLines', FobjConfig.iMaxNumOfEmptyLines);
  SetInt('NumOfEmptyLinesAsSeparatorInInterfaceSection', FobjConfig.iNumOfEmptyLinesAsSeparatorInInterfaceSection);
  SetInt('NumOfEmptyLinesAsSeparatorInImplementationSection', FobjConfig.iNumOfEmptyLinesAsSeparatorInImplementationSection);
  SetInt('NumOfEmptyLinesBeforeVisibility', FobjConfig.iNumOfEmptyLinesBeforeVisibility);
  SetInt('NumOfEmptyLinesBeforeSubsection', FobjConfig.iNumOfEmptyLinesBeforeSubsection);
  SetInt('NumOfEmptyLinesBeforeTypeKeyword', FobjConfig.iNumOfEmptyLinesBeforeTypeKeyword);
  SetInt('NumOfEmptyLinesAroundSectionKeyword', FobjConfig.iNumOfEmptyLinesAroundSectionKeyword);
  SetInt('NumOfEmptyLinesAroundCompilerDirectives', FobjConfig.iNumOfEmptyLinesAroundCompilerDirectives);
  SetVal('LineBreak', FobjConfig.strLineBreak);
  SetInt('RightMargin', FobjConfig.iRightMargin);
  SetBool('TrimSource', FobjConfig.bTrimSource);
  SetVal('FormatArrayInitialization', FobjConfig.strFormatArrayInitialization);
  SetBool('KeepUserLinebreaks', FobjConfig.bKeepUserLinebreaks);
  SetVal('KeywordsCapitalization', FobjConfig.strKeywordsCapitalization);
  SetVal('CompilerDirectivesCapitalization', FobjConfig.strCompilerDirectivesCapitalization);
  SetVal('NumbersCapitalization', FobjConfig.strNumbersCapitalization);
  SetVal('OtherWordsCapitalization', FobjConfig.strOtherWordsCapitalization);
  SetBool('AlignAssignments', FobjConfig.bAlignAssignments);
  SetBool('AlignTypeNames', FobjConfig.bAlignTypeNames);
  SetBool('AlignConst', FobjConfig.bAlignConst);
  SetBool('AlignInitializations', FobjConfig.bAlignInitializations);
  SetBool('AlignTypeDefs', FobjConfig.bAlignTypeDefs);
  SetBool('AlignParameterTypes', FobjConfig.bAlignParameterTypes);
  SetBool('AlignEndOfLineComments', FobjConfig.bAlignEndOfLineComments);
  SetBool('AlignProperties', FobjConfig.bAlignProperties);
  SetBool('AlignTypeColon', FobjConfig.bAlignTypeColon);
  SetInt('AlignMaxColumn', FobjConfig.iAlignMaxColumn);
  SetInt('AlignMaxUnalignedLines', FobjConfig.iAlignMaxUnalignedLines);

  TFile.WriteAllText(FstrConfigPath, strXml, TEncoding.UTF8);
end;

function TFormatterConfig.ToJson: TJSONObject;
begin
  Result := TJSONObject.Create;
  // Indentation
  Result.AddPair('TabSize', TJSONNumber.Create(FobjConfig.iTabSize));
  Result.AddPair('IndentSize', TJSONNumber.Create(FobjConfig.iIndentSize));
  Result.AddPair('UseTabs', TJSONBool.Create(FobjConfig.bUseTabs));
  Result.AddPair('IndentAsm', TJSONBool.Create(FobjConfig.bIndentAsm));
  Result.AddPair('IndentCompilerDirectives', TJSONBool.Create(FobjConfig.bIndentCompilerDirectives));
  Result.AddPair('IndentComments', FobjConfig.strIndentComments);
  Result.AddPair('IndentBlockContents', TJSONBool.Create(FobjConfig.bIndentBlockContents));
  Result.AddPair('IndentBrackets', TJSONBool.Create(FobjConfig.bIndentBrackets));
  Result.AddPair('IndentBeginAndEnd', TJSONBool.Create(FobjConfig.bIndentBeginAndEnd));
  Result.AddPair('IndentFunctionImplementationBody', TJSONBool.Create(FobjConfig.bIndentFunctionImplementationBody));
  Result.AddPair('IndentInnerFunctionImplementation', TJSONBool.Create(FobjConfig.bIndentInnerFunctionImplementation));
  Result.AddPair('IndentAfterSections', TJSONBool.Create(FobjConfig.bIndentAfterSections));
  Result.AddPair('IndentClassDefinitionBody', TJSONBool.Create(FobjConfig.bIndentClassDefinitionBody));
  Result.AddPair('IndentCaseContents', TJSONBool.Create(FobjConfig.bIndentCaseContents));
  Result.AddPair('IndentCaseLabels', TJSONBool.Create(FobjConfig.bIndentCaseLabels));
  Result.AddPair('DecreaseLabelsIndent', FobjConfig.strDecreaseLabelsIndent);
  Result.AddPair('ContinuationIndent', TJSONNumber.Create(FobjConfig.iContinuationIndent));
  Result.AddPair('ExtraIndentAfterElseInCase', TJSONBool.Create(FobjConfig.bExtraIndentAfterElseInCase));
  Result.AddPair('DoNotIndentAfterPos', TJSONNumber.Create(FobjConfig.iDoNotIndentAfterPos));
  // Spaces
  Result.AddPair('AssignSpaces', FobjConfig.strAssignSpaces);
  Result.AddPair('MathOperatorSpaces', FobjConfig.strMathOperatorSpaces);
  Result.AddPair('UnaryPreOperatorSpaces', FobjConfig.strUnaryPreOperatorSpaces);
  Result.AddPair('ColonSpaces', FobjConfig.strColonSpaces);
  Result.AddPair('ColonInFormatSpaces', FobjConfig.strColonInFormatSpaces);
  Result.AddPair('CommaSpaces', FobjConfig.strCommaSpaces);
  Result.AddPair('SemicolonSpaces', FobjConfig.strSemicolonSpaces);
  Result.AddPair('BracketSpaces', TJSONBool.Create(FobjConfig.bBracketSpaces));
  Result.AddPair('SquareBracketSpaces', TJSONBool.Create(FobjConfig.bSquareBracketSpaces));
  Result.AddPair('TemplateBracketSpaces', TJSONBool.Create(FobjConfig.bTemplateBracketSpaces));
  Result.AddPair('CommentStartInlineSpaces', FobjConfig.strCommentStartInlineSpaces);
  Result.AddPair('CommentBracesSpaces', FobjConfig.strCommentBracesSpaces);
  Result.AddPair('ResolveSpaceConflictAs', FobjConfig.strResolveSpaceConflictAs);
  Result.AddPair('SpaceAfterFunction', FobjConfig.strSpaceAfterFunction);
  // Linebreaks
  Result.AddPair('NewLineAfterLabel', FobjConfig.strNewLineAfterLabel);
  Result.AddPair('NewLineForEachVarAndConstElement', FobjConfig.strNewLineForEachVarAndConstElement);
  Result.AddPair('NewLineForEachUseElement', FobjConfig.strNewLineForEachUseElement);
  Result.AddPair('NewLineAfterUses', FobjConfig.strNewLineAfterUses);
  Result.AddPair('NewLineForEachLabelElement', FobjConfig.strNewLineForEachLabelElement);
  Result.AddPair('NewLineBeforeBeginInControlBlock', FobjConfig.strNewLineBeforeBeginInControlBlock);
  Result.AddPair('NewLineBeforeSimpleInstructionInControlBlock', FobjConfig.strNewLineBeforeSimpleInstructionInControlBlock);
  Result.AddPair('NewLineBeforeSimpleInstructionInTryCatchBlock', FobjConfig.strNewLineBeforeSimpleInstructionInTryCatchBlock);
  Result.AddPair('NewLineAfterBeginInMethodDefinition', FobjConfig.strNewLineAfterBeginInMethodDefinition);
  Result.AddPair('NewLineAfterBeginInControlBlock', FobjConfig.strNewLineAfterBeginInControlBlock);
  Result.AddPair('NewLineAfterOtherBegin', FobjConfig.strNewLineAfterOtherBegin);
  Result.AddPair('NewLineAfterSemicolon', TJSONBool.Create(FobjConfig.bNewLineAfterSemicolon));
  Result.AddPair('NewLineBetweenElseAndIf', TJSONBool.Create(FobjConfig.bNewLineBetweenElseAndIf));
  Result.AddPair('RemoveNewLinesInEndElseBegin', TJSONBool.Create(FobjConfig.bRemoveNewLinesInEndElseBegin));
  Result.AddPair('RemoveNewLinesInEndElseIf', TJSONBool.Create(FobjConfig.bRemoveNewLinesInEndElseIf));
  Result.AddPair('NewLineInPropertyDeclaration', TJSONBool.Create(FobjConfig.bNewLineInPropertyDeclaration));
  Result.AddPair('NewLineFunctionAnonym1', TJSONBool.Create(FobjConfig.bNewLineFunctionAnonym1));
  Result.AddPair('NewLineFunctionAnonym2', TJSONBool.Create(FobjConfig.bNewLineFunctionAnonym2));
  Result.AddPair('NewLineBeforeThen', TJSONBool.Create(FobjConfig.bNewLineBeforeThen));
  Result.AddPair('NewLineInClassInheritances', FobjConfig.strNewLineInClassInheritances);
  Result.AddPair('NewLineParamTypesInFunction', FobjConfig.strNewLineParamTypesInFunction);
  Result.AddPair('NewLineParamValuesInFunction', FobjConfig.strNewLineParamValuesInFunction);
  Result.AddPair('NewLineFunctionType', FobjConfig.strNewLineFunctionType);
  Result.AddPair('MaxNumOfEmptyLines', TJSONNumber.Create(FobjConfig.iMaxNumOfEmptyLines));
  Result.AddPair('NumOfEmptyLinesAsSeparatorInInterfaceSection', TJSONNumber.Create(FobjConfig.iNumOfEmptyLinesAsSeparatorInInterfaceSection));
  Result.AddPair('NumOfEmptyLinesAsSeparatorInImplementationSection', TJSONNumber.Create(FobjConfig.iNumOfEmptyLinesAsSeparatorInImplementationSection));
  Result.AddPair('NumOfEmptyLinesBeforeVisibility', TJSONNumber.Create(FobjConfig.iNumOfEmptyLinesBeforeVisibility));
  Result.AddPair('NumOfEmptyLinesBeforeSubsection', TJSONNumber.Create(FobjConfig.iNumOfEmptyLinesBeforeSubsection));
  Result.AddPair('NumOfEmptyLinesBeforeTypeKeyword', TJSONNumber.Create(FobjConfig.iNumOfEmptyLinesBeforeTypeKeyword));
  Result.AddPair('NumOfEmptyLinesAroundSectionKeyword', TJSONNumber.Create(FobjConfig.iNumOfEmptyLinesAroundSectionKeyword));
  Result.AddPair('NumOfEmptyLinesAroundCompilerDirectives', TJSONNumber.Create(FobjConfig.iNumOfEmptyLinesAroundCompilerDirectives));
  Result.AddPair('LineBreak', FobjConfig.strLineBreak);
  Result.AddPair('RightMargin', TJSONNumber.Create(FobjConfig.iRightMargin));
  Result.AddPair('TrimSource', TJSONBool.Create(FobjConfig.bTrimSource));
  Result.AddPair('FormatArrayInitialization', FobjConfig.strFormatArrayInitialization);
  Result.AddPair('KeepUserLinebreaks', TJSONBool.Create(FobjConfig.bKeepUserLinebreaks));
  // Capitalization
  Result.AddPair('KeywordsCapitalization', FobjConfig.strKeywordsCapitalization);
  Result.AddPair('CompilerDirectivesCapitalization', FobjConfig.strCompilerDirectivesCapitalization);
  Result.AddPair('NumbersCapitalization', FobjConfig.strNumbersCapitalization);
  Result.AddPair('OtherWordsCapitalization', FobjConfig.strOtherWordsCapitalization);
  // Align
  Result.AddPair('AlignAssignments', TJSONBool.Create(FobjConfig.bAlignAssignments));
  Result.AddPair('AlignTypeNames', TJSONBool.Create(FobjConfig.bAlignTypeNames));
  Result.AddPair('AlignConst', TJSONBool.Create(FobjConfig.bAlignConst));
  Result.AddPair('AlignInitializations', TJSONBool.Create(FobjConfig.bAlignInitializations));
  Result.AddPair('AlignTypeDefs', TJSONBool.Create(FobjConfig.bAlignTypeDefs));
  Result.AddPair('AlignParameterTypes', TJSONBool.Create(FobjConfig.bAlignParameterTypes));
  Result.AddPair('AlignEndOfLineComments', TJSONBool.Create(FobjConfig.bAlignEndOfLineComments));
  Result.AddPair('AlignProperties', TJSONBool.Create(FobjConfig.bAlignProperties));
  Result.AddPair('AlignTypeColon', TJSONBool.Create(FobjConfig.bAlignTypeColon));
  Result.AddPair('AlignMaxColumn', TJSONNumber.Create(FobjConfig.iAlignMaxColumn));
  Result.AddPair('AlignMaxUnalignedLines', TJSONNumber.Create(FobjConfig.iAlignMaxUnalignedLines));
end;

procedure TFormatterConfig.FromJson(const objJson: TJSONObject);

  function GetStr(const strKey, strDefault: string): string;
  var
    objVal: TJSONValue;
  begin
    objVal := objJson.GetValue(strKey);
    if Assigned(objVal) then Result := objVal.Value else Result := strDefault;
  end;

  function GetBool(const strKey: string; const bDefault: Boolean): Boolean;
  var
    objVal: TJSONValue;
  begin
    objVal := objJson.GetValue(strKey);
    if Assigned(objVal) then
      Result := objVal is TJSONTrue
    else
      Result := bDefault;
  end;

  function GetInt(const strKey: string; const iDefault: Integer): Integer;
  var
    objVal: TJSONValue;
  begin
    objVal := objJson.GetValue(strKey);
    if Assigned(objVal) then Result := StrToIntDef(objVal.Value, iDefault) else Result := iDefault;
  end;

begin
  FobjConfig.iTabSize := GetInt('TabSize', FobjConfig.iTabSize);
  FobjConfig.iIndentSize := GetInt('IndentSize', FobjConfig.iIndentSize);
  FobjConfig.bUseTabs := GetBool('UseTabs', FobjConfig.bUseTabs);
  FobjConfig.bIndentAsm := GetBool('IndentAsm', FobjConfig.bIndentAsm);
  FobjConfig.bIndentCompilerDirectives := GetBool('IndentCompilerDirectives', FobjConfig.bIndentCompilerDirectives);
  FobjConfig.strIndentComments := GetStr('IndentComments', FobjConfig.strIndentComments);
  FobjConfig.bIndentBlockContents := GetBool('IndentBlockContents', FobjConfig.bIndentBlockContents);
  FobjConfig.bIndentBrackets := GetBool('IndentBrackets', FobjConfig.bIndentBrackets);
  FobjConfig.bIndentBeginAndEnd := GetBool('IndentBeginAndEnd', FobjConfig.bIndentBeginAndEnd);
  FobjConfig.bIndentFunctionImplementationBody := GetBool('IndentFunctionImplementationBody', FobjConfig.bIndentFunctionImplementationBody);
  FobjConfig.bIndentInnerFunctionImplementation := GetBool('IndentInnerFunctionImplementation', FobjConfig.bIndentInnerFunctionImplementation);
  FobjConfig.bIndentAfterSections := GetBool('IndentAfterSections', FobjConfig.bIndentAfterSections);
  FobjConfig.bIndentClassDefinitionBody := GetBool('IndentClassDefinitionBody', FobjConfig.bIndentClassDefinitionBody);
  FobjConfig.bIndentCaseContents := GetBool('IndentCaseContents', FobjConfig.bIndentCaseContents);
  FobjConfig.bIndentCaseLabels := GetBool('IndentCaseLabels', FobjConfig.bIndentCaseLabels);
  FobjConfig.strDecreaseLabelsIndent := GetStr('DecreaseLabelsIndent', FobjConfig.strDecreaseLabelsIndent);
  FobjConfig.iContinuationIndent := GetInt('ContinuationIndent', FobjConfig.iContinuationIndent);
  FobjConfig.bExtraIndentAfterElseInCase := GetBool('ExtraIndentAfterElseInCase', FobjConfig.bExtraIndentAfterElseInCase);
  FobjConfig.iDoNotIndentAfterPos := GetInt('DoNotIndentAfterPos', FobjConfig.iDoNotIndentAfterPos);
  FobjConfig.strAssignSpaces := GetStr('AssignSpaces', FobjConfig.strAssignSpaces);
  FobjConfig.strMathOperatorSpaces := GetStr('MathOperatorSpaces', FobjConfig.strMathOperatorSpaces);
  FobjConfig.strUnaryPreOperatorSpaces := GetStr('UnaryPreOperatorSpaces', FobjConfig.strUnaryPreOperatorSpaces);
  FobjConfig.strColonSpaces := GetStr('ColonSpaces', FobjConfig.strColonSpaces);
  FobjConfig.strColonInFormatSpaces := GetStr('ColonInFormatSpaces', FobjConfig.strColonInFormatSpaces);
  FobjConfig.strCommaSpaces := GetStr('CommaSpaces', FobjConfig.strCommaSpaces);
  FobjConfig.strSemicolonSpaces := GetStr('SemicolonSpaces', FobjConfig.strSemicolonSpaces);
  FobjConfig.bBracketSpaces := GetBool('BracketSpaces', FobjConfig.bBracketSpaces);
  FobjConfig.bSquareBracketSpaces := GetBool('SquareBracketSpaces', FobjConfig.bSquareBracketSpaces);
  FobjConfig.bTemplateBracketSpaces := GetBool('TemplateBracketSpaces', FobjConfig.bTemplateBracketSpaces);
  FobjConfig.strCommentStartInlineSpaces := GetStr('CommentStartInlineSpaces', FobjConfig.strCommentStartInlineSpaces);
  FobjConfig.strCommentBracesSpaces := GetStr('CommentBracesSpaces', FobjConfig.strCommentBracesSpaces);
  FobjConfig.strResolveSpaceConflictAs := GetStr('ResolveSpaceConflictAs', FobjConfig.strResolveSpaceConflictAs);
  FobjConfig.strSpaceAfterFunction := GetStr('SpaceAfterFunction', FobjConfig.strSpaceAfterFunction);
  FobjConfig.strNewLineAfterLabel := GetStr('NewLineAfterLabel', FobjConfig.strNewLineAfterLabel);
  FobjConfig.strNewLineForEachVarAndConstElement := GetStr('NewLineForEachVarAndConstElement', FobjConfig.strNewLineForEachVarAndConstElement);
  FobjConfig.strNewLineForEachUseElement := GetStr('NewLineForEachUseElement', FobjConfig.strNewLineForEachUseElement);
  FobjConfig.strNewLineAfterUses := GetStr('NewLineAfterUses', FobjConfig.strNewLineAfterUses);
  FobjConfig.strNewLineForEachLabelElement := GetStr('NewLineForEachLabelElement', FobjConfig.strNewLineForEachLabelElement);
  FobjConfig.strNewLineBeforeBeginInControlBlock := GetStr('NewLineBeforeBeginInControlBlock', FobjConfig.strNewLineBeforeBeginInControlBlock);
  FobjConfig.strNewLineBeforeSimpleInstructionInControlBlock := GetStr('NewLineBeforeSimpleInstructionInControlBlock', FobjConfig.strNewLineBeforeSimpleInstructionInControlBlock);
  FobjConfig.strNewLineBeforeSimpleInstructionInTryCatchBlock := GetStr('NewLineBeforeSimpleInstructionInTryCatchBlock', FobjConfig.strNewLineBeforeSimpleInstructionInTryCatchBlock);
  FobjConfig.strNewLineAfterBeginInMethodDefinition := GetStr('NewLineAfterBeginInMethodDefinition', FobjConfig.strNewLineAfterBeginInMethodDefinition);
  FobjConfig.strNewLineAfterBeginInControlBlock := GetStr('NewLineAfterBeginInControlBlock', FobjConfig.strNewLineAfterBeginInControlBlock);
  FobjConfig.strNewLineAfterOtherBegin := GetStr('NewLineAfterOtherBegin', FobjConfig.strNewLineAfterOtherBegin);
  FobjConfig.bNewLineAfterSemicolon := GetBool('NewLineAfterSemicolon', FobjConfig.bNewLineAfterSemicolon);
  FobjConfig.bNewLineBetweenElseAndIf := GetBool('NewLineBetweenElseAndIf', FobjConfig.bNewLineBetweenElseAndIf);
  FobjConfig.bRemoveNewLinesInEndElseBegin := GetBool('RemoveNewLinesInEndElseBegin', FobjConfig.bRemoveNewLinesInEndElseBegin);
  FobjConfig.bRemoveNewLinesInEndElseIf := GetBool('RemoveNewLinesInEndElseIf', FobjConfig.bRemoveNewLinesInEndElseIf);
  FobjConfig.bNewLineInPropertyDeclaration := GetBool('NewLineInPropertyDeclaration', FobjConfig.bNewLineInPropertyDeclaration);
  FobjConfig.bNewLineFunctionAnonym1 := GetBool('NewLineFunctionAnonym1', FobjConfig.bNewLineFunctionAnonym1);
  FobjConfig.bNewLineFunctionAnonym2 := GetBool('NewLineFunctionAnonym2', FobjConfig.bNewLineFunctionAnonym2);
  FobjConfig.bNewLineBeforeThen := GetBool('NewLineBeforeThen', FobjConfig.bNewLineBeforeThen);
  FobjConfig.strNewLineInClassInheritances := GetStr('NewLineInClassInheritances', FobjConfig.strNewLineInClassInheritances);
  FobjConfig.strNewLineParamTypesInFunction := GetStr('NewLineParamTypesInFunction', FobjConfig.strNewLineParamTypesInFunction);
  FobjConfig.strNewLineParamValuesInFunction := GetStr('NewLineParamValuesInFunction', FobjConfig.strNewLineParamValuesInFunction);
  FobjConfig.strNewLineFunctionType := GetStr('NewLineFunctionType', FobjConfig.strNewLineFunctionType);
  FobjConfig.iMaxNumOfEmptyLines := GetInt('MaxNumOfEmptyLines', FobjConfig.iMaxNumOfEmptyLines);
  FobjConfig.iNumOfEmptyLinesAsSeparatorInInterfaceSection := GetInt('NumOfEmptyLinesAsSeparatorInInterfaceSection', FobjConfig.iNumOfEmptyLinesAsSeparatorInInterfaceSection);
  FobjConfig.iNumOfEmptyLinesAsSeparatorInImplementationSection := GetInt('NumOfEmptyLinesAsSeparatorInImplementationSection', FobjConfig.iNumOfEmptyLinesAsSeparatorInImplementationSection);
  FobjConfig.iNumOfEmptyLinesBeforeVisibility := GetInt('NumOfEmptyLinesBeforeVisibility', FobjConfig.iNumOfEmptyLinesBeforeVisibility);
  FobjConfig.iNumOfEmptyLinesBeforeSubsection := GetInt('NumOfEmptyLinesBeforeSubsection', FobjConfig.iNumOfEmptyLinesBeforeSubsection);
  FobjConfig.iNumOfEmptyLinesBeforeTypeKeyword := GetInt('NumOfEmptyLinesBeforeTypeKeyword', FobjConfig.iNumOfEmptyLinesBeforeTypeKeyword);
  FobjConfig.iNumOfEmptyLinesAroundSectionKeyword := GetInt('NumOfEmptyLinesAroundSectionKeyword', FobjConfig.iNumOfEmptyLinesAroundSectionKeyword);
  FobjConfig.iNumOfEmptyLinesAroundCompilerDirectives := GetInt('NumOfEmptyLinesAroundCompilerDirectives', FobjConfig.iNumOfEmptyLinesAroundCompilerDirectives);
  FobjConfig.strLineBreak := GetStr('LineBreak', FobjConfig.strLineBreak);
  FobjConfig.iRightMargin := GetInt('RightMargin', FobjConfig.iRightMargin);
  FobjConfig.bTrimSource := GetBool('TrimSource', FobjConfig.bTrimSource);
  FobjConfig.strFormatArrayInitialization := GetStr('FormatArrayInitialization', FobjConfig.strFormatArrayInitialization);
  FobjConfig.bKeepUserLinebreaks := GetBool('KeepUserLinebreaks', FobjConfig.bKeepUserLinebreaks);
  FobjConfig.strKeywordsCapitalization := GetStr('KeywordsCapitalization', FobjConfig.strKeywordsCapitalization);
  FobjConfig.strCompilerDirectivesCapitalization := GetStr('CompilerDirectivesCapitalization', FobjConfig.strCompilerDirectivesCapitalization);
  FobjConfig.strNumbersCapitalization := GetStr('NumbersCapitalization', FobjConfig.strNumbersCapitalization);
  FobjConfig.strOtherWordsCapitalization := GetStr('OtherWordsCapitalization', FobjConfig.strOtherWordsCapitalization);
  FobjConfig.bAlignAssignments := GetBool('AlignAssignments', FobjConfig.bAlignAssignments);
  FobjConfig.bAlignTypeNames := GetBool('AlignTypeNames', FobjConfig.bAlignTypeNames);
  FobjConfig.bAlignConst := GetBool('AlignConst', FobjConfig.bAlignConst);
  FobjConfig.bAlignInitializations := GetBool('AlignInitializations', FobjConfig.bAlignInitializations);
  FobjConfig.bAlignTypeDefs := GetBool('AlignTypeDefs', FobjConfig.bAlignTypeDefs);
  FobjConfig.bAlignParameterTypes := GetBool('AlignParameterTypes', FobjConfig.bAlignParameterTypes);
  FobjConfig.bAlignEndOfLineComments := GetBool('AlignEndOfLineComments', FobjConfig.bAlignEndOfLineComments);
  FobjConfig.bAlignProperties := GetBool('AlignProperties', FobjConfig.bAlignProperties);
  FobjConfig.bAlignTypeColon := GetBool('AlignTypeColon', FobjConfig.bAlignTypeColon);
  FobjConfig.iAlignMaxColumn := GetInt('AlignMaxColumn', FobjConfig.iAlignMaxColumn);
  FobjConfig.iAlignMaxUnalignedLines := GetInt('AlignMaxUnalignedLines', FobjConfig.iAlignMaxUnalignedLines);
end;

end.
