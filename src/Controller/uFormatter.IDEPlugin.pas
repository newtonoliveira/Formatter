unit uFormatter.IDEPlugin;

interface

uses
  ToolsAPI, System.SysUtils, System.Classes, Vcl.Menus, Vcl.Forms,
  uFormatter.Config.OptionsFrame;

type
  TFormatterIDEPlugin = class(TNotifierObject, IOTAKeyboardBinding)
  private
    procedure FormatCurrentEditor(const Context: IOTAKeyContext;
      KeyCode: TShortcut; var BindingResult: TKeyBindingResult);
  public
    // IOTAKeyboardBinding
    function GetBindingType: TBindingType;
    function GetDisplayName: string;
    function GetName: string;
    procedure BindKeyboard(const BindingServices: IOTAKeyBindingServices);
  end;

  TFormatterOptions = class(TInterfacedObject, INTAAddInOptions)
  private
    FFrame: TfrmFormatterOptionsFrame;
  public
    function GetArea: string;
    function GetCaption: string;
    function GetHelpContext: Integer;
    function IncludeInIDEInsight: Boolean;
    function GetFrameClass: TCustomFrameClass;
    procedure DialogClosed(Accepted: Boolean);
    procedure FrameCreated(AFrame: TCustomFrame);
    function ValidateContents: Boolean;
  end;

procedure Register;

implementation

uses
  uDelphi.Formatter, uFormatter.Config;

type
  TFormatterMenuHelper = class
  public
    procedure FormatClick(Sender: TObject);
  end;

var
  FiBindingIndex: Integer = -1;
  FobjOptionsInstance: INTAAddInOptions;
  FobjMenuHelper: TFormatterMenuHelper = nil;
  FobjFormatMenuItem: TMenuItem = nil;

{ Standalone helpers }

function FindSourceEditor(const strFileName: string): IOTASourceEditor;
var
  objModuleServices: IOTAModuleServices;
  objModule: IOTAModule;
  iFileIdx: Integer;
begin
  Result := nil;
  if not Supports(BorlandIDEServices, IOTAModuleServices, objModuleServices) then
    Exit;

  objModule := objModuleServices.FindModule(strFileName);
  if not Assigned(objModule) then
  begin
    objModule := objModuleServices.CurrentModule;
    if not Assigned(objModule) then Exit;
  end;

  for iFileIdx := 0 to objModule.GetModuleFileCount - 1 do
  begin
    if Supports(objModule.GetModuleFileEditor(iFileIdx), IOTASourceEditor, Result) then
      Exit;
  end;

  Result := nil;
end;

function GetEditorText(const objEditor: IOTASourceEditor): string;
var
  objReader: IOTAEditReader;
  iRead: Integer;
  iPos: Integer;
  iChunkSize: Integer;
  arrBuffer: TBytes;
  objSB: TStringBuilder;
begin
  Result := '';
  objReader := objEditor.CreateReader;
  if not Assigned(objReader) then Exit;

  objSB := TStringBuilder.Create;
  try
    iPos := 0;
    iChunkSize := 65536;
    SetLength(arrBuffer, iChunkSize);
    repeat
      iRead := objReader.GetText(iPos, PAnsiChar(arrBuffer), iChunkSize);
      if iRead > 0 then
      begin
        objSB.Append(TEncoding.UTF8.GetString(arrBuffer, 0, iRead));
        Inc(iPos, iRead);
      end;
    until iRead < iChunkSize;
    Result := objSB.ToString;
  finally
    objSB.Free;
  end;
end;

procedure SetEditorText(const objEditor: IOTASourceEditor; const strText: string);
var
  objWriter: IOTAEditWriter;
  arrBuffer: TBytes;
begin
  objWriter := objEditor.CreateWriter;
  if not Assigned(objWriter) then Exit;

  objWriter.DeleteTo(High(Integer));

  arrBuffer := TEncoding.UTF8.GetBytes(strText);
  SetLength(arrBuffer, Length(arrBuffer) + 1);
  arrBuffer[High(arrBuffer)] := 0;

  if Length(arrBuffer) > 1 then
    objWriter.Insert(PAnsiChar(arrBuffer));
