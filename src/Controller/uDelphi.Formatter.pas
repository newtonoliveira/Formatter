unit uDelphi.Formatter;

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections,
  uFormatter.Config, uDelphi.Lexer;

type
  TBlockKind = (
    bkMethodBody,     // begin/end of a procedure/function
    bkControlBlock,   // begin/end after if/for/while/with
    bkTryBlock,       // try block
    bkExceptBlock,    // except block
    bkFinallyBlock,   // finally block
    bkRepeatBlock,    // repeat..until
    bkCaseBlock,      // case..of..end
    bkClassDef,       // class/record definition
    bkVarSection,     // var section
    bkConstSection,   // const section
    bkTypeSection,    // type section
    bkGeneric         // any other begin/end
  );

  TBlockInfo = record
    Kind: TBlockKind;
    iIndentBefore: Integer;
  end;

  TDelphiCodeFormatter = class
  private
    FobjConfig: TDelphiFormatterConfig;
    FobjTokens: TList<TDelphiToken>;
    FiCurrent: Integer;
    FobjOutput: TStringBuilder;
    FiIndentLevel: Integer;
    FobjBlockStack: TStack<TBlockInfo>;
    FobjIdentMap: TDictionary<string, string>; // lowercase -> first casing
    FbAtLineStart: Boolean;
    FbLastWasNewline: Boolean;
    FiConsecutiveNewlines: Integer;
    FstrPrevMeaningValue: string;   // lowercase prev meaningful token value
    FprevMeaningKind: TDelphiTokenKind;
    FbAfterProcFunc: Boolean;      // true after procedure/function keyword seen, waiting for begin
    FbInClassDef: Boolean;         // true if inside class/record definition
    FbInVarSection: Boolean;
    FbInConstSection: Boolean;
    FbInTypeSection: Boolean;
    FbAfterOf: Boolean;            // after 'of' in case statement
    FbNextIsUnary: Boolean;        // next - or + is unary
    FbInUsesClause: Boolean;       // inside uses clause
    FbUsesIndented: Boolean;       // indent was increased for uses units

    function CurrentToken: TDelphiToken;
    function PeekToken(iOffset: Integer = 1): TDelphiToken;
    procedure Advance;
    function AtEnd: Boolean;

    function IndentStr: string;
    procedure EmitNewline;
    procedure EmitIndent;
    procedure EmitSpace;
    procedure EmitText(const strText: string);
    procedure EmitToken(const objTok: TDelphiToken);

    function ApplyCapitalization(const objTok: TDelphiToken): string;
    function NeedSpaceBefore(const objTok: TDelphiToken): Boolean;
    function NeedNewlineBefore(const objTok: TDelphiToken): Boolean;
    function IsControlKeyword(const strVal: string): Boolean;
    function IsMathOperator(const tkKind: TDelphiTokenKind): Boolean;
    function IsBinaryContext: Boolean;

    procedure ProcessToken(const objTok: TDelphiToken);
    procedure HandleKeyword(const objTok: TDelphiToken);
    procedure HandleBegin(const objTok: TDelphiToken);
    procedure HandleEnd(const objTok: TDelphiToken);
    procedure HandleTry(const objTok: TDelphiToken);
    procedure HandleExceptFinally(const objTok: TDelphiToken);
    procedure HandleRepeat(const objTok: TDelphiToken);
    procedure HandleUntil(const objTok: TDelphiToken);
    procedure HandleCase(const objTok: TDelphiToken);
    procedure HandleOf;
    procedure HandleVarConstType(const objTok: TDelphiToken);
    procedure HandleProcFunc(const objTok: TDelphiToken);
    procedure PushBlock(const bkKind: TBlockKind);
    procedure PopBlock;
    function TopBlockKind: TBlockKind;
    function HasBlock: Boolean;
  public
    constructor Create(const objConfig: TDelphiFormatterConfig);
    destructor Destroy; override;
    function Format(const strSource: string): string;
  end;

implementation

{ TDelphiCodeFormatter }

constructor TDelphiCodeFormatter.Create(const objConfig: TDelphiFormatterConfig);
begin
  FobjConfig := objConfig;
  FobjBlockStack := TStack<TBlockInfo>.Create;
  FobjIdentMap := TDictionary<string, string>.Create;
end;

destructor TDelphiCodeFormatter.Destroy;
begin
  FobjBlockStack.Free;
  FobjIdentMap.Free;
  inherited;
end;

function TDelphiCodeFormatter.CurrentToken: TDelphiToken;
begin
  if FiCurrent < FobjTokens.Count then
    Result := FobjTokens[FiCurrent]
  else
  begin
    Result.Kind := dtkEOF;
    Result.Value := '';
    Result.Line := 0;
    Result.Col := 0;
  end;
end;

function TDelphiCodeFormatter.PeekToken(iOffset: Integer): TDelphiToken;
var
  iIdx: Integer;
