unit Controller.Kanban;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils,
  Model.Entity.Coluna, Model.Entity.Tarefa,
  Interfaces.Service.Tarefa, Service.Tarefa;

type
  { Notificação disparada quando os dados do quadro ou status de conexão mudam }
  TKanbanEvent = procedure(Sender: TObject) of object;

  { Controller MVC que orquestra a janela da IDE e as regras de negócio }
  TKanbanController = class
  private
    FService: ITarefaService;
    FProjetoHash: string;
    FProjetoNome: string;
    FFiltroTexto: string;
    FTodasTarefas: TTarefaList;
    FOnDadosAtualizados: TKanbanEvent;
    FOnStatusMudou: TKanbanEvent;

    function PassaNoFiltro(ATarefa: TTarefa): Boolean;
  public
    constructor Create(AService: ITarefaService = nil);
    destructor Destroy; override;

    procedure AtualizarProjetoAtivo;
    procedure CarregarQuadro;
    procedure DefinirFiltro(const ATexto: string);

    function ObterTarefasPorColuna(AStatus: TStatusKanban): TTarefaList;
    function ObterTotalTarefasColuna(AStatus: TStatusKanban): Integer;

    function CriarNovaTarefa(AStatus: TStatusKanban = ksAFazer): TTarefa;
    function SalvarTarefa(ATarefa: TTarefa): Int64;
    procedure ExcluirTarefa(AID: Int64);
    procedure MoverTarefa(AID: Int64; ANovoStatus: TStatusKanban; ANovaPosicao: Integer);

    function CapturarContextoEditor(out AUnit: string; out ALinha: Integer): Boolean;
    procedure NavegarParaCodigo(const AUnit: string; ALinha: Integer);
    function TestarConexao: Boolean;

    property ProjetoHash: string read FProjetoHash;
    property ProjetoNome: string read FProjetoNome;
    property FiltroTexto: string read FFiltroTexto write DefinirFiltro;
    property Service: ITarefaService read FService;

    property OnDadosAtualizados: TKanbanEvent read FOnDadosAtualizados write FOnDadosAtualizados;
    property OnStatusMudou: TKanbanEvent read FOnStatusMudou write FOnStatusMudou;
  end;

implementation

{ TKanbanController }

constructor TKanbanController.Create(AService: ITarefaService);
begin
  inherited Create;
  if AService <> nil then
    FService := AService
  else
    FService := TTarefaService.Create;

  FTodasTarefas := TTarefaList.Create(True);
  FFiltroTexto := '';
  FProjetoHash := 'GLOBAL';
  FProjetoNome := 'Quadro Global';
end;

destructor TKanbanController.Destroy;
begin
  FreeAndNil(FTodasTarefas);
  FService := nil;
  inherited Destroy;
end;

procedure TKanbanController.AtualizarProjetoAtivo;
begin
  FService.ObterIdentificadorProjetoAtivo(FProjetoHash, FProjetoNome);
  CarregarQuadro;
end;

procedure TKanbanController.CarregarQuadro;
var
  LNovas: TTarefaList;
  i: Integer;
begin
  FTodasTarefas.Clear;

  LNovas := FService.CarregarTarefasProjeto(FProjetoHash);
  try
    for i := 0 to LNovas.Count - 1 do
      FTodasTarefas.Add(LNovas[i].Clone);
  finally
    LNovas.Free;
  end;

  if Assigned(FOnDadosAtualizados) then
    FOnDadosAtualizados(Self);
end;

procedure TKanbanController.DefinirFiltro(const ATexto: string);
begin
  if FFiltroTexto <> ATexto then
  begin
    FFiltroTexto := Trim(ATexto);
    if Assigned(FOnDadosAtualizados) then
      FOnDadosAtualizados(Self);
  end;
end;

function TKanbanController.PassaNoFiltro(ATarefa: TTarefa): Boolean;
var
  LFiltro: string;
begin
  if FFiltroTexto = '' then Exit(True);
  LFiltro := LowerCase(FFiltroTexto);

  Result := (Pos(LFiltro, LowerCase(ATarefa.Titulo)) > 0) or
            (Pos(LFiltro, LowerCase(ATarefa.Descricao)) > 0) or
            (Pos(LFiltro, LowerCase(ATarefa.UnitRelacionada)) > 0) or
            (Pos(LFiltro, LowerCase(PrioridadeDisplay(ATarefa.Prioridade))) > 0);
end;

function TKanbanController.ObterTarefasPorColuna(AStatus: TStatusKanban): TTarefaList;
var
  i: Integer;
begin
  Result := TTarefaList.Create(False); // Não possui os objetos, apenas aponta
  for i := 0 to FTodasTarefas.Count - 1 do
  begin
    if (FTodasTarefas[i].Status = AStatus) and PassaNoFiltro(FTodasTarefas[i]) then
      Result.Add(FTodasTarefas[i]);
  end;
end;

function TKanbanController.ObterTotalTarefasColuna(AStatus: TStatusKanban): Integer;
var
  i: Integer;
begin
  Result := 0;
  for i := 0 to FTodasTarefas.Count - 1 do
  begin
    if (FTodasTarefas[i].Status = AStatus) and PassaNoFiltro(FTodasTarefas[i]) then
      Inc(Result);
  end;
end;

function TKanbanController.CriarNovaTarefa(AStatus: TStatusKanban): TTarefa;
begin
  Result := TTarefa.Create;
  Result.ProjetoHash := FProjetoHash;
  Result.ProjetoNome := FProjetoNome;
  Result.Status      := AStatus;
  Result.Prioridade  := ptNormal;
  Result.Posicao     := ObterTotalTarefasColuna(AStatus);
end;

function TKanbanController.SalvarTarefa(ATarefa: TTarefa): Int64;
begin
  Result := FService.SalvarTarefa(ATarefa);
  CarregarQuadro;
end;

procedure TKanbanController.ExcluirTarefa(AID: Int64);
begin
  FService.RemoverTarefa(AID);
  CarregarQuadro;
end;

procedure TKanbanController.MoverTarefa(AID: Int64; ANovoStatus: TStatusKanban; ANovaPosicao: Integer);
begin
  FService.MoverTarefa(AID, ANovoStatus, ANovaPosicao);
  CarregarQuadro;
end;

function TKanbanController.CapturarContextoEditor(out AUnit: string; out ALinha: Integer): Boolean;
begin
  Result := FService.CapturarContextoEditor(AUnit, ALinha);
end;

procedure TKanbanController.NavegarParaCodigo(const AUnit: string; ALinha: Integer);
begin
  FService.NavegarParaCodigo(AUnit, ALinha);
end;

function TKanbanController.TestarConexao: Boolean;
begin
  Result := FService.TestarConexaoBD;
  if Assigned(FOnStatusMudou) then
    FOnStatusMudou(Self);
end;

end.
