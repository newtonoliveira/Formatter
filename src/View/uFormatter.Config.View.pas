unit uFormatter.Config.View;

interface

uses
  System.SysUtils, System.Classes, System.Types, System.JSON,
  FMX.Types, FMX.Controls, FMX.Forms, FMX.Graphics, FMX.Dialogs,
  FMX.Layouts, FMX.StdCtrls, FMX.Edit, FMX.Controls.Presentation,
  uFormatter.Config;

type
  TfrmFormatterConfig = class(TForm)
  private
    FScrollBox: TVertScrollBox;
    FLayoutBottom: TLayout;
    FbtnSave: TButton;
    FbtnCancel: TButton;
    FobjConfigReader: TFormatterConfig;
    FControlsMap: TStringList;

    procedure BuildUI;
    procedure LoadConfigToUI;
    procedure SaveUIToConfig;
    procedure OnSaveClick(Sender: TObject);
    procedure OnCancelClick(Sender: TObject);
  public
    constructor Create(AOwner: TComponent; const strConfigPath: string); reintroduce;
    destructor Destroy; override;
  end;

implementation

{ TfrmFormatterConfig }

constructor TfrmFormatterConfig.Create(AOwner: TComponent; const strConfigPath: string);
begin
  inherited CreateNew(AOwner);
  Caption := 'Delphi Formatter Configuration';
  ClientWidth := 600;
  ClientHeight := 800;
  Position := TFormPosition.ScreenCenter;

  FControlsMap := TStringList.Create;
  FobjConfigReader := TFormatterConfig.Create(strConfigPath);
  FobjConfigReader.Load;

  FLayoutBottom := TLayout.Create(Self);
  FLayoutBottom.Parent := Self;
  FLayoutBottom.Align := TAlignLayout.Bottom;
  FLayoutBottom.Height := 50;

  FbtnSave := TButton.Create(Self);
  FbtnSave.Parent := FLayoutBottom;
  FbtnSave.Text := 'Save';
  FbtnSave.Width := 100;
  FbtnSave.Position.X := ClientWidth - 220;
  FbtnSave.Position.Y := 10;
  FbtnSave.Anchors := [TAnchorKind.akTop, TAnchorKind.akRight];
  FbtnSave.OnClick := OnSaveClick;

  FbtnCancel := TButton.Create(Self);
  FbtnCancel.Parent := FLayoutBottom;
  FbtnCancel.Text := 'Cancel';
  FbtnCancel.Width := 100;
  FbtnCancel.Position.X := ClientWidth - 110;
  FbtnCancel.Position.Y := 10;
  FbtnCancel.Anchors := [TAnchorKind.akTop, TAnchorKind.akRight];
  FbtnCancel.OnClick := OnCancelClick;

  FScrollBox := TVertScrollBox.Create(Self);
  FScrollBox.Parent := Self;
  FScrollBox.Align := TAlignLayout.Client;
  FScrollBox.Margins.Bottom := 10;

  BuildUI;
  LoadConfigToUI;
end;

destructor TfrmFormatterConfig.Destroy;
begin
  FControlsMap.Free;
  FobjConfigReader.Free;
  inherited;
end;

procedure TfrmFormatterConfig.BuildUI;
var
  objJson: TJSONObject;
  i: Integer;
  objPair: TJSONPair;
  objLayout: TLayout;
  objLabel: TLabel;
  objEdit: TEdit;
  fCurrentY: Single;
begin
  objJson := FobjConfigReader.ToJson;
  try
    fCurrentY := 10;

    for i := 0 to objJson.Count - 1 do
    begin
      objPair := objJson.Pairs[i];

      objLayout := TLayout.Create(FScrollBox);
      objLayout.Parent := FScrollBox;
      objLayout.Align := TAlignLayout.Top;
      objLayout.Height := 40;
      objLayout.Position.Y := fCurrentY;

      objLabel := TLabel.Create(objLayout);
      objLabel.Parent := objLayout;
      objLabel.Align := TAlignLayout.Left;
      objLabel.Width := 350;
      objLabel.Text := objPair.JsonString.Value;
      objLabel.Margins.Left := 20;
      objLabel.TextAlign := TTextAlign.Leading;
      objLabel.VertTextAlign := TTextAlign.Center;

      objEdit := TEdit.Create(objLayout);
      objEdit.Parent := objLayout;
      objEdit.Align := TAlignLayout.Client;
      objEdit.Margins.Right := 20;
      objEdit.Margins.Top := 5;
      objEdit.Margins.Bottom := 5;

      // Store the control reference to easily retrieve the value later
      FControlsMap.AddObject(objPair.JsonString.Value, objEdit);

      fCurrentY := fCurrentY + 40;
    end;
  finally
    objJson.Free;
  end;
end;

procedure TfrmFormatterConfig.LoadConfigToUI;
var
  objJson: TJSONObject;
  i: Integer;
  strKey: string;
  iIndex: Integer;
  objEdit: TEdit;
begin
  objJson := FobjConfigReader.ToJson;
  try
    for i := 0 to objJson.Count - 1 do
    begin
      strKey := objJson.Pairs[i].JsonString.Value;
      iIndex := FControlsMap.IndexOf(strKey);
      if iIndex >= 0 then
      begin
        objEdit := TEdit(FControlsMap.Objects[iIndex]);
        if objJson.Pairs[i].JsonValue is TJSONBool then
          objEdit.Text := BoolToStr(TJSONBool(objJson.Pairs[i].JsonValue).AsBoolean, True)
        else
          objEdit.Text := objJson.Pairs[i].JsonValue.Value;
      end;
    end;
  finally
    objJson.Free;
  end;
end;

procedure TfrmFormatterConfig.SaveUIToConfig;
var
  objJson: TJSONObject;
  i: Integer;
  strKey, strValue: string;
  objEdit: TEdit;
begin
  objJson := TJSONObject.Create;
  try
    for i := 0 to FControlsMap.Count - 1 do
    begin
      strKey := FControlsMap[i];
      objEdit := TEdit(FControlsMap.Objects[i]);
      strValue := objEdit.Text;
      
      // Basic type inference based on original JSON structure could be done, 
      // but FromJson in uFormatter.Config already handles string conversion properly if we just pass everything as strings?
      // Wait, FromJson expects TJSONNumber/TJSONBool for some. 
      // Let's use a generic string for everything, or we can just update the underlying XML directly.
      // But we have FromJson! Let's adapt to pass strings, and we will update FromJson if needed, or parse here.
      
      if (LowerCase(strValue) = 'true') or (LowerCase(strValue) = 'false') then
        objJson.AddPair(strKey, TJSONBool.Create(LowerCase(strValue) = 'true'))
      else
      begin
        var iTemp: Integer;
        if TryStrToInt(strValue, iTemp) then
          objJson.AddPair(strKey, TJSONNumber.Create(iTemp))
        else
          objJson.AddPair(strKey, strValue);
      end;
    end;
    
    FobjConfigReader.FromJson(objJson);
    FobjConfigReader.Save;
  finally
    objJson.Free;
  end;
end;

procedure TfrmFormatterConfig.OnSaveClick(Sender: TObject);
begin
  SaveUIToConfig;
  ModalResult := mrOk;
  Close;
end;

procedure TfrmFormatterConfig.OnCancelClick(Sender: TObject);
begin
  ModalResult := mrCancel;
  Close;
end;

end.