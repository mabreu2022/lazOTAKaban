unit Interfaces.Service.Tarefa;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Model.Entity.Coluna, Model.Entity.Tarefa;

type
  { Contrato para serviços de regras de negócio e integração com a IDE }
  ITarefaService = interface(IInterface)
    ['{86C7869E-C8C1-4D90-A8B9-A21F67BF1445}']
    function CarregarTarefasProjeto(const AProjetoHash: string): TTarefaList;
    function CarregarPorStatus(const AProjetoHash: string; AStatus: TStatusKanban): TTarefaList;
    function ObterTarefa(AID: Int64): TTarefa;
    function SalvarTarefa(ATarefa: TTarefa): Int64;
    procedure RemoverTarefa(AID: Int64);
    procedure MoverTarefa(AID: Int64; ANovoStatus: TStatusKanban; ANovaPosicao: Integer);
    procedure ReordenarTarefas(const AProjetoHash: string; AStatus: TStatusKanban; const ATarefaIDs: array of Int64);
    function CapturarContextoEditor(out AUnit: string; out ALinha: Integer): Boolean;
    procedure NavegarParaCodigo(const AUnit: string; ALinha: Integer);
    function ObterIdentificadorProjetoAtivo(out AProjetoHash, AProjetoNome: string): Boolean;
    function TestarConexaoBD: Boolean;
    function ObterCaminhoConfiguracao: string;
  end;

implementation

end.
