unit LazKanban.Register;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, LCLType, Forms, Controls, Graphics, Dialogs,
  // Lazarus IDE Open Tools API (IDEIntf)
  IDEWindowIntf, MenuIntf, LazIDEIntf, ProjectIntf, IDECommands, ToolBarIntf,
  // View da Janela Acoplável
  View.IDE.KanbanDock;

type
  { Gerenciador de ciclo de vida e eventos da integração IDEIntf do Lazarus }
  TLazKanbanIDEManager = class
  private
    class var FInstance: TLazKanbanIDEManager;
  public
    class function GetInstance: TLazKanbanIDEManager;
    class procedure ReleaseInstance;

    function OnProjectOpened(Sender: TObject; AProject: TLazProject): TModalResult;
    function OnProjectClosed(Sender: TObject; AProject: TLazProject): TModalResult;
  end;

{ Procedimentos de criação e exibição da janela }
procedure CreateKanbanDockWindow(Sender: TObject; aFormName: string;
  var AForm: TCustomForm; DoDisableAutoSizing: boolean);
procedure ShowKanbanWindow(Sender: TObject);

{ Procedimento padrão de registro de pacotes design-time do Lazarus }
procedure Register;

implementation

var
  ViewKanbanCmd: TIDECommand = nil;

procedure CreateKanbanDockWindow(Sender: TObject; aFormName: string;
  var AForm: TCustomForm; DoDisableAutoSizing: boolean);
begin
  if CompareText(aFormName, KanbanDockWindowID) <> 0 then Exit;

  if ViewIDEKanbanDock = nil then
  begin
    IDEWindowCreators.CreateForm(
      ViewIDEKanbanDock,
      TViewIDEKanbanDock,
      DoDisableAutoSizing,
      LazarusIDE.OwningComponent
    );
    if ViewIDEKanbanDock <> nil then
      ViewIDEKanbanDock.Name := KanbanDockWindowID;
  end;

  AForm := ViewIDEKanbanDock;
end;

procedure ShowKanbanWindow(Sender: TObject);
var
  LForm: TCustomForm;
begin
  try
    // 1. Tenta exibir através do gerenciador de layout/docking nativo (AnchorDocking)
    LForm := IDEWindowCreators.ShowForm(KanbanDockWindowID, True);

    // 2. Se não retornou o form criado, força a criação com o creator
    if LForm = nil then
    begin
      CreateKanbanDockWindow(nil, KanbanDockWindowID, LForm, False);
      if LForm <> nil then
        IDEWindowCreators.ShowForm(LForm, True);
    end;

    // 3. Garante visibilidade, foco e atualização de projeto
    if LForm <> nil then
    begin
      if LForm is TViewIDEKanbanDock then
        TViewIDEKanbanDock(LForm).RecarregarProjeto;

      LForm.Show;
      LForm.BringToFront;
    end
    else if ViewIDEKanbanDock <> nil then
    begin
      ViewIDEKanbanDock.RecarregarProjeto;
      ViewIDEKanbanDock.Show;
      ViewIDEKanbanDock.BringToFront;
    end;
  except
    on E: Exception do
      ShowMessage('Erro ao abrir Kanban To-Do IDE: ' + E.Message);
  end;
end;

{ TLazKanbanIDEManager }

class function TLazKanbanIDEManager.GetInstance: TLazKanbanIDEManager;
begin
  if FInstance = nil then
    FInstance := TLazKanbanIDEManager.Create;
  Result := FInstance;
end;

class procedure TLazKanbanIDEManager.ReleaseInstance;
begin
  if FInstance <> nil then
  begin
    if LazarusIDE <> nil then
    begin
      LazarusIDE.RemoveHandlerOnProjectOpened(@FInstance.OnProjectOpened);
      LazarusIDE.RemoveHandlerOnProjectClose(@FInstance.OnProjectClosed);
    end;
    FreeAndNil(FInstance);
  end;
end;

function TLazKanbanIDEManager.OnProjectOpened(Sender: TObject; AProject: TLazProject): TModalResult;
var
  LForm: TCustomForm;
begin
  Result := mrOk;
  LForm := IDEWindowCreators.GetForm(KanbanDockWindowID, False);
  if (LForm <> nil) and (LForm is TViewIDEKanbanDock) then
    TViewIDEKanbanDock(LForm).RecarregarProjeto
  else if ViewIDEKanbanDock <> nil then
    ViewIDEKanbanDock.RecarregarProjeto;
end;

function TLazKanbanIDEManager.OnProjectClosed(Sender: TObject; AProject: TLazProject): TModalResult;
var
  LForm: TCustomForm;
begin
  Result := mrOk;
  LForm := IDEWindowCreators.GetForm(KanbanDockWindowID, False);
  if (LForm <> nil) and (LForm is TViewIDEKanbanDock) then
    TViewIDEKanbanDock(LForm).RecarregarProjeto
  else if ViewIDEKanbanDock <> nil then
    ViewIDEKanbanDock.RecarregarProjeto;
end;

procedure Register;
var
  Cat: TIDECommandCategory;
  Key: TIDEShortCut;
  LMgr: TLazKanbanIDEManager;
begin
  LMgr := TLazKanbanIDEManager.GetInstance;

  // 1. Registra o IDEWindowCreator com o ID correspondente ao Name do TForm
  IDEWindowCreators.Add(
    KanbanDockWindowID,
    @CreateKanbanDockWindow,
    nil,
    '15%', '15%', '+900', '+550'
  );

  // 2. Registra o IDECommand no sistema de comandos da IDE
  Key := IDEShortCut(VK_UNKNOWN, [], VK_UNKNOWN, []);
  Cat := IDECommandList.FindCategoryByName(CommandCategoryViewName);
  ViewKanbanCmd := RegisterIDECommand(
    Cat,
    'ViewKanbanToDoIDE',
    'Kanban To-Do IDE',
    Key,
    nil,
    @ShowKanbanWindow
  );

  // 3. Registra o comando no menu "Exibir (View) -> Janelas Principais"
  RegisterIDEMenuCommand(
    itmViewMainWindows,
    'itmViewKanbanToDo',
    'Kanban To-Do IDE',
    nil,
    @ShowKanbanWindow,
    ViewKanbanCmd
  );

  // 4. Registra os handlers de ciclo de vida do projeto no LazarusIDE
  if LazarusIDE <> nil then
  begin
    LazarusIDE.AddHandlerOnProjectOpened(@LMgr.OnProjectOpened);
    LazarusIDE.AddHandlerOnProjectClose(@LMgr.OnProjectClosed);
  end;
end;

initialization

finalization
  TLazKanbanIDEManager.ReleaseInstance;

end.
