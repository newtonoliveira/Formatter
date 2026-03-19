unit uDelphi.Lexer;

interface

uses
  System.SysUtils, System.Generics.Collections;

type
  TDelphiTokenKind = (
    dtkKeyword,
    dtkIdentifier,
    dtkInteger,
    dtkHexNumber,
    dtkFloat,
    dtkString,
    dtkCharLiteral,
    dtkAssign,        // :=
    dtkColon,         // :
    dtkSemicolon,     // ;
    dtkComma,         // ,
    dtkDot,           // .
    dtkDotDot,        // ..
    dtkOpenParen,     // (
    dtkCloseParen,    // )
    dtkOpenBracket,   // [
    dtkCloseBracket,  // ]
    dtkAt,            // @
    dtkCaret,         // ^
    dtkPlus,          // +
    dtkMinus,         // -
    dtkStar,          // *
    dtkSlash,         // /
    dtkEqual,         // =
    dtkNotEqual,      // <>
    dtkLess,          // <
    dtkGreater,       // >
    dtkLessOrEqual,   // <=
    dtkGreaterOrEqual,// >=
    dtkLineComment,   // // comment
    dtkBlockComment,  // { } or (* *)
    dtkCompilerDir,   // {$ }
    dtkWhitespace,
    dtkNewline,
    dtkEOF
  );

  TDelphiToken = record
    Kind: TDelphiTokenKind;
    Value: string;
    Line: Integer;
    Col: Integer;
  end;

  TDelphiLexer = class
  private
    FstrSource: string;
    FiPos: Integer;
    FiLen: Integer;
    FiLine: Integer;
    FiCol: Integer;
    FobjKeywords: TDictionary<string, Boolean>;

    procedure InitKeywords;
    function CurrentChar: Char;
    function PeekChar(iOffset: Integer = 1): Char;
    function Advance: Char;
    function MakeToken(const tkKind: TDelphiTokenKind; const strVal: string): TDelphiToken;
    function AtEnd: Boolean;

    function ReadString: TDelphiToken;
    function ReadCharLiteral: TDelphiToken;
    function ReadNumber: TDelphiToken;
    function ReadIdentOrKeyword: TDelphiToken;
    function ReadLineComment: TDelphiToken;
    function ReadBraceComment: TDelphiToken;
    function ReadParenStarComment: TDelphiToken;
    function ReadWhitespace: TDelphiToken;
    function ReadNewline: TDelphiToken;
  public
    constructor Create;
    destructor Destroy; override;
    function Tokenize(const strSource: string): TList<TDelphiToken>;
  end;

implementation

const
{
  DELPHI_KEYWORDS: array[0..108] of string = (
    'absolute', 'abstract', 'and', 'array', 'as', 'asm', 'assembler',
    'automated', 'begin', 'case', 'cdecl', 'class', 'const', 'constructor',
    'contains', 'default', 'deprecated', 'destructor', 'dispid',
    'dispinterface', 'div', 'do', 'downto', 'dynamic', 'else', 'end',
    'except', 'experimental', 'export', 'exports', 'external', 'far',
    'file', 'final', 'finalization', 'finally', 'for', 'forward',
    'function', 'goto', 'helper', 'if', 'implementation', 'implements',
    'in', 'inherited', 'initialization', 'inline', 'interface', 'is',
    'label', 'library', 'message', 'mod', 'name', 'near', 'nil', 'not',
    'object', 'of', 'on', 'operator', 'or', 'out', 'overload', 'override',
    'packed', 'pascal', 'platform', 'private', 'procedure', 'program',
    'property', 'protected', 'public', 'published', 'raise', 'read',
    'readonly', 'record', 'register', 'reintroduce', 'repeat', 'requires',
    'resourcestring', 'result', 'safecall', 'sealed', 'set', 'shl', 'shr',
    'stdcall', 'stored', 'string', 'then', 'threadvar', 'to', 'try',
    'type', 'unit', 'until', 'uses', 'var', 'virtual', 'while', 'with',
    'write', 'writeonly', 'xor'
  );
  }
  DELPHI_KEYWORDS: array[0..118] of string = (
    'absolute', 'abstract', 'and', 'array', 'as', 'asm', 'assembler', 'automated',
    'begin', 'case', 'cdecl', 'class', 'const', 'constructor', 'contains', 'default',
    'delayed', 'deprecated', 'destructor', 'dispid', 'dispinterface', 'div', 'do',
    'downto', 'dynamic', 'else', 'end', 'except', 'experimental', 'export', 'exports',
    'external', 'far', 'file', 'final', 'finalization', 'finally', 'for', 'forward',
    'function', 'goto', 'helper', 'if', 'implementation', 'implements', 'in', 'index',
    'inherited', 'initialization', 'inline', 'interface', 'is', 'label', 'library',
    'local', 'message', 'mod', 'name', 'near', 'nil', 'nodefault', 'not', 'object',
    'of', 'operator', 'or', 'out', 'overload', 'override', 'package', 'packed',
    'pascal', 'platform', 'private', 'procedure', 'program', 'property', 'protected',
    'public', 'published', 'raise', 'read', 'readonly', 'record', 'reference',
    'register', 'reintroduce', 'repeat', 'requires', 'resident', 'resourcestring',
    'safecall', 'sealed', 'set', 'shl', 'shr', 'static', 'stdcall', 'stored',
    'strict', 'string', 'then', 'threadvar', 'to', 'try', 'type', 'unit', 'unsafe',
    'until', 'uses', 'var', 'varargs', 'virtual', 'while', 'winapi', 'with',
    'write', 'writeonly', 'xor'
  );

