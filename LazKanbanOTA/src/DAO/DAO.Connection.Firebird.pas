unit DAO.Connection.Firebird;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, IniFiles, sqldb, db, IBConnection, ibase60dyn,
  {$IFDEF WINDOWS}Windows,{$ENDIF}
  LazIDEIntf;

type
  { Configurações de conexão Firebird 5.0 }
  TFirebirdConfig = record
    Host: string;
    Port: Integer;
    Database: string;
    Username: string;
    Password: string;
    Charset: string;
    ClientLibrary: string;
    AutoCreate: Boolean;
  end;

  { Gerenciador de conexão com Firebird 5.0 lendo de lazkanban.ini }
  TFirebirdConnectionManager = class
  private
    class var FInstance: TFirebirdConnectionManager;
  private
    FConfig: TFirebirdConfig;
    FConnection: TIBConnection;
    FTransaction: TSQLTransaction;
    FIsConfigured: Boolean;
    FLastError: string;
    FConnectedSuccessfully: Boolean;
    function GetIniFilePath: string;
    procedure ConfigureConnection;
    procedure DiscoverDefaultClientLibrary;
  public
    constructor Create;
    destructor Destroy; override;

    class function GetInstance: TFirebirdConnectionManager;
    class procedure ReleaseInstance;

    procedure LoadConfig;
    procedure SaveConfig;

    function TestConnection(out AErrorMsg: string): Boolean;
    function EnsureConnected: Boolean;
    procedure Disconnect;

    function CreateQuery: TSQLQuery;
    function ExecuteDirect(const ASQL: string): Boolean;
    procedure EnsureDatabaseSchema;

    property Config: TFirebirdConfig read FConfig write FConfig;
    property Connection: TIBConnection read FConnection;
    property Transaction: TSQLTransaction read FTransaction;
    property LastError: string read FLastError;
    property ConnectedSuccessfully: Boolean read FConnectedSuccessfully;
    property IniFilePath: string read GetIniFilePath;
  end;

implementation

{ TFirebirdConnectionManager }

constructor TFirebirdConnectionManager.Create;
begin
  inherited Create;
  FIsConfigured := False;
  FConnectedSuccessfully := False;
  FLastError := '';

  FConnection := TIBConnection.Create(nil);
  FTransaction := TSQLTransaction.Create(nil);

  FConnection.Transaction := FTransaction;
  FTransaction.DataBase := FConnection;

  // Configurações padrão seguras para Firebird 5.0
  FConnection.Dialect := 3;
  FConnection.CharSet := 'UTF8';
  FConnection.Params.Values['lc_ctype'] := 'UTF8';

  LoadConfig;
end;

destructor TFirebirdConnectionManager.Destroy;
begin
  Disconnect;
  FreeAndNil(FTransaction);
  FreeAndNil(FConnection);
  inherited Destroy;
end;

class function TFirebirdConnectionManager.GetInstance: TFirebirdConnectionManager;
begin
  if FInstance = nil then
    FInstance := TFirebirdConnectionManager.Create;
  Result := FInstance;
end;

class procedure TFirebirdConnectionManager.ReleaseInstance;
begin
  if FInstance <> nil then
    FreeAndNil(FInstance);
end;

function TFirebirdConnectionManager.GetIniFilePath: string;
var
  LBaseDir: string;
begin
  // Obtém o diretório de configurações primário do Lazarus IDE
  if LazarusIDE <> nil then
    LBaseDir := LazarusIDE.GetPrimaryConfigPath
  else
    LBaseDir := GetAppConfigDir(False);

  if (LBaseDir <> '') and (LBaseDir[Length(LBaseDir)] <> PathDelim) then
    LBaseDir := LBaseDir + PathDelim;

  Result := LBaseDir + 'lazkanban.ini';
end;

procedure TFirebirdConnectionManager.DiscoverDefaultClientLibrary;
begin
  // Se não foi informada a biblioteca cliente, buscar biblioteca padrão do Firebird
  if FConfig.ClientLibrary <> '' then Exit;

  {$IFDEF WINDOWS}
  // No Windows tenta fbclient.dll no PATH ou nos locais usuais de Firebird 5.0 / 4.0 / 3.0
  if FileExists('C:\Program Files\Firebird\Firebird_5_0\fbclient.dll') then
    FConfig.ClientLibrary := 'C:\Program Files\Firebird\Firebird_5_0\fbclient.dll'
  else if FileExists('C:\Program Files (x86)\Firebird\Firebird_5_0\fbclient.dll') then
    FConfig.ClientLibrary := 'C:\Program Files (x86)\Firebird\Firebird_5_0\fbclient.dll'
  else
    FConfig.ClientLibrary := 'fbclient.dll';
  {$ELSE}
  // No Linux (Ubuntu 24.04+)
  if FileExists('/usr/lib/x86_64-linux-gnu/libfbclient.so') then
    FConfig.ClientLibrary := '/usr/lib/x86_64-linux-gnu/libfbclient.so'
  else if FileExists('/usr/lib/libfbclient.so') then
    FConfig.ClientLibrary := '/usr/lib/libfbclient.so'
  else
    FConfig.ClientLibrary := 'libfbclient.so';
  {$ENDIF}
end;

procedure TFirebirdConnectionManager.LoadConfig;
var
  LIni: TIniFile;
  LIniPath: string;
begin
  LIniPath := GetIniFilePath;
  LIni := TIniFile.Create(LIniPath);
  try
    FConfig.Host          := LIni.ReadString('Database', 'Host', 'localhost');
    FConfig.Port          := LIni.ReadInteger('Database', 'Port', 3050);
    {$IFDEF WINDOWS}
    FConfig.Database      := LIni.ReadString('Database', 'Database', 'C:\Lazarus\Kanban\kanban.fdb');
    {$ELSE}
    FConfig.Database      := LIni.ReadString('Database', 'Database', '/var/lib/firebird/kanban.fdb');
    {$ENDIF}
    FConfig.Username      := LIni.ReadString('Database', 'Username', 'SYSDBA');
    FConfig.Password      := LIni.ReadString('Database', 'Password', 'masterkey');
    FConfig.Charset       := LIni.ReadString('Database', 'Charset', 'UTF8');
    FConfig.ClientLibrary := LIni.ReadString('Database', 'ClientLibrary', '');
    FConfig.AutoCreate    := LIni.ReadBool('Database', 'AutoCreate', True);

    DiscoverDefaultClientLibrary;

    // Se o arquivo INI ainda não existia, salva os padrões comentados
    if not FileExists(LIniPath) then
      SaveConfig;

    FIsConfigured := True;
  finally
    LIni.Free;
  end;
end;

procedure TFirebirdConnectionManager.SaveConfig;
var
  LIni: TIniFile;
  LDir: string;
begin
  LDir := ExtractFilePath(GetIniFilePath);
  if (LDir <> '') and not DirectoryExists(LDir) then
    ForceDirectories(LDir);

  LIni := TIniFile.Create(GetIniFilePath);
  try
    LIni.WriteString('Database', 'Host', FConfig.Host);
    LIni.WriteInteger('Database', 'Port', FConfig.Port);
    LIni.WriteString('Database', 'Database', FConfig.Database);
    LIni.WriteString('Database', 'Username', FConfig.Username);
    LIni.WriteString('Database', 'Password', FConfig.Password);
    LIni.WriteString('Database', 'Charset', FConfig.Charset);
    LIni.WriteString('Database', 'ClientLibrary', FConfig.ClientLibrary);
    LIni.WriteBool('Database', 'AutoCreate', FConfig.AutoCreate);
  finally
    LIni.Free;
  end;
end;

procedure TFirebirdConnectionManager.ConfigureConnection;
begin
  if (FConfig.ClientLibrary <> '') and FileExists(FConfig.ClientLibrary) then
  begin
    try
      InitialiseIBase60(FConfig.ClientLibrary);
    except
      // Se já foi carregada ou outro erro, continua
    end;
  end;

  if (FConnection <> nil) and FConnection.Connected then
  begin
    if (FTransaction <> nil) and FTransaction.Active then
      FTransaction.Rollback;
    FConnection.Close;
  end;

  FConnection.HostName := FConfig.Host;
  FConnection.DatabaseName := FConfig.Database;
  FConnection.UserName := FConfig.Username;
  FConnection.Password := FConfig.Password;
  FConnection.CharSet := FConfig.Charset;
  FConnection.Dialect := 3;

  FConnection.Params.Clear;
  FConnection.Params.Values['Port'] := IntToStr(FConfig.Port);
  FConnection.Params.Values['lc_ctype'] := FConfig.Charset;
end;

function TFirebirdConnectionManager.TestConnection(out AErrorMsg: string): Boolean;
begin
  AErrorMsg := '';
  if (FConnection <> nil) and FConnection.Connected then
  begin
    FConnectedSuccessfully := True;
    Exit(True);
  end;

  try
    ConfigureConnection;
    FConnection.Open;
    Result := FConnection.Connected;
    FConnectedSuccessfully := Result;
    if Result and FConfig.AutoCreate then
      EnsureDatabaseSchema;
  except
    on E: Exception do
    begin
      Result := False;
      FConnectedSuccessfully := False;
      AErrorMsg := E.Message;
      FLastError := E.Message;
    end;
  end;
end;

function TFirebirdConnectionManager.EnsureConnected: Boolean;
begin
  if (FConnection <> nil) and FConnection.Connected then
    Exit(True);

  try
    ConfigureConnection;
    FConnection.Open;
    FConnectedSuccessfully := FConnection.Connected;
    Result := FConnectedSuccessfully;
    if Result and FConfig.AutoCreate then
      EnsureDatabaseSchema;
  except
    on E: Exception do
    begin
      FConnectedSuccessfully := False;
      FLastError := E.Message;
      Result := False;
    end;
  end;
end;

procedure TFirebirdConnectionManager.Disconnect;
begin
  try
    if FTransaction.Active then
      FTransaction.Rollback;
    if FConnection.Connected then
      FConnection.Close;
  except
    // Não levanta erro ao desconectar
  end;
  FConnectedSuccessfully := False;
end;

function TFirebirdConnectionManager.CreateQuery: TSQLQuery;
begin
  Result := TSQLQuery.Create(nil);
  Result.DataBase := FConnection;
  Result.Transaction := FTransaction;
end;

function TFirebirdConnectionManager.ExecuteDirect(const ASQL: string): Boolean;
var
  LQry: TSQLQuery;
begin
  Result := False;
  if not EnsureConnected then Exit;

  LQry := CreateQuery;
  try
    try
      if not FTransaction.Active then
        FTransaction.StartTransaction;

      LQry.SQL.Text := ASQL;
      LQry.ExecSQL;

      FTransaction.Commit;
      Result := True;
    except
      on E: Exception do
      begin
        if FTransaction.Active then
          FTransaction.Rollback;
        FLastError := E.Message;
        Result := False;
      end;
    end;
  finally
    LQry.Free;
  end;
end;

procedure TFirebirdConnectionManager.EnsureDatabaseSchema;
var
  LCheckQry: TSQLQuery;
  LTabelaExiste: Boolean;
begin
  if not FConnection.Connected then Exit;

  LTabelaExiste := False;
  LCheckQry := CreateQuery;
  try
    try
      LCheckQry.SQL.Text :=
        'SELECT 1 FROM RDB$RELATIONS WHERE RDB$RELATION_NAME = ''IDE_KANBAN_TAREFAS''';
      LCheckQry.Open;
      LTabelaExiste := not LCheckQry.IsEmpty;
      LCheckQry.Close;
    except
      LTabelaExiste := False;
    end;

    if not LTabelaExiste then
    begin
      // Cria a tabela padrão Firebird 5.0 com IDENTITY
      ExecuteDirect(
        'CREATE TABLE IDE_KANBAN_TAREFAS (' +
        '  ID BIGINT GENERATED BY DEFAULT AS IDENTITY PRIMARY KEY,' +
        '  PROJETO_HASH VARCHAR(128) NOT NULL,' +
        '  PROJETO_NOME VARCHAR(255),' +
        '  TITULO VARCHAR(200) NOT NULL,' +
        '  DESCRICAO BLOB SUB_TYPE TEXT,' +
        '  UNIT_RELACIONADA VARCHAR(255),' +
        '  LINHA_CODIGO INTEGER DEFAULT 0,' +
        '  STATUS VARCHAR(30) NOT NULL,' +
        '  PRIORIDADE VARCHAR(20) DEFAULT ''ptNormal'',' +
        '  POSICAO INTEGER DEFAULT 0,' +
        '  CRIADO_EM TIMESTAMP DEFAULT CURRENT_TIMESTAMP,' +
        '  ATUALIZADO_EM TIMESTAMP DEFAULT CURRENT_TIMESTAMP' +
        ');'
      );

      // Índices
      ExecuteDirect(
        'CREATE INDEX IDX_KANBAN_PROJETO_STATUS ON IDE_KANBAN_TAREFAS (PROJETO_HASH, STATUS);'
      );
      ExecuteDirect(
        'CREATE INDEX IDX_KANBAN_PROJETO_POS ON IDE_KANBAN_TAREFAS (PROJETO_HASH, STATUS, POSICAO);'
      );
    end;
  finally
    LCheckQry.Free;
  end;
end;

initialization

finalization
  TFirebirdConnectionManager.ReleaseInstance;

end.
