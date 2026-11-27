unit View.IDE.KanbanDock;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, ExtCtrls, StdCtrls,
  Buttons,
  Model.Entity.Coluna, Model.Entity.Tarefa,
  Controller.Kanban,
  View.Frame.Coluna, View.Modal.Tarefa;

const
  KanbanDockWindowID = 'ViewIDEKanbanDock';

type
  { Janela Acoplável (Dockable IDE Window) do Kanban To-Do compatível com AnchorDocking }
  TViewIDEKanbanDock = class(TForm)
    pnlTopBar: TPanel;
    pnlProjetoInfo: TPanel;
    lblProjeto: TLabel;
    lblStatusBD: TLabel;
    pnlAcoesTop: TPanel;
    btnNovaTarefa: TSpeedButton;
    btnAtualizar: TSpeedButton;
    btnTestarBD: TSpeedButton;
    pnlFiltro: TPanel;
    lblFiltroIcon: TLabel;
    edtFiltro: TEdit;

    pnlColunasContainer: TPanel;
    pnlColBacklog: TPanel;
    splt1: TSplitter;
    pnlColAFazer: TPanel;
    splt2: TSplitter;
    pnlColEmAndamento: TPanel;
    splt3: TSplitter;
    pnlColConcluido: TPanel;

    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormShow(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure btnNovaTarefaClick(Sender: TObject);
    procedure btnAtualizarClick(Sender: TObject);
    procedure btnTestarBDClick(Sender: TObject);
    procedure edtFiltroChange(Sender: TObject);
  private
    FController: TKanbanController;
    FAtualizacaoPendente: Boolean;

    FFrameBacklog: TFrameColuna;
    FFrameAFazer: TFrameColuna;
    FFrameEmAndamento: TFrameColuna;
    FFrameConcluido: TFrameColuna;

    procedure InicializarColunas;
    procedure AtualizarQuadroNaView(Sender: TObject);
    procedure AtualizarStatusBDNaView(Sender: TObject);
    procedure DoDadosAtualizados(Sender: TObject);
    procedure AsyncAtualizarQuadro(Data: PtrInt);
    procedure AjustarLarguraColunas;

    { Handlers dos cards e colunas }
    procedure DoNovaTarefa(Sender: TObject; AStatus: TStatusKanban);
    procedure DoEditarCard(Sender: TObject; ATarefaID: Int64);
    procedure DoExcluirCard(Sender: TObject; ATarefaID: Int64);
    procedure DoNavegarCodigo(Sender: TObject; const AUnit: string; ALinha: Integer);
    procedure DoMoverStatus(Sender: TObject; ATarefaID: Int64; ANovoStatus: TStatusKanban);
    procedure DoCardDrop(Sender: TObject; ATarefaID: Int64; ANovoStatus: TStatusKanban; APosicao: Integer);
  public
    procedure RecarregarProjeto;
    property Controller: TKanbanController read FController;
  end;

var
  ViewIDEKanbanDock: TViewIDEKanbanDock = nil;

implementation

{$R *.lfm}

{ TViewIDEKanbanDock }

procedure TViewIDEKanbanDock.FormCreate(Sender: TObject);
var
  LStep: string;
begin
  Name := KanbanDockWindowID;
  Caption := 'Kanban To-Do IDE';
  ViewIDEKanbanDock := Self;
  LStep := 'Início';
  try
    FAtualizacaoPendente := False;
    LStep := 'Inicializar Controller';
    FController := TKanbanController.Create;
    FController.OnDadosAtualizados := @DoDadosAtualizados;
    FController.OnStatusMudou      := @AtualizarStatusBDNaView;

    LStep := 'Configurar Limites das Colunas';
    if pnlColBacklog <> nil then pnlColBacklog.Constraints.MinWidth := 180;
    if pnlColAFazer <> nil then pnlColAFazer.Constraints.MinWidth := 180;
    if pnlColEmAndamento <> nil then pnlColEmAndamento.Constraints.MinWidth := 180;
    if pnlColConcluido <> nil then pnlColConcluido.Constraints.MinWidth := 180;
    OnResize := @FormResize;

    LStep := 'Inicializar Colunas';
    InicializarColunas;

    LStep := 'Atualizar Status BD';
    AtualizarStatusBDNaView(Self);

    LStep := 'Carregar Dados do Projeto';
    FController.AtualizarProjetoAtivo;
  except
    on E: Exception do
      ShowMessage(Format('Aviso ao inicializar Kanban [%s]: %s', [LStep, E.Message]));
  end;
end;

procedure TViewIDEKanbanDock.FormDestroy(Sender: TObject);
begin
  Application.RemoveAsyncCalls(Self);
  FreeAndNil(FController);
  FreeAndNil(FFrameBacklog);
  FreeAndNil(FFrameAFazer);
  FreeAndNil(FFrameEmAndamento);
  FreeAndNil(FFrameConcluido);
  if ViewIDEKanbanDock = Self then
    ViewIDEKanbanDock := nil;
end;

procedure TViewIDEKanbanDock.FormShow(Sender: TObject);
begin
  AjustarLarguraColunas;
  RecarregarProjeto;
end;

procedure TViewIDEKanbanDock.FormResize(Sender: TObject);
begin
  AjustarLarguraColunas;
end;

procedure TViewIDEKanbanDock.AjustarLarguraColunas;
var
  LLarguraIndividual: Integer;
begin
  if (pnlColunasContainer = nil) or (pnlColunasContainer.Width < 300) then Exit;
  LLarguraIndividual := (pnlColunasContainer.Width - 20) div 4;
  if LLarguraIndividual < 180 then
    LLarguraIndividual := 180;

  if pnlColBacklog <> nil then pnlColBacklog.Width := LLarguraIndividual;
  if pnlColAFazer <> nil then pnlColAFazer.Width := LLarguraIndividual;
  if pnlColEmAndamento <> nil then pnlColEmAndamento.Width := LLarguraIndividual;
end;

procedure TViewIDEKanbanDock.DoDadosAtualizados(Sender: TObject);
begin
  if not FAtualizacaoPendente then
  begin
    FAtualizacaoPendente := True;
    Application.QueueAsyncCall(@AsyncAtualizarQuadro, 0);
  end;
end;

procedure TViewIDEKanbanDock.AsyncAtualizarQuadro(Data: PtrInt);
begin
  FAtualizacaoPendente := False;
  AtualizarQuadroNaView(Self);
end;

procedure TViewIDEKanbanDock.InicializarColunas;
begin
  if (pnlColBacklog = nil) or (pnlColAFazer = nil) or
     (pnlColEmAndamento = nil) or (pnlColConcluido = nil) then Exit;

  // Coluna 1: Backlog
  if FFrameBacklog = nil then
  begin
    FFrameBacklog := TFrameColuna.Create(Self);
    FFrameBacklog.Parent := pnlColBacklog;
    FFrameBacklog.Align := alClient;
    FFrameBacklog.ConfigurarColuna(ksBacklog, 'Backlog', $00808080);
    FFrameBacklog.OnNovaTarefa    := @DoNovaTarefa;
    FFrameBacklog.OnEditarCard    := @DoEditarCard;
    FFrameBacklog.OnExcluirCard   := @DoExcluirCard;
    FFrameBacklog.OnNavegarCodigo := @DoNavegarCodigo;
    FFrameBacklog.OnMoverCard     := @DoMoverStatus;
    FFrameBacklog.OnCardDrop      := @DoCardDrop;
  end;

  // Coluna 2: A Fazer
  if FFrameAFazer = nil then
  begin
    FFrameAFazer := TFrameColuna.Create(Self);
    FFrameAFazer.Parent := pnlColAFazer;
    FFrameAFazer.Align := alClient;
    FFrameAFazer.ConfigurarColuna(ksAFazer, 'A Fazer', $00FF8000);
    FFrameAFazer.OnNovaTarefa    := @DoNovaTarefa;
    FFrameAFazer.OnEditarCard    := @DoEditarCard;
    FFrameAFazer.OnExcluirCard   := @DoExcluirCard;
    FFrameAFazer.OnNavegarCodigo := @DoNavegarCodigo;
    FFrameAFazer.OnMoverCard     := @DoMoverStatus;
    FFrameAFazer.OnCardDrop      := @DoCardDrop;
  end;

  // Coluna 3: Em Andamento
  if FFrameEmAndamento = nil then
  begin
    FFrameEmAndamento := TFrameColuna.Create(Self);
    FFrameEmAndamento.Parent := pnlColEmAndamento;
    FFrameEmAndamento.Align := alClient;
    FFrameEmAndamento.ConfigurarColuna(ksEmAndamento, 'Em Andamento', $000080FF);
    FFrameEmAndamento.OnNovaTarefa    := @DoNovaTarefa;
    FFrameEmAndamento.OnEditarCard    := @DoEditarCard;
    FFrameEmAndamento.OnExcluirCard   := @DoExcluirCard;
    FFrameEmAndamento.OnNavegarCodigo := @DoNavegarCodigo;
    FFrameEmAndamento.OnMoverCard     := @DoMoverStatus;
    FFrameEmAndamento.OnCardDrop      := @DoCardDrop;
  end;

  // Coluna 4: Concluído
  if FFrameConcluido = nil then
  begin
    FFrameConcluido := TFrameColuna.Create(Self);
    FFrameConcluido.Parent := pnlColConcluido;
    FFrameConcluido.Align := alClient;
    FFrameConcluido.ConfigurarColuna(ksConcluido, 'Concluído', $0020A020);
    FFrameConcluido.OnNovaTarefa    := @DoNovaTarefa;
    FFrameConcluido.OnEditarCard    := @DoEditarCard;
    FFrameConcluido.OnExcluirCard   := @DoExcluirCard;
    FFrameConcluido.OnNavegarCodigo := @DoNavegarCodigo;
    FFrameConcluido.OnMoverCard     := @DoMoverStatus;
    FFrameConcluido.OnCardDrop      := @DoCardDrop;
  end;
end;

procedure TViewIDEKanbanDock.RecarregarProjeto;
begin
  if FController <> nil then
  begin
    FController.AtualizarProjetoAtivo;
    lblProjeto.Caption := '📁 Projeto: ' + FController.ProjetoNome;
  end;
end;

procedure TViewIDEKanbanDock.AtualizarQuadroNaView(Sender: TObject);
var
  LBacklogList, LAFazerList, LEmAndamentoList, LConcluidoList: TTarefaList;
begin
  if FController = nil then Exit;
  if (FFrameBacklog = nil) or (FFrameAFazer = nil) or
     (FFrameEmAndamento = nil) or (FFrameConcluido = nil) then
  begin
    InicializarColunas;
    if (FFrameBacklog = nil) or (FFrameAFazer = nil) or
       (FFrameEmAndamento = nil) or (FFrameConcluido = nil) then Exit;
  end;

  lblProjeto.Caption := '📁 Projeto: ' + FController.ProjetoNome;

  LBacklogList := FController.ObterTarefasPorColuna(ksBacklog);
  try
    FFrameBacklog.AtualizarLista(LBacklogList);
  finally
    LBacklogList.Free;
  end;

  LAFazerList := FController.ObterTarefasPorColuna(ksAFazer);
  try
    FFrameAFazer.AtualizarLista(LAFazerList);
  finally
    LAFazerList.Free;
  end;

  LEmAndamentoList := FController.ObterTarefasPorColuna(ksEmAndamento);
  try
    FFrameEmAndamento.AtualizarLista(LEmAndamentoList);
  finally
    LEmAndamentoList.Free;
  end;

  LConcluidoList := FController.ObterTarefasPorColuna(ksConcluido);
  try
    FFrameConcluido.AtualizarLista(LConcluidoList);
  finally
    LConcluidoList.Free;
  end;
end;

procedure TViewIDEKanbanDock.AtualizarStatusBDNaView(Sender: TObject);
begin
  if (FController <> nil) and FController.TestarConexao then
  begin
    lblStatusBD.Caption := '🟢 Firebird Conectado';
    lblStatusBD.Font.Color := $00208020;
    lblStatusBD.Hint := 'Persistência ativa em Firebird 5.0';
  end
  else
  begin
    lblStatusBD.Caption := '🟡 Modo Local/Memória';
    lblStatusBD.Font.Color := $000080C0;
    lblStatusBD.Hint := 'Firebird offline ou não configurado. As alterações estão no cache de memória.';
  end;
  lblStatusBD.ShowHint := True;
end;

procedure TViewIDEKanbanDock.btnNovaTarefaClick(Sender: TObject);
begin
  DoNovaTarefa(Self, ksAFazer);
end;

procedure TViewIDEKanbanDock.btnAtualizarClick(Sender: TObject);
begin
  RecarregarProjeto;
  AtualizarStatusBDNaView(Self);
end;

procedure TViewIDEKanbanDock.btnTestarBDClick(Sender: TObject);
var
  LOk: Boolean;
  LCaminhoIni: string;
begin
  LOk := FController.TestarConexao;
  LCaminhoIni := FController.Service.ObterCaminhoConfiguracao;
  if LOk then
    ShowMessage('Conexão com Firebird 5.0 estabelecida com sucesso!' + sLineBreak +
                'Configuração lida de: ' + LCaminhoIni)
  else
    ShowMessage('Não foi possível conectar ao Firebird.' + sLineBreak +
                'O Kanban continuará funcionando em modo local/memória.' + sLineBreak +
                'Para configurar o banco, edite o arquivo:' + sLineBreak + LCaminhoIni);
  AtualizarStatusBDNaView(Self);
end;

procedure TViewIDEKanbanDock.edtFiltroChange(Sender: TObject);
begin
  if FController <> nil then
    FController.DefinirFiltro(edtFiltro.Text);
end;

procedure TViewIDEKanbanDock.DoNovaTarefa(Sender: TObject; AStatus: TStatusKanban);
var
  LDlg: TViewModalTarefa;
  LTarefa: TTarefa;
begin
  LDlg := TViewModalTarefa.Create(Self);
  try
    LDlg.DefinirController(FController);
    LTarefa := FController.CriarNovaTarefa(AStatus);
    try
      LDlg.CarregarTarefa(LTarefa);
      if LDlg.ShowModal = mrOk then
      begin
        LDlg.PreencherTarefa(LTarefa);
        FController.SalvarTarefa(LTarefa);
      end;
    finally
      LTarefa.Free;
    end;
  finally
    LDlg.Free;
  end;
end;

procedure TViewIDEKanbanDock.DoEditarCard(Sender: TObject; ATarefaID: Int64);
var
  LDlg: TViewModalTarefa;
  LTarefa: TTarefa;
begin
  LTarefa := FController.Service.ObterTarefa(ATarefaID);
  if LTarefa = nil then Exit;

  try
    LDlg := TViewModalTarefa.Create(Self);
    try
      LDlg.DefinirController(FController);
      LDlg.CarregarTarefa(LTarefa);
      if LDlg.ShowModal = mrOk then
      begin
        LDlg.PreencherTarefa(LTarefa);
        FController.SalvarTarefa(LTarefa);
      end;
    finally
      LDlg.Free;
    end;
  finally
    LTarefa.Free;
  end;
end;

procedure TViewIDEKanbanDock.DoExcluirCard(Sender: TObject; ATarefaID: Int64);
begin
  if MessageDlg('Excluir Tarefa',
    Format('Tem certeza que deseja excluir permanentemente a tarefa #%d?', [ATarefaID]),
    mtConfirmation, [mbYes, mbNo], 0) = mrYes then
  begin
    FController.ExcluirTarefa(ATarefaID);
  end;
end;

procedure TViewIDEKanbanDock.DoNavegarCodigo(Sender: TObject; const AUnit: string; ALinha: Integer);
begin
  FController.NavegarParaCodigo(AUnit, ALinha);
end;

procedure TViewIDEKanbanDock.DoMoverStatus(Sender: TObject; ATarefaID: Int64; ANovoStatus: TStatusKanban);
begin
  FController.MoverTarefa(ATarefaID, ANovoStatus, 0);
end;

procedure TViewIDEKanbanDock.DoCardDrop(Sender: TObject; ATarefaID: Int64; ANovoStatus: TStatusKanban; APosicao: Integer);
begin
  FController.MoverTarefa(ATarefaID, ANovoStatus, APosicao);
end;

end.
