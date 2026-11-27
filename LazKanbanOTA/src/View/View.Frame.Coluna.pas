unit View.Frame.Coluna;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Forms, Controls, ExtCtrls, StdCtrls, Buttons, Graphics,
  fgl, Model.Entity.Coluna, Model.Entity.Tarefa, View.Frame.Card;

type
  { Eventos da Coluna }
  TColunaNotifyStatusEvent = procedure(Sender: TObject; AStatus: TStatusKanban) of object;
  TColunaCardDropEvent = procedure(Sender: TObject; ATarefaID: Int64; ANovoStatus: TStatusKanban; APosicao: Integer) of object;

  { Frame da Coluna Kanban implementado como CustomControl programático }
  TFrameColuna = class(TCustomControl)
  private
    pnlColuna: TPanel;
    pnlHeader: TPanel;
    shpAccent: TShape;
    lblTitulo: TLabel;
    lblContador: TLabel;
    btnAdicionar: TSpeedButton;
    sbxCards: TScrollBox;

    FStatus: TStatusKanban;
    FCards: specialize TFPGObjectList<TFrameCard>;

    FOnNovaTarefa: TColunaNotifyStatusEvent;
    FOnEditarCard: TCardNotifyEvent;
    FOnExcluirCard: TCardNotifyEvent;
    FOnNavegarCodigo: TCardNavigateEvent;
    FOnMoverCard: TCardMoveStatusEvent;
    FOnCardDrop: TColunaCardDropEvent;

    procedure btnAdicionarClick(Sender: TObject);
    procedure sbxCardsDragOver(Sender, Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean);
    procedure sbxCardsDragDrop(Sender, Source: TObject; X, Y: Integer);
    function ExtrairCardDeSource(ASource: TObject): TFrameCard;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure ConfigurarColuna(AStatus: TStatusKanban; const ATitulo: string; ACorBarra: TColor);
    procedure LimparCards;
    procedure AtualizarLista(ALista: TTarefaList);

    property Status: TStatusKanban read FStatus;
    property OnNovaTarefa: TColunaNotifyStatusEvent read FOnNovaTarefa write FOnNovaTarefa;
    property OnEditarCard: TCardNotifyEvent read FOnEditarCard write FOnEditarCard;
    property OnExcluirCard: TCardNotifyEvent read FOnExcluirCard write FOnExcluirCard;
    property OnNavegarCodigo: TCardNavigateEvent read FOnNavegarCodigo write FOnNavegarCodigo;
    property OnMoverCard: TCardMoveStatusEvent read FOnMoverCard write FOnMoverCard;
    property OnCardDrop: TColunaCardDropEvent read FOnCardDrop write FOnCardDrop;
  end;

implementation

{ TFrameColuna }

constructor TFrameColuna.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  ControlStyle := [csAcceptsControls, csCaptureMouse, csClickEvents, csDoubleClicks, csParentBackground];
  FCards := specialize TFPGObjectList<TFrameCard>.Create(False);
  FStatus := ksBacklog;

  pnlColuna := TPanel.Create(Self);
  pnlColuna.Parent := Self;
  pnlColuna.Align := alClient;
  pnlColuna.BorderSpacing.Around := 2;
  pnlColuna.BevelOuter := bvNone;
  pnlColuna.BorderStyle := bsSingle;
  pnlColuna.Color := clForm;
  pnlColuna.OnDragDrop := @sbxCardsDragDrop;
  pnlColuna.OnDragOver := @sbxCardsDragOver;

  pnlHeader := TPanel.Create(Self);
  pnlHeader.Parent := pnlColuna;
  pnlHeader.Align := alTop;
  pnlHeader.Height := 36;
  pnlHeader.BevelOuter := bvNone;
  pnlHeader.Color := clBtnFace;

  shpAccent := TShape.Create(Self);
  shpAccent.Parent := pnlHeader;
  shpAccent.Align := alTop;
  shpAccent.Height := 4;
  shpAccent.Pen.Style := psClear;
  shpAccent.Brush.Color := clHighlight;

  lblTitulo := TLabel.Create(Self);
  lblTitulo.Parent := pnlHeader;
  lblTitulo.Align := alClient;
  lblTitulo.BorderSpacing.Left := 8;
  lblTitulo.Caption := 'Coluna';
  lblTitulo.Font.Style := [fsBold];
  lblTitulo.Layout := tlCenter;

  lblContador := TLabel.Create(Self);
  lblContador.Parent := pnlHeader;
  lblContador.Align := alRight;
  lblContador.Alignment := taCenter;
  lblContador.AutoSize := False;
  lblContador.Width := 40;
  lblContador.Caption := '(0)';
  lblContador.Font.Color := clGrayText;
  lblContador.Font.Style := [fsBold];
  lblContador.Layout := tlCenter;

  btnAdicionar := TSpeedButton.Create(Self);
  btnAdicionar.Parent := pnlHeader;
  btnAdicionar.Align := alRight;
  btnAdicionar.Width := 36;
  btnAdicionar.Height := 24;
  btnAdicionar.BorderSpacing.Around := 4;
  btnAdicionar.Caption := '➕';
  btnAdicionar.Flat := True;
  btnAdicionar.Hint := 'Adicionar nova tarefa nesta coluna';
  btnAdicionar.ShowHint := True;
  btnAdicionar.OnClick := @btnAdicionarClick;

  sbxCards := TScrollBox.Create(Self);
  sbxCards.Parent := pnlColuna;
  sbxCards.Align := alClient;
  sbxCards.AutoScroll := True;
  sbxCards.BorderStyle := bsNone;
  sbxCards.OnDragDrop := @sbxCardsDragDrop;
  sbxCards.OnDragOver := @sbxCardsDragOver;
