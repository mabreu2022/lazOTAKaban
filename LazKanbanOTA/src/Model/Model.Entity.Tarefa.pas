unit Model.Entity.Tarefa;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, fgl, Model.Entity.Coluna;

type
  { Entidade representando uma tarefa no Kanban }
  TTarefa = class
  private
    FID: Int64;
    FProjetoHash: string;
    FProjetoNome: string;
    FTitulo: string;
    FDescricao: string;
    FUnitRelacionada: string;
    FLinhaCodigo: Integer;
    FStatus: TStatusKanban;
    FPrioridade: TPrioridadeTarefa;
    FPosicao: Integer;
    FCriadoEm: TDateTime;
    FAtualizadoEm: TDateTime;
  public
    constructor Create;
    destructor Destroy; override;

    procedure Assign(ASource: TTarefa);
    function Clone: TTarefa;

    property ID: Int64 read FID write FID;
    property ProjetoHash: string read FProjetoHash write FProjetoHash;
    property ProjetoNome: string read FProjetoNome write FProjetoNome;
    property Titulo: string read FTitulo write FTitulo;
    property Descricao: string read FDescricao write FDescricao;
    property UnitRelacionada: string read FUnitRelacionada write FUnitRelacionada;
    property LinhaCodigo: Integer read FLinhaCodigo write FLinhaCodigo;
    property Status: TStatusKanban read FStatus write FStatus;
    property Prioridade: TPrioridadeTarefa read FPrioridade write FPrioridade;
    property Posicao: Integer read FPosicao write FPosicao;
    property CriadoEm: TDateTime read FCriadoEm write FCriadoEm;
    property AtualizadoEm: TDateTime read FAtualizadoEm write FAtualizadoEm;
  end;

  { Lista tipada de tarefas com gerenciamento de memória }
  TTarefaList = class(specialize TFPGObjectList<TTarefa>)
  public
    function FindByID(AID: Int64): TTarefa;
  end;

implementation

{ TTarefa }

constructor TTarefa.Create;
begin
  inherited Create;
  FID := 0;
  FProjetoHash := 'GLOBAL';
  FProjetoNome := 'Quadro Global';
  FTitulo := '';
  FDescricao := '';
  FUnitRelacionada := '';
  FLinhaCodigo := 0;
  FStatus := ksBacklog;
  FPrioridade := ptNormal;
  FPosicao := 0;
  FCriadoEm := Now;
  FAtualizadoEm := Now;
end;

destructor TTarefa.Destroy;
begin
  inherited Destroy;
end;

procedure TTarefa.Assign(ASource: TTarefa);
begin
  if ASource = nil then Exit;
  FID              := ASource.ID;
  FProjetoHash     := ASource.ProjetoHash;
  FProjetoNome     := ASource.ProjetoNome;
  FTitulo          := ASource.Titulo;
  FDescricao       := ASource.Descricao;
  FUnitRelacionada := ASource.UnitRelacionada;
  FLinhaCodigo     := ASource.LinhaCodigo;
  FStatus          := ASource.Status;
  FPrioridade      := ASource.Prioridade;
  FPosicao         := ASource.Posicao;
  FCriadoEm        := ASource.CriadoEm;
  FAtualizadoEm    := ASource.AtualizadoEm;
end;

function TTarefa.Clone: TTarefa;
begin
  Result := TTarefa.Create;
  Result.Assign(Self);
end;

{ TTarefaList }

function TTarefaList.FindByID(AID: Int64): TTarefa;
var
  i: Integer;
begin
  Result := nil;
  for i := 0 to Count - 1 do
  begin
    if Items[i].ID = AID then
      Exit(Items[i]);
  end;
end;

end.
