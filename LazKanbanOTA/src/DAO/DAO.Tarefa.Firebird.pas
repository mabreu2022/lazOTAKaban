unit DAO.Tarefa.Firebird;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, sqldb, db, Dialogs,
  Model.Entity.Coluna, Model.Entity.Tarefa,
  Interfaces.DAO.Tarefa, DAO.Connection.Firebird;

type
  { Implementação do DAO de Tarefas com persistência em Firebird 5.0 e fallback de memória }
  TTarefaFirebirdDAO = class(TInterfacedObject, ITarefaDAO)
  private
    FConnMgr: TFirebirdConnectionManager;
    FFallbackList: TTarefaList;
    FLastFallbackID: Int64;

    procedure TarefaFromDataset(AQry: TSQLQuery; ATarefa: TTarefa);
    function InserirFallback(ATarefa: TTarefa): Int64;
    procedure AtualizarFallback(ATarefa: TTarefa);
    procedure ExcluirFallback(AID: Int64);
  public
    constructor Create;
    destructor Destroy; override;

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

{ TTarefaFirebirdDAO }

constructor TTarefaFirebirdDAO.Create;
begin
  inherited Create;
  FConnMgr := TFirebirdConnectionManager.GetInstance;
  FFallbackList := TTarefaList.Create(True);
  FLastFallbackID := 1000;
end;

destructor TTarefaFirebirdDAO.Destroy;
begin
  FreeAndNil(FFallbackList);
  inherited Destroy;
end;

procedure TTarefaFirebirdDAO.TarefaFromDataset(AQry: TSQLQuery; ATarefa: TTarefa);
begin
  ATarefa.ID              := AQry.FieldByName('ID').AsLargeInt;
  ATarefa.ProjetoHash     := AQry.FieldByName('PROJETO_HASH').AsString;
  ATarefa.ProjetoNome     := AQry.FieldByName('PROJETO_NOME').AsString;
  ATarefa.Titulo          := AQry.FieldByName('TITULO').AsString;
  ATarefa.Descricao       := AQry.FieldByName('DESCRICAO').AsString;
  ATarefa.UnitRelacionada := AQry.FieldByName('UNIT_RELACIONADA').AsString;
  ATarefa.LinhaCodigo     := AQry.FieldByName('LINHA_CODIGO').AsInteger;
  ATarefa.Status          := StrToStatusKanban(AQry.FieldByName('STATUS').AsString);
  ATarefa.Prioridade      := StrToPrioridade(AQry.FieldByName('PRIORIDADE').AsString);
  ATarefa.Posicao         := AQry.FieldByName('POSICAO').AsInteger;
  ATarefa.CriadoEm        := AQry.FieldByName('CRIADO_EM').AsDateTime;
  ATarefa.AtualizadoEm    := AQry.FieldByName('ATUALIZADO_EM').AsDateTime;
end;

function TTarefaFirebirdDAO.TestarConexao: Boolean;
var
  LErr: string;
begin
  Result := FConnMgr.TestConnection(LErr);
end;

procedure TTarefaFirebirdDAO.GarantirTabelaCriada;
begin
  if FConnMgr.EnsureConnected then
    FConnMgr.EnsureDatabaseSchema;
end;

function TTarefaFirebirdDAO.ListarPorProjeto(const AProjetoHash: string): TTarefaList;
var
  LQry: TSQLQuery;
  LTarefa: TTarefa;
  i: Integer;
