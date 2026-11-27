unit View.Frame.Card;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, ExtCtrls, StdCtrls, Buttons, Graphics,
  Model.Entity.Coluna, Model.Entity.Tarefa;

type
  { Eventos do Card }
  TCardNotifyEvent = procedure(Sender: TObject; ATarefaID: Int64) of object;
  TCardNavigateEvent = procedure(Sender: TObject; const AUnit: string; ALinha: Integer) of object;
  TCardMoveStatusEvent = procedure(Sender: TObject; ATarefaID: Int64; ANovoStatus: TStatusKanban) of object;

  { Frame visual do Card Kanban }
  TFrameCard = class(TFrame)
    pnlCard: TPanel;
    shpPrioridade: TShape;
    pnlHeader: TPanel;
    lblTitulo: TLabel;
    lblPrioridade: TLabel;
    lblDescricao: TLabel;
    pnlFooter: TPanel;
    btnUnitLinha: TSpeedButton;
    pnlAcoes: TPanel;
    btnMoverEsq: TSpeedButton;
    btnMoverDir: TSpeedButton;
    btnEditar: TSpeedButton;
    btnExcluir: TSpeedButton;

    procedure FrameMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure btnUnitLinhaClick(Sender: TObject);
    procedure btnEditarClick(Sender: TObject);
    procedure btnExcluirClick(Sender: TObject);
    procedure btnMoverEsqClick(Sender: TObject);
    procedure btnMoverDirClick(Sender: TObject);
    procedure CardMouseEnter(Sender: TObject);
    procedure CardMouseLeave(Sender: TObject);
  private
    FTarefaID: Int64;
    FStatus: TStatusKanban;
    FPrioridade: TPrioridadeTarefa;
    FUnitRelacionada: string;
    FLinhaCodigo: Integer;
    FPosicao: Integer;

    FOnEditar: TCardNotifyEvent;
    FOnExcluir: TCardNotifyEvent;
    FOnNavegarCodigo: TCardNavigateEvent;
    FOnMoverStatus: TCardMoveStatusEvent;
  public
    constructor Create(AOwner: TComponent); override;

    procedure CarregarTarefa(ATarefa: TTarefa);

    property TarefaID: Int64 read FTarefaID;
    property Status: TStatusKanban read FStatus;
    property Prioridade: TPrioridadeTarefa read FPrioridade;
    property UnitRelacionada: string read FUnitRelacionada;
    property LinhaCodigo: Integer read FLinhaCodigo;
    property Posicao: Integer read FPosicao;

    property OnEditar: TCardNotifyEvent read FOnEditar write FOnEditar;
    property OnExcluir: TCardNotifyEvent read FOnExcluir write FOnExcluir;
    property OnNavegarCodigo: TCardNavigateEvent read FOnNavegarCodigo write FOnNavegarCodigo;
    property OnMoverStatus: TCardMoveStatusEvent read FOnMoverStatus write FOnMoverStatus;
  end;

implementation

{$R *.lfm}

{ TFrameCard }

constructor TFrameCard.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FTarefaID := 0;
  FStatus := ksBacklog;
  FLinhaCodigo := 0;
  FPosicao := 0;
end;

procedure TFrameCard.CarregarTarefa(ATarefa: TTarefa);
var
  LBadgeText: string;
begin
  if ATarefa = nil then Exit;

  FTarefaID        := ATarefa.ID;
  FStatus          := ATarefa.Status;
  FPrioridade      := ATarefa.Prioridade;
  FUnitRelacionada := ATarefa.UnitRelacionada;
  FLinhaCodigo     := ATarefa.LinhaCodigo;
  FPosicao         := ATarefa.Posicao;

  if lblTitulo <> nil then
    lblTitulo.Caption := ATarefa.Titulo;
  if lblDescricao <> nil then
    lblDescricao.Caption := ATarefa.Descricao;

  // Prioridade e cor da faixa
  if shpPrioridade <> nil then
    shpPrioridade.Brush.Color := PrioridadeColor(ATarefa.Prioridade);
  if lblPrioridade <> nil then
  begin
    lblPrioridade.Caption := PrioridadeDisplay(ATarefa.Prioridade);
    lblPrioridade.Font.Color := PrioridadeColor(ATarefa.Prioridade);
  end;

  // Badge da Unit e Linha do editor
  if btnUnitLinha <> nil then
  begin
    if (ATarefa.UnitRelacionada <> '') and (ATarefa.LinhaCodigo > 0) then
    begin
      LBadgeText := Format('%s:%d', [ExtractFileName(ATarefa.UnitRelacionada), ATarefa.LinhaCodigo]);
      btnUnitLinha.Caption := ' ' + LBadgeText + ' ';
      btnUnitLinha.Hint := Format('Saltar para %s na linha %d no Source Editor', [ATarefa.UnitRelacionada, ATarefa.LinhaCodigo]);
      btnUnitLinha.ShowHint := True;
      btnUnitLinha.Visible := True;
    end
    else if ATarefa.UnitRelacionada <> '' then
    begin
      LBadgeText := ExtractFileName(ATarefa.UnitRelacionada);
      btnUnitLinha.Caption := ' ' + LBadgeText + ' ';
      btnUnitLinha.Hint := Format('Abrir %s no Source Editor', [ATarefa.UnitRelacionada]);
      btnUnitLinha.ShowHint := True;
      btnUnitLinha.Visible := True;
    end
    else
    begin
      btnUnitLinha.Visible := False;
    end;
  end;

  // Habilitar/desabilitar botões direcionais de acordo com a coluna
  if btnMoverEsq <> nil then
    btnMoverEsq.Enabled := (FStatus > Low(TStatusKanban));
  if btnMoverDir <> nil then
    btnMoverDir.Enabled := (FStatus < High(TStatusKanban));
end;

procedure TFrameCard.FrameMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbLeft then
  begin
    // Inicia a operação nativa de Drag-and-Drop do Lazarus LCL
    BeginDrag(False);
  end;
end;

procedure TFrameCard.btnUnitLinhaClick(Sender: TObject);
begin
  if Assigned(FOnNavegarCodigo) and (FUnitRelacionada <> '') then
    FOnNavegarCodigo(Self, FUnitRelacionada, FLinhaCodigo);
end;

procedure TFrameCard.btnEditarClick(Sender: TObject);
begin
  if Assigned(FOnEditar) then
    FOnEditar(Self, FTarefaID);
end;

procedure TFrameCard.btnExcluirClick(Sender: TObject);
begin
  if Assigned(FOnExcluir) then
    FOnExcluir(Self, FTarefaID);
end;

procedure TFrameCard.btnMoverEsqClick(Sender: TObject);
begin
  if (FStatus > Low(TStatusKanban)) and Assigned(FOnMoverStatus) then
    FOnMoverStatus(Self, FTarefaID, Pred(FStatus));
end;

procedure TFrameCard.btnMoverDirClick(Sender: TObject);
begin
  if (FStatus < High(TStatusKanban)) and Assigned(FOnMoverStatus) then
    FOnMoverStatus(Self, FTarefaID, Succ(FStatus));
end;

procedure TFrameCard.CardMouseEnter(Sender: TObject);
begin
  pnlCard.Color := $00FDFDFD;
end;

procedure TFrameCard.CardMouseLeave(Sender: TObject);
begin
  pnlCard.Color := clWindow;
end;

end.
