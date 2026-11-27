unit LazKanban.Register;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls,
  // Lazarus IDE Open Tools API (IDEIntf)
  IDEWindowIntf, MenuIntf, LazIDEIntf, ProjectIntf,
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

    procedure OnShowKanbanMenu(Sender: TObject);
    function OnProjectOpened(Sender: TObject; AProject: TLazProject): TModalResult;
    function OnProjectClosed(Sender: TObject; AProject: TLazProject): TModalResult;
  end;

{ Procedimento padrão de registro de pacotes design-time do Lazarus }
procedure Register;

implementation

procedure CreateKanbanDockWindow(Sender: TObject; aFormName: string;
  var AForm: TCustomForm; DoDisableAutoSizing: boolean);
begin
  // Cria a janela acoplável da IDE gerenciando auto-dimensionamento no AnchorDocking
  IDEWindowCreators.CreateForm(AForm, TViewIDEKanbanDock, DoDisableAutoSizing, Application);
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

procedure TLazKanbanIDEManager.OnShowKanbanMenu(Sender: TObject);
var
  LForm: TCustomForm;
begin
  // Abre e traz para frente a janela acoplável (AnchorDocking / Floating)
  LForm := IDEWindowCreators.ShowForm(KanbanDockWindowID, True);
  if (LForm <> nil) and (LForm is TViewIDEKanbanDock) then
    TViewIDEKanbanDock(LForm).RecarregarProjeto;
end;

function TLazKanbanIDEManager.OnProjectOpened(Sender: TObject; AProject: TLazProject): TModalResult;
var
  LForm: TCustomForm;
begin
  Result := mrOk;
  // Se a janela estiver aberta na IDE, recarrega o quadro do novo projeto aberto
  LForm := IDEWindowCreators.GetForm(KanbanDockWindowID, False);
  if (LForm <> nil) and (LForm is TViewIDEKanbanDock) then
    TViewIDEKanbanDock(LForm).RecarregarProjeto;
end;

function TLazKanbanIDEManager.OnProjectClosed(Sender: TObject; AProject: TLazProject): TModalResult;
var
  LForm: TCustomForm;
begin
  Result := mrOk;
  // Quando o projeto fecha, volta para o quadro global
  LForm := IDEWindowCreators.GetForm(KanbanDockWindowID, False);
  if (LForm <> nil) and (LForm is TViewIDEKanbanDock) then
    TViewIDEKanbanDock(LForm).RecarregarProjeto;
end;

procedure Register;
begin
  // 1. Registra o IDEWindowCreator para a janela acoplável com suporte ao AnchorDocking
  IDEWindowCreators.Add(
    KanbanDockWindowID,
    @CreateKanbanDockWindow,
    nil,
    '15%', '15%', '+900', '+550'
  );

  // 2. Registra o comando no menu "Exibir (View) -> itmViewMainWindows"
  RegisterIDEMenuCommand(
    itmViewMainWindows,
    'KanbanToDoCommand',
    'Kanban To-Do IDE',
    @TLazKanbanIDEManager.GetInstance.OnShowKanbanMenu
  );

  // 3. Registra os handlers de ciclo de vida do projeto no LazarusIDE
  if LazarusIDE <> nil then
  begin
    LazarusIDE.AddHandlerOnProjectOpened(@TLazKanbanIDEManager.GetInstance.OnProjectOpened);
    LazarusIDE.AddHandlerOnProjectClose(@TLazKanbanIDEManager.GetInstance.OnProjectClosed);
  end;
end;

initialization

finalization
  TLazKanbanIDEManager.ReleaseInstance;

end.
