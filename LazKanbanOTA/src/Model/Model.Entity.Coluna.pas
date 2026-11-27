unit Model.Entity.Coluna;

{$mode objfpc}{$H+}

interface

uses
  Classes, SysUtils, Graphics;

type
  { Enum representando o status/coluna do Kanban }
  TStatusKanban = (ksBacklog, ksAFazer, ksEmAndamento, ksConcluido);

  { Enum representando a prioridade do card }
  TPrioridadeTarefa = (ptBaixa, ptNormal, ptAlta, ptCritica);

function StatusKanbanToStr(AStatus: TStatusKanban): string;
function StrToStatusKanban(const AStr: string): TStatusKanban;
function StatusKanbanDisplay(AStatus: TStatusKanban): string;

function PrioridadeToStr(APrioridade: TPrioridadeTarefa): string;
function StrToPrioridade(const AStr: string): TPrioridadeTarefa;
function PrioridadeDisplay(APrioridade: TPrioridadeTarefa): string;
function PrioridadeColor(APrioridade: TPrioridadeTarefa): TColor;

implementation

function StatusKanbanToStr(AStatus: TStatusKanban): string;
begin
  case AStatus of
    ksBacklog:     Result := 'ksBacklog';
    ksAFazer:      Result := 'ksAFazer';
    ksEmAndamento: Result := 'ksEmAndamento';
    ksConcluido:   Result := 'ksConcluido';
  else
    Result := 'ksBacklog';
  end;
end;

function StrToStatusKanban(const AStr: string): TStatusKanban;
begin
  if SameText(AStr, 'ksBacklog') or SameText(AStr, 'Backlog') then
    Result := ksBacklog
  else if SameText(AStr, 'ksAFazer') or SameText(AStr, 'A Fazer') or SameText(AStr, 'AFazer') or SameText(AStr, 'ToDo') then
    Result := ksAFazer
  else if SameText(AStr, 'ksEmAndamento') or SameText(AStr, 'Em Andamento') or SameText(AStr, 'Doing') or SameText(AStr, 'InProgress') then
    Result := ksEmAndamento
  else if SameText(AStr, 'ksConcluido') or SameText(AStr, 'Concluído') or SameText(AStr, 'Concluido') or SameText(AStr, 'Done') then
    Result := ksConcluido
  else
    Result := ksBacklog;
end;

function StatusKanbanDisplay(AStatus: TStatusKanban): string;
begin
  case AStatus of
    ksBacklog:     Result := 'Backlog';
    ksAFazer:      Result := 'A Fazer';
    ksEmAndamento: Result := 'Em Andamento';
    ksConcluido:   Result := 'Concluído';
  else
    Result := 'Desconhecido';
  end;
end;

function PrioridadeToStr(APrioridade: TPrioridadeTarefa): string;
begin
  case APrioridade of
    ptBaixa:   Result := 'ptBaixa';
    ptNormal:  Result := 'ptNormal';
    ptAlta:    Result := 'ptAlta';
    ptCritica: Result := 'ptCritica';
  else
    Result := 'ptNormal';
  end;
end;

function StrToPrioridade(const AStr: string): TPrioridadeTarefa;
begin
  if SameText(AStr, 'ptBaixa') or SameText(AStr, 'Baixa') or SameText(AStr, 'Low') then
    Result := ptBaixa
  else if SameText(AStr, 'ptNormal') or SameText(AStr, 'Normal') or SameText(AStr, 'Media') or SameText(AStr, 'Medium') then
    Result := ptNormal
  else if SameText(AStr, 'ptAlta') or SameText(AStr, 'Alta') or SameText(AStr, 'High') then
    Result := ptAlta
  else if SameText(AStr, 'ptCritica') or SameText(AStr, 'Crítica') or SameText(AStr, 'Critica') or SameText(AStr, 'Urgente') or SameText(AStr, 'Critical') then
    Result := ptCritica
  else
    Result := ptNormal;
end;

function PrioridadeDisplay(APrioridade: TPrioridadeTarefa): string;
begin
  case APrioridade of
    ptBaixa:   Result := 'Baixa';
    ptNormal:  Result := 'Normal';
    ptAlta:    Result := 'Alta';
    ptCritica: Result := 'Crítica';
  else
    Result := 'Normal';
  end;
end;

function PrioridadeColor(APrioridade: TPrioridadeTarefa): TColor;
begin
  case APrioridade of
    ptBaixa:   Result := $0070A020; // Verde suave / oliva
    ptNormal:  Result := $00C07020; // Azul petróleo suave
    ptAlta:    Result := $001880F0; // Laranja vibrante
    ptCritica: Result := $002030E0; // Vermelho intenso
  else
    Result := clGray;
  end;
end;

end.