{ TDelphiLexer }

constructor TDelphiLexer.Create;
begin
  FobjKeywords := TDictionary<string, Boolean>.Create;
  InitKeywords;
end;

destructor TDelphiLexer.Destroy;
begin
  FobjKeywords.Free;
  inherited;
end;

procedure TDelphiLexer.InitKeywords;
var
  strKw: string;
begin
  for strKw in DELPHI_KEYWORDS do
    FobjKeywords.Add(strKw, True);
end;

function TDelphiLexer.AtEnd: Boolean;
begin
  Result := FiPos > FiLen;
end;

function TDelphiLexer.CurrentChar: Char;
begin
  if FiPos <= FiLen then
    Result := FstrSource[FiPos]
  else
    Result := #0;
end;

function TDelphiLexer.PeekChar(iOffset: Integer): Char;
var
  iNext: Integer;
begin
  iNext := FiPos + iOffset;
  if iNext <= FiLen then
    Result := FstrSource[iNext]
  else
    Result := #0;
end;

function TDelphiLexer.Advance: Char;
begin
  Result := CurrentChar;
  if not AtEnd then
  begin
    Inc(FiPos);
    Inc(FiCol);
  end;
end;

function TDelphiLexer.MakeToken(const tkKind: TDelphiTokenKind; const strVal: string): TDelphiToken;
begin
  Result.Kind := tkKind;
  Result.Value := strVal;
  Result.Line := FiLine;
  Result.Col := FiCol;
end;

function TDelphiLexer.ReadString: TDelphiToken;
var
  objSB: TStringBuilder;
  chCur: Char;
begin
  objSB := TStringBuilder.Create;
  try
    objSB.Append(Advance); // opening '
    while not AtEnd do
    begin
      chCur := CurrentChar;
      if chCur = '''' then
      begin
        objSB.Append(Advance);
        if CurrentChar = '''' then
          objSB.Append(Advance) // escaped ''
        else
          Break; // end of string
      end
      else if chCur = #13 then
      begin
        Break; // unterminated
      end
      else if chCur = #10 then
      begin
        Break; // unterminated
      end
      else
        objSB.Append(Advance);
    end;
    Result := MakeToken(dtkString, objSB.ToString);
  finally
    objSB.Free;
  end;
end;

function TDelphiLexer.ReadCharLiteral: TDelphiToken;
var
  objSB: TStringBuilder;
begin
  objSB := TStringBuilder.Create;
  try
    objSB.Append(Advance); // #
    if CurrentChar = '$' then
    begin
      objSB.Append(Advance); // $
      while CharInSet(CurrentChar, ['0'..'9', 'A'..'F', 'a'..'f']) do
        objSB.Append(Advance);
    end
    else
    begin
      while CharInSet(CurrentChar, ['0'..'9']) do
        objSB.Append(Advance);
    end;
    Result := MakeToken(dtkCharLiteral, objSB.ToString);
  finally
    objSB.Free;
  end;
end;

function TDelphiLexer.ReadNumber: TDelphiToken;
var
  objSB: TStringBuilder;
  bIsFloat: Boolean;
  tkKind: TDelphiTokenKind;
