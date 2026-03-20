unit uFormatter.Config.OptionsFrame;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.JSON,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ComCtrls,
  uFormatter.Config;

type
  TfrmFormatterOptionsFrame = class(TFrame)
    lblAuthor: TLabel;
    pgcMain: TPageControl;
    tabEditor: TTabSheet;
    tabIndentation: TTabSheet;
    tabSpaces: TTabSheet;
    tabLineBreaks: TTabSheet;
    tabCapitalization: TTabSheet;
    tabAlignment: TTabSheet;
    // Editor
    lblTabSize: TLabel;
    lblIndentSize: TLabel;
    lblMaxEmptyLines: TLabel;
    edtTabSize: TEdit;
    edtIndentSize: TEdit;
    edtMaxEmptyLines: TEdit;
    chkUseTabs: TCheckBox;
    chkTrimSource: TCheckBox;
    // Indentation
    lblContinuationIndent: TLabel;
    lblDoNotIndentAfter: TLabel;
    chkIndentBlockContents: TCheckBox;
    chkIndentBeginAndEnd: TCheckBox;
    chkIndentFuncBody: TCheckBox;
    chkIndentClassDef: TCheckBox;
    chkIndentCaseContents: TCheckBox;
    chkIndentCaseLabels: TCheckBox;
    chkIndentAsm: TCheckBox;
    chkIndentCompilerDirs: TCheckBox;
    chkIndentBrackets: TCheckBox;
    chkIndentAfterSections: TCheckBox;
    chkIndentInnerFunc: TCheckBox;
    edtContinuationIndent: TEdit;
    edtDoNotIndentAfter: TEdit;
    // Spaces
    lblAssignSpaces: TLabel;
    lblMathOpSpaces: TLabel;
    lblUnaryPreOpSpaces: TLabel;
    lblColonSpaces: TLabel;
    lblCommaSpaces: TLabel;
    lblSemicolonSpaces: TLabel;
    lblSpaceAfterFunction: TLabel;
    lblCommentInlineSpaces: TLabel;
    cmbAssignSpaces: TComboBox;
    cmbMathOpSpaces: TComboBox;
    cmbUnaryPreOpSpaces: TComboBox;
    cmbColonSpaces: TComboBox;
    cmbCommaSpaces: TComboBox;
    cmbSemicolonSpaces: TComboBox;
    chkBracketSpaces: TCheckBox;
    chkSquareBracketSpaces: TCheckBox;
    chkTemplateBracketSpaces: TCheckBox;
    cmbSpaceAfterFunction: TComboBox;
    cmbCommentInlineSpaces: TComboBox;
    // Line Breaks
    lblNewLineAfterUses: TLabel;
    lblNewLineForEachUse: TLabel;
    lblNewLineForEachVarConst: TLabel;
    lblNewLineBeforeBeginControl: TLabel;
    lblNewLineAfterBeginControl: TLabel;
    lblNewLineAfterBeginMethod: TLabel;
    lblNewLineAfterLabel: TLabel;
    cmbNewLineAfterUses: TComboBox;
    cmbNewLineForEachUse: TComboBox;
    cmbNewLineForEachVarConst: TComboBox;
    cmbNewLineBeforeBeginControl: TComboBox;
    cmbNewLineAfterBeginControl: TComboBox;
    cmbNewLineAfterBeginMethod: TComboBox;
    chkNewLineAfterSemicolon: TCheckBox;
    chkNewLineBeforeThen: TCheckBox;
    chkNewLineBetweenElseIf: TCheckBox;
    cmbNewLineAfterLabel: TComboBox;
    // Capitalization
    lblKeywordsCap: TLabel;
    lblCompilerDirsCap: TLabel;
    lblNumbersCap: TLabel;
    lblOtherWordsCap: TLabel;
    cmbKeywordsCap: TComboBox;
    cmbCompilerDirsCap: TComboBox;
    cmbNumbersCap: TComboBox;
    cmbOtherWordsCap: TComboBox;
    // Alignment
    lblAlignMaxColumn: TLabel;
    lblAlignMaxUnalignedLines: TLabel;
    chkAlignAssignments: TCheckBox;
    chkAlignTypeNames: TCheckBox;
    chkAlignConst: TCheckBox;
    chkAlignEndOfLineComments: TCheckBox;
    chkAlignProperties: TCheckBox;
    chkAlignParameterTypes: TCheckBox;
    edtAlignMaxColumn: TEdit;
    edtAlignMaxUnalignedLines: TEdit;
  private
    FobjConfigReader: TFormatterConfig;
    procedure SetCombo(const objCombo: TComboBox; const strValue: string);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure LoadConfig;
    procedure SaveConfig;
  end;

