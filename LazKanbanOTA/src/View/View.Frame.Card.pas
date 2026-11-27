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

  { Controle visual do Card Kanban implementado como CustomControl programático }
  TFrameCard = class(TCustomControl)
  private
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

    procedure FrameMouseDown(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure pnlCardDragOver(Sender, Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean);
    procedure pnlCardDragDrop(Sender, Source: TObject; X, Y: Integer);
    procedure btnUnitLinhaClick(Sender: TObject);
    procedure btnEditarClick(Sender: TObject);
    procedure btnExcluirClick(Sender: TObject);
    procedure btnMoverEsqClick(Sender: TObject);
    procedure btnMoverDirClick(Sender: TObject);
    procedure CardMouseEnter(Sender: TObject);
    procedure CardMouseLeave(Sender: TObject);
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
    property OnDragOver;
    property OnDragDrop;
  end;

implementation

{ TFrameCard }

constructor TFrameCard.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := [csAcceptsControls, csCaptureMouse, csClickEvents, csDoubleClicks, csParentBackground];
  FTarefaID := 0;
  FStatus := ksBacklog;
  FLinhaCodigo := 0;
  FPosicao := 0;
  Height := 115;

  pnlCard := TPanel.Create(Self);
  pnlCard.Parent := Self;
  pnlCard.Align := alClient;
  pnlCard.BorderSpacing.Around := 4;
  pnlCard.BevelOuter := bvRaised;
  pnlCard.BorderStyle := bsSingle;
  pnlCard.Color := clWindow;
  pnlCard.OnMouseDown := @FrameMouseDown;
  pnlCard.OnMouseEnter := @CardMouseEnter;
  pnlCard.OnMouseLeave := @CardMouseLeave;
  pnlCard.OnDblClick := @btnEditarClick;
  pnlCard.OnDragOver := @pnlCardDragOver;
  pnlCard.OnDragDrop := @pnlCardDragDrop;

  shpPrioridade := TShape.Create(Self);
  shpPrioridade.Parent := pnlCard;
  shpPrioridade.Align := alLeft;
  shpPrioridade.Width := 5;
  shpPrioridade.Pen.Style := psClear;
  shpPrioridade.Brush.Color := clHighlight;

  pnlHeader := TPanel.Create(Self);
  pnlHeader.Parent := pnlCard;
  pnlHeader.Align := alTop;
  pnlHeader.Height := 24;
  pnlHeader.BevelOuter := bvNone;
  pnlHeader.OnMouseDown := @FrameMouseDown;

  lblTitulo := TLabel.Create(Self);
  lblTitulo.Parent := pnlHeader;
  lblTitulo.Align := alClient;
  lblTitulo.BorderSpacing.Left := 4;
  lblTitulo.Caption := 'Título da Tarefa';
  lblTitulo.Font.Style := [fsBold];
  lblTitulo.Layout := tlCenter;
  lblTitulo.OnMouseDown := @FrameMouseDown;
  lblTitulo.OnDblClick := @btnEditarClick;

  lblPrioridade := TLabel.Create(Self);
  lblPrioridade.Parent := pnlHeader;
  lblPrioridade.Align := alRight;
  lblPrioridade.Alignment := taRightJustify;
  lblPrioridade.BorderSpacing.Right := 4;
  lblPrioridade.Caption := 'Normal';
  lblPrioridade.Font.Height := -11;
  lblPrioridade.Font.Style := [fsBold];
  lblPrioridade.Layout := tlCenter;
  lblPrioridade.OnMouseDown := @FrameMouseDown;

  pnlFooter := TPanel.Create(Self);
  pnlFooter.Parent := pnlCard;
  pnlFooter.Align := alBottom;
  pnlFooter.Height := 28;
  pnlFooter.BevelOuter := bvNone;
  pnlFooter.OnMouseDown := @FrameMouseDown;

  pnlAcoes := TPanel.Create(Self);
  pnlAcoes.Parent := pnlFooter;
  pnlAcoes.Align := alRight;
  pnlAcoes.Width := 104;
  pnlAcoes.BevelOuter := bvNone;
  pnlAcoes.OnMouseDown := @FrameMouseDown;

  btnExcluir := TSpeedButton.Create(Self);
  btnExcluir.Parent := pnlAcoes;
  btnExcluir.Align := alRight;
  btnExcluir.Width := 26;
  btnExcluir.BorderSpacing.Around := 1;
  btnExcluir.Caption := '✖';
  btnExcluir.Flat := True;
  btnExcluir.Font.Color := clRed;
  btnExcluir.Font.Height := -11;
  btnExcluir.Hint := 'Excluir tarefa';
  btnExcluir.ShowHint := True;
  btnExcluir.OnClick := @btnExcluirClick;

  btnEditar := TSpeedButton.Create(Self);
  btnEditar.Parent := pnlAcoes;
  btnEditar.Align := alRight;
  btnEditar.Width := 26;
  btnEditar.BorderSpacing.Around := 1;
  btnEditar.Caption := '✏';
  btnEditar.Flat := True;
  btnEditar.Font.Height := -11;
  btnEditar.Hint := 'Editar tarefa';
  btnEditar.ShowHint := True;
  btnEditar.OnClick := @btnEditarClick;

  btnMoverDir := TSpeedButton.Create(Self);
  btnMoverDir.Parent := pnlAcoes;
  btnMoverDir.Align := alRight;
  btnMoverDir.Width := 22;
  btnMoverDir.BorderSpacing.Around := 1;
  btnMoverDir.Caption := '▶';
  btnMoverDir.Flat := True;
  btnMoverDir.Font.Height := -10;
  btnMoverDir.OnClick := @btnMoverDirClick;

  btnMoverEsq := TSpeedButton.Create(Self);
  btnMoverEsq.Parent := pnlAcoes;
  btnMoverEsq.Align := alRight;
  btnMoverEsq.Width := 22;
  btnMoverEsq.BorderSpacing.Around := 1;
  btnMoverEsq.Caption := '◀';
  btnMoverEsq.Flat := True;
  btnMoverEsq.Font.Height := -10;
  btnMoverEsq.OnClick := @btnMoverEsqClick;

  btnUnitLinha := TSpeedButton.Create(Self);
  btnUnitLinha.Parent := pnlFooter;
  btnUnitLinha.Align := alClient;
  btnUnitLinha.Margin := 2;
  btnUnitLinha.BorderSpacing.Around := 2;
  btnUnitLinha.Caption := '';
  btnUnitLinha.Flat := True;
  btnUnitLinha.Font.Color := clNavy;
  btnUnitLinha.Font.Height := -11;
  btnUnitLinha.Font.Style := [fsUnderline];
  btnUnitLinha.Visible := False;
  btnUnitLinha.OnClick := @btnUnitLinhaClick;

  lblDescricao := TLabel.Create(Self);
  lblDescricao.Parent := pnlCard;
  lblDescricao.Align := alClient;
  lblDescricao.BorderSpacing.Left := 4;
  lblDescricao.BorderSpacing.Right := 4;
  lblDescricao.Caption := '';
  lblDescricao.Font.Color := clGrayText;
  lblDescricao.Font.Height := -11;
  lblDescricao.WordWrap := True;
  lblDescricao.OnMouseDown := @FrameMouseDown;
  lblDescricao.OnDblClick := @btnEditarClick;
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
      LBadgeText := Format('📄 %s:%d', [ExtractFileName(ATarefa.UnitRelacionada), ATarefa.LinhaCodigo]);
      btnUnitLinha.Caption := LBadgeText;
      btnUnitLinha.Hint := Format('Saltar para %s na linha %d no Source Editor', [ATarefa.UnitRelacionada, ATarefa.LinhaCodigo]);
      btnUnitLinha.ShowHint := True;
      btnUnitLinha.Visible := True;
    end
    else if ATarefa.UnitRelacionada <> '' then
    begin
      LBadgeText := ExtractFileName(ATarefa.UnitRelacionada);
      btnUnitLinha.Caption := '📄 ' + LBadgeText;
      btnUnitLinha.Hint := Format('Abrir %s no Source Editor', [ATarefa.UnitRelacionada]);
      btnUnitLinha.ShowHint := True;
      btnUnitLinha.Visible := True;
    end
    else
    begin
      btnUnitLinha.Caption := '';
      btnUnitLinha.Visible := False;
    end;
  end;

  // Habilitar/desabilitar botões direcionais de acordo com a coluna
  if btnMoverEsq <> nil then
  begin
    btnMoverEsq.Enabled := (FStatus > Low(TStatusKanban));
    if FStatus > Low(TStatusKanban) then
    begin
      btnMoverEsq.Hint := 'Mover para ' + StatusKanbanDisplay(Pred(FStatus));
      btnMoverEsq.ShowHint := True;
    end
    else
      btnMoverEsq.ShowHint := False;
  end;
  if btnMoverDir <> nil then
  begin
    btnMoverDir.Enabled := (FStatus < High(TStatusKanban));
    if FStatus < High(TStatusKanban) then
    begin
      btnMoverDir.Hint := 'Mover para ' + StatusKanbanDisplay(Succ(FStatus));
      btnMoverDir.ShowHint := True;
    end
    else
      btnMoverDir.ShowHint := False;
  end;
end;

procedure TFrameCard.pnlCardDragOver(Sender, Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean);
begin
  if Assigned(OnDragOver) then
    OnDragOver(Self, Source, X, Y, State, Accept);
end;

procedure TFrameCard.pnlCardDragDrop(Sender, Source: TObject; X, Y: Integer);
begin
  if Assigned(OnDragDrop) then
    OnDragDrop(Self, Source, X, Y);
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
  if Assigned(FOnEditar) and (FTarefaID > 0) then
    FOnEditar(Self, FTarefaID);
end;

procedure TFrameCard.btnExcluirClick(Sender: TObject);
begin
  if Assigned(FOnExcluir) and (FTarefaID > 0) then
    FOnExcluir(Self, FTarefaID);
end;

procedure TFrameCard.btnMoverEsqClick(Sender: TObject);
begin
  if Assigned(FOnMoverStatus) and (FTarefaID > 0) and (FStatus > Low(TStatusKanban)) then
    FOnMoverStatus(Self, FTarefaID, Pred(FStatus));
end;

procedure TFrameCard.btnMoverDirClick(Sender: TObject);
begin
  if Assigned(FOnMoverStatus) and (FTarefaID > 0) and (FStatus < High(TStatusKanban)) then
    FOnMoverStatus(Self, FTarefaID, Succ(FStatus));
end;

procedure TFrameCard.CardMouseEnter(Sender: TObject);
begin
  if pnlCard <> nil then
    pnlCard.Color := $00F5F5F5;
end;

procedure TFrameCard.CardMouseLeave(Sender: TObject);
begin
  if pnlCard <> nil then
    pnlCard.Color := clWindow;
end;

end.