begin
  objSB := TStringBuilder.Create;
  bIsFloat := False;
  try
    if CurrentChar = '$' then
    begin
      objSB.Append(Advance); // $
      while CharInSet(CurrentChar, ['0'..'9', 'A'..'F', 'a'..'f']) do
        objSB.Append(Advance);
      tkKind := dtkHexNumber;
    end
    else
    begin
      while CharInSet(CurrentChar, ['0'..'9']) do
        objSB.Append(Advance);
      if (CurrentChar = '.') and (PeekChar(1) <> '.') then
      begin
        bIsFloat := True;
        objSB.Append(Advance); // .
        while CharInSet(CurrentChar, ['0'..'9']) do
          objSB.Append(Advance);
      end;
      if CharInSet(CurrentChar, ['E', 'e']) then
      begin
        bIsFloat := True;
        objSB.Append(Advance); // E
        if CharInSet(CurrentChar, ['+', '-']) then
          objSB.Append(Advance);
        while CharInSet(CurrentChar, ['0'..'9']) do
          objSB.Append(Advance);
      end;
      if bIsFloat then tkKind := dtkFloat else tkKind := dtkInteger;
    end;
    Result := MakeToken(tkKind, objSB.ToString);
  finally
    objSB.Free;
  end;
end;

function TDelphiLexer.ReadIdentOrKeyword: TDelphiToken;
var
  objSB: TStringBuilder;
  strWord: string;
  tkKind: TDelphiTokenKind;
