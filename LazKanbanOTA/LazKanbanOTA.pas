{ This file was automatically created by Lazarus. Do not edit!
  This source is only used to compile and install the package.
 }

unit LazKanbanOTA;

{$warn 5023 off : no warning about unused units}
interface

uses
  LazKanban.Register, Model.Entity.Coluna, Model.Entity.Tarefa, 
  Interfaces.DAO.Tarefa, Interfaces.Service.Tarefa, DAO.Connection.Firebird, 
  DAO.Tarefa.Firebird, Service.Tarefa, Controller.Kanban, View.Frame.Card, 
  View.Frame.Coluna, View.Modal.Tarefa, View.IDE.KanbanDock, LazarusPackageIntf;

implementation

procedure Register;
begin
  RegisterUnit('LazKanban.Register', @LazKanban.Register.Register);
end;

initialization
  RegisterPackage('LazKanbanOTA', @Register);
end.