begin
  Result := TTarefaList.Create(True);

  if FConnMgr.EnsureConnected then
  begin
    LQry := FConnMgr.CreateQuery;
    try
      try
        if (AProjetoHash = 'GLOBAL') or (AProjetoHash = 'UNSAVED_PROJECT') then
        begin
          LQry.SQL.Text :=
            'SELECT ID, PROJETO_HASH, PROJETO_NOME, TITULO, DESCRICAO, UNIT_RELACIONADA, ' +
            '       LINHA_CODIGO, STATUS, PRIORIDADE, POSICAO, CRIADO_EM, ATUALIZADO_EM ' +
            'FROM IDE_KANBAN_TAREFAS ' +
            'WHERE (PROJETO_HASH = ''GLOBAL'' OR PROJETO_HASH = ''UNSAVED_PROJECT'') ' +
            'ORDER BY STATUS, POSICAO ASC, ID ASC';
        end
        else
        begin
          LQry.SQL.Text :=
            'SELECT ID, PROJETO_HASH, PROJETO_NOME, TITULO, DESCRICAO, UNIT_RELACIONADA, ' +
            '       LINHA_CODIGO, STATUS, PRIORIDADE, POSICAO, CRIADO_EM, ATUALIZADO_EM ' +
            'FROM IDE_KANBAN_TAREFAS ' +
            'WHERE PROJETO_HASH = :PROJETO_HASH ' +
            'ORDER BY STATUS, POSICAO ASC, ID ASC';
          LQry.ParamByName('PROJETO_HASH').AsString := AProjetoHash;
        end;
        LQry.Open;

        while not LQry.EOF do
        begin
          LTarefa := TTarefa.Create;
          TarefaFromDataset(LQry, LTarefa);
          Result.Add(LTarefa);
          LQry.Next;
        end;
        LQry.Close;
        Exit;
      except
        // Em caso de falha de banco, cai para o fallback
      end;
    finally
      LQry.Free;
    end;
  end;

  // Fallback em memória
  for i := 0 to FFallbackList.Count - 1 do
  begin
    if (FFallbackList[i].ProjetoHash = AProjetoHash) or (AProjetoHash = 'GLOBAL') or (AProjetoHash = 'UNSAVED_PROJECT') then
      Result.Add(FFallbackList[i].Clone);
  end;
end;

function TTarefaFirebirdDAO.ListarPorProjetoEStatus(const AProjetoHash: string; AStatus: TStatusKanban): TTarefaList;
var
  LQry: TSQLQuery;
  LTarefa: TTarefa;
  i: Integer;
begin
  Result := TTarefaList.Create(True);

  if FConnMgr.EnsureConnected then
  begin
    LQry := FConnMgr.CreateQuery;
    try
      try
        if (AProjetoHash = 'GLOBAL') or (AProjetoHash = 'UNSAVED_PROJECT') then
        begin
          LQry.SQL.Text :=
            'SELECT ID, PROJETO_HASH, PROJETO_NOME, TITULO, DESCRICAO, UNIT_RELACIONADA, ' +
            '       LINHA_CODIGO, STATUS, PRIORIDADE, POSICAO, CRIADO_EM, ATUALIZADO_EM ' +
            'FROM IDE_KANBAN_TAREFAS ' +
            'WHERE (PROJETO_HASH = ''GLOBAL'' OR PROJETO_HASH = ''UNSAVED_PROJECT'') AND STATUS = :STATUS ' +
            'ORDER BY POSICAO ASC, ID ASC';
          LQry.ParamByName('STATUS').AsString := StatusKanbanToStr(AStatus);
        end
        else
        begin
          LQry.SQL.Text :=
            'SELECT ID, PROJETO_HASH, PROJETO_NOME, TITULO, DESCRICAO, UNIT_RELACIONADA, ' +
            '       LINHA_CODIGO, STATUS, PRIORIDADE, POSICAO, CRIADO_EM, ATUALIZADO_EM ' +
            'FROM IDE_KANBAN_TAREFAS ' +
            'WHERE PROJETO_HASH = :PROJETO_HASH AND STATUS = :STATUS ' +
            'ORDER BY POSICAO ASC, ID ASC';
          LQry.ParamByName('PROJETO_HASH').AsString := AProjetoHash;
          LQry.ParamByName('STATUS').AsString := StatusKanbanToStr(AStatus);
        end;
        LQry.Open;

        while not LQry.EOF do
        begin
          LTarefa := TTarefa.Create;
          TarefaFromDataset(LQry, LTarefa);
          Result.Add(LTarefa);
          LQry.Next;
        end;
        LQry.Close;
        Exit;
      except
        // Fallback
      end;
    finally
      LQry.Free;
    end;
  end;

  // Fallback em memória
  for i := 0 to FFallbackList.Count - 1 do
  begin
    if (FFallbackList[i].ProjetoHash = AProjetoHash) and (FFallbackList[i].Status = AStatus) then
      Result.Add(FFallbackList[i].Clone);
  end;
end;

