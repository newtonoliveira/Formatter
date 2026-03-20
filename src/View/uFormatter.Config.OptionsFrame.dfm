object frmFormatterOptionsFrame: TfrmFormatterOptionsFrame
  Left = 0
  Top = 0
  Width = 620
  Height = 500
  TabOrder = 0
  object lblAuthor: TLabel
    Left = 0
    Top = 480
    Width = 620
    Height = 20
    Align = alBottom
    Alignment = taCenter
    AutoSize = False
    Caption = 'Newton Michel de Oliveira - www.newtonmoliveira.inf.br'
  end
  object pgcMain: TPageControl
    Left = 0
    Top = 0
    Width = 620
    Height = 480
    Align = alClient
    TabOrder = 0
    object tabEditor: TTabSheet
      Caption = 'Editor'
      object lblTabSize: TLabel
        Left = 8
        Top = 15
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Tab size (columns)'
      end
      object lblIndentSize: TLabel
        Left = 8
        Top = 41
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Indentation size (columns)'
      end
      object lblMaxEmptyLines: TLabel
        Left = 8
        Top = 67
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Maximum consecutive empty lines'
      end
      object edtTabSize: TEdit
        Left = 312
        Top = 12
        Width = 60
        Height = 21
        TabOrder = 0
        Text = '4'
      end
      object edtIndentSize: TEdit
        Left = 312
        Top = 38
        Width = 60
        Height = 21
        TabOrder = 1
        Text = '2'
      end
      object edtMaxEmptyLines: TEdit
        Left = 312
        Top = 64
        Width = 60
        Height = 21
        TabOrder = 2
        Text = '2'
      end
      object chkUseTabs: TCheckBox
        Left = 8
        Top = 94
        Width = 500
        Height = 17
        Caption = 'Use tabs instead of spaces'
        TabOrder = 3
      end
      object chkTrimSource: TCheckBox
        Left = 8
        Top = 118
        Width = 500
        Height = 17
        Caption = 'Remove trailing spaces from lines'
        TabOrder = 4
      end
    end
    object tabIndentation: TTabSheet
      Caption = 'Indentation'
      object lblContinuationIndent: TLabel
        Left = 8
        Top = 283
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Continuation line extra indent (columns)'
      end
      object lblDoNotIndentAfter: TLabel
        Left = 8
        Top = 309
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Do not indent after column (0 = always indent)'
      end
      object chkIndentBlockContents: TCheckBox
        Left = 8
        Top = 12
        Width = 500
        Height = 17
        Caption = 'Indent begin/end block contents'
        TabOrder = 0
      end
      object chkIndentBeginAndEnd: TCheckBox
        Left = 8
        Top = 36
        Width = 500
        Height = 17
        Caption = 'Indent begin and end keywords'
        TabOrder = 1
      end
      object chkIndentFuncBody: TCheckBox
        Left = 8
        Top = 60
        Width = 500
        Height = 17
        Caption = 'Indent function/procedure implementation body'
        TabOrder = 2
      end
      object chkIndentClassDef: TCheckBox
        Left = 8
        Top = 84
        Width = 500
        Height = 17
        Caption = 'Indent class/record definition body'
        TabOrder = 3
      end
      object chkIndentCaseContents: TCheckBox
        Left = 8
        Top = 108
        Width = 500
        Height = 17
        Caption = 'Indent case block contents'
        TabOrder = 4
      end
      object chkIndentCaseLabels: TCheckBox
        Left = 8
        Top = 132
        Width = 500
        Height = 17
        Caption = 'Indent case labels'
        TabOrder = 5
      end
      object chkIndentAsm: TCheckBox
        Left = 8
        Top = 156
        Width = 500
        Height = 17
        Caption = 'Indent asm blocks'
        TabOrder = 6
      end
      object chkIndentCompilerDirs: TCheckBox
        Left = 8
        Top = 180
        Width = 500
        Height = 17
        Caption = 'Indent compiler directives ({$...})'
        TabOrder = 7
      end
      object chkIndentBrackets: TCheckBox
        Left = 8
        Top = 204
        Width = 500
        Height = 17
        Caption = 'Indent parentheses contents'
        TabOrder = 8
      end
      object chkIndentAfterSections: TCheckBox
        Left = 8
        Top = 228
        Width = 500
        Height = 17
        Caption = 'Indent after sections (interface / implementation)'
        TabOrder = 9
      end
      object chkIndentInnerFunc: TCheckBox
        Left = 8
        Top = 252
        Width = 500
        Height = 17
        Caption = 'Indent inner (nested) functions/procedures'
        TabOrder = 10
      end
      object edtContinuationIndent: TEdit
        Left = 312
        Top = 280
        Width = 60
        Height = 21
        TabOrder = 11
        Text = '0'
      end
      object edtDoNotIndentAfter: TEdit
        Left = 312
        Top = 306
        Width = 60
        Height = 21
        TabOrder = 12
        Text = '0'
      end
    end
    object tabSpaces: TTabSheet
      Caption = 'Spaces'
      object lblAssignSpaces: TLabel
        Left = 8
        Top = 15
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Spaces around assignment operator (:=)'
      end
      object lblMathOpSpaces: TLabel
        Left = 8
        Top = 41
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Spaces around math operators (+, -, *, /)'
      end
      object lblUnaryPreOpSpaces: TLabel
        Left = 8
        Top = 67
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Spaces around unary prefix operators (not, -)'
      end
      object lblColonSpaces: TLabel
        Left = 8
        Top = 93
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Spaces around colon (:)'
      end
      object lblCommaSpaces: TLabel
        Left = 8
        Top = 119
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Spaces around comma (,)'
      end
      object lblSemicolonSpaces: TLabel
        Left = 8
        Top = 145
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Spaces around semicolon (;)'
      end
      object lblSpaceAfterFunction: TLabel
        Left = 8
        Top = 249
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Space between function name and parentheses'
      end
      object lblCommentInlineSpaces: TLabel
        Left = 8
        Top = 275
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Inline comment spacing'
      end
      object cmbAssignSpaces: TComboBox
        Left = 312
        Top = 12
        Width = 160
        Height = 21
        Style = csDropDownList
        TabOrder = 0
        Items.Strings = (
          'BeforeAndAfter'
          'BeforeOnly'
          'AfterOnly'
          'None')
      end
      object cmbMathOpSpaces: TComboBox
        Left = 312
        Top = 38
        Width = 160
        Height = 21
        Style = csDropDownList
        TabOrder = 1
        Items.Strings = (
          'BeforeAndAfter'
          'BeforeOnly'
          'AfterOnly'
          'None')
      end
      object cmbUnaryPreOpSpaces: TComboBox
        Left = 312
        Top = 64
        Width = 160
        Height = 21
        Style = csDropDownList
        TabOrder = 2
        Items.Strings = (
          'BeforeAndAfter'
          'BeforeOnly'
          'AfterOnly'
          'None')
      end
      object cmbColonSpaces: TComboBox
        Left = 312
        Top = 90
        Width = 160
        Height = 21
        Style = csDropDownList
        TabOrder = 3
        Items.Strings = (
          'BeforeAndAfter'
          'BeforeOnly'
          'AfterOnly'
          'None')
      end
      object cmbCommaSpaces: TComboBox
        Left = 312
        Top = 116
        Width = 160
        Height = 21
        Style = csDropDownList
        TabOrder = 4
        Items.Strings = (
          'BeforeAndAfter'
          'BeforeOnly'
          'AfterOnly'
          'None')
      end
      object cmbSemicolonSpaces: TComboBox
        Left = 312
        Top = 142
        Width = 160
        Height = 21
        Style = csDropDownList
        TabOrder = 5
        Items.Strings = (
          'BeforeAndAfter'
          'BeforeOnly'
          'AfterOnly'
          'None')
      end
      object chkBracketSpaces: TCheckBox
        Left = 8
        Top = 170
        Width = 500
        Height = 17
        Caption = 'Space inside parentheses ( ... )'
        TabOrder = 6
      end
      object chkSquareBracketSpaces: TCheckBox
        Left = 8
        Top = 194
        Width = 500
        Height = 17
        Caption = 'Space inside square brackets [ ... ]'
        TabOrder = 7
      end
      object chkTemplateBracketSpaces: TCheckBox
        Left = 8
        Top = 218
        Width = 500
        Height = 17
        Caption = 'Space inside generic type brackets < ... >'
        TabOrder = 8
      end
      object cmbSpaceAfterFunction: TComboBox
        Left = 312
        Top = 246
        Width = 80
        Height = 21
        Style = csDropDownList
        TabOrder = 9
        Items.Strings = (
          'Yes'
          'No')
      end
      object cmbCommentInlineSpaces: TComboBox
        Left = 312
        Top = 272
        Width = 160
        Height = 21
        Style = csDropDownList
        TabOrder = 10
        Items.Strings = (
          'BeforeAndAfter'
          'BeforeOnly'
          'AfterOnly'
          'None')
      end
    end
    object tabLineBreaks: TTabSheet
      Caption = 'Line Breaks'
      object lblNewLineAfterUses: TLabel
        Left = 8
        Top = 15
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Blank line after uses section'
      end
      object lblNewLineForEachUse: TLabel
        Left = 8
        Top = 41
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'One unit per line in uses section'
      end
      object lblNewLineForEachVarConst: TLabel
        Left = 8
        Top = 67
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'One variable/constant per line'
      end
      object lblNewLineBeforeBeginControl: TLabel
        Left = 8
        Top = 93
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'New line before begin in control blocks (if, for, while...)'
      end
      object lblNewLineAfterBeginControl: TLabel
        Left = 8
        Top = 119
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'New line after begin in control blocks'
      end
      object lblNewLineAfterBeginMethod: TLabel
        Left = 8
        Top = 145
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'New line after begin in methods/functions'
      end
      object lblNewLineAfterLabel: TLabel
        Left = 8
        Top = 249
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'New line after label (goto label:)'
      end
      object cmbNewLineAfterUses: TComboBox
        Left = 312
        Top = 12
        Width = 80
        Height = 21
        Style = csDropDownList
        TabOrder = 0
        Items.Strings = (
          'Yes'
          'No'
          'AsIs')
      end
      object cmbNewLineForEachUse: TComboBox
        Left = 312
        Top = 38
        Width = 80
        Height = 21
        Style = csDropDownList
        TabOrder = 1
        Items.Strings = (
          'Yes'
          'No'
          'AsIs')
      end
      object cmbNewLineForEachVarConst: TComboBox
        Left = 312
        Top = 64
        Width = 80
        Height = 21
        Style = csDropDownList
        TabOrder = 2
        Items.Strings = (
          'Yes'
          'No'
          'AsIs')
      end
      object cmbNewLineBeforeBeginControl: TComboBox
        Left = 312
        Top = 90
        Width = 80
        Height = 21
        Style = csDropDownList
        TabOrder = 3
        Items.Strings = (
          'Yes'
          'No')
      end
      object cmbNewLineAfterBeginControl: TComboBox
        Left = 312
        Top = 116
        Width = 80
        Height = 21
        Style = csDropDownList
        TabOrder = 4
        Items.Strings = (
          'Yes'
          'No')
      end
      object cmbNewLineAfterBeginMethod: TComboBox
        Left = 312
        Top = 142
        Width = 80
        Height = 21
        Style = csDropDownList
        TabOrder = 5
        Items.Strings = (
          'Yes'
          'No')
      end
      object chkNewLineAfterSemicolon: TCheckBox
        Left = 8
        Top = 170
        Width = 500
        Height = 17
        Caption = 'New line after semicolon (;)'
        TabOrder = 6
      end
      object chkNewLineBeforeThen: TCheckBox
        Left = 8
        Top = 194
        Width = 500
        Height = 17
        Caption = 'New line before then'
        TabOrder = 7
      end
      object chkNewLineBetweenElseIf: TCheckBox
        Left = 8
        Top = 218
        Width = 500
        Height = 17
        Caption = 'New line between else and if (separate else if)'
        TabOrder = 8
      end
      object cmbNewLineAfterLabel: TComboBox
        Left = 312
        Top = 246
        Width = 80
        Height = 21
        Style = csDropDownList
        TabOrder = 9
        Items.Strings = (
          'Yes'
          'No')
      end
    end
    object tabCapitalization: TTabSheet
      Caption = 'Capitalization'
      object lblKeywordsCap: TLabel
        Left = 8
        Top = 15
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Keywords capitalization (begin, end, if...)'
      end
      object lblCompilerDirsCap: TLabel
        Left = 8
        Top = 41
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Compiler directives capitalization ({$IFDEF...})'
      end
      object lblNumbersCap: TLabel
        Left = 8
        Top = 67
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Hex numbers capitalization ($FF, $1A...)'
      end
      object lblOtherWordsCap: TLabel
        Left = 8
        Top = 93
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Other identifiers capitalization'
      end
      object cmbKeywordsCap: TComboBox
        Left = 312
        Top = 12
        Width = 160
        Height = 21
        Style = csDropDownList
        TabOrder = 0
        Items.Strings = (
          'AsIs'
          'UPPERCASE'
          'lowercase'
          'AsFirstOccurence')
      end
      object cmbCompilerDirsCap: TComboBox
        Left = 312
        Top = 38
        Width = 160
        Height = 21
        Style = csDropDownList
        TabOrder = 1
        Items.Strings = (
          'AsIs'
          'UPPERCASE'
          'lowercase'
          'AsFirstOccurence')
      end
      object cmbNumbersCap: TComboBox
        Left = 312
        Top = 64
        Width = 160
        Height = 21
        Style = csDropDownList
        TabOrder = 2
        Items.Strings = (
          'AsIs'
          'UPPERCASE'
          'lowercase'
          'AsFirstOccurence')
      end
      object cmbOtherWordsCap: TComboBox
        Left = 312
        Top = 90
        Width = 160
        Height = 21
        Style = csDropDownList
        TabOrder = 3
        Items.Strings = (
          'AsIs'
          'UPPERCASE'
          'lowercase'
          'AsFirstOccurence')
      end
    end
    object tabAlignment: TTabSheet
      Caption = 'Alignment'
      object lblAlignMaxColumn: TLabel
        Left = 8
        Top = 163
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Maximum column for automatic alignment'
      end
      object lblAlignMaxUnalignedLines: TLabel
        Left = 8
        Top = 189
        Width = 296
        Height = 13
        AutoSize = False
        Caption = 'Max unaligned lines before giving up alignment'
      end
      object chkAlignAssignments: TCheckBox
        Left = 8
        Top = 12
        Width = 500
        Height = 17
        Caption = 'Align assignments (:=) in var blocks'
        TabOrder = 0
      end
      object chkAlignTypeNames: TCheckBox
        Left = 8
        Top = 36
        Width = 500
        Height = 17
        Caption = 'Align type names in var/const declarations'
        TabOrder = 1
      end
      object chkAlignConst: TCheckBox
        Left = 8
        Top = 60
        Width = 500
        Height = 17
        Caption = 'Align constant values'
        TabOrder = 2
      end
      object chkAlignEndOfLineComments: TCheckBox
        Left = 8
        Top = 84
        Width = 500
        Height = 17
        Caption = 'Align end-of-line comments (//) in blocks'
        TabOrder = 3
      end
      object chkAlignProperties: TCheckBox
        Left = 8
        Top = 108
        Width = 500
        Height = 17
        Caption = 'Align read/write in property declarations'
        TabOrder = 4
      end
      object chkAlignParameterTypes: TCheckBox
        Left = 8
        Top = 132
        Width = 500
        Height = 17
        Caption = 'Align types in parameter lists'
        TabOrder = 5
      end
      object edtAlignMaxColumn: TEdit
        Left = 312
        Top = 160
        Width = 60
        Height = 21
        TabOrder = 6
        Text = '80'
      end
      object edtAlignMaxUnalignedLines: TEdit
        Left = 312
        Top = 186
        Width = 60
        Height = 21
        TabOrder = 7
        Text = '4'
      end
    end
  end
end