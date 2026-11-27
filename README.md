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

## 📁 Estrutura do Repositório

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
  README_INSTALACAO.md                (Guia de instalação e configuração)
README.md                             (Documentação principal do repositório)
.gitignore                            (Regras de exclusão de binários e caches)
```

---

## 🛠️ Instalação no Lazarus IDE

### Pela Interface Gráfica do Lazarus:
1. Abra a IDE do Lazarus.
2. No menu superior, vá em **Pacote (Package)** -> **Abrir arquivo de pacote (.lpk)...**
3. Selecione `LazKanbanOTA/LazKanbanOTA.lpk`.
4. Clique em **Compilar (Compile)** e em seguida em **Usar (Use)** -> **Instalar (Install)**.
5. Confirme a recompilação da IDE e reinicie o Lazarus.
6. Acesse o menu **Exibir (View)** -> **Kanban To-Do IDE**.

### Pela Linha de Comando (`lazbuild`):
```powershell
lazbuild --add-package "LazKanbanOTA\LazKanbanOTA.lpk" --build-ide=
```

---

## 🗄️ Banco de Dados Firebird 5.0

Execute o script `LazKanbanOTA/database/schema_firebird5.sql` no seu Firebird 5.0:

```bash
isql -user SYSDBA -password masterkey
CREATE DATABASE 'localhost:3050/caminho/para/kanban.fdb' page_size 8192 default character set UTF8;
INPUT 'LazKanbanOTA/database/schema_firebird5.sql';
COMMIT;
QUIT;
```

O arquivo de configuração `lazkanban.ini` fica localizado em:
- **Windows:** `%LOCALAPPDATA%\lazarus\lazkanban.ini`
- **Linux:** `~/.lazarus/lazkanban.ini`