function TTarefaFirebirdDAO.ObterPorId(AID: Int64): TTarefa;
var
  LQry: TSQLQuery;
  LTarefa: TTarefa;
  i: Integer;
begin
  Result := nil;

  if FConnMgr.EnsureConnected then
  begin
    LQry := FConnMgr.CreateQuery;
    try
      try
        LQry.SQL.Text :=
          'SELECT ID, PROJETO_HASH, PROJETO_NOME, TITULO, DESCRICAO, UNIT_RELACIONADA, ' +
          '       LINHA_CODIGO, STATUS, PRIORIDADE, POSICAO, CRIADO_EM, ATUALIZADO_EM ' +
          'FROM IDE_KANBAN_TAREFAS WHERE ID = :ID';
        LQry.ParamByName('ID').AsLargeInt := AID;
        LQry.Open;

        if not LQry.EOF then
        begin
          LTarefa := TTarefa.Create;
          TarefaFromDataset(LQry, LTarefa);
          Result := LTarefa;
        end;
        LQry.Close;
        Exit;
      except
        // Fallback
      end;
    finally
      LQry.Free;
    end;
  end;

  // Fallback
  for i := 0 to FFallbackList.Count - 1 do
  begin
    if FFallbackList[i].ID = AID then
      Exit(FFallbackList[i].Clone);
  end;
end;

function TTarefaFirebirdDAO.Inserir(ATarefa: TTarefa): Int64;
var
  LQry: TSQLQuery;
  LTrans: TSQLTransaction;
begin
  Result := 0;
  if ATarefa = nil then Exit;

  if FConnMgr.EnsureConnected then
  begin
    LTrans := FConnMgr.Transaction;
    LQry := FConnMgr.CreateQuery;
    try
      try
        if not LTrans.Active then
          LTrans.StartTransaction;

        // Firebird 5.0 com RETURNING ID (sem ponto-e-vírgula no final da query)
        LQry.SQL.Text :=
          'INSERT INTO IDE_KANBAN_TAREFAS (' +
          '  PROJETO_HASH, PROJETO_NOME, TITULO, DESCRICAO, UNIT_RELACIONADA, ' +
          '  LINHA_CODIGO, STATUS, PRIORIDADE, POSICAO, CRIADO_EM, ATUALIZADO_EM ' +
          ') VALUES (' +
          '  :PROJETO_HASH, :PROJETO_NOME, :TITULO, :DESCRICAO, :UNIT_RELACIONADA, ' +
          '  :LINHA_CODIGO, :STATUS, :PRIORIDADE, :POSICAO, :CRIADO_EM, :ATUALIZADO_EM ' +
          ') RETURNING ID';

        LQry.ParamByName('PROJETO_HASH').AsString     := ATarefa.ProjetoHash;
        LQry.ParamByName('PROJETO_NOME').AsString     := ATarefa.ProjetoNome;
        LQry.ParamByName('TITULO').AsString           := ATarefa.Titulo;
        LQry.ParamByName('DESCRICAO').AsString        := ATarefa.Descricao;
        LQry.ParamByName('UNIT_RELACIONADA').AsString := ATarefa.UnitRelacionada;
        LQry.ParamByName('LINHA_CODIGO').AsInteger    := ATarefa.LinhaCodigo;
        LQry.ParamByName('STATUS').AsString           := StatusKanbanToStr(ATarefa.Status);
        LQry.ParamByName('PRIORIDADE').AsString       := PrioridadeToStr(ATarefa.Prioridade);
        LQry.ParamByName('POSICAO').AsInteger         := ATarefa.Posicao;
        LQry.ParamByName('CRIADO_EM').AsDateTime      := ATarefa.CriadoEm;
        LQry.ParamByName('ATUALIZADO_EM').AsDateTime  := ATarefa.AtualizadoEm;

        LQry.Open;
        if not LQry.EOF then
          Result := LQry.Fields[0].AsLargeInt;
        LQry.Close;

        LTrans.Commit;
        ATarefa.ID := Result;
        Exit;
      except
        on E: Exception do
        begin
          if (LTrans <> nil) and LTrans.Active then
            LTrans.Rollback;
          ShowMessage('Erro ao inserir tarefa no Firebird: ' + E.Message);
        end;
      end;
    finally
      LQry.Free;
    end;
  end;

  // Fallback em memória
  Result := InserirFallback(ATarefa);
