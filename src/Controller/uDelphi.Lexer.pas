unit uDelphi.Lexer;

interface

uses
  System.SysUtils, System.Generics.Collections, System.Character;

type
  TDelphiTokenKind = (
    dtkEOF, dtkIdentifier, dtkKeyword, dtkInteger, dtkFloat, dtkHexNumber,
    dtkString, dtkCharLiteral, dtkAssign, dtkPlus, dtkMinus, dtkStar, dtkSlash,
    dtkEqual, dtkNotEqual, dtkLess, dtkGreater, dtkLessOrEqual, dtkGreaterOrEqual,
    dtkColon, dtkComma, dtkSemicolon, dtkOpenParen, dtkCloseParen, dtkOpenBracket,
    dtkCloseBracket, dtkDot, dtkDotDot, dtkAt, dtkCaret, dtkLineComment,
    dtkBlockComment, dtkCompilerDir, dtkWhitespace, dtkNewline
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
    FiLine: Integer;
    FiCol: Integer;
    function CurrentChar: Char;
    function PeekChar(iOffset: Integer = 1): Char;
    procedure Advance;
    function IsAtEnd: Boolean;
    function Match(const cExpected: Char): Boolean;
    function ReadIdentifierOrKeyword: TDelphiToken;
    function ReadNumber: TDelphiToken;
    function ReadString: TDelphiToken;
    function ReadCharLiteral: TDelphiToken;
    function ReadLineComment: TDelphiToken;
    function ReadBlockCommentOrCompilerDir(cEnd: Char): TDelphiToken;
    function CreateToken(Kind: TDelphiTokenKind; const Value: string): TDelphiToken;
    function NextToken: TDelphiToken;
  public
    constructor Create;
    function Tokenize(const strSource: string): TList<TDelphiToken>;
  end;

implementation

const
  Keywords: array[0..112] of string = (
    'and', 'array', 'as', 'asm', 'begin', 'case', 'class', 'const', 'constructor',
    'destructor', 'dispinterface', 'div', 'do', 'downto', 'else', 'end', 'except',
    'exports', 'file', 'finalization', 'finally', 'for', 'function', 'goto', 'if',
    'implementation', 'in', 'inherited', 'initialization', 'inline', 'interface',
    'is', 'label', 'library', 'mod', 'nil', 'not', 'object', 'of', 'or', 'out',
    'packed', 'procedure', 'program', 'property', 'raise', 'record', 'repeat',
    'resourcestring', 'set', 'shl', 'shr', 'string', 'then', 'threadvar', 'to',
    'try', 'type', 'unit', 'until', 'uses', 'var', 'while', 'with', 'xor',
    'absolute', 'abstract', 'assembler', 'automated', 'cdecl', 'contains',
    'default', 'delayed', 'deprecated', 'dispid', 'dynamic', 'export', 'external',
    'far', 'forward', 'implements', 'index', 'local', 'message', 'name', 'near',
    'nodefault', 'overload', 'override', 'package', 'pascal', 'platform', 'private',
    'protected', 'public', 'published', 'read', 'readonly', 'register', 'reintroduce',
    'requires', 'resident', 'safecall', 'stdcall', 'stored', 'strict', 'varargs',
    'virtual', 'write', 'writeonly', 'final', 'sealed', 'static'
  );

function IsKeyword(const strVal: string): Boolean;
var
  strKwd: string;
begin
  for strKwd in Keywords do
  begin
    if SameText(strVal, strKwd) then
      Exit(True);
  end;
  Result := False;
end;

constructor TDelphiLexer.Create;
begin
end;

function TDelphiLexer.CurrentChar: Char;
begin
  if IsAtEnd then
    Result := #0
  else
    Result := FstrSource[FiPos];
end;

function TDelphiLexer.PeekChar(iOffset: Integer): Char;
var
  iIdx: Integer;
begin
  iIdx := FiPos + iOffset;
  if (iIdx < 1) or (iIdx > Length(FstrSource)) then
    Result := #0
  else
    Result := FstrSource[iIdx];
end;

procedure TDelphiLexer.Advance;
begin
  if not IsAtEnd then
  begin
    if CurrentChar = #10 then
    begin
      Inc(FiLine);
      FiCol := 1;
    end
    else
    begin
      Inc(FiCol);
    end;
    Inc(FiPos);
  end;
end;

function TDelphiLexer.IsAtEnd: Boolean;
begin
  Result := FiPos > Length(FstrSource);
end;

function TDelphiLexer.Match(const cExpected: Char): Boolean;
begin
  if IsAtEnd or (CurrentChar <> cExpected) then
    Exit(False);
  Advance;
  Result := True;
end;

function TDelphiLexer.CreateToken(Kind: TDelphiTokenKind; const Value: string): TDelphiToken;
begin
  Result.Kind := Kind;
  Result.Value := Value;
  Result.Line := FiLine;
  Result.Col := FiCol - Length(Value); // Approximate start col
end;

function TDelphiLexer.ReadIdentifierOrKeyword: TDelphiToken;
var
  strVal: string;
begin
  strVal := '';
  while not IsAtEnd and (CurrentChar.IsLetterOrDigit or (CurrentChar = '_')) do
  begin
    strVal := strVal + CurrentChar;
    Advance;
  end;

  if IsKeyword(strVal) then
    Result := CreateToken(dtkKeyword, strVal)
  else
    Result := CreateToken(dtkIdentifier, strVal);
end;

function TDelphiLexer.ReadNumber: TDelphiToken;
var
  strVal: string;
  bIsFloat: Boolean;
begin
  strVal := '';
  bIsFloat := False;

  if CurrentChar = '$' then
  begin
    strVal := '$';
    Advance;
    while not IsAtEnd and (CurrentChar.IsLetterOrDigit) do
    begin
      strVal := strVal + CurrentChar;
      Advance;
    end;
    Result := CreateToken(dtkHexNumber, strVal);
    Exit;
  end;

  while not IsAtEnd and CurrentChar.IsDigit do
  begin
    strVal := strVal + CurrentChar;
    Advance;
  end;

  if (CurrentChar = '.') and (PeekChar(1) <> '.') and PeekChar(1).IsDigit then
  begin
    bIsFloat := True;
    strVal := strVal + '.';
    Advance;
    while not IsAtEnd and CurrentChar.IsDigit do
    begin
      strVal := strVal + CurrentChar;
      Advance;
    end;
  end;

  if (CurrentChar = 'e') or (CurrentChar = 'E') then
  begin
    bIsFloat := True;
    strVal := strVal + CurrentChar;
    Advance;
    if (CurrentChar = '+') or (CurrentChar = '-') then
    begin
      strVal := strVal + CurrentChar;
      Advance;
    end;
    while not IsAtEnd and CurrentChar.IsDigit do
    begin
      strVal := strVal + CurrentChar;
      Advance;
    end;
  end;

  if bIsFloat then
    Result := CreateToken(dtkFloat, strVal)
  else
    Result := CreateToken(dtkInteger, strVal);
end;

function TDelphiLexer.ReadString: TDelphiToken;
var
  strVal: string;
begin
  strVal := '''';
  Advance;
  while not IsAtEnd do
  begin
    if CurrentChar = '''' then
    begin
      strVal := strVal + '''';
      Advance;
      if CurrentChar = '''' then
      begin
        strVal := strVal + '''';
        Advance;
      end
      else
        Break;
    end
    else
    begin
      strVal := strVal + CurrentChar;
      Advance;
    end;
  end;
  Result := CreateToken(dtkString, strVal);
end;

function TDelphiLexer.ReadCharLiteral: TDelphiToken;
var
  strVal: string;
begin
  strVal := '#';
  Advance;
  if CurrentChar = '$' then
  begin
    strVal := strVal + '$';
    Advance;
    while not IsAtEnd and CurrentChar.IsLetterOrDigit do
    begin
      strVal := strVal + CurrentChar;
      Advance;
    end;
  end
  else
  begin
    while not IsAtEnd and CurrentChar.IsDigit do
    begin
      strVal := strVal + CurrentChar;
      Advance;
    end;
  end;
  Result := CreateToken(dtkCharLiteral, strVal);
end;

function TDelphiLexer.ReadLineComment: TDelphiToken;
var
  strVal: string;
begin
  strVal := '//';
  Advance; // /
  Advance; // /
  while not IsAtEnd and (CurrentChar <> #13) and (CurrentChar <> #10) do
  begin
    strVal := strVal + CurrentChar;
    Advance;
  end;
  Result := CreateToken(dtkLineComment, strVal);
end;

function TDelphiLexer.ReadBlockCommentOrCompilerDir(cEnd: Char): TDelphiToken;
var
  strVal: string;
  bIsCompilerDir: Boolean;
begin
  strVal := CurrentChar;
  Advance;
  bIsCompilerDir := (CurrentChar = '$');
  while not IsAtEnd do
  begin
    if (cEnd = ')') and (CurrentChar = '*') and (PeekChar(1) = ')') then
    begin
      strVal := strVal + '*)';
      Advance;
      Advance;
      Break;
    end
    else if (cEnd = '}') and (CurrentChar = '}') then
    begin
      strVal := strVal + '}';
      Advance;
      Break;
    end
    else
    begin
      strVal := strVal + CurrentChar;
      Advance;
    end;
  end;

  if bIsCompilerDir then
    Result := CreateToken(dtkCompilerDir, strVal)
  else
    Result := CreateToken(dtkBlockComment, strVal);
end;

function TDelphiLexer.NextToken: TDelphiToken;
var
  c: Char;
  strWs: string;
begin
  if IsAtEnd then
    Exit(CreateToken(dtkEOF, ''));

  c := CurrentChar;

  if c = #13 then
  begin
    Advance;
    if CurrentChar = #10 then
      Advance;
    Exit(CreateToken(dtkNewline, sLineBreak));
  end;

  if c = #10 then
  begin
    Advance;
    Exit(CreateToken(dtkNewline, #10));
  end;

  if c.IsWhiteSpace then
  begin
    strWs := '';
    while not IsAtEnd and CurrentChar.IsWhiteSpace and (CurrentChar <> #13) and (CurrentChar <> #10) do
    begin
      strWs := strWs + CurrentChar;
      Advance;
    end;
    Exit(CreateToken(dtkWhitespace, strWs));
  end;

  if c.IsLetter or (c = '_') then
    Exit(ReadIdentifierOrKeyword);

  if c.IsDigit or (c = '$') then
    Exit(ReadNumber);

  if c = '''' then
    Exit(ReadString);

  if c = '#' then
    Exit(ReadCharLiteral);

  case c of
    ':':
      begin
        Advance;
        if Match('=') then
          Exit(CreateToken(dtkAssign, ':='))
        else
          Exit(CreateToken(dtkColon, ':'));
      end;
    '<':
      begin
        Advance;
        if Match('=') then
          Exit(CreateToken(dtkLessOrEqual, '<='))
        else if Match('>') then
          Exit(CreateToken(dtkNotEqual, '<>'))
        else
          Exit(CreateToken(dtkLess, '<'));
      end;
    '>':
      begin
        Advance;
        if Match('=') then
          Exit(CreateToken(dtkGreaterOrEqual, '>='))
        else
          Exit(CreateToken(dtkGreater, '>'));
      end;
    '.':
      begin
        Advance;
        if Match('.') then
          Exit(CreateToken(dtkDotDot, '..'))
        else
          Exit(CreateToken(dtkDot, '.'));
      end;
    '/':
      begin
        if PeekChar(1) = '/' then
          Exit(ReadLineComment)
        else
        begin
          Advance;
          Exit(CreateToken(dtkSlash, '/'));
        end;
      end;
    '(':
      begin
        if PeekChar(1) = '*' then
          Exit(ReadBlockCommentOrCompilerDir(')'))
        else
        begin
          Advance;
          Exit(CreateToken(dtkOpenParen, '('));
        end;
      end;
    '{':
      Exit(ReadBlockCommentOrCompilerDir('}'));
    ')': begin Advance; Exit(CreateToken(dtkCloseParen, ')')); end;
    '+': begin Advance; Exit(CreateToken(dtkPlus, '+')); end;
    '-': begin Advance; Exit(CreateToken(dtkMinus, '-')); end;
    '*': begin Advance; Exit(CreateToken(dtkStar, '*')); end;
    '=': begin Advance; Exit(CreateToken(dtkEqual, '=')); end;
    ',': begin Advance; Exit(CreateToken(dtkComma, ',')); end;
    ';': begin Advance; Exit(CreateToken(dtkSemicolon, ';')); end;
    '[': begin Advance; Exit(CreateToken(dtkOpenBracket, '[')); end;
    ']': begin Advance; Exit(CreateToken(dtkCloseBracket, ']')); end;
    '@': begin Advance; Exit(CreateToken(dtkAt, '@')); end;
    '^': begin Advance; Exit(CreateToken(dtkCaret, '^')); end;
  else
    begin
      Advance;
      Exit(CreateToken(dtkEOF, '')); // Unknown fallback
    end;
  end;
end;

function TDelphiLexer.Tokenize(const strSource: string): TList<TDelphiToken>;
var
  objToken: TDelphiToken;
begin
  FstrSource := strSource;
  FiPos := 1;
  FiLine := 1;
  FiCol := 1;
  Result := TList<TDelphiToken>.Create;
  repeat
    objToken := NextToken;
    Result.Add(objToken);
  until objToken.Kind = dtkEOF;
end;

end.