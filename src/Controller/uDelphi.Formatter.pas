unit uDelphi.Formatter;

interface

uses
  uFormatter.Config,
  uDelphi.Lexer,
  uDelphi.Formatter.Handlers;

type
  TDelphiCodeFormatter = class(TDelphiCodeFormatterHandlers)
  private
    procedure ProcessToken(const objTok: TDelphiToken);
  protected
    procedure EmitToken(const objTok: TDelphiToken); override;
  public
    function Format(const strSource: string): string;
  end;

implementation

uses
  System.SysUtils, System.Classes, System.Generics.Collections,
  uDelphi.Formatter.Base;

{ TDelphiCodeFormatter }

procedure TDelphiCodeFormatter.EmitToken(const objTok: TDelphiToken);
begin
  ProcessToken(objTok);
end;

procedure TDelphiCodeFormatter.ProcessToken(const objTok: TDelphiToken);
var
  strText: string;
begin
  case objTok.Kind of
    dtkWhitespace:
      // Skip — whitespace is managed by the formatter
      ;

    dtkNewline:
      begin
        // Absorb source newline when formatter already emitted a proactive one
        if FbJustEmittedProactiveNewline then
        begin
          FbJustEmittedProactiveNewline := False;
          FiConsecutiveNewlines := 0;
          Exit;
        end;

        // Inside parens with no param line-break config: absorb source newlines,
        // replace with a single space to keep items on the same line
        if (FiParenDepth > 0) and
           not SameText(FobjConfig.strNewLineParamValuesInFunction, 'Yes') then
        begin
          if not FbAtLineStart then
            EmitSpace;
          Exit;
        end;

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
          Inc(FiConsecutiveNewlines);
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
        if NeedSpaceBefore(objTok) and not FbAtLineStart then
          EmitSpace;
        EmitText(strText);
        FstrPrevMeaningValue := LowerCase(objTok.Value);
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := False;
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
        EmitText(';');
        FstrPrevMeaningValue := ';';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := False;

        if FbInUsesClause and FbUsesIndented then
        begin
          Dec(FiIndentLevel);
          FbUsesIndented := False;
        end;
        FbInUsesClause := False;

        // Pop completed simple-body blocks (single-statement if-then, for-do, while-do)
        while HasBlock and (TopBlockKind = bkSimpleCtrl) do
          PopBlock;

        if FiParenDepth > 0 then
        begin
          if SameText(FobjConfig.strNewLineParamTypesInFunction, 'Yes') then
            EmitProactiveNewline
          else
            EmitSpace;
        end
        else if FbAfterProcFunc then
          // ';' inside a proc/func header (e.g. before 'virtual', 'override', 'stdcall'):
          // keep directives on the same line, just add a space
          EmitSpace
        else if FobjConfig.bNewLineAfterSemicolon then
          EmitProactiveNewline;
      end;

    dtkComma:
      begin
        FiConsecutiveNewlines := 0;
        EmitText(',');
        if FbInUsesClause and
           (SameText(FobjConfig.strNewLineAfterUses, 'Yes') or
            SameText(FobjConfig.strNewLineForEachUseElement, 'Yes')) then
          EmitProactiveNewline
        else if (FiParenDepth > 0) and
                SameText(FobjConfig.strNewLineParamValuesInFunction, 'Yes') then
          EmitProactiveNewline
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
        Inc(FiParenDepth);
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
        if FiParenDepth > 0 then
          Dec(FiParenDepth);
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
        if NeedSpaceBefore(objTok) and not FbAtLineStart then
          EmitSpace;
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
          EmitText('+');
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
          EmitText('-');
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

    dtkLess:
      begin
        FiConsecutiveNewlines := 0;
        // Detect generic open bracket: identifier followed by '<' then identifier/keyword
        if (FprevMeaningKind = dtkIdentifier) and
           (PeekMeaningfulToken.Kind in [dtkIdentifier, dtkKeyword]) then
        begin
          // Generic bracket: no spaces unless bTemplateBracketSpaces
          if FobjConfig.bTemplateBracketSpaces and not FbAtLineStart then
            EmitSpace;
          EmitText('<');
          if FobjConfig.bTemplateBracketSpaces then
            EmitSpace;
          Inc(FiGenericDepth);
        end
        else
        begin
          if (SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
              SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly')) and not FbAtLineStart then
            EmitSpace;
          EmitText('<');
          if SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
             SameText(FobjConfig.strMathOperatorSpaces, 'AfterOnly') then
            EmitSpace;
        end;
        FstrPrevMeaningValue := '<';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := True;
      end;

    dtkGreater:
      begin
        FiConsecutiveNewlines := 0;
        if FiGenericDepth > 0 then
        begin
          // Generic close bracket: no spaces unless bTemplateBracketSpaces
          if FobjConfig.bTemplateBracketSpaces and not FbAtLineStart then
            EmitSpace;
          EmitText('>');
          if FobjConfig.bTemplateBracketSpaces then
            EmitSpace;
          Dec(FiGenericDepth);
        end
        else
        begin
          if (SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
              SameText(FobjConfig.strMathOperatorSpaces, 'BeforeOnly')) and not FbAtLineStart then
            EmitSpace;
          EmitText('>');
          if SameText(FobjConfig.strMathOperatorSpaces, 'BeforeAndAfter') or
             SameText(FobjConfig.strMathOperatorSpaces, 'AfterOnly') then
            EmitSpace;
        end;
        FstrPrevMeaningValue := '>';
        FprevMeaningKind := objTok.Kind;
        FbNextIsUnary := True;
      end;

    dtkNotEqual, dtkLessOrEqual, dtkGreaterOrEqual:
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
        if not FbAtLineStart then
          if SameText(FobjConfig.strCommentStartInlineSpaces, 'BeforeAndAfter') or
             SameText(FobjConfig.strCommentStartInlineSpaces, 'BeforeOnly') then
            EmitSpace;
        EmitText(objTok.Value);
        EmitProactiveNewline;
        FstrPrevMeaningValue := '';
        FprevMeaningKind := dtkLineComment;
      end;

    dtkBlockComment:
      begin
        FiConsecutiveNewlines := 0;
        if not FbAtLineStart then
          if SameText(FobjConfig.strCommentStartInlineSpaces, 'BeforeAndAfter') or
             SameText(FobjConfig.strCommentStartInlineSpaces, 'BeforeOnly') then
            EmitSpace;
        EmitText(objTok.Value);
        FstrPrevMeaningValue := '';
        FprevMeaningKind := dtkBlockComment;
      end;

    dtkCompilerDir:
      begin
        FiConsecutiveNewlines := 0;
        if not FbAtLineStart then
          EmitProactiveNewline;
        EmitText(ApplyCapitalization(objTok));
        EmitProactiveNewline;
        FstrPrevMeaningValue := '';
        FprevMeaningKind := dtkCompilerDir;
      end;
  end;
end;

function TDelphiCodeFormatter.Format(const strSource: string): string;
var
  objLexer: TDelphiLexer;
  iIdx: Integer;
  objTok: TDelphiToken;
  lstrLines: TStringList;
  iLine: Integer;
  strResult: string;
begin
  ResetState;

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

      if FobjConfig.bTrimSource then
      begin
        lstrLines := TStringList.Create;
        try
          lstrLines.Text := strResult;
          for iLine := 0 to lstrLines.Count - 1 do
            lstrLines[iLine] := TrimRight(lstrLines[iLine]);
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