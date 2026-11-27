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

  { Frame da Coluna Kanban }
  TFrameColuna = class(TFrame)
    pnlColuna: TPanel;
    pnlHeader: TPanel;
    shpAccent: TShape;
    lblTitulo: TLabel;
    lblContador: TLabel;
    btnAdicionar: TSpeedButton;
    sbxCards: TScrollBox;

    procedure btnAdicionarClick(Sender: TObject);
    procedure sbxCardsDragOver(Sender, Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean);
    procedure sbxCardsDragDrop(Sender, Source: TObject; X, Y: Integer);
  private
    FStatus: TStatusKanban;
    FCards: specialize TFPGObjectList<TFrameCard>;

    FOnNovaTarefa: TColunaNotifyStatusEvent;
    FOnEditarCard: TCardNotifyEvent;
    FOnExcluirCard: TCardNotifyEvent;
    FOnNavegarCodigo: TCardNavigateEvent;
    FOnMoverCard: TCardMoveStatusEvent;
    FOnCardDrop: TColunaCardDropEvent;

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

{$R *.lfm}

{ TFrameColuna }

constructor TFrameColuna.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FCards := specialize TFPGObjectList<TFrameCard>.Create(False);
  FStatus := ksBacklog;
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
      LCard := TFrameCard.Create(nil);
      LCard.Name := Format('Card_%d_%d_%d', [Ord(FStatus), ALista[i].ID, i]);
      LCard.Parent := sbxCards;
      LCard.Align := alTop;
      LCard.Top := i * 115;
      LCard.CarregarTarefa(ALista[i]);

      // Encaminha eventos do card
      LCard.OnEditar        := FOnEditarCard;
      LCard.OnExcluir       := FOnExcluirCard;
      LCard.OnNavegarCodigo := FOnNavegarCodigo;
      LCard.OnMoverStatus   := FOnMoverCard;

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
begin
  LCard := ExtrairCardDeSource(Source);
  if LCard = nil then Exit;

  // Calcula a posição aproximada com base na coordenada Y
  LTargetIndex := 0;
  for i := 0 to FCards.Count - 1 do
  begin
    if Y > (FCards[i].Top + (FCards[i].Height div 2)) then
      Inc(LTargetIndex);
  end;

  if Assigned(FOnCardDrop) then
    FOnCardDrop(Self, LCard.TarefaID, FStatus, LTargetIndex);
end;

end.
