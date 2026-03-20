unit uDelphi.Formatter.Base;

interface

uses
System.SysUtils,
System.Classes,
System.Generics.Collections,
uFormatter.Config,
uDelphi.Lexer;

type
TBlockKind = (bkMethodBody, bkControlBlock, bkTryBlock, bkExceptBlock, bkFinallyBlock, bkRepeatBlock, bkCaseBlock, bkClassDef, bkVarSection, bkConstSection, bkTypeSection, bkSimpleCtrl, bkVisibilitySection, bkGeneric);

TBlockInfo = record
   Kind: TBlockKind;
   iIndentBefore: Integer;
end;

TDelphiCodeFormatterBase = class
   protected
      FobjConfig: TDelphiFormatterConfig;
      FobjTokens: TList<TDelphiToken>;
      FiCurrent: Integer;
      FobjOutput: TStringBuilder;
      FiIndentLevel: Integer;
      FobjBlockStack: TStack<TBlockInfo>;
      FobjIdentMap: TDictionary<string, string>;
      FbAtLineStart: Boolean;
      FbLastWasNewline: Boolean;
      FiConsecutiveNewlines: Integer;
      FstrPrevMeaningValue: string;
      FprevMeaningKind: TDelphiTokenKind;
      FbAfterProcFunc: Boolean;
      FbInClassDef: Boolean;
      FbInVarSection: Boolean;
      FbInConstSection: Boolean;
      FbInTypeSection: Boolean;
      FbAfterOf: Boolean;
      FbNextIsUnary: Boolean;
      FbInUsesClause: Boolean;
      FbUsesIndented: Boolean;
      FbJustEmittedProactiveNewline: Boolean;
      FiParenDepth: Integer;
      FbProcVarIndented: Boolean;
      FiGenericDepth: Integer;
      // depth of generic type brackets <> (>0 = inside TList<T> etc.)

      // Token navigation
      function CurrentToken: TDelphiToken;
      function PeekToken(iOffset: Integer = 1): TDelphiToken;
      function PeekMeaningfulToken(iSkip: Integer = 1): TDelphiToken;
      procedure Advance;
      function AtEnd: Boolean;

      // Block stack management
      procedure PushBlock(const bkKind: TBlockKind);
      procedure PopBlock;
      function TopBlockKind: TBlockKind;
      function HasBlock: Boolean;

      // Emit primitives
      function IndentStr: string;
      procedure EmitNewline;
      procedure EmitProactiveNewline;
      procedure EmitIndent;
      procedure EmitSpace;
      procedure EmitText(const strText: string);
      procedure EmitToken(const objTok: TDelphiToken); virtual;

      // State reset — called by Format before each run
      procedure ResetState;

   public
      constructor Create(const objConfig: TDelphiFormatterConfig);
      destructor Destroy; override;
end;

implementation

{ TDelphiCodeFormatterBase }

constructor TDelphiCodeFormatterBase.Create(const objConfig: TDelphiFormatterConfig);
begin
   FobjConfig := objConfig;
   FobjBlockStack := TStack<TBlockInfo>.Create;
   FobjIdentMap := TDictionary<string, string>.Create;
end;

destructor TDelphiCodeFormatterBase.Destroy;
begin
   FobjBlockStack.Free;
   FobjIdentMap.Free;
   inherited;
end;

function TDelphiCodeFormatterBase.CurrentToken: TDelphiToken;
begin
   if FiCurrent<FobjTokens.Count then
      Result := FobjTokens[FiCurrent]
   else
      begin
         Result.Kind := dtkEOF;
         Result.Value := '';
         Result.Line := 0;
         Result.Col := 0;
      end;
end;

function TDelphiCodeFormatterBase.PeekToken(iOffset: Integer): TDelphiToken;
var
   iIdx: Integer;
begin
   iIdx := FiCurrent + iOffset;
   if iIdx<FobjTokens.Count then
      Result := FobjTokens[iIdx]
   else
      begin
         Result.Kind := dtkEOF;
         Result.Value := '';
         Result.Line := 0;
         Result.Col := 0;
      end;
end;

procedure TDelphiCodeFormatterBase.Advance;
begin
   Inc(FiCurrent);
