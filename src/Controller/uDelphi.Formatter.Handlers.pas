unit uDelphi.Formatter.Handlers;

interface

uses
  System.SysUtils,
  uDelphi.Formatter.Rules, uDelphi.Formatter.Base, uDelphi.Lexer, uFormatter.Config;

type
  TDelphiCodeFormatterHandlers = class(TDelphiCodeFormatterRules)
  protected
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
    procedure HandleKeyword(const objTok: TDelphiToken);
  end;

implementation

{ TDelphiCodeFormatterHandlers }

procedure TDelphiCodeFormatterHandlers.HandleBegin(const objTok: TDelphiToken);
begin
  // Reverse var/const indent BEFORE emitting so 'begin' lands at the right column
  if FbAfterProcFunc and FbProcVarIndented then
  begin
    Dec(FiIndentLevel);
    FbProcVarIndented := False;
  end;

  if NeedNewlineBefore(objTok) then
    EmitProactiveNewline
  else if NeedSpaceBefore(objTok) and not FbAtLineStart then
    EmitSpace;

  EmitText(ApplyCapitalization(objTok));

  if FbAfterProcFunc then
  begin
    PushBlock(bkMethodBody);
    FbAfterProcFunc := False;
    if FobjConfig.bIndentFunctionImplementationBody then
      Inc(FiIndentLevel);
  end
  else
  begin
    PushBlock(bkControlBlock);
    if FobjConfig.bIndentBlockContents then
      Inc(FiIndentLevel);
  end;

  if SameText(FobjConfig.strNewLineAfterBeginInControlBlock, 'Yes') or
     SameText(FobjConfig.strNewLineAfterBeginInMethodDefinition, 'Yes') then
    EmitProactiveNewline;
end;

procedure TDelphiCodeFormatterHandlers.HandleEnd(const objTok: TDelphiToken);
var
  bkKind: TBlockKind;
begin
  // Discard any simple-ctrl or visibility-section blocks that were not explicitly closed
  while HasBlock and (TopBlockKind in [bkSimpleCtrl, bkVisibilitySection]) do
    PopBlock;
  bkKind := bkGeneric;
  if HasBlock then
    bkKind := TopBlockKind;
  PopBlock;

  if not FbAtLineStart then
    EmitProactiveNewline;

  EmitText(ApplyCapitalization(objTok));

  if bkKind = bkClassDef then
    FbInClassDef := False;
  if bkKind = bkVarSection then
    FbInVarSection := False;
  if bkKind = bkConstSection then
    FbInConstSection := False;
  if bkKind = bkTypeSection then
    FbInTypeSection := False;
end;

procedure TDelphiCodeFormatterHandlers.HandleTry(const objTok: TDelphiToken);
begin
  if not FbAtLineStart then
    EmitProactiveNewline;
  EmitText(ApplyCapitalization(objTok));
  PushBlock(bkTryBlock);
  if FobjConfig.bIndentBlockContents then
    Inc(FiIndentLevel);
  EmitProactiveNewline;
end;

procedure TDelphiCodeFormatterHandlers.HandleExceptFinally(const objTok: TDelphiToken);
begin
  PopBlock;

  if not FbAtLineStart then
    EmitProactiveNewline;
  EmitText(ApplyCapitalization(objTok));

  if SameText(objTok.Value, 'except') then
    PushBlock(bkExceptBlock)
  else
    PushBlock(bkFinallyBlock);

  if FobjConfig.bIndentBlockContents then
    Inc(FiIndentLevel);
  EmitProactiveNewline;
end;

procedure TDelphiCodeFormatterHandlers.HandleRepeat(const objTok: TDelphiToken);
begin
  if not FbAtLineStart then
    EmitProactiveNewline;
  EmitText(ApplyCapitalization(objTok));
  PushBlock(bkRepeatBlock);
  if FobjConfig.bIndentBlockContents then
    Inc(FiIndentLevel);
  EmitProactiveNewline;
end;

procedure TDelphiCodeFormatterHandlers.HandleUntil(const objTok: TDelphiToken);
begin
  PopBlock;
  if not FbAtLineStart then
    EmitProactiveNewline;
  EmitText(ApplyCapitalization(objTok));
end;

procedure TDelphiCodeFormatterHandlers.HandleCase(const objTok: TDelphiToken);
begin
  if not FbAtLineStart then
    EmitProactiveNewline;
  EmitText(ApplyCapitalization(objTok));
  PushBlock(bkCaseBlock);
  FbAfterOf := False;
end;

procedure TDelphiCodeFormatterHandlers.HandleOf;
begin
  EmitText('of');
  FbAfterOf := True;
  if FobjConfig.bIndentCaseLabels and FobjConfig.bIndentBlockContents then
    Inc(FiIndentLevel);
  EmitProactiveNewline;
end;

procedure TDelphiCodeFormatterHandlers.HandleVarConstType(const objTok: TDelphiToken);
var
  strLow: string;
begin
  strLow := LowerCase(objTok.Value);

  if FbInVarSection and SameText(strLow, 'var') then
    Exit; // re-entering var: just handle normally

  FbInVarSection := SameText(strLow, 'var');
  FbInConstSection := SameText(strLow, 'const');
  FbInTypeSection := SameText(strLow, 'type');

  if not FbAtLineStart then
    EmitProactiveNewline;
  EmitText(ApplyCapitalization(objTok));

  // When inside a proc/func body, indent declarations if configured
  if FbAfterProcFunc and FobjConfig.bIndentFunctionImplementationBody then
  begin
    Inc(FiIndentLevel);
    FbProcVarIndented := True;
  end;

  EmitProactiveNewline;
end;