implementation

{$R *.dfm}

{ TfrmFormatterOptionsFrame }

constructor TfrmFormatterOptionsFrame.Create(AOwner: TComponent);
var
  strConfigPath: string;
begin
  inherited Create(AOwner);
  Font.Assign(Screen.MenuFont);
  strConfigPath := ExtractFilePath(GetModuleName(HInstance)) + 'Formatter.config';
  FobjConfigReader := TFormatterConfig.Create(strConfigPath);
  FobjConfigReader.Load;
  LoadConfig;
end;

destructor TfrmFormatterOptionsFrame.Destroy;
begin
  FobjConfigReader.Free;
  inherited;
end;

procedure TfrmFormatterOptionsFrame.SetCombo(const objCombo: TComboBox;
  const strValue: string);
var
  iIdx: Integer;
begin
  iIdx := objCombo.Items.IndexOf(strValue);
  if iIdx >= 0 then
    objCombo.ItemIndex := iIdx
  else if objCombo.Items.Count > 0 then
    objCombo.ItemIndex := 0;
end;

procedure TfrmFormatterOptionsFrame.LoadConfig;
var
  objCfg: TDelphiFormatterConfig;
begin
  Font.Assign(Screen.MenuFont);
  FobjConfigReader.Load;
  objCfg := FobjConfigReader.DelphiConfig;

  // Editor
  edtTabSize.Text          := IntToStr(objCfg.iTabSize);
  edtIndentSize.Text       := IntToStr(objCfg.iIndentSize);
  edtMaxEmptyLines.Text    := IntToStr(objCfg.iMaxNumOfEmptyLines);
  chkUseTabs.Checked       := objCfg.bUseTabs;
  chkTrimSource.Checked    := objCfg.bTrimSource;

  // Indentation
  chkIndentBlockContents.Checked  := objCfg.bIndentBlockContents;
  chkIndentBeginAndEnd.Checked    := objCfg.bIndentBeginAndEnd;
  chkIndentFuncBody.Checked       := objCfg.bIndentFunctionImplementationBody;
  chkIndentClassDef.Checked       := objCfg.bIndentClassDefinitionBody;
  chkIndentCaseContents.Checked   := objCfg.bIndentCaseContents;
  chkIndentCaseLabels.Checked     := objCfg.bIndentCaseLabels;
  chkIndentAsm.Checked            := objCfg.bIndentAsm;
  chkIndentCompilerDirs.Checked   := objCfg.bIndentCompilerDirectives;
  chkIndentBrackets.Checked       := objCfg.bIndentBrackets;
  chkIndentAfterSections.Checked  := objCfg.bIndentAfterSections;
  chkIndentInnerFunc.Checked      := objCfg.bIndentInnerFunctionImplementation;
  edtContinuationIndent.Text      := IntToStr(objCfg.iContinuationIndent);
  edtDoNotIndentAfter.Text        := IntToStr(objCfg.iDoNotIndentAfterPos);

  // Spaces
  SetCombo(cmbAssignSpaces,       objCfg.strAssignSpaces);
  SetCombo(cmbMathOpSpaces,       objCfg.strMathOperatorSpaces);
  SetCombo(cmbUnaryPreOpSpaces,   objCfg.strUnaryPreOperatorSpaces);
  SetCombo(cmbColonSpaces,        objCfg.strColonSpaces);
  SetCombo(cmbCommaSpaces,        objCfg.strCommaSpaces);
  SetCombo(cmbSemicolonSpaces,    objCfg.strSemicolonSpaces);
  chkBracketSpaces.Checked        := objCfg.bBracketSpaces;
  chkSquareBracketSpaces.Checked  := objCfg.bSquareBracketSpaces;
  chkTemplateBracketSpaces.Checked := objCfg.bTemplateBracketSpaces;
  SetCombo(cmbSpaceAfterFunction,  objCfg.strSpaceAfterFunction);
  SetCombo(cmbCommentInlineSpaces, objCfg.strCommentStartInlineSpaces);

  // Line Breaks
  SetCombo(cmbNewLineAfterUses,          objCfg.strNewLineAfterUses);
  SetCombo(cmbNewLineForEachUse,         objCfg.strNewLineForEachUseElement);
  SetCombo(cmbNewLineForEachVarConst,    objCfg.strNewLineForEachVarAndConstElement);
  SetCombo(cmbNewLineBeforeBeginControl, objCfg.strNewLineBeforeBeginInControlBlock);
  SetCombo(cmbNewLineAfterBeginControl,  objCfg.strNewLineAfterBeginInControlBlock);
  SetCombo(cmbNewLineAfterBeginMethod,   objCfg.strNewLineAfterBeginInMethodDefinition);
  chkNewLineAfterSemicolon.Checked  := objCfg.bNewLineAfterSemicolon;
  chkNewLineBeforeThen.Checked      := objCfg.bNewLineBeforeThen;
  chkNewLineBetweenElseIf.Checked   := objCfg.bNewLineBetweenElseAndIf;
  SetCombo(cmbNewLineAfterLabel, objCfg.strNewLineAfterLabel);

  // Capitalization
  SetCombo(cmbKeywordsCap,      objCfg.strKeywordsCapitalization);
  SetCombo(cmbCompilerDirsCap,  objCfg.strCompilerDirectivesCapitalization);
  SetCombo(cmbNumbersCap,       objCfg.strNumbersCapitalization);
  SetCombo(cmbOtherWordsCap,    objCfg.strOtherWordsCapitalization);

  // Alignment
  chkAlignAssignments.Checked       := objCfg.bAlignAssignments;
  chkAlignTypeNames.Checked         := objCfg.bAlignTypeNames;
  chkAlignConst.Checked             := objCfg.bAlignConst;
  chkAlignEndOfLineComments.Checked := objCfg.bAlignEndOfLineComments;
  chkAlignProperties.Checked        := objCfg.bAlignProperties;
  chkAlignParameterTypes.Checked    := objCfg.bAlignParameterTypes;
  edtAlignMaxColumn.Text            := IntToStr(objCfg.iAlignMaxColumn);
  edtAlignMaxUnalignedLines.Text    := IntToStr(objCfg.iAlignMaxUnalignedLines);