begin
  iIdx := FiCurrent + iOffset;
  if iIdx < FobjTokens.Count then
    Result := FobjTokens[iIdx]
  else
  begin
    Result.Kind := dtkEOF;
    Result.Value := '';
    Result.Line := 0;
    Result.Col := 0;
  end;
end;

procedure TDelphiCodeFormatter.Advance;
begin
  Inc(FiCurrent);
end;

function TDelphiCodeFormatter.AtEnd: Boolean;
begin
  Result := FiCurrent >= FobjTokens.Count;
end;

function TDelphiCodeFormatter.IndentStr: string;
var
  iLevel: Integer;
begin
  iLevel := FiIndentLevel;
  if iLevel < 0 then iLevel := 0;
  if FobjConfig.bUseTabs then
    Result := StringOfChar(#9, iLevel)
  else
    Result := StringOfChar(' ', iLevel * FobjConfig.iIndentSize);
end;

procedure TDelphiCodeFormatter.EmitNewline;
begin
  FobjOutput.Append(sLineBreak);
  FbAtLineStart := True;
  FbLastWasNewline := True;
  Inc(FiConsecutiveNewlines);
end;

procedure TDelphiCodeFormatter.EmitIndent;
begin
  if FbAtLineStart and (FiIndentLevel > 0) then
  begin
    FobjOutput.Append(IndentStr);
    FbAtLineStart := False;
  end;
end;

procedure TDelphiCodeFormatter.EmitSpace;
begin
  if not FbAtLineStart then
    FobjOutput.Append(' ');
end;

procedure TDelphiCodeFormatter.EmitText(const strText: string);
begin
  if FbAtLineStart then
  begin
    FobjOutput.Append(IndentStr);
    FbAtLineStart := False;
  end;
  FobjOutput.Append(strText);
  FbLastWasNewline := False;
  FiConsecutiveNewlines := 0;
end;

function TDelphiCodeFormatter.ApplyCapitalization(const objTok: TDelphiToken): string;
var
  strLow: string;
  strFirst: string;
begin
  Result := objTok.Value;
  case objTok.Kind of
    dtkCompilerDir:
      begin
        // {$IFDEF ... } → uppercase the directive name if configured
        if SameText(FobjConfig.strCompilerDirectivesCapitalization, 'UPPERCASE') then
          Result := UpperCase(objTok.Value);
      end;
    dtkHexNumber:
      begin
        if SameText(FobjConfig.strNumbersCapitalization, 'UPPERCASE') then
          Result := UpperCase(objTok.Value);
      end;
    dtkIdentifier:
      begin
        if SameText(FobjConfig.strOtherWordsCapitalization, 'AsFirstOccurence') then
        begin
          strLow := LowerCase(objTok.Value);
          if FobjIdentMap.TryGetValue(strLow, strFirst) then
            Result := strFirst
          else
          begin
            FobjIdentMap.Add(strLow, objTok.Value);
            Result := objTok.Value;
          end;
        end
        else if SameText(FobjConfig.strOtherWordsCapitalization, 'UPPERCASE') then
          Result := UpperCase(objTok.Value)
        else if SameText(FobjConfig.strOtherWordsCapitalization, 'lowercase') then
          Result := LowerCase(objTok.Value);
      end;
  end;
end;

function TDelphiCodeFormatter.IsControlKeyword(const strVal: string): Boolean;
begin
  Result := SameText(strVal, 'if') or SameText(strVal, 'for') or
            SameText(strVal, 'while') or SameText(strVal, 'with') or
            SameText(strVal, 'else') or SameText(strVal, 'do');
end;

function TDelphiCodeFormatter.IsMathOperator(const tkKind: TDelphiTokenKind): Boolean;
begin
  Result := tkKind in [dtkPlus, dtkMinus, dtkStar, dtkSlash,
                        dtkEqual, dtkNotEqual, dtkLess, dtkGreater,
                        dtkLessOrEqual, dtkGreaterOrEqual];
end;

function TDelphiCodeFormatter.IsBinaryContext: Boolean;
// Determines if - or + should be treated as binary (need spaces) vs unary
begin
  Result := FprevMeaningKind in [dtkIdentifier, dtkKeyword, dtkInteger,
                                  dtkFloat, dtkHexNumber, dtkString,
                                  dtkCharLiteral, dtkCloseParen,
                                  dtkCloseBracket, dtkCaret];
end;

function TDelphiCodeFormatter.NeedSpaceBefore(const objTok: TDelphiToken): Boolean;
var
  strLowPrev: string;
begin
  Result := False;
  strLowPrev := FstrPrevMeaningValue;

  case objTok.Kind of
    dtkAssign:
      Result := SameText(FobjConfig.strAssignSpaces, 'BeforeAndAfter') or
                SameText(FobjConfig.strAssignSpaces, 'BeforeOnly');

    dtkPlus, dtkMinus:
      begin
        if IsBinaryContext then
          Result := SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
                    SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly')
        else
          Result := not SameText(FobjConfig.strUnaryPreOperatorSpaces, 'None') and
                    (SameText(FobjConfig.strUnaryPreOperatorSpaces, 'BeforeAndAfter') or
                     SameText(FobjConfig.strUnaryPreOperatorSpaces, 'BeforeOnly'));
      end;

    dtkStar, dtkSlash:
      Result := SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
                SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly');

    dtkEqual, dtkNotEqual, dtkLess, dtkGreater, dtkLessOrEqual, dtkGreaterOrEqual:
      Result := SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
                SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly');

    dtkColon:
      Result := SameText(FobjConfig.strColonSpaces, 'BeforeAndAfter') or
                SameText(FobjConfig.strColonSpaces, 'BeforeOnly');

    dtkComma:
      Result := SameText(FobjConfig.strCommaSpaces, 'BeforeAndAfter') or
                SameText(FobjConfig.strCommaSpaces, 'BeforeOnly');

    dtkSemicolon:
      Result := SameText(FobjConfig.strSemicolonSpaces, 'BeforeAndAfter') or
                SameText(FobjConfig.strSemicolonSpaces, 'BeforeOnly');

    dtkOpenParen:
      begin
        // Space after function name? No if SpaceAfterFunction=No
        if FprevMeaningKind in [dtkIdentifier, dtkKeyword] then
          Result := SameText(FobjConfig.strSpaceAfterFunction, 'Yes')
        else if FobjConfig.bBracketSpaces then
          Result := False
        else
          Result := False;
      end;

    dtkCloseParen:
      Result := FobjConfig.bBracketSpaces;

    dtkOpenBracket:
      Result := False; // no space before [

    dtkCloseBracket:
      Result := FobjConfig.bSquareBracketSpaces;

    dtkKeyword:
      begin
        // Keywords that are binary operators need spaces
        if SameText(objTok.Value, 'and') or SameText(objTok.Value, 'or') or
           SameText(objTok.Value, 'xor') or SameText(objTok.Value, 'mod') or
           SameText(objTok.Value, 'div') or SameText(objTok.Value, 'shl') or
           SameText(objTok.Value, 'shr') or SameText(objTok.Value, 'in') or
           SameText(objTok.Value, 'is') or SameText(objTok.Value, 'as') then
          Result := True
        else if SameText(objTok.Value, 'not') then
          Result := FprevMeaningKind in [dtkIdentifier, dtkKeyword,
                                          dtkCloseParen, dtkCloseBracket]
        else if SameText(objTok.Value, 'else') then
          Result := False // else gets its own line usually
        else
          Result := FprevMeaningKind in [dtkIdentifier, dtkKeyword,
                                          dtkInteger, dtkFloat, dtkHexNumber,
                                          dtkString, dtkCharLiteral,
                                          dtkCloseParen, dtkCloseBracket,
                                          dtkSemicolon];
      end;

    dtkIdentifier, dtkInteger, dtkFloat, dtkHexNumber, dtkString, dtkCharLiteral:
      begin
        // Need space after keywords and most tokens
        if FprevMeaningKind in [dtkKeyword, dtkIdentifier, dtkInteger, dtkFloat,
                                 dtkHexNumber, dtkString, dtkCharLiteral,
                                 dtkCloseParen, dtkCloseBracket, dtkCaret] then
          Result := True
        else if FprevMeaningKind = dtkAssign then
          Result := SameText(FobjConfig.strAssignSpaces, 'BeforeAndAfter') or
                    SameText(FobjConfig.strAssignSpaces, 'AfterOnly')
        else if FprevMeaningKind in [dtkComma] then
          Result := SameText(FobjConfig.strCommaSpaces, 'BeforeAndAfter') or
                    SameText(FobjConfig.strCommaSpaces, 'AfterOnly')
        else if FprevMeaningKind in [dtkColon] then
          Result := SameText(FobjConfig.strColonSpaces, 'BeforeAndAfter') or
                    SameText(FobjConfig.strColonSpaces, 'AfterOnly')
        else if FprevMeaningKind in [dtkSemicolon] then
          Result := SameText(FobjConfig.strSemicolonSpaces, 'BeforeAndAfter') or
                    SameText(FobjConfig.strSemicolonSpaces, 'AfterOnly')
        else if IsMathOperator(FprevMeaningKind) then
          Result := SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
                    SameText(FobjConfig.strMathOperatorSpaces, 'AfterOnly')
        else if FprevMeaningKind = dtkOpenParen then
          Result := FobjConfig.bBracketSpaces
        else if FprevMeaningKind = dtkOpenBracket then
          Result := FobjConfig.bSquareBracketSpaces
        else
          Result := False;
      end;

    dtkLineComment, dtkBlockComment, dtkCompilerDir:
      begin
        // Inline comment: space before
        if not FbAtLineStart then
          Result := SameText(FobjConfig.strCommentStartInlineSpaces, 'BeforeAndAfter') or
                    SameText(FobjConfig.strCommentStartInlineSpaces, 'BeforeOnly')
        else
          Result := False;
      end;
  end;
end;

function TDelphiCodeFormatter.NeedNewlineBefore(const objTok: TDelphiToken): Boolean;
begin
  Result := False;
  if FbAtLineStart then Exit;

  case objTok.Kind of
    dtkKeyword:
      begin
        // 'begin' in control blocks → new line before
        if SameText(objTok.Value, 'begin') then
        begin
          if IsControlKeyword(FstrPrevMeaningValue) or
             SameText(FstrPrevMeaningValue, 'then') or
             SameText(FstrPrevMeaningValue, 'do') or
             SameText(FstrPrevMeaningValue, 'else') then
            Result := SameText(FobjConfig.strNewLineBeforeBeginInControlBlock, 'Yes')
          else
            Result := False;
        end
        // 'end' almost always on new line
        else if SameText(objTok.Value, 'end') then
          Result := True
        // 'else' usually on same line unless config says new line
        else if SameText(objTok.Value, 'else') then
          Result := True
        // 'except', 'finally' on new line
        else if SameText(objTok.Value, 'except') or SameText(objTok.Value, 'finally') then
          Result := True
        // 'until' on new line
        else if SameText(objTok.Value, 'until') then
          Result := True
        // 'then' stays on same line unless NewLineBeforeThen=True
        else if SameText(objTok.Value, 'then') then
          Result := FobjConfig.bNewLineBeforeThen;
      end;
  end;
end;

procedure TDelphiCodeFormatter.PushBlock(const bkKind: TBlockKind);
var
  objInfo: TBlockInfo;
begin
  objInfo.Kind := bkKind;
  objInfo.iIndentBefore := FiIndentLevel;
  FobjBlockStack.Push(objInfo);
end;

procedure TDelphiCodeFormatter.PopBlock;
var
  objInfo: TBlockInfo;
begin
  if FobjBlockStack.Count > 0 then
  begin
    objInfo := FobjBlockStack.Pop;
    FiIndentLevel := objInfo.iIndentBefore;
  end;
end;

function TDelphiCodeFormatter.TopBlockKind: TBlockKind;
begin
  if FobjBlockStack.Count > 0 then
    Result := FobjBlockStack.Peek.Kind
  else
    Result := bkGeneric;
end;

function TDelphiCodeFormatter.HasBlock: Boolean;
begin
  Result := FobjBlockStack.Count > 0;
end;

procedure TDelphiCodeFormatter.HandleBegin(const objTok: TDelphiToken);
begin
  if NeedNewlineBefore(objTok) then
  begin
    EmitNewline;
    FiConsecutiveNewlines := 0;
  end
  else if NeedSpaceBefore(objTok) and not FbAtLineStart then
    EmitSpace;

  EmitText(ApplyCapitalization(objTok));

  // Determine block kind and indent rule
  if FbAfterProcFunc then
  begin
    PushBlock(bkMethodBody);
    FbAfterProcFunc := False;
    // Method body indent is controlled by IndentFunctionImplementationBody
    if FobjConfig.bIndentFunctionImplementationBody then
      Inc(FiIndentLevel);
  end
  else
  begin
    PushBlock(bkControlBlock);
    // Control block indent is controlled by IndentBlockContents
    if FobjConfig.bIndentBlockContents then
      Inc(FiIndentLevel);
  end;

  // New line after begin
  if SameText(FobjConfig.strNewLineAfterBeginInControlBlock, 'Yes') or
     SameText(FobjConfig.strNewLineAfterBeginInMethodDefinition, 'Yes') then
  begin
    EmitNewline;
    FiConsecutiveNewlines := 0;
  end;
end;

procedure TDelphiCodeFormatter.HandleEnd(const objTok: TDelphiToken);
var
  bkKind: TBlockKind;
begin
  // Decrease indent before writing end
  bkKind := bkGeneric;
  if HasBlock then
    bkKind := TopBlockKind;
  PopBlock;

  // end always on new line
  if not FbAtLineStart then
    EmitNewline;

  EmitText(ApplyCapitalization(objTok));

  // Reset context flags
  if bkKind in [bkClassDef] then
    FbInClassDef := False;
  if bkKind in [bkVarSection] then
    FbInVarSection := False;
  if bkKind in [bkConstSection] then
    FbInConstSection := False;
  if bkKind in [bkTypeSection] then
    FbInTypeSection := False;
end;

procedure TDelphiCodeFormatter.HandleTry(const objTok: TDelphiToken);
begin
  if not FbAtLineStart then
    EmitNewline;
  EmitText(ApplyCapitalization(objTok));
  PushBlock(bkTryBlock);
  if FobjConfig.bIndentBlockContents then
    Inc(FiIndentLevel);
  EmitNewline;
end;

procedure TDelphiCodeFormatter.HandleExceptFinally(const objTok: TDelphiToken);
begin
  // Pop the try/except/finally block
  PopBlock;

  // Put except/finally at decreased indent
  if not FbAtLineStart then
    EmitNewline;
  EmitText(ApplyCapitalization(objTok));

  if SameText(objTok.Value, 'except') then
    PushBlock(bkExceptBlock)
  else
    PushBlock(bkFinallyBlock);

  if FobjConfig.bIndentBlockContents then
    Inc(FiIndentLevel);
  EmitNewline;
end;

procedure TDelphiCodeFormatter.HandleRepeat(const objTok: TDelphiToken);
begin
  if not FbAtLineStart then
    EmitNewline;
  EmitText(ApplyCapitalization(objTok));
  PushBlock(bkRepeatBlock);
  if FobjConfig.bIndentBlockContents then
    Inc(FiIndentLevel);
  EmitNewline;
end;

procedure TDelphiCodeFormatter.HandleUntil(const objTok: TDelphiToken);
begin
  PopBlock;
  if not FbAtLineStart then
    EmitNewline;
  EmitText(ApplyCapitalization(objTok));
end;

procedure TDelphiCodeFormatter.HandleCase(const objTok: TDelphiToken);
begin
  if not FbAtLineStart then
    EmitNewline;
  EmitText(ApplyCapitalization(objTok));
  PushBlock(bkCaseBlock);
  FbAfterOf := False;
end;

procedure TDelphiCodeFormatter.HandleOf;
begin
  EmitText('of');
  FbAfterOf := True;
  if FobjConfig.bIndentCaseLabels and FobjConfig.bIndentBlockContents then
    Inc(FiIndentLevel);
  EmitNewline;
end;

procedure TDelphiCodeFormatter.HandleVarConstType(const objTok: TDelphiToken);
var
  strLow: string;
begin
  strLow := LowerCase(objTok.Value);

  // End any previous section context
  if FbInVarSection and SameText(strLow, 'var') then
    Exit; // re-entering var: just handle normally

  FbInVarSection := SameText(strLow, 'var');
  FbInConstSection := SameText(strLow, 'const');
  FbInTypeSection := SameText(strLow, 'type');

  if not FbAtLineStart then
    EmitNewline;
  EmitText(ApplyCapitalization(objTok));
  EmitNewline;
end;

procedure TDelphiCodeFormatter.HandleProcFunc(const objTok: TDelphiToken);
begin
  FbAfterProcFunc := True;
  FbInVarSection := False;
  FbInConstSection := False;
  FbInTypeSection := False;
end;

procedure TDelphiCodeFormatter.HandleKeyword(const objTok: TDelphiToken);
var
  strLow: string;
begin
  strLow := LowerCase(objTok.Value);

  if strLow = 'begin' then
    HandleBegin(objTok)
  else if strLow = 'end' then
    HandleEnd(objTok)
  else if strLow = 'try' then
    HandleTry(objTok)
  else if (strLow = 'except') or (strLow = 'finally') then
    HandleExceptFinally(objTok)
  else if strLow = 'repeat' then
    HandleRepeat(objTok)
  else if strLow = 'until' then
    HandleUntil(objTok)
  else if strLow = 'case' then
    HandleCase(objTok)
  else if strLow = 'of' then
  begin
    if HasBlock and (TopBlockKind = bkCaseBlock) then
      HandleOf
    else
    begin
      // 'of' in 'array of' or 'set of' etc.
      if NeedSpaceBefore(objTok) and not FbAtLineStart then
        EmitSpace;
      EmitText(ApplyCapitalization(objTok));
    end;
  end
  else if (strLow = 'var') or (strLow = 'const') or (strLow = 'type') then
    HandleVarConstType(objTok)
  else if (strLow = 'procedure') or (strLow = 'function') or
          (strLow = 'constructor') or (strLow = 'destructor') then
  begin
    HandleProcFunc(objTok);
    // Keywords that start new line
    if not FbAtLineStart then
      EmitNewline;
    EmitText(ApplyCapitalization(objTok));
  end
  else if strLow = 'uses' then
  begin
    FbInUsesClause := True;
    FbUsesIndented := False;
    if not FbAtLineStart then
      EmitNewline;
    EmitText(ApplyCapitalization(objTok));
    // NewLineAfterUses=Yes → units start on next line, indented
    if SameText(FobjConfig.strNewLineAfterUses, 'Yes') then
    begin
      EmitNewline;
      FiConsecutiveNewlines := 0;
      Inc(FiIndentLevel);
      FbUsesIndented := True;
    end;
  end
  else if (strLow = 'interface') or (strLow = 'implementation') or
          (strLow = 'initialization') or (strLow = 'finalization') then
  begin
    // Section keywords on own line with surrounding blank lines
    if not FbAtLineStart then
      EmitNewline;
    EmitText(ApplyCapitalization(objTok));
    EmitNewline;
    FbInVarSection := False;
    FbInConstSection := False;
    FbInTypeSection := False;
  end
  else if strLow = 'else' then
  begin
    // else always on new line
    if not FbAtLineStart then
      EmitNewline;
    EmitText(ApplyCapitalization(objTok));
    // Check if next meaningful token is 'if' (else if)
  end
  else if strLow = 'then' then
  begin
    if FobjConfig.bNewLineBeforeThen and not FbAtLineStart then
      EmitNewline;
    if not FbAtLineStart then
      EmitSpace;
    EmitText(ApplyCapitalization(objTok));
  end
  else if strLow = 'do' then
  begin
    if not FbAtLineStart then
      EmitSpace;
    EmitText(ApplyCapitalization(objTok));
  end
  else if strLow = 'class' then
  begin
    if not FbAtLineStart then
      EmitSpace;
    EmitText(ApplyCapitalization(objTok));
    FbInClassDef := True;
    PushBlock(bkClassDef);
    if FobjConfig.bIndentClassDefinitionBody then
      Inc(FiIndentLevel);
  end
  else if strLow = 'record' then
  begin
    if not FbAtLineStart then
      EmitSpace;
    EmitText(ApplyCapitalization(objTok));
    FbInClassDef := True;
    PushBlock(bkClassDef);
    if FobjConfig.bIndentClassDefinitionBody then
      Inc(FiIndentLevel);
  end
  else if (strLow = 'private') or (strLow = 'protected') or
          (strLow = 'public') or (strLow = 'published') or
          (strLow = 'strict') then
  begin
    // Visibility keywords at one indent level less than class body
    if not FbAtLineStart then
      EmitNewline;
    EmitText(ApplyCapitalization(objTok));
    EmitNewline;
  end
  else if strLow = 'unit' then
  begin
    if not FbAtLineStart then
      EmitNewline;
    EmitText(ApplyCapitalization(objTok));
  end
  else
  begin
    // Generic keyword
    if NeedNewlineBefore(objTok) and not FbAtLineStart then
      EmitNewline;
    if NeedSpaceBefore(objTok) and not FbAtLineStart then
      EmitSpace;
    EmitText(ApplyCapitalization(objTok));
  end;
end;

procedure TDelphiCodeFormatter.ProcessToken(const objTok: TDelphiToken);
var
  strText: string;
begin
  case objTok.Kind of
    dtkWhitespace:
      // Skip — we manage whitespace ourselves
      ;

    dtkNewline:
      begin
        // Track consecutive newlines but don't emit more than MaxNumOfEmptyLines + 1
        if FiConsecutiveNewlines <= FobjConfig.iMaxNumOfEmptyLines then
        begin
          if not FbAtLineStart then
          begin
            EmitNewline;
            FiConsecutiveNewlines := 0;
          end
          else
          begin
            Inc(FiConsecutiveNewlines);
            if FiConsecutiveNewlines <= FobjConfig.iMaxNumOfEmptyLines then
              EmitNewline;
          end;
        end
        else
          Inc(FiConsecutiveNewlines); // count but don't emit
      end;

    dtkKeyword:
      begin
        FiConsecutiveNewlines := 0;
        HandleKeyword(objTok);
        FstrPrevMeaningValue := LowerCase(objTok.Value);
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := SameText(objTok.Value, 'not') or
                          IsControlKeyword(LowerCase(objTok.Value)) or
                          SameText(objTok.Value, 'then') or
                          SameText(objTok.Value, 'do') or
                          SameText(objTok.Value, 'else') or
                          SameText(objTok.Value, 'return') or
                          SameText(objTok.Value, ':=') or
                          SameText(objTok.Value, 'and') or
                          SameText(objTok.Value, 'or') or
                          SameText(objTok.Value, 'xor') or
                          SameText(objTok.Value, 'div') or
                          SameText(objTok.Value, 'mod');
      end;

    dtkIdentifier:
      begin
        FiConsecutiveNewlines := 0;
        strText := ApplyCapitalization(objTok);

        // var/const section: each declaration gets new line
        if (FbInVarSection or FbInConstSection) and
           SameText(FstrPrevMeaningValue, ';') then
        begin
          // already on new line after ;
        end;

        if NeedSpaceBefore(objTok) and not FbAtLineStart then
          EmitSpace;
        EmitText(strText);
        FstrPrevMeaningValue := LowerCase(objTok.Value);
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := False;
        // NOTE: FbInUsesClause must NOT be reset here — it is reset only at ';'
      end;

    dtkInteger, dtkFloat, dtkHexNumber, dtkString, dtkCharLiteral:
      begin
        FiConsecutiveNewlines := 0;
        strText := ApplyCapitalization(objTok);
        if NeedSpaceBefore(objTok) and not FbAtLineStart then
          EmitSpace;
        EmitText(strText);
        FstrPrevMeaningValue := LowerCase(objTok.Value);
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := False;
      end;

    dtkAssign:
      begin
        FiConsecutiveNewlines := 0;
        if NeedSpaceBefore(objTok) and not FbAtLineStart then
          EmitSpace;
        EmitText(':=');
        // Space after :=
        if SameText(FobjConfig.strAssignSpaces, 'BeforeAndAfter') or
           SameText(FobjConfig.strAssignSpaces, 'AfterOnly') then
          EmitSpace;
        FstrPrevMeaningValue := ':=';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := True;
      end;

    dtkColon:
      begin
        FiConsecutiveNewlines := 0;
        if NeedSpaceBefore(objTok) and not FbAtLineStart then
          EmitSpace;
        EmitText(':');
        // Space after : if ColonSpaces says so
        if SameText(FobjConfig.strColonSpaces, 'BeforeAndAfter') or
           SameText(FobjConfig.strColonSpaces, 'AfterOnly') then
          EmitSpace;
        FstrPrevMeaningValue := ':';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := False;
      end;

    dtkSemicolon:
      begin
        FiConsecutiveNewlines := 0;
        // No space before ;
        EmitText(';');
        FstrPrevMeaningValue := ';';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := False;

        // Restore indent increased for uses clause
        if FbInUsesClause and FbUsesIndented then
        begin
          Dec(FiIndentLevel);
          FbUsesIndented := False;
        end;
        FbInUsesClause := False;

        // New line after ;
        if FobjConfig.bNewLineAfterSemicolon then
        begin
          EmitNewline;
          FiConsecutiveNewlines := 0;
        end;
      end;

    dtkComma:
      begin
        FiConsecutiveNewlines := 0;
        // No space before ,
        EmitText(',');
        // In uses clause: newline after comma when NewLineAfterUses=Yes OR NewLineForEachUseElement=Yes
        if FbInUsesClause and
           (SameText(FobjConfig.strNewLineAfterUses, 'Yes') or
            SameText(FobjConfig.strNewLineForEachUseElement, 'Yes')) then
        begin
          EmitNewline;
          FiConsecutiveNewlines := 0;
        end
        else if SameText(FobjConfig.strCommaSpaces, 'BeforeAndAfter') or
                SameText(FobjConfig.strCommaSpaces, 'AfterOnly') then
          EmitSpace;
        FstrPrevMeaningValue := ',';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := False;
      end;

    dtkDot:
      begin
        FiConsecutiveNewlines := 0;
        EmitText('.');
        FstrPrevMeaningValue := '.';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := False;
      end;

    dtkDotDot:
      begin
        FiConsecutiveNewlines := 0;
        EmitText('..');
        FstrPrevMeaningValue := '..';
        FprevMeaningKind := objTok.Kind;
      end;

    dtkOpenParen:
      begin
        FiConsecutiveNewlines := 0;
        if NeedSpaceBefore(objTok) and not FbAtLineStart then
          EmitSpace;
        EmitText('(');
        if FobjConfig.bBracketSpaces then
          EmitSpace;
        FstrPrevMeaningValue := '(';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := True;
      end;

    dtkCloseParen:
      begin
        FiConsecutiveNewlines := 0;
        if FobjConfig.bBracketSpaces and not FbAtLineStart then
          EmitSpace;
        EmitText(')');
        FstrPrevMeaningValue := ')';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := False;
      end;

    dtkOpenBracket:
      begin
        FiConsecutiveNewlines := 0;
        EmitText('[');
        if FobjConfig.bSquareBracketSpaces then
          EmitSpace;
        FstrPrevMeaningValue := '[';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := True;
      end;

    dtkCloseBracket:
      begin
        FiConsecutiveNewlines := 0;
        if FobjConfig.bSquareBracketSpaces and not FbAtLineStart then
          EmitSpace;
        EmitText(']');
        FstrPrevMeaningValue := ']';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := False;
      end;

    dtkAt:
      begin
        FiConsecutiveNewlines := 0;
        EmitText('@');
        FstrPrevMeaningValue := '@';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := False;
      end;

    dtkCaret:
      begin
        FiConsecutiveNewlines := 0;
        EmitText('^');
        FstrPrevMeaningValue := '^';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := False;
      end;

    dtkPlus:
      begin
        FiConsecutiveNewlines := 0;
        if IsBinaryContext then
        begin
          if (SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
              SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly')) and not FbAtLineStart then
            EmitSpace;
          EmitText('+');
          if SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
             SameText(FobjConfig.strMathOperatorSpaces, 'AfterOnly') then
            EmitSpace;
        end
        else
        begin
          EmitText('+');
        end;
        FstrPrevMeaningValue := '+';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := True;
      end;

    dtkMinus:
      begin
        FiConsecutiveNewlines := 0;
        if IsBinaryContext then
        begin
          if (SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
              SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly')) and not FbAtLineStart then
            EmitSpace;
          EmitText('-');
          if SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
             SameText(FobjConfig.strMathOperatorSpaces, 'AfterOnly') then
            EmitSpace;
        end
        else
        begin
          EmitText('-');
        end;
        FstrPrevMeaningValue := '-';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := True;
      end;

    dtkStar:
      begin
        FiConsecutiveNewlines := 0;
        if (SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
            SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly')) and not FbAtLineStart then
          EmitSpace;
        EmitText('*');
        if SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
           SameText(FobjConfig.strMathOperatorSpaces, 'AfterOnly') then
          EmitSpace;
        FstrPrevMeaningValue := '*';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := True;
      end;

    dtkSlash:
      begin
        FiConsecutiveNewlines := 0;
        if (SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
            SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly')) and not FbAtLineStart then
          EmitSpace;
        EmitText('/');
        if SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
           SameText(FobjConfig.strMathOperatorSpaces, 'AfterOnly') then
          EmitSpace;
        FstrPrevMeaningValue := '/';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := True;
      end;

    dtkEqual:
      begin
        FiConsecutiveNewlines := 0;
        if (SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
            SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly')) and not FbAtLineStart then
          EmitSpace;
        EmitText('=');
        if SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
           SameText(FobjConfig.strMathOperatorSpaces, 'AfterOnly') then
          EmitSpace;
        FstrPrevMeaningValue := '=';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := True;
      end;

    dtkNotEqual, dtkLess, dtkGreater, dtkLessOrEqual, dtkGreaterOrEqual:
      begin
        FiConsecutiveNewlines := 0;
        if (SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
            SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly')) and not FbAtLineStart then
          EmitSpace;
        EmitText(objTok.Value);
        if SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
           SameText(FobjConfig.strMathOperatorSpaces, 'AfterOnly') then
          EmitSpace;
        FstrPrevMeaningValue := objTok.Value;
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := True;
      end;

    dtkLineComment:
      begin
        // Preserve inline or standalone line comments
        if not FbAtLineStart then
        begin
          if SameText(FobjConfig.strCommentStartInlineSpaces, 'BeforeAndAfter') or
             SameText(FobjConfig.strCommentStartInlineSpaces, 'BeforeOnly') then
            EmitSpace;
        end;
        EmitText(objTok.Value);
        // Line comment always ends the line
        EmitNewline;
        FiConsecutiveNewlines := 0;
        FstrPrevMeaningValue := '';
        FprevMeaningKind := dtkLineComment;
      end;

    dtkBlockComment:
      begin
        FiConsecutiveNewlines := 0;
        if not FbAtLineStart then
        begin
          if SameText(FobjConfig.strCommentStartInlineSpaces, 'BeforeAndAfter') or
             SameText(FobjConfig.strCommentStartInlineSpaces, 'BeforeOnly') then
            EmitSpace;
        end;
        EmitText(objTok.Value);
        FstrPrevMeaningValue := '';
        FprevMeaningKind := dtkBlockComment;
      end;

    dtkCompilerDir:
      begin
        FiConsecutiveNewlines := 0;
        if not FbAtLineStart then
          EmitNewline;
        EmitText(ApplyCapitalization(objTok));
        EmitNewline;
        FiConsecutiveNewlines := 0;
        FstrPrevMeaningValue := '';
        FprevMeaningKind := dtkCompilerDir;
      end;
  end;
end;

procedure TDelphiCodeFormatter.EmitToken(const objTok: TDelphiToken);
begin
  ProcessToken(objTok);
end;

function TDelphiCodeFormatter.Format(const strSource: string): string;
var
  objLexer: TDelphiLexer;
  iIdx: Integer;
  objTok: TDelphiToken;
  lstrLines: TStringList;
  iLine: Integer;
  strLine: string;
  strResult: string;
begin
  // Reset state
  FiIndentLevel := 0;
  FiCurrent := 0;
  FiConsecutiveNewlines := 0;
  FbAtLineStart := True;
  FbLastWasNewline := False;
  FstrPrevMeaningValue := '';
  FprevMeaningKind := dtkEOF;
  FbAfterProcFunc := False;
  FbInClassDef := False;
  FbInVarSection := False;
  FbInConstSection := False;
  FbInTypeSection := False;
  FbAfterOf := False;
  FbNextIsUnary := True;
  FbInUsesClause := False;
  FbUsesIndented := False;

  while FobjBlockStack.Count > 0 do
    FobjBlockStack.Pop;
  FobjIdentMap.Clear;

  FobjOutput := TStringBuilder.Create;
  objLexer := TDelphiLexer.Create;
  try
    FobjTokens := objLexer.Tokenize(strSource);
    try
      for iIdx := 0 to FobjTokens.Count - 1 do
      begin
        objTok := FobjTokens[iIdx];
        if objTok.Kind = dtkEOF then Break;
        EmitToken(objTok);
      end;

      strResult := FobjOutput.ToString;

      // TrimSource: remove trailing spaces from each line
      if FobjConfig.bTrimSource then
      begin
        lstrLines := TStringList.Create;
        try
          lstrLines.Text := strResult;
          for iLine := 0 to lstrLines.Count - 1 do
          begin
            strLine := TrimRight(lstrLines[iLine]);
            lstrLines[iLine] := strLine;
          end;
          strResult := lstrLines.Text;
        finally
          lstrLines.Free;
        end;
      end;

      Result := strResult;
    finally
      FobjTokens.Free;
    end;
  finally
    objLexer.Free;
    FobjOutput.Free;
  end;
end;

end.