procedure TDelphiCodeFormatterHandlers.HandleProcFunc(const objTok: TDelphiToken);
begin
  FbAfterProcFunc := True;
  FbInVarSection := False;
  FbInConstSection := False;
  FbInTypeSection := False;
end;

procedure TDelphiCodeFormatterHandlers.HandleKeyword(const objTok: TDelphiToken);
var
  strLow: string;
  objNext: TDelphiToken;
  strNext: string;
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
      if NeedSpaceBefore(objTok) and not FbAtLineStart then
        EmitSpace;
      EmitText(ApplyCapitalization(objTok));
    end;
  end
  else if (strLow = 'var') or (strLow = 'const') or (strLow = 'type') then
  begin
    if FiParenDepth > 0 then
    begin
      // Inside parameter list: modifier keyword, not a section keyword
      if not FbAtLineStart and (FstrPrevMeaningValue <> '(') and (FstrPrevMeaningValue <> '[') then
        EmitSpace;
      EmitText(ApplyCapitalization(objTok));
    end
    else
      HandleVarConstType(objTok);
  end
  else if (strLow = 'procedure') or (strLow = 'function') or
          (strLow = 'constructor') or (strLow = 'destructor') then
  begin
    HandleProcFunc(objTok);
    if not FbAtLineStart then
      EmitProactiveNewline;
    EmitText(ApplyCapitalization(objTok));
  end
  else if strLow = 'uses' then
  begin
    FbInUsesClause := True;
    FbUsesIndented := False;
    if not FbAtLineStart then
      EmitProactiveNewline;
    EmitText(ApplyCapitalization(objTok));
    if SameText(FobjConfig.strNewLineAfterUses, 'Yes') then
    begin
      EmitProactiveNewline;
      Inc(FiIndentLevel);
      FbUsesIndented := True;
    end;
  end
  else if (strLow = 'interface') or (strLow = 'implementation') or
          (strLow = 'initialization') or (strLow = 'finalization') then
  begin
    if not FbAtLineStart then
      EmitProactiveNewline;
    EmitText(ApplyCapitalization(objTok));
    EmitProactiveNewline;
    FbInVarSection := False;
    FbInConstSection := False;
    FbInTypeSection := False;
  end
  else if strLow = 'else' then
  begin
    // Pop simple-body indent from then-branch (if no begin was used)
    if HasBlock and (TopBlockKind = bkSimpleCtrl) then
      PopBlock;
    if not FbAtLineStart then
      EmitProactiveNewline;
    EmitText(ApplyCapitalization(objTok));
    // Indent single-statement else-body (not else-if, not begin)
    if FobjConfig.bIndentBlockContents then
    begin
      objNext := PeekMeaningfulToken;
      strNext := LowerCase(objNext.Value);
      if not ((strNext = 'begin') or (strNext = 'if') or
              (strNext = 'try') or (strNext = 'repeat') or (strNext = 'case')) then
      begin
        PushBlock(bkSimpleCtrl);
        Inc(FiIndentLevel);
        EmitProactiveNewline;
      end;
    end;
  end
  else if strLow = 'then' then
  begin
    if FobjConfig.bNewLineBeforeThen and not FbAtLineStart then
      EmitNewline;
    if not FbAtLineStart then
      EmitSpace;
    EmitText(ApplyCapitalization(objTok));
    // Indent single-statement then-body (no begin)
    if FobjConfig.bIndentBlockContents then
    begin
      objNext := PeekMeaningfulToken;
      strNext := LowerCase(objNext.Value);
      if not ((strNext = 'begin') or (strNext = 'try') or
              (strNext = 'repeat') or (strNext = 'case')) then
      begin
        PushBlock(bkSimpleCtrl);
        Inc(FiIndentLevel);
        EmitProactiveNewline;
      end;
    end;
  end
  else if strLow = 'do' then
  begin
    if not FbAtLineStart then
      EmitSpace;
    EmitText(ApplyCapitalization(objTok));
    // Indent single-statement loop body (no begin)
    if FobjConfig.bIndentBlockContents then
    begin
      objNext := PeekMeaningfulToken;
      strNext := LowerCase(objNext.Value);
      if not ((strNext = 'begin') or (strNext = 'try') or
              (strNext = 'repeat') or (strNext = 'case')) then
      begin
        PushBlock(bkSimpleCtrl);
        Inc(FiIndentLevel);
        EmitProactiveNewline;
      end;
    end;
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
          (strLow = 'public') or (strLow = 'published') then
  begin
    // End the previous visibility section (restores indent to class body level)
    if HasBlock and (TopBlockKind = bkVisibilitySection) then
      PopBlock;
    if not FbAtLineStart then
      EmitProactiveNewline;
    EmitText(ApplyCapitalization(objTok));
    EmitProactiveNewline;
    // Indent members under this visibility section
    if FbInClassDef and FobjConfig.bIndentClassDefinitionBody then
    begin
      PushBlock(bkVisibilitySection);
      Inc(FiIndentLevel);
    end;
  end
  else if strLow = 'strict' then
  begin
    // End the previous visibility section; the following private/protected will start a new one
    if HasBlock and (TopBlockKind = bkVisibilitySection) then
      PopBlock;
    if not FbAtLineStart then
      EmitProactiveNewline;
    EmitText(ApplyCapitalization(objTok));
    // No trailing newline — 'strict private/protected' must stay on one line
  end
  else if strLow = 'unit' then
  begin
    if not FbAtLineStart then
      EmitNewline;
    EmitText(ApplyCapitalization(objTok));
  end
  else
  begin
    if NeedNewlineBefore(objTok) and not FbAtLineStart then
      EmitProactiveNewline;
    if NeedSpaceBefore(objTok) and not FbAtLineStart then
      EmitSpace;
    EmitText(ApplyCapitalization(objTok));
  end;
end;

end.