begin
  objSB := TStringBuilder.Create;
  try
    while CharInSet(CurrentChar, ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
      objSB.Append(Advance);
    strWord := objSB.ToString;
    if FobjKeywords.ContainsKey(LowerCase(strWord)) then
      tkKind := dtkKeyword
    else
      tkKind := dtkIdentifier;
    Result := MakeToken(tkKind, strWord);
  finally
    objSB.Free;
  end;
end;

function TDelphiLexer.ReadLineComment: TDelphiToken;
var
  objSB: TStringBuilder;
begin
  objSB := TStringBuilder.Create;
  try
    // Read // and all content until end of line
    objSB.Append(Advance); // /
    objSB.Append(Advance); // /
    while not AtEnd and not CharInSet(CurrentChar, [#13, #10]) do
      objSB.Append(Advance);
    Result := MakeToken(dtkLineComment, objSB.ToString);
  finally
    objSB.Free;
  end;
end;

function TDelphiLexer.ReadBraceComment: TDelphiToken;
var
  objSB: TStringBuilder;
  bIsDir: Boolean;
begin
  objSB := TStringBuilder.Create;
  try
    objSB.Append(Advance); // {
    bIsDir := (CurrentChar = '$');

    if bIsDir then
    begin
      // Compiler directive: read until }
      while not AtEnd and (CurrentChar <> '}') do
      begin
        if CurrentChar = #13 then
        begin
          Advance;
          if CurrentChar = #10 then
            Advance;
          Inc(FiLine);
          FiCol := 1;
          objSB.Append(#10);
        end
        else if CurrentChar = #10 then
        begin
          Advance;
          Inc(FiLine);
          FiCol := 1;
          objSB.Append(#10);
        end
        else
          objSB.Append(Advance);
      end;
      if not AtEnd then
        objSB.Append(Advance); // }
      Result := MakeToken(dtkCompilerDir, objSB.ToString);
    end
    else
    begin
      // Block comment: read until }
      while not AtEnd and (CurrentChar <> '}') do
      begin
        if CurrentChar = #13 then
        begin
          Advance;
          if CurrentChar = #10 then
            Advance;
          Inc(FiLine);
          FiCol := 1;
          objSB.Append(#10);
        end
        else if CurrentChar = #10 then
        begin
          Advance;
          Inc(FiLine);
          FiCol := 1;
          objSB.Append(#10);
        end
        else
          objSB.Append(Advance);
      end;
      if not AtEnd then
        objSB.Append(Advance); // }
      Result := MakeToken(dtkBlockComment, objSB.ToString);
    end;
  finally
    objSB.Free;
  end;
end;

function TDelphiLexer.ReadParenStarComment: TDelphiToken;
var
  objSB: TStringBuilder;
begin
  objSB := TStringBuilder.Create;
  try
    objSB.Append(Advance); // (
    objSB.Append(Advance); // *
    while not AtEnd do
    begin
      if (CurrentChar = '*') and (PeekChar(1) = ')') then
      begin
        objSB.Append(Advance); // *
        objSB.Append(Advance); // )
        Break;
      end
      else if CurrentChar = #13 then
      begin
        Advance;
        if CurrentChar = #10 then
          Advance;
        Inc(FiLine);
        FiCol := 1;
        objSB.Append(#10);
      end
      else if CurrentChar = #10 then
      begin
        Advance;
        Inc(FiLine);
        FiCol := 1;
        objSB.Append(#10);
      end
      else
        objSB.Append(Advance);
    end;
    Result := MakeToken(dtkBlockComment, objSB.ToString);
  finally
    objSB.Free;
  end;
end;

function TDelphiLexer.ReadWhitespace: TDelphiToken;
var
  objSB: TStringBuilder;
begin
  objSB := TStringBuilder.Create;
  try
    while not AtEnd and CharInSet(CurrentChar, [' ', #9]) do
      objSB.Append(Advance);
    Result := MakeToken(dtkWhitespace, objSB.ToString);
  finally
    objSB.Free;
  end;
end;

function TDelphiLexer.ReadNewline: TDelphiToken;
var
  strNl: string;
begin
  strNl := '';
  if CurrentChar = #13 then
  begin
    strNl := strNl + Advance;
    if CurrentChar = #10 then
      strNl := strNl + Advance;
  end
  else
    strNl := strNl + Advance; // #10
  Inc(FiLine);
  FiCol := 1;
  Result := MakeToken(dtkNewline, strNl);
end;

function TDelphiLexer.Tokenize(const strSource: string): TList<TDelphiToken>;
var
  objList: TList<TDelphiToken>;
  objTok: TDelphiToken;
  chCur: Char;
begin
  FstrSource := strSource;
  FiPos := 1;
  FiLen := Length(strSource);
  FiLine := 1;
  FiCol := 1;

  objList := TList<TDelphiToken>.Create;

  while not AtEnd do
  begin
    chCur := CurrentChar;

    case chCur of
      ' ', #9:
        objList.Add(ReadWhitespace);

      #13, #10:
        objList.Add(ReadNewline);

      '''':
        objList.Add(ReadString);

      '#':
        objList.Add(ReadCharLiteral);

      '$':
        objList.Add(ReadNumber);

      '0'..'9':
        objList.Add(ReadNumber);

      'A'..'Z', 'a'..'z', '_':
        objList.Add(ReadIdentOrKeyword);

      '{':
        objList.Add(ReadBraceComment);

      '(':
        begin
          if PeekChar(1) = '*' then
            objList.Add(ReadParenStarComment)
          else
          begin
            Advance;
            objList.Add(MakeToken(dtkOpenParen, '('));
          end;
        end;

      ')':
        begin
          Advance;
          objList.Add(MakeToken(dtkCloseParen, ')'));
        end;

      '[':
        begin
          Advance;
          objList.Add(MakeToken(dtkOpenBracket, '['));
        end;

      ']':
        begin
          Advance;
          objList.Add(MakeToken(dtkCloseBracket, ']'));
        end;

      ':':
        begin
          Advance;
          if CurrentChar = '=' then
          begin
            Advance;
            objList.Add(MakeToken(dtkAssign, ':='));
          end
          else
            objList.Add(MakeToken(dtkColon, ':'));
        end;

      ';':
        begin
          Advance;
          objList.Add(MakeToken(dtkSemicolon, ';'));
        end;

      ',':
        begin
          Advance;
          objList.Add(MakeToken(dtkComma, ','));
        end;

      '.':
        begin
          Advance;
          if CurrentChar = '.' then
          begin
            Advance;
            objList.Add(MakeToken(dtkDotDot, '..'));
          end
          else
            objList.Add(MakeToken(dtkDot, '.'));
        end;

      '@':
        begin
          Advance;
          objList.Add(MakeToken(dtkAt, '@'));
        end;

      '^':
        begin
          Advance;
          objList.Add(MakeToken(dtkCaret, '^'));
        end;

      '+':
        begin
          Advance;
          objList.Add(MakeToken(dtkPlus, '+'));
        end;

      '-':
        begin
          Advance;
          objList.Add(MakeToken(dtkMinus, '-'));
        end;

      '*':
        begin
          Advance;
          objList.Add(MakeToken(dtkStar, '*'));
        end;

      '/':
        begin
          if PeekChar(1) = '/' then
            objList.Add(ReadLineComment)
          else
          begin
            Advance;
            objList.Add(MakeToken(dtkSlash, '/'));
          end;
        end;

      '=':
        begin
          Advance;
          objList.Add(MakeToken(dtkEqual, '='));
        end;

      '<':
        begin
          Advance;
          if CurrentChar = '>' then
          begin
            Advance;
            objList.Add(MakeToken(dtkNotEqual, '<>'));
          end
          else if CurrentChar = '=' then
          begin
            Advance;
            objList.Add(MakeToken(dtkLessOrEqual, '<='));
          end
          else
            objList.Add(MakeToken(dtkLess, '<'));
        end;

      '>':
        begin
          Advance;
          if CurrentChar = '=' then
          begin
            Advance;
            objList.Add(MakeToken(dtkGreaterOrEqual, '>='));
          end
          else
            objList.Add(MakeToken(dtkGreater, '>'));
        end;

    else
      // Unknown character — emit as identifier/skip
      Advance;
    end;
  end;

  objTok := MakeToken(dtkEOF, '');
  objList.Add(objTok);

  Result := objList;
end;

end.