end;

procedure FormatEditor(const objEditor: IOTASourceEditor);
var
  strText: string;
  strConfigPath: string;
  objConfigReader: TFormatterConfig;
  objFormatter: TDelphiCodeFormatter;
begin
  strText := GetEditorText(objEditor);
  if Trim(strText) = '' then Exit;

  strConfigPath := ExtractFilePath(GetModuleName(HInstance)) + 'Formatter.config';
  objConfigReader := TFormatterConfig.Create(strConfigPath);
  try
    objConfigReader.Load;
    objFormatter := TDelphiCodeFormatter.Create(objConfigReader.DelphiConfig);
    try
      SetEditorText(objEditor, objFormatter.Format(strText));
    finally
      objFormatter.Free;
    end;
  finally
    objConfigReader.Free;
  end;
end;

procedure AddFormatMenuToEdit(const objNTAServices: INTAServices);
var
  iIdx: Integer;
  objEditMenu: TMenuItem;
  objSep: TMenuItem;
begin
  objEditMenu := nil;
  for iIdx := 0 to objNTAServices.MainMenu.Items.Count - 1 do
  begin
    if Pos('Edit', objNTAServices.MainMenu.Items[iIdx].Name) > 0 then
    begin
      objEditMenu := objNTAServices.MainMenu.Items[iIdx];
      Break;
    end;
  end;

  if not Assigned(objEditMenu) then Exit;

  objSep := TMenuItem.Create(objEditMenu);
  objSep.Caption := '-';
  objEditMenu.Add(objSep);
  objEditMenu.Add(FobjFormatMenuItem);
end;

procedure Register;
var
  objKeyServices: IOTAKeyboardServices;
  objOptionsServices: INTAEnvironmentOptionsServices;
  objNTAServices: INTAServices;
begin
  if Supports(BorlandIDEServices, IOTAKeyboardServices, objKeyServices) then
    FiBindingIndex := objKeyServices.AddKeyboardBinding(TFormatterIDEPlugin.Create);

  if Supports(BorlandIDEServices, INTAEnvironmentOptionsServices, objOptionsServices) then
  begin
    FobjOptionsInstance := TFormatterOptions.Create;
    objOptionsServices.RegisterAddInOptions(FobjOptionsInstance);
  end;

  if Supports(BorlandIDEServices, INTAServices, objNTAServices) then
  begin
    FobjMenuHelper := TFormatterMenuHelper.Create;
    FobjFormatMenuItem := TMenuItem.Create(nil);
    FobjFormatMenuItem.Caption := 'Format Unit';
    FobjFormatMenuItem.ShortCut := ShortCut(Ord('F'), [ssCtrl, ssAlt]);
    FobjFormatMenuItem.OnClick := FobjMenuHelper.FormatClick;
    try
      AddFormatMenuToEdit(objNTAServices);
    except
      // Silently ignore menu registration failures
    end;
  end;
end;

procedure UnregisterPlugin;
var
  objKeyServices: IOTAKeyboardServices;
  objOptionsServices: INTAEnvironmentOptionsServices;
begin
  if FiBindingIndex > -1 then
  begin
    if Supports(BorlandIDEServices, IOTAKeyboardServices, objKeyServices) then
      objKeyServices.RemoveKeyboardBinding(FiBindingIndex);
    FiBindingIndex := -1;
  end;

  if Assigned(FobjOptionsInstance) then
  begin
    if Supports(BorlandIDEServices, INTAEnvironmentOptionsServices, objOptionsServices) then
      objOptionsServices.UnregisterAddInOptions(FobjOptionsInstance);
    FobjOptionsInstance := nil;
  end;

  FreeAndNil(FobjFormatMenuItem);
  FreeAndNil(FobjMenuHelper);
end;

{ TFormatterMenuHelper }