end;

function TDelphiCodeFormatterBase.AtEnd: Boolean;
begin
   Result := FiCurrent >= FobjTokens.Count;
end;

function TDelphiCodeFormatterBase.PeekMeaningfulToken(iSkip: Integer): TDelphiToken;
var
   iIdx: Integer;
   iFound: Integer;
begin
   iFound := 0;
   iIdx := FiCurrent + 1;
   while iIdx<FobjTokens.Count do
      begin
         if not(FobjTokens[iIdx].Kind in [dtkWhitespace, dtkNewline]) then
            begin
               Inc(iFound);
               if iFound >= iSkip then
                  begin
                     Result := FobjTokens[iIdx];
                     Exit;
                  end;
            end;
         Inc(iIdx);
      end;
   Result.Kind := dtkEOF;
   Result.Value := '';
   Result.Line := 0;
   Result.Col := 0;
end;

function TDelphiCodeFormatterBase.IndentStr: string;
var
   iLevel: Integer;
begin
   iLevel := FiIndentLevel;
   if iLevel<0 then
      iLevel := 0;
   if FobjConfig.bUseTabs then
      Result := StringOfChar(#9, iLevel)
   else
      Result := StringOfChar(' ', iLevel * FobjConfig.iIndentSize);
end;

procedure TDelphiCodeFormatterBase.EmitNewline;
begin
   FobjOutput.Append(sLineBreak);
   FbAtLineStart := True;
   FbLastWasNewline := True;
   Inc(FiConsecutiveNewlines);
end;

procedure TDelphiCodeFormatterBase.EmitProactiveNewline;
begin
   EmitNewline;
   FbJustEmittedProactiveNewline := True;
end;

procedure TDelphiCodeFormatterBase.EmitIndent;
begin
   if FbAtLineStart and(FiIndentLevel> 0) then
      begin
         FobjOutput.Append(IndentStr);
         FbAtLineStart := False;
      end;
end;

procedure TDelphiCodeFormatterBase.EmitSpace;
begin
   if not FbAtLineStart then
      if(FobjOutput.Length = 0) or(FobjOutput.Chars[FobjOutput.Length - 1] <> ' ') then
         FobjOutput.Append(' ');
end;

procedure TDelphiCodeFormatterBase.EmitText(const strText: string);
begin
   if FbAtLineStart then
      begin
         FobjOutput.Append(IndentStr);
         FbAtLineStart := False;
      end;
   FobjOutput.Append(strText);
   FbLastWasNewline := False;
   FiConsecutiveNewlines := 0;
   FbJustEmittedProactiveNewline := False;
end;

procedure TDelphiCodeFormatterBase.EmitToken(const objTok: TDelphiToken);
begin
   // Overridden by TDelphiCodeFormatter
end;

procedure TDelphiCodeFormatterBase.PushBlock(const bkKind: TBlockKind);
var
   objInfo: TBlockInfo;
begin
   objInfo.Kind := bkKind;
   objInfo.iIndentBefore := FiIndentLevel;
   FobjBlockStack.Push(objInfo);
end;

procedure TDelphiCodeFormatterBase.PopBlock;
var
   objInfo: TBlockInfo;
begin
   if FobjBlockStack.Count> 0 then
      begin
         objInfo := FobjBlockStack.Pop;
         FiIndentLevel := objInfo.iIndentBefore;
      end;
end;

function TDelphiCodeFormatterBase.TopBlockKind: TBlockKind;
begin
   if FobjBlockStack.Count> 0 then
      Result := FobjBlockStack.Peek.Kind
   else
      Result := bkGeneric;
end;

function TDelphiCodeFormatterBase.HasBlock: Boolean;
begin
   Result := FobjBlockStack.Count> 0;
end;

procedure TDelphiCodeFormatterBase.ResetState;
begin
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
   FbJustEmittedProactiveNewline := False;
   FiParenDepth := 0;
   FbProcVarIndented := False;
   FiGenericDepth := 0;

   while FobjBlockStack.Count > 0 do
      FobjBlockStack.Pop;
   FobjIdentMap.Clear;
end;

end.


