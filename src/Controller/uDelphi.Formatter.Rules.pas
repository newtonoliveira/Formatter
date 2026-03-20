unit uDelphi.Formatter.Rules;

interface

uses
  System.SysUtils,
  uDelphi.Formatter.Base, uDelphi.Lexer, uFormatter.Config;

type
  TDelphiCodeFormatterRules = class(TDelphiCodeFormatterBase)
  protected
    function ApplyCapitalization(const objTok: TDelphiToken): string;
    function NeedSpaceBefore(const objTok: TDelphiToken): Boolean;
    function NeedNewlineBefore(const objTok: TDelphiToken): Boolean;
    function IsControlKeyword(const strVal: string): Boolean;
    function IsMathOperator(const tkKind: TDelphiTokenKind): Boolean;
    function IsBinaryContext: Boolean;
  end;

implementation

{ TDelphiCodeFormatterRules }

function TDelphiCodeFormatterRules.IsControlKeyword(const strVal: string): Boolean;
begin
  Result := SameText(strVal, 'if') or SameText(strVal, 'for') or
            SameText(strVal, 'while') or SameText(strVal, 'with') or
            SameText(strVal, 'else') or SameText(strVal, 'do');
end;

function TDelphiCodeFormatterRules.IsMathOperator(const tkKind: TDelphiTokenKind): Boolean;
begin
  Result := tkKind in [dtkPlus, dtkMinus, dtkStar, dtkSlash,
                        dtkEqual, dtkNotEqual, dtkLess, dtkGreater,
                        dtkLessOrEqual, dtkGreaterOrEqual];
end;

function TDelphiCodeFormatterRules.IsBinaryContext: Boolean;
begin
  Result := FprevMeaningKind in [dtkIdentifier, dtkKeyword, dtkInteger,
                                  dtkFloat, dtkHexNumber, dtkString,
                                  dtkCharLiteral, dtkCloseParen,
                                  dtkCloseBracket, dtkCaret];
end;

function TDelphiCodeFormatterRules.ApplyCapitalization(const objTok: TDelphiToken): string;
var
  strLow: string;
  strFirst: string;
begin
  Result := objTok.Value;
  case objTok.Kind of
    dtkCompilerDir:
      if SameText(FobjConfig.strCompilerDirectivesCapitalization, 'UPPERCASE') then
        Result := UpperCase(objTok.Value);

    dtkHexNumber:
      if SameText(FobjConfig.strNumbersCapitalization, 'UPPERCASE') then
        Result := UpperCase(objTok.Value);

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

function TDelphiCodeFormatterRules.NeedSpaceBefore(const objTok: TDelphiToken): Boolean;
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
      if IsBinaryContext then
        Result := SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
                  SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly')
      else
        Result := not SameText(FobjConfig.strUnaryPreOperatorSpaces, 'None') and
                  (SameText(FobjConfig.strUnaryPreOperatorSpaces, 'BeforeAndAfter') or
                   SameText(FobjConfig.strUnaryPreOperatorSpaces, 'BeforeOnly'));

    dtkStar, dtkSlash,
    dtkEqual, dtkNotEqual, dtkLessOrEqual, dtkGreaterOrEqual:
      Result := SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
                SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly');

    dtkLess:
      // Generic open bracket after identifier: no space
      if (FprevMeaningKind = dtkIdentifier) then
        Result := False
      else
        Result := SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
                  SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly');

    dtkGreater:
      // Generic close bracket: no space
      if FiGenericDepth > 0 then
        Result := False
      else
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
      if FprevMeaningKind in [dtkIdentifier, dtkKeyword] then
        Result := SameText(FobjConfig.strSpaceAfterFunction, 'Yes')
      else
        Result := False;

    dtkCloseParen:
      Result := FobjConfig.bBracketSpaces;

    dtkOpenBracket:
      // Space before [ when following 'in' keyword (set membership test: x in [a, b])
      Result := SameText(strLowPrev, 'in');

    dtkCloseBracket:
      Result := FobjConfig.bSquareBracketSpaces;

    dtkKeyword:
      begin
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
          Result := False
        else
          Result := FprevMeaningKind in [dtkIdentifier, dtkKeyword,
                                          dtkInteger, dtkFloat, dtkHexNumber,
                                          dtkString, dtkCharLiteral,
                                          dtkCloseParen, dtkCloseBracket,
                                          dtkSemicolon];
      end;

    dtkIdentifier, dtkInteger, dtkFloat, dtkHexNumber, dtkString, dtkCharLiteral:
      begin
        if FprevMeaningKind in [dtkKeyword, dtkIdentifier, dtkInteger, dtkFloat,
                                 dtkHexNumber, dtkString, dtkCharLiteral,
                                 dtkCloseParen, dtkCloseBracket, dtkCaret] then
          Result := True
        else if FprevMeaningKind = dtkAssign then
          Result := SameText(FobjConfig.strAssignSpaces, 'BeforeAndAfter') or
                    SameText(FobjConfig.strAssignSpaces, 'AfterOnly')
        else if FprevMeaningKind = dtkComma then
          Result := SameText(FobjConfig.strCommaSpaces, 'BeforeAndAfter') or
                    SameText(FobjConfig.strCommaSpaces, 'AfterOnly')
        else if FprevMeaningKind = dtkColon then
          Result := SameText(FobjConfig.strColonSpaces, 'BeforeAndAfter') or
                    SameText(FobjConfig.strColonSpaces, 'AfterOnly')
        else if FprevMeaningKind = dtkSemicolon then
          Result := SameText(FobjConfig.strSemicolonSpaces, 'BeforeAndAfter') or
                    SameText(FobjConfig.strSemicolonSpaces, 'AfterOnly')
        else if (FprevMeaningKind = dtkLess) and (FiGenericDepth > 0) then
          // Inside generic brackets (TList<T>): no space after <
          Result := FobjConfig.bTemplateBracketSpaces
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
      if not FbAtLineStart then
        Result := SameText(FobjConfig.strCommentStartInlineSpaces, 'BeforeAndAfter') or
                  SameText(FobjConfig.strCommentStartInlineSpaces, 'BeforeOnly');
  end;
end;

function TDelphiCodeFormatterRules.NeedNewlineBefore(const objTok: TDelphiToken): Boolean;
begin
  Result := False;
  if FbAtLineStart then Exit;

  case objTok.Kind of
    dtkKeyword:
      begin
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
        else if SameText(objTok.Value, 'end') then
          Result := True
        else if SameText(objTok.Value, 'else') then
          Result := True
        else if SameText(objTok.Value, 'except') or SameText(objTok.Value, 'finally') then
          Result := True
        else if SameText(objTok.Value, 'until') then
          Result := True
        else if SameText(objTok.Value, 'then') then
          Result := FobjConfig.bNewLineBeforeThen;
      end;
  end;
end;

end.