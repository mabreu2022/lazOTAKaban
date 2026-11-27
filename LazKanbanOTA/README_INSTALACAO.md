# LazKanbanOTA - Gerenciador To-Do Kanban Dockable para Lazarus IDE

Pacote de extensão design-time (`DesignTime Package` - `.lpk`) de alta performance para a IDE Lazarus (Free Pascal 3.2.2+ / Lazarus 3.x/4.x/5.0).
Adiciona uma **Janela Acoplável (Dockable IDE Window)** nativa, totalmente compatível com o gerenciador de docking **AnchorDocking**, contendo um quadro Kanban para gerenciamento de tarefas (To-Do) por projeto, integrado diretamente ao editor de código-fonte (`SourceEditorManagerIntf`).

---

## 🚀 Principais Recursos

1. **Janela Acoplável na IDE (AnchorDocking):**
   - Registrada via `IDEWindowCreators` (`IDEWindowIntf`).
   - Mantém estado, posição, divisores e acoplamento entre reinicializações do Lazarus no Windows 11 e Ubuntu Linux 24.04.
2. **Atalho de Menu Exibir (View):**
   - Integrado ao menu `Exibir (View) -> Kanban To-Do IDE` via `MenuIntf` (`RegisterIDEMenuCommand`).
3. **Isolamento por Projeto Ativo:**
   - Detecta o projeto aberto (`LazarusIDE.ActiveProject`) com hooks automáticos de abertura e fechamento (`AddHandlerOnProjectOpened` / `AddHandlerOnProjectClose`).
   - Apresenta quadro global de tarefas caso nenhum projeto esteja aberto.
4. **Vínculo Direto com o Source Editor (Open Tools API):**
   - Botão **"⚡ Vincular Unit/Linha Atual do Editor"** captura a unit e linha do cursor ativa no editor de código.
   - Badge clicável no card (`[Unit.pas:42]`) salta imediatamente para o arquivo e linha no editor de código usando `LazarusIDE.DoOpenFileAndJumpToPos`.
5. **Drag-and-Drop Nativo:**
   - Movimentação fluida de cards entre as colunas (`Backlog`, `A Fazer`, `Em Andamento`, `Concluído`) e botões de atalho rápido (`◀` e `▶`).
6. **Persistência em Firebird 5.0 com Modo Offline Resiliente:**
   - Suporte completo a Firebird 5.0 (charset UTF-8, dialeto 3, colunas `IDENTITY`).
   - Se o servidor Firebird estiver offline ou em configuração inicial, o pacote entra suavemente em modo local (cache em memória), evitando qualquer travamento ou popup bloqueante na IDE.

---

## 📁 Estrutura do Pacote

```text
/LazKanbanOTA
  /src
    /Registration
      LazKanban.Register.pas          (Procedure Register: registra comando de menu, IDEWindowCreator e hooks de projeto ativo)
    /Model
      Model.Entity.Tarefa.pas         (Entidade TTarefa: ID, ProjetoHash, Titulo, Descricao, UnitRelacionada, LinhaCodigo, Status, Prioridade, Posicao, CriadoEm)
      Model.Entity.Coluna.pas         (Enum TStatusKanban: ksBacklog, ksAFazer, ksEmAndamento, ksConcluido)
    /Interfaces
      Interfaces.DAO.Tarefa.pas       (ITarefaDAO)
      Interfaces.Service.Tarefa.pas   (ITarefaService)
    /DAO
      DAO.Connection.Firebird.pas     (Gerenciamento de conexão Firebird 5.0 lendo config em GetPrimaryConfigPath + 'lazkanban.ini')
      DAO.Tarefa.Firebird.pas         (CRUD parametrizado filtrado por ProjetoHash/Nome)
    /Service
      Service.Tarefa.pas              (Regras de negócio, reordenação de cards e captura da unit/linha atual do SourceEditor)
    /Controller
      Controller.Kanban.pas           (Orquestração entre a janela da IDE e o Service)
    /View
      View.IDE.KanbanDock.pas / .lfm  (TForm registrado no IDEWindowCreators com suporte total a AnchorDocking)
      View.Frame.Coluna.pas / .lfm    (TFrame da coluna Kanban com Drag-and-Drop nativo e contador)
      View.Frame.Card.pas / .lfm      (TFrame do card com faixa de prioridade, título, badge de Unit:Linha clicável e ações)
      View.Modal.Tarefa.pas / .lfm    (Modal rápido para criar/editar tarefa, com botão "Vincular Unit/Linha Atual do Editor")
  /database
    schema_firebird5.sql              (DDL da tabela IDE_KANBAN_TAREFAS com índices por PROJETO_HASH e STATUS)
  LazKanbanOTA.lpk                    (Arquivo de pacote Lazarus configurado como DesignTime)
  README_INSTALACAO.md                (Este guia de instalação e configuração)
```

---

## 🛠️ Passo a Passo de Instalação no Lazarus IDE

### Opção A: Instalação via Interface Gráfica do Lazarus (Recomendado)

1. Abra a IDE do Lazarus.
2. No menu superior, vá em **Pacote (Package)** -> **Abrir arquivo de pacote (.lpk)...**
3. Navegue até a pasta do projeto e selecione `LazKanbanOTA.lpk`.
4. Na janela do gerenciador de pacotes:
   - Clique em **Compilar (Compile)** para validar a compilação do código.
   - Clique em **Usar (Use)** -> **Instalar (Install)**.
5. O Lazarus solicitará confirmação para recompilar a IDE com o novo pacote acoplado. Confirme clicando em **Sim**.
6. A IDE será reconstruída e reiniciada automaticamente.
7. Para abrir o Kanban, vá no menu **Exibir (View)** -> **Kanban To-Do IDE**.

---

### Opção B: Compilação e Instalação via Linha de Comando (`lazbuild`)

#### No Windows 11:
```powershell
# 1. Compilar o pacote
lazbuild --build-all "C:\Projetos Antigrtavity\Laz OTA TODO KABAN\LazKanbanOTA\LazKanbanOTA.lpk"

# 2. Instalar o pacote e recompilar a IDE do Lazarus
lazbuild --add-package "C:\Projetos Antigrtavity\Laz OTA TODO KABAN\LazKanbanOTA\LazKanbanOTA.lpk" --build-ide=
```

#### No Ubuntu Linux 24.04 LTS:
```bash
# 1. Compilar o pacote
lazbuild --build-all /caminho/para/LazKanbanOTA/LazKanbanOTA.lpk

# 2. Instalar o pacote e recompilar a IDE do Lazarus
lazbuild --add-package /caminho/para/LazKanbanOTA/LazKanbanOTA.lpk --build-ide=
```

---

## 🗄️ Configuração do Banco de Dados Firebird 5.0

### 1. Criar o Banco e Tabelas
Execute o script `database/schema_firebird5.sql` no seu servidor Firebird 5.0 utilizando `isql` ou sua ferramenta de preferência (ex: DBeaver, FlameRobin):

```bash
# Exemplo no terminal com isql
isql -user SYSDBA -password masterkey
CREATE DATABASE 'localhost:3050/caminho/para/kanban.fdb' page_size 8192 default character set UTF8;
INPUT 'database/schema_firebird5.sql';
COMMIT;
QUIT;
```

> **Nota de Auto-Criação:** Se o banco já existir vazio, o pacote cria automaticamente a tabela `IDE_KANBAN_TAREFAS` e seus respectivos índices no primeiro acesso!

### 2. Configurar o arquivo `lazkanban.ini`
O pacote busca e grava suas credenciais no diretório primário de configuração do Lazarus (`GetPrimaryConfigPath`).

- **Windows 11:** `%APPDATA%\lazarus\lazkanban.ini` (ex: `C:\Users\<Usuario>\AppData\Local\lazarus\lazkanban.ini`)
- **Ubuntu Linux 24.04:** `~/.lazarus/lazkanban.ini`

Estrutura do arquivo `lazkanban.ini`:
```ini
[Database]
Host=localhost
Port=3050
Database=C:\Lazarus\Kanban\kanban.fdb
Username=SYSDBA
Password=masterkey
Charset=UTF8
ClientLibrary=fbclient.dll
AutoCreate=1
```
*(No Linux, ajuste `Database=/var/lib/firebird/kanban.fdb` e `ClientLibrary=libfbclient.so`)*

---

## ⚓ Dicas de Uso com AnchorDocking

- Se a sua IDE utiliza o pacote `AnchorDockingDsgn`, você pode arrastar a aba do **Kanban To-Do IDE** para qualquer lateral do ambiente:
  - Acoplado ao lado do **Inspetor de Objetos** à esquerda.
  - Como aba inferior junto à janela de **Mensagens / Debugger**.
  - Em um monitor secundário como janela flutuante independente.
- Para reabrir a qualquer momento, use o menu **Exibir -> Kanban To-Do IDE**.
- Ao clicar no botão **"🔌 Testar BD"** na barra de ferramentas do Kanban, você confere imediatamente se a conexão com o Firebird 5.0 está ativa.