end;

procedure TfrmFormatterOptionsFrame.SaveConfig;
var
  objJson: TJSONObject;
begin
  objJson := TJSONObject.Create;
  try
    // Editor
    objJson.AddPair('TabSize',         TJSONNumber.Create(StrToIntDef(edtTabSize.Text, 4)));
    objJson.AddPair('IndentSize',      TJSONNumber.Create(StrToIntDef(edtIndentSize.Text, 2)));
    objJson.AddPair('MaxNumOfEmptyLines', TJSONNumber.Create(StrToIntDef(edtMaxEmptyLines.Text, 2)));
    objJson.AddPair('UseTabs',         TJSONBool.Create(chkUseTabs.Checked));
    objJson.AddPair('TrimSource',      TJSONBool.Create(chkTrimSource.Checked));

    // Indentation
    objJson.AddPair('IndentBlockContents',               TJSONBool.Create(chkIndentBlockContents.Checked));
    objJson.AddPair('IndentBeginAndEnd',                 TJSONBool.Create(chkIndentBeginAndEnd.Checked));
    objJson.AddPair('IndentFunctionImplementationBody',  TJSONBool.Create(chkIndentFuncBody.Checked));
    objJson.AddPair('IndentClassDefinitionBody',         TJSONBool.Create(chkIndentClassDef.Checked));
    objJson.AddPair('IndentCaseContents',                TJSONBool.Create(chkIndentCaseContents.Checked));
    objJson.AddPair('IndentCaseLabels',                  TJSONBool.Create(chkIndentCaseLabels.Checked));
    objJson.AddPair('IndentAsm',                         TJSONBool.Create(chkIndentAsm.Checked));
    objJson.AddPair('IndentCompilerDirectives',          TJSONBool.Create(chkIndentCompilerDirs.Checked));
    objJson.AddPair('IndentBrackets',                    TJSONBool.Create(chkIndentBrackets.Checked));
    objJson.AddPair('IndentAfterSections',               TJSONBool.Create(chkIndentAfterSections.Checked));
    objJson.AddPair('IndentInnerFunctionImplementation', TJSONBool.Create(chkIndentInnerFunc.Checked));
    objJson.AddPair('ContinuationIndent',  TJSONNumber.Create(StrToIntDef(edtContinuationIndent.Text, 0)));
    objJson.AddPair('DoNotIndentAfterPos', TJSONNumber.Create(StrToIntDef(edtDoNotIndentAfter.Text, 0)));

    // Spaces
    objJson.AddPair('AssignSpaces',           cmbAssignSpaces.Text);
    objJson.AddPair('MathOperatorSpaces',     cmbMathOpSpaces.Text);
    objJson.AddPair('UnaryPreOperatorSpaces', cmbUnaryPreOpSpaces.Text);
    objJson.AddPair('ColonSpaces',            cmbColonSpaces.Text);
    objJson.AddPair('CommaSpaces',            cmbCommaSpaces.Text);
    objJson.AddPair('SemicolonSpaces',        cmbSemicolonSpaces.Text);
    objJson.AddPair('BracketSpaces',          TJSONBool.Create(chkBracketSpaces.Checked));
    objJson.AddPair('SquareBracketSpaces',    TJSONBool.Create(chkSquareBracketSpaces.Checked));
    objJson.AddPair('TemplateBracketSpaces',  TJSONBool.Create(chkTemplateBracketSpaces.Checked));
    objJson.AddPair('SpaceAfterFunction',     cmbSpaceAfterFunction.Text);
    objJson.AddPair('CommentStartInlineSpaces', cmbCommentInlineSpaces.Text);

    // Line Breaks
    objJson.AddPair('NewLineAfterUses',                    cmbNewLineAfterUses.Text);
    objJson.AddPair('NewLineForEachUseElement',            cmbNewLineForEachUse.Text);
    objJson.AddPair('NewLineForEachVarAndConstElement',    cmbNewLineForEachVarConst.Text);
    objJson.AddPair('NewLineBeforeBeginInControlBlock',    cmbNewLineBeforeBeginControl.Text);
    objJson.AddPair('NewLineAfterBeginInControlBlock',     cmbNewLineAfterBeginControl.Text);
    objJson.AddPair('NewLineAfterBeginInMethodDefinition', cmbNewLineAfterBeginMethod.Text);
    objJson.AddPair('NewLineAfterSemicolon',  TJSONBool.Create(chkNewLineAfterSemicolon.Checked));
    objJson.AddPair('NewLineBeforeThen',      TJSONBool.Create(chkNewLineBeforeThen.Checked));
    objJson.AddPair('NewLineBetweenElseAndIf', TJSONBool.Create(chkNewLineBetweenElseIf.Checked));
    objJson.AddPair('NewLineAfterLabel',      cmbNewLineAfterLabel.Text);

    // Capitalization
    objJson.AddPair('KeywordsCapitalization',            cmbKeywordsCap.Text);
    objJson.AddPair('CompilerDirectivesCapitalization',  cmbCompilerDirsCap.Text);
    objJson.AddPair('NumbersCapitalization',             cmbNumbersCap.Text);
    objJson.AddPair('OtherWordsCapitalization',          cmbOtherWordsCap.Text);

    // Alignment
    objJson.AddPair('AlignAssignments',         TJSONBool.Create(chkAlignAssignments.Checked));
    objJson.AddPair('AlignTypeNames',           TJSONBool.Create(chkAlignTypeNames.Checked));
    objJson.AddPair('AlignConst',               TJSONBool.Create(chkAlignConst.Checked));
    objJson.AddPair('AlignEndOfLineComments',   TJSONBool.Create(chkAlignEndOfLineComments.Checked));
    objJson.AddPair('AlignProperties',          TJSONBool.Create(chkAlignProperties.Checked));
    objJson.AddPair('AlignParameterTypes',      TJSONBool.Create(chkAlignParameterTypes.Checked));
    objJson.AddPair('AlignMaxColumn',       TJSONNumber.Create(StrToIntDef(edtAlignMaxColumn.Text, 80)));
    objJson.AddPair('AlignMaxUnalignedLines', TJSONNumber.Create(StrToIntDef(edtAlignMaxUnalignedLines.Text, 4)));

    FobjConfigReader.FromJson(objJson);
    FobjConfigReader.Save;
  finally
    objJson.Free;
  end;
end;

end.