unit Interfaces.DAO.Tarefa;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Model.Entity.Coluna, Model.Entity.Tarefa;

type
  { Contrato para persistência e recuperação de tarefas }
  ITarefaDAO = interface(IInterface)
    ['{F3A1542C-821B-4712-B647-817EAA678120}']
    function ListarPorProjeto(const AProjetoHash: string): TTarefaList;
    function ListarPorProjetoEStatus(const AProjetoHash: string; AStatus: TStatusKanban): TTarefaList;
    function ObterPorId(AID: Int64): TTarefa;
    function Inserir(ATarefa: TTarefa): Int64;
    procedure Atualizar(ATarefa: TTarefa);
    procedure Excluir(AID: Int64);
    procedure AtualizarStatusEPosicao(AID: Int64; AStatus: TStatusKanban; APosicao: Integer);
    procedure Reordenar(const AProjetoHash: string; AStatus: TStatusKanban; const ATarefaIDs: array of Int64);
    function TestarConexao: Boolean;
    procedure GarantirTabelaCriada;
  end;

implementation

end.