end;

destructor TFrameColuna.Destroy;
begin
  LimparCards;
  FreeAndNil(FCards);
  inherited Destroy;
end;

procedure TFrameColuna.ConfigurarColuna(AStatus: TStatusKanban; const ATitulo: string; ACorBarra: TColor);
begin
  FStatus := AStatus;
  if lblTitulo <> nil then
    lblTitulo.Caption := ATitulo;
  if shpAccent <> nil then
    shpAccent.Brush.Color := ACorBarra;
  if lblContador <> nil then
    lblContador.Caption := '(0)';
end;

procedure TFrameColuna.LimparCards;
var
  i: Integer;
begin
  if sbxCards = nil then Exit;
  sbxCards.DisableAutoSizing;
  try
    for i := FCards.Count - 1 downto 0 do
    begin
      if FCards[i] <> nil then
        FCards[i].Free;
    end;
    FCards.Clear;
  finally
    sbxCards.EnableAutoSizing;
  end;
  if lblContador <> nil then
    lblContador.Caption := '(0)';
end;

procedure TFrameColuna.AtualizarLista(ALista: TTarefaList);
var
  i: Integer;
  LCard: TFrameCard;
begin
  LimparCards;
  if (ALista = nil) or (sbxCards = nil) then Exit;

  sbxCards.DisableAutoSizing;
  try
    for i := 0 to ALista.Count - 1 do
    begin
      LCard := TFrameCard.Create(Self);
      LCard.Name := '';
      LCard.Parent := sbxCards;
      LCard.Align := alTop;
      LCard.Top := i * 120;
      LCard.CarregarTarefa(ALista[i]);

      // Encaminha eventos do card
      LCard.OnEditar        := FOnEditarCard;
      LCard.OnExcluir       := FOnExcluirCard;
      LCard.OnNavegarCodigo := FOnNavegarCodigo;
      LCard.OnMoverStatus   := FOnMoverCard;
      LCard.OnDragOver      := @sbxCardsDragOver;
      LCard.OnDragDrop      := @sbxCardsDragDrop;

      FCards.Add(LCard);
    end;
  finally
    sbxCards.EnableAutoSizing;
  end;

  if lblContador <> nil then
    lblContador.Caption := Format('(%d)', [ALista.Count]);
end;

procedure TFrameColuna.btnAdicionarClick(Sender: TObject);
begin
  if Assigned(FOnNovaTarefa) then
    FOnNovaTarefa(Self, FStatus);
end;

function TFrameColuna.ExtrairCardDeSource(ASource: TObject): TFrameCard;
var
  LCtrl: TControl;
begin
  Result := nil;
  if ASource = nil then Exit;

  if ASource is TFrameCard then
    Exit(TFrameCard(ASource));

  if ASource is TControl then
  begin
    LCtrl := TControl(ASource);
    while (LCtrl <> nil) and not (LCtrl is TFrameCard) do
      LCtrl := LCtrl.Parent;

    if LCtrl is TFrameCard then
      Result := TFrameCard(LCtrl);
  end;
end;

procedure TFrameColuna.sbxCardsDragOver(Sender, Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean);
var
  LCard: TFrameCard;
begin
  LCard := ExtrairCardDeSource(Source);
  // Aceita arrastar de qualquer coluna ou card
  Accept := (LCard <> nil);
end;

procedure TFrameColuna.sbxCardsDragDrop(Sender, Source: TObject; X, Y: Integer);
var
  LCard: TFrameCard;
  LTargetIndex: Integer;
  i: Integer;
  Pt: TPoint;
begin
  LCard := ExtrairCardDeSource(Source);
  if LCard = nil then Exit;

  // Se o evento foi disparado por um filho (ex: outro card ou painel), mapeia Y para o sbxCards
  if (Sender is TControl) and (Sender <> sbxCards) and (sbxCards <> nil) then
  begin
    Pt := TControl(Sender).ClientToScreen(Point(X, Y));
    Pt := sbxCards.ScreenToClient(Pt);
    Y := Pt.Y;
  end;

  // Calcula a posição aproximada com base na coordenada Y
  LTargetIndex := 0;
  for i := 0 to FCards.Count - 1 do
  begin
    if (FCards[i] <> LCard) and (Y > (FCards[i].Top + (FCards[i].Height div 2))) then
      Inc(LTargetIndex);
  end;

  if Assigned(FOnCardDrop) then
    FOnCardDrop(Self, LCard.TarefaID, FStatus, LTargetIndex);
end;

end.
