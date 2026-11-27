unit View.Modal.Tarefa;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, Graphics, Dialogs, StdCtrls, ExtCtrls,
  Spin, Buttons,
  Model.Entity.Coluna, Model.Entity.Tarefa, Controller.Kanban;

type
  { Formulário Modal de Criação e Edição de Tarefa }
  TViewModalTarefa = class(TForm)
    pnlCorpo: TPanel;
    lblTitulo: TLabel;
    edtTitulo: TEdit;
    lblDescricao: TLabel;
    memDescricao: TMemo;
    pnlColunas: TPanel;
    pnlColunaStatus: TPanel;
    lblStatus: TLabel;
    cmbStatus: TComboBox;
    pnlColunaPrioridade: TPanel;
    lblPrioridade: TLabel;
    cmbPrioridade: TComboBox;
    grpVinculoIDE: TGroupBox;
    lblUnit: TLabel;
    edtUnit: TEdit;
    lblLinha: TLabel;
    spnLinha: TSpinEdit;
    btnCapturarEditor: TBitBtn;
    pnlBotoes: TPanel;
    btnSalvar: TBitBtn;
    btnCancelar: TBitBtn;

    procedure btnCapturarEditorClick(Sender: TObject);
    procedure btnSalvarClick(Sender: TObject);
  private
    FController: TKanbanController;
    FTarefaID: Int64;
    FCriadoEm: TDateTime;
    FPosicao: Integer;
    FProjetoHash: string;
    FProjetoNome: string;
  public
    constructor Create(AOwner: TComponent); override;

    procedure DefinirController(AController: TKanbanController);
    procedure CarregarTarefa(ATarefa: TTarefa);
    procedure PreencherTarefa(ATarefa: TTarefa);
  end;

implementation

{$R *.lfm}

{ TViewModalTarefa }

constructor TViewModalTarefa.Create(AOwner: TComponent);
var
  LSt: TStatusKanban;
  LPri: TPrioridadeTarefa;
begin
  inherited Create(AOwner);
  FTarefaID := 0;
  FPosicao := 0;
  FCriadoEm := Now;

  // Preenche combos
  cmbStatus.Items.Clear;
  for LSt := Low(TStatusKanban) to High(TStatusKanban) do
    cmbStatus.Items.Add(StatusKanbanDisplay(LSt));
  cmbStatus.ItemIndex := Ord(ksAFazer);

  cmbPrioridade.Items.Clear;
  for LPri := Low(TPrioridadeTarefa) to High(TPrioridadeTarefa) do
    cmbPrioridade.Items.Add(PrioridadeDisplay(LPri));
  cmbPrioridade.ItemIndex := Ord(ptNormal);
end;

procedure TViewModalTarefa.DefinirController(AController: TKanbanController);
begin
  FController := AController;
end;

procedure TViewModalTarefa.CarregarTarefa(ATarefa: TTarefa);
begin
  if ATarefa = nil then Exit;

  FTarefaID    := ATarefa.ID;
  FCriadoEm    := ATarefa.CriadoEm;
  FPosicao     := ATarefa.Posicao;
  FProjetoHash := ATarefa.ProjetoHash;
  FProjetoNome := ATarefa.ProjetoNome;

  if FTarefaID > 0 then
    Caption := Format('Editar Tarefa #%d', [FTarefaID])
  else
    Caption := 'Nova Tarefa Kanban';

  edtTitulo.Text       := ATarefa.Titulo;
  memDescricao.Text    := ATarefa.Descricao;
  cmbStatus.ItemIndex  := Ord(ATarefa.Status);
  cmbPrioridade.ItemIndex := Ord(ATarefa.Prioridade);
  edtUnit.Text         := ATarefa.UnitRelacionada;
  spnLinha.Value       := ATarefa.LinhaCodigo;
end;

procedure TViewModalTarefa.PreencherTarefa(ATarefa: TTarefa);
begin
  if ATarefa = nil then Exit;

  ATarefa.ID              := FTarefaID;
  ATarefa.ProjetoHash     := FProjetoHash;
  ATarefa.ProjetoNome     := FProjetoNome;
  ATarefa.Titulo          := Trim(edtTitulo.Text);
  ATarefa.Descricao       := Trim(memDescricao.Text);
  if cmbStatus.ItemIndex >= 0 then
    ATarefa.Status := TStatusKanban(cmbStatus.ItemIndex)
  else
    ATarefa.Status := ksAFazer;

  if cmbPrioridade.ItemIndex >= 0 then
    ATarefa.Prioridade := TPrioridadeTarefa(cmbPrioridade.ItemIndex)
  else
    ATarefa.Prioridade := ptNormal;

  ATarefa.UnitRelacionada := Trim(edtUnit.Text);
  ATarefa.LinhaCodigo     := spnLinha.Value;
  ATarefa.Posicao         := FPosicao;
  ATarefa.CriadoEm        := FCriadoEm;
  ATarefa.AtualizadoEm    := Now;
end;

procedure TViewModalTarefa.btnCapturarEditorClick(Sender: TObject);
var
  LUnit: string;
  LLinha: Integer;
begin
  if FController = nil then Exit;

  if FController.CapturarContextoEditor(LUnit, LLinha) then
  begin
    edtUnit.Text := LUnit;
    spnLinha.Value := LLinha;
  end
  else
    ShowMessage('Nenhum arquivo ativo aberto no Source Editor do Lazarus.');
end;

procedure TViewModalTarefa.btnSalvarClick(Sender: TObject);
begin
  if Trim(edtTitulo.Text) = '' then
  begin
    ShowMessage('Por favor, informe o título da tarefa.');
    edtTitulo.SetFocus;
    Exit;
  end;

  ModalResult := mrOk;
end;

end.
