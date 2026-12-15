-- Painel de Compras (Hospital São Marcos) — baseline do banco
--
-- Espelha o estado REAL do banco em 15/12/2026 (projeto Supabase `hsm-compras-painel`),
-- somando schema_inicial + leitura pública (historico/). Não contém dados nem segredos.
-- Reprodutível em um projeto novo: aplique este arquivo e depois crie leitores/admins.
--
-- ATENÇÃO — leitura pública: a policy `lotes_select` libera SELECT para `anon`.
-- Qualquer pessoa com a chave pública (que está no index.html) lê todos os lotes.
-- Foi decisão do responsável em 08/10/2026. Para exigir login, ver o bloco ao final.
--
-- Pendente (NÃO aplicado no banco): supabase/pendentes/2026-10-08_rls_initplan.sql

create table public.leitores (email text primary key check (email = lower(email)));
create table public.admins   (email text primary key check (email = lower(email)));

create table public.lotes (
  id        bigint generated always as identity primary key,
  dataset   text not null check (dataset in ('itens','ordens','consumo')),
  origin    text not null check (origin in ('hist','mensal','consolidado')),
  tipo      text,
  filename  text not null,
  added_at  timestamptz not null default now(),
  rows      int  not null,
  min_day   int,
  max_day   int,
  periodo   text,
  payload   jsonb not null            -- formato colunar compacto (ver packRecords no index.html)
);
create unique index lotes_hist_uniq on public.lotes (dataset, filename) where origin = 'hist';

alter table public.leitores enable row level security;
alter table public.admins   enable row level security;
alter table public.lotes    enable row level security;

-- cada pessoa só enxerga a própria linha nas listas de acesso
create policy leitores_self on public.leitores for select to authenticated
  using (email = lower(auth.jwt() ->> 'email'));
create policy admins_self on public.admins for select to authenticated
  using (email = lower(auth.jwt() ->> 'email'));

-- lotes: leitura pública; escrita só para admins
create policy lotes_select on public.lotes for select to anon, authenticated using (true);
create policy lotes_insert on public.lotes for insert to authenticated
  with check (exists (select 1 from public.admins a where a.email = lower((select auth.jwt() ->> 'email'))));
create policy lotes_update on public.lotes for update to authenticated
  using      (exists (select 1 from public.admins a where a.email = lower((select auth.jwt() ->> 'email'))))
  with check (exists (select 1 from public.admins a where a.email = lower((select auth.jwt() ->> 'email'))));
create policy lotes_delete on public.lotes for delete to authenticated
  using (exists (select 1 from public.admins a where a.email = lower((select auth.jwt() ->> 'email'))));

-- permissões
revoke all on public.lotes, public.leitores, public.admins from anon;
grant select on public.lotes to anon;
-- Explícito para ser portável (no Supabase estes privilégios já vêm por padrão; o RLS é quem restringe):
grant select, insert, update, delete on public.lotes to authenticated;
grant select on public.leitores, public.admins to authenticated;

-- ping: usado pelo workflow keepalive (evita pausa do plano grátis)
create function public.ping() returns int language sql stable security invoker set search_path = '' as $$ select 1 $$;
grant execute on function public.ping() to anon, authenticated;

-- primeiro admin (troque pelo e-mail real; e-mails sempre em minúsculas):
-- insert into public.leitores values ('voce@exemplo.com');
-- insert into public.admins   values ('voce@exemplo.com');

-- ---------------------------------------------------------------------------
-- Para voltar a EXIGIR LOGIN na leitura (decisão do responsável; não aplicado):
--   drop policy lotes_select on public.lotes;
--   create policy lotes_select on public.lotes for select to authenticated
--     using (exists (select 1 from public.leitores l where l.email = lower((select auth.jwt() ->> 'email'))));
--   revoke select on public.lotes from anon;
-- Atenção: o index.html atual abre sem login. Exigir login muda o comportamento da tela.
