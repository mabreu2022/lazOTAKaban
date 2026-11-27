unit Service.Tarefa;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, md5, LazFileUtils,
  // IDEIntf
  LazIDEIntf, SrcEditorIntf, ProjectIntf,
  // Model & Interfaces
  Model.Entity.Coluna, Model.Entity.Tarefa,
  Interfaces.DAO.Tarefa, Interfaces.Service.Tarefa,
  DAO.Tarefa.Firebird, DAO.Connection.Firebird;

type
  { Implementação do Serviço de Negócio do Kanban e Integração com a IDE Lazarus }
  TTarefaService = class(TInterfacedObject, ITarefaService)
  private
    FDAO: ITarefaDAO;
  public
    constructor Create(ADAO: ITarefaDAO = nil);
    destructor Destroy; override;

    function CarregarTarefasProjeto(const AProjetoHash: string): TTarefaList;
    function CarregarPorStatus(const AProjetoHash: string; AStatus: TStatusKanban): TTarefaList;
    function ObterTarefa(AID: Int64): TTarefa;
    function SalvarTarefa(ATarefa: TTarefa): Int64;
    procedure RemoverTarefa(AID: Int64);
    procedure MoverTarefa(AID: Int64; ANovoStatus: TStatusKanban; ANovaPosicao: Integer);
    procedure ReordenarTarefas(const AProjetoHash: string; AStatus: TStatusKanban; const ATarefaIDs: array of Int64);

    { Integração com o SourceEditor e Navegação de Código }
    function CapturarContextoEditor(out AUnit: string; out ALinha: Integer): Boolean;
    procedure NavegarParaCodigo(const AUnit: string; ALinha: Integer);

    { Detecção do Projeto Ativo no Lazarus IDE }
    function ObterIdentificadorProjetoAtivo(out AProjetoHash, AProjetoNome: string): Boolean;
    function TestarConexaoBD: Boolean;
    function ObterCaminhoConfiguracao: string;
  end;

implementation

{ TTarefaService }

constructor TTarefaService.Create(ADAO: ITarefaDAO);
begin
  inherited Create;
  if ADAO <> nil then
    FDAO := ADAO
  else
    FDAO := TTarefaFirebirdDAO.Create;
end;

destructor TTarefaService.Destroy;
begin
  FDAO := nil;
  inherited Destroy;
end;

function TTarefaService.CarregarTarefasProjeto(const AProjetoHash: string): TTarefaList;
begin
  Result := FDAO.ListarPorProjeto(AProjetoHash);
end;

function TTarefaService.CarregarPorStatus(const AProjetoHash: string; AStatus: TStatusKanban): TTarefaList;
begin
  Result := FDAO.ListarPorProjetoEStatus(AProjetoHash, AStatus);
end;

function TTarefaService.ObterTarefa(AID: Int64): TTarefa;
begin
  Result := FDAO.ObterPorId(AID);
end;

function TTarefaService.SalvarTarefa(ATarefa: TTarefa): Int64;
begin
  if ATarefa = nil then Exit(0);

  ATarefa.AtualizadoEm := Now;

  if ATarefa.ID <= 0 then
  begin
    ATarefa.CriadoEm := Now;
    Result := FDAO.Inserir(ATarefa);
  end
  else
  begin
    FDAO.Atualizar(ATarefa);
    Result := ATarefa.ID;
  end;
end;

procedure TTarefaService.RemoverTarefa(AID: Int64);
begin
  FDAO.Excluir(AID);
end;

procedure TTarefaService.MoverTarefa(AID: Int64; ANovoStatus: TStatusKanban; ANovaPosicao: Integer);
begin
  FDAO.AtualizarStatusEPosicao(AID, ANovoStatus, ANovaPosicao);
end;

procedure TTarefaService.ReordenarTarefas(const AProjetoHash: string; AStatus: TStatusKanban; const ATarefaIDs: array of Int64);
begin
  FDAO.Reordenar(AProjetoHash, AStatus, ATarefaIDs);
end;

function TTarefaService.CapturarContextoEditor(out AUnit: string; out ALinha: Integer): Boolean;
var
  LEditor: TSourceEditorInterface;
  LFileName: string;
  LProjDir: string;
begin
  AUnit := '';
  ALinha := 1;
  Result := False;

  if SourceEditorManagerIntf = nil then Exit;

  LEditor := SourceEditorManagerIntf.ActiveEditor;
  if LEditor = nil then Exit;

  LFileName := LEditor.FileName;
  if LFileName = '' then Exit;

  ALinha := LEditor.CursorTextXY.Y;
  if ALinha <= 0 then ALinha := 1;

  // Se houver projeto ativo, calcula o caminho relativo limpo
  if (LazarusIDE <> nil) and (LazarusIDE.ActiveProject <> nil) then
  begin
    LProjDir := ExtractFilePath(LazarusIDE.ActiveProject.ProjectInfoFile);
    if (LProjDir <> '') and (Pos(LowerCase(LProjDir), LowerCase(LFileName)) = 1) then
      AUnit := Copy(LFileName, Length(LProjDir) + 1, Length(LFileName))
    else
      AUnit := ExtractFileName(LFileName);
  end
  else
    AUnit := ExtractFileName(LFileName);

  Result := True;
end;

procedure TTarefaService.NavegarParaCodigo(const AUnit: string; ALinha: Integer);
var
  LFullPath: string;
  LProjDir: string;
begin
  if (AUnit = '') or (LazarusIDE = nil) then Exit;

  LFullPath := AUnit;

  // Se o caminho for relativo, tenta resolver com o diretório do projeto ativo
  if not FilenameIsAbsolute(LFullPath) then
  begin
    if (LazarusIDE.ActiveProject <> nil) and (LazarusIDE.ActiveProject.ProjectInfoFile <> '') then
    begin
      LProjDir := ExtractFilePath(LazarusIDE.ActiveProject.ProjectInfoFile);
      if FileExists(LProjDir + LFullPath) then
        LFullPath := LProjDir + LFullPath
      else if FileExists(LProjDir + ExtractFileName(LFullPath)) then
        LFullPath := LProjDir + ExtractFileName(LFullPath);
    end;
  end;

  if ALinha <= 0 then ALinha := 1;

  // Chama a API da IDE para abrir o arquivo e posicionar o cursor na linha indicada
  LazarusIDE.DoOpenFileAndJumpToPos(LFullPath, Point(1, ALinha), -1, -1, -1, []);
end;

function TTarefaService.ObterIdentificadorProjetoAtivo(out AProjetoHash, AProjetoNome: string): Boolean;
var
  LProjFile: string;
begin
  AProjetoHash := 'GLOBAL';
  AProjetoNome := 'Quadro Global (Sem Projeto Ativo)';
  Result := False;

  if (LazarusIDE <> nil) and (LazarusIDE.ActiveProject <> nil) then
  begin
    LProjFile := LazarusIDE.ActiveProject.ProjectInfoFile;
    if LProjFile <> '' then
    begin
      AProjetoNome := ExtractFileName(LProjFile);
      AProjetoHash := MD5Print(MD5String(LowerCase(Trim(LProjFile))));
      Result := True;
    end
    else
    begin
      AProjetoNome := 'Projeto Novo (Não Salvo)';
      AProjetoHash := 'UNSAVED_PROJECT';
      Result := True;
    end;
  end;
end;

function TTarefaService.TestarConexaoBD: Boolean;
begin
  Result := FDAO.TestarConexao;
end;

function TTarefaService.ObterCaminhoConfiguracao: string;
begin
  Result := TFirebirdConnectionManager.GetInstance.IniFilePath;
end;

end.