end;

procedure TTarefaFirebirdDAO.Atualizar(ATarefa: TTarefa);
var
  LQry: TSQLQuery;
  LTrans: TSQLTransaction;
begin
  if ATarefa = nil then Exit;

  if FConnMgr.EnsureConnected then
  begin
    LTrans := FConnMgr.Transaction;
    LQry := FConnMgr.CreateQuery;
    try
      try
        if not LTrans.Active then
          LTrans.StartTransaction;

        LQry.SQL.Text :=
          'UPDATE IDE_KANBAN_TAREFAS SET ' +
          '  PROJETO_HASH = :PROJETO_HASH, ' +
          '  PROJETO_NOME = :PROJETO_NOME, ' +
          '  TITULO = :TITULO, ' +
          '  DESCRICAO = :DESCRICAO, ' +
          '  UNIT_RELACIONADA = :UNIT_RELACIONADA, ' +
          '  LINHA_CODIGO = :LINHA_CODIGO, ' +
          '  STATUS = :STATUS, ' +
          '  PRIORIDADE = :PRIORIDADE, ' +
          '  POSICAO = :POSICAO, ' +
          '  ATUALIZADO_EM = :ATUALIZADO_EM ' +
          'WHERE ID = :ID';

        LQry.ParamByName('ID').AsLargeInt             := ATarefa.ID;
        LQry.ParamByName('PROJETO_HASH').AsString     := ATarefa.ProjetoHash;
        LQry.ParamByName('PROJETO_NOME').AsString     := ATarefa.ProjetoNome;
        LQry.ParamByName('TITULO').AsString           := ATarefa.Titulo;
        LQry.ParamByName('DESCRICAO').AsString        := ATarefa.Descricao;
        LQry.ParamByName('UNIT_RELACIONADA').AsString := ATarefa.UnitRelacionada;
        LQry.ParamByName('LINHA_CODIGO').AsInteger    := ATarefa.LinhaCodigo;
        LQry.ParamByName('STATUS').AsString           := StatusKanbanToStr(ATarefa.Status);
        LQry.ParamByName('PRIORIDADE').AsString       := PrioridadeToStr(ATarefa.Prioridade);
        LQry.ParamByName('POSICAO').AsInteger         := ATarefa.Posicao;
        LQry.ParamByName('ATUALIZADO_EM').AsDateTime  := Now;

        LQry.ExecSQL;
        LTrans.Commit;
        Exit;
      except
        on E: Exception do
        begin
          if (LTrans <> nil) and LTrans.Active then
            LTrans.Rollback;
          ShowMessage('Erro ao atualizar tarefa no Firebird: ' + E.Message);
        end;
      end;
    finally
      LQry.Free;
    end;
  end;

  AtualizarFallback(ATarefa);
end;

procedure TTarefaFirebirdDAO.Excluir(AID: Int64);
var
  LQry: TSQLQuery;
  LTrans: TSQLTransaction;
begin
  if FConnMgr.EnsureConnected then
  begin
    LTrans := FConnMgr.Transaction;
    LQry := FConnMgr.CreateQuery;
    try
      try
        if not LTrans.Active then
          LTrans.StartTransaction;

        LQry.SQL.Text := 'DELETE FROM IDE_KANBAN_TAREFAS WHERE ID = :ID';
        LQry.ParamByName('ID').AsLargeInt := AID;
        LQry.ExecSQL;

        LTrans.Commit;
        Exit;
      except
        if LTrans.Active then
          LTrans.Rollback;
      end;
    finally
      LQry.Free;
    end;
  end;

  ExcluirFallback(AID);
end;

procedure TTarefaFirebirdDAO.AtualizarStatusEPosicao(AID: Int64; AStatus: TStatusKanban; APosicao: Integer);
var
  LQry: TSQLQuery;
  LTrans: TSQLTransaction;
  i: Integer;
begin
  if FConnMgr.EnsureConnected then
  begin
    LTrans := FConnMgr.Transaction;
    LQry := FConnMgr.CreateQuery;
    try
      try
        if not LTrans.Active then
          LTrans.StartTransaction;

        LQry.SQL.Text :=
          'UPDATE IDE_KANBAN_TAREFAS SET ' +
          '  STATUS = :STATUS, ' +
          '  POSICAO = :POSICAO, ' +
          '  ATUALIZADO_EM = :ATUALIZADO_EM ' +
          'WHERE ID = :ID';

        LQry.ParamByName('ID').AsLargeInt := AID;
        LQry.ParamByName('STATUS').AsString := StatusKanbanToStr(AStatus);
        LQry.ParamByName('POSICAO').AsInteger := APosicao;
        LQry.ParamByName('ATUALIZADO_EM').AsDateTime := Now;

        LQry.ExecSQL;
        LTrans.Commit;
        Exit;
      except
        on E: Exception do
        begin
          if (LTrans <> nil) and LTrans.Active then
            LTrans.Rollback;
          ShowMessage('Erro ao atualizar tarefa no Firebird: ' + E.Message);
        end;
      end;
    finally
      LQry.Free;
    end;
  end;

  // Fallback
  for i := 0 to FFallbackList.Count - 1 do
  begin
    if FFallbackList[i].ID = AID then
    begin
      FFallbackList[i].Status := AStatus;
      FFallbackList[i].Posicao := APosicao;
      FFallbackList[i].AtualizadoEm := Now;
      Break;
    end;
  end;
end;

procedure TTarefaFirebirdDAO.Reordenar(const AProjetoHash: string; AStatus: TStatusKanban; const ATarefaIDs: array of Int64);
var
  LQry: TSQLQuery;
  LTrans: TSQLTransaction;
  i, j: Integer;
begin
  if Length(ATarefaIDs) = 0 then Exit;

  if FConnMgr.EnsureConnected then
  begin
    LTrans := FConnMgr.Transaction;
    LQry := FConnMgr.CreateQuery;
    try
      try
        if not LTrans.Active then
          LTrans.StartTransaction;

        LQry.SQL.Text :=
          'UPDATE IDE_KANBAN_TAREFAS SET ' +
          '  STATUS = :STATUS, ' +
          '  POSICAO = :POSICAO, ' +
          '  ATUALIZADO_EM = :ATUALIZADO_EM ' +
          'WHERE ID = :ID';

        for i := 0 to High(ATarefaIDs) do
        begin
          LQry.ParamByName('ID').AsLargeInt := ATarefaIDs[i];
          LQry.ParamByName('STATUS').AsString := StatusKanbanToStr(AStatus);
          LQry.ParamByName('POSICAO').AsInteger := i;
          LQry.ParamByName('ATUALIZADO_EM').AsDateTime := Now;
          LQry.ExecSQL;
        end;

        LTrans.Commit;
        Exit;
      except
        if LTrans.Active then
          LTrans.Rollback;
      end;
    finally
      LQry.Free;
    end;
  end;

  // Fallback
  for i := 0 to High(ATarefaIDs) do
  begin
    for j := 0 to FFallbackList.Count - 1 do
    begin
      if FFallbackList[j].ID = ATarefaIDs[i] then
      begin
        FFallbackList[j].Status := AStatus;
        FFallbackList[j].Posicao := i;
        FFallbackList[j].AtualizadoEm := Now;
        Break;
      end;
    end;
  end;
end;

function TTarefaFirebirdDAO.InserirFallback(ATarefa: TTarefa): Int64;
var
  LClone: TTarefa;
begin
  Inc(FLastFallbackID);
  ATarefa.ID := FLastFallbackID;
  LClone := ATarefa.Clone;
  FFallbackList.Add(LClone);
  Result := ATarefa.ID;
end;

procedure TTarefaFirebirdDAO.AtualizarFallback(ATarefa: TTarefa);
var
  i: Integer;
begin
  for i := 0 to FFallbackList.Count - 1 do
  begin
    if FFallbackList[i].ID = ATarefa.ID then
    begin
      FFallbackList[i].Assign(ATarefa);
      Exit;
    end;
  end;
end;

procedure TTarefaFirebirdDAO.ExcluirFallback(AID: Int64);
var
  i: Integer;
begin
  for i := 0 to FFallbackList.Count - 1 do
  begin
    if FFallbackList[i].ID = AID then
    begin
      FFallbackList.Delete(i);
      Exit;
    end;
  end;
end;

end.