procedure TFormatterMenuHelper.FormatClick(Sender: TObject);
var
  objModuleServices: IOTAModuleServices;
  objModule: IOTAModule;
  objEditor: IOTASourceEditor;
  strExt: string;
  iFileIdx: Integer;
begin
  if not Supports(BorlandIDEServices, IOTAModuleServices, objModuleServices) then Exit;
  objModule := objModuleServices.CurrentModule;
  if not Assigned(objModule) then Exit;

  strExt := LowerCase(ExtractFileExt(objModule.FileName));
  if (strExt <> '.pas') and (strExt <> '.dpr') and
     (strExt <> '.dpk') and (strExt <> '.inc') then Exit;

  objEditor := nil;
  for iFileIdx := 0 to objModule.GetModuleFileCount - 1 do
    if Supports(objModule.GetModuleFileEditor(iFileIdx), IOTASourceEditor, objEditor) then
      Break;

  if Assigned(objEditor) then
    FormatEditor(objEditor);
end;

{ TFormatterOptions }

function TFormatterOptions.GetArea: string;
begin
  Result := 'Formatter';
end;

function TFormatterOptions.GetCaption: string;
begin
  Result := 'Formatter';
end;

function TFormatterOptions.GetHelpContext: Integer;
begin
  Result := 0;
end;

function TFormatterOptions.IncludeInIDEInsight: Boolean;
begin
  Result := True;
end;

function TFormatterOptions.GetFrameClass: TCustomFrameClass;
begin
  Result := TfrmFormatterOptionsFrame;
end;

procedure TFormatterOptions.FrameCreated(AFrame: TCustomFrame);
begin
  FFrame := AFrame as TfrmFormatterOptionsFrame;
  if Assigned(FFrame) then
    FFrame.LoadConfig;
end;

function TFormatterOptions.ValidateContents: Boolean;
begin
  Result := True;
end;

procedure TFormatterOptions.DialogClosed(Accepted: Boolean);
begin
  if Accepted and Assigned(FFrame) then
    FFrame.SaveConfig;
  FFrame := nil;
end;

{ TFormatterIDEPlugin }

function TFormatterIDEPlugin.GetBindingType: TBindingType;
begin
  Result := btPartial;
end;

function TFormatterIDEPlugin.GetDisplayName: string;
begin
  Result := 'Delphi Code Formatter';
end;

function TFormatterIDEPlugin.GetName: string;
begin
  Result := 'FormatterIDEPlugin';
end;

procedure TFormatterIDEPlugin.BindKeyboard(const BindingServices: IOTAKeyBindingServices);
begin
  BindingServices.AddKeyBinding(
    [ShortCut(Ord('F'), [ssCtrl, ssAlt])],
    FormatCurrentEditor,
    nil);
end;

procedure TFormatterIDEPlugin.FormatCurrentEditor(const Context: IOTAKeyContext;
  KeyCode: TShortcut; var BindingResult: TKeyBindingResult);
var
  objEditor: IOTASourceEditor;
  strFileName: string;
  strExt: string;
begin
  BindingResult := krHandled;

  if not Assigned(Context.EditBuffer) then
  begin
    BindingResult := krUnhandled;
    Exit;
  end;

  strFileName := Context.EditBuffer.FileName;

  strExt := LowerCase(ExtractFileExt(strFileName));
  if (strExt <> '.pas') and (strExt <> '.dpr') and
     (strExt <> '.dpk') and (strExt <> '.inc') then
  begin
    BindingResult := krUnhandled;
    Exit;
  end;

  objEditor := FindSourceEditor(strFileName);
  if not Assigned(objEditor) then
  begin
    BindingResult := krUnhandled;
    Exit;
  end;

  FormatEditor(objEditor);
end;

initialization
  if Assigned(SplashScreenServices) then
    SplashScreenServices.AddPluginBitmap('NGHC Formatter', 0, False, '', '1.0');

finalization
  UnregisterPlugin;

end.