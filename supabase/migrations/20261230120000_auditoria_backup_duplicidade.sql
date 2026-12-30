-- P0 da auditoria: trilha de auditoria, lixeira com restauração e bloqueio de duplicidade em `lotes`.
-- Só adiciona; não altera dados existentes nem as policies atuais de lotes/leitores/admins.

alter table public.lotes add column if not exists enviado_por text;
alter table public.lotes add column if not exists content_hash text;

-- Mesmo conteúdo não entra duas vezes (lotes antigos têm hash nulo e ficam de fora).
create unique index if not exists lotes_content_hash_uq on public.lotes (content_hash) where content_hash is not null;

create table if not exists public.lotes_log (
  id bigserial primary key,
  quando timestamptz not null default now(),
  acao text not null,            -- enviar | remover | restaurar | editar
  lote_id bigint,
  dataset text, tipo text, filename text, rows integer,
  por text
);
create table if not exists public.lotes_lixeira (
  lote_id bigint primary key,
  removido_em timestamptz not null default now(),
  removido_por text,
  dados jsonb not null           -- linha inteira de lotes, incluindo payload
);
alter table public.lotes_log enable row level security;
alter table public.lotes_lixeira enable row level security;

create or replace function public.eh_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.admins a where a.email = lower((select auth.jwt() ->> 'email')));
$$;
revoke all on function public.eh_admin() from public, anon;
grant execute on function public.eh_admin() to authenticated;

drop policy if exists lotes_log_admin_select on public.lotes_log;
create policy lotes_log_admin_select on public.lotes_log for select to authenticated using (public.eh_admin());
drop policy if exists lotes_lixeira_admin_select on public.lotes_lixeira;
create policy lotes_lixeira_admin_select on public.lotes_lixeira for select to authenticated using (public.eh_admin());
revoke all on public.lotes_log, public.lotes_lixeira from anon, authenticated;
grant select on public.lotes_log, public.lotes_lixeira to authenticated;

-- Quem enviou: sempre o e-mail do login, nunca o que o navegador mandar.
create or replace function public.lotes_antes_insert() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  new.enviado_por := lower(coalesce(auth.jwt() ->> 'email', 'sistema'));
  return new;
end $$;

create or replace function public.lotes_depois() returns trigger
language plpgsql security definer set search_path = public as $$
declare quem text := lower(coalesce(auth.jwt() ->> 'email', 'sistema'));
begin
  if tg_op = 'INSERT' then
    insert into public.lotes_log(acao, lote_id, dataset, tipo, filename, rows, por)
    values (case when exists (select 1 from public.lotes_lixeira l where l.lote_id = new.id) then 'restaurar' else 'enviar' end,
            new.id, new.dataset, new.tipo, new.filename, new.rows, quem);
    delete from public.lotes_lixeira where lote_id = new.id;
    return new;
  elsif tg_op = 'DELETE' then
    insert into public.lotes_lixeira(lote_id, removido_por, dados) values (old.id, quem, to_jsonb(old))
      on conflict (lote_id) do update set removido_em = now(), removido_por = excluded.removido_por, dados = excluded.dados;
    insert into public.lotes_log(acao, lote_id, dataset, tipo, filename, rows, por)
    values ('remover', old.id, old.dataset, old.tipo, old.filename, old.rows, quem);
    return old;
  else
    insert into public.lotes_log(acao, lote_id, dataset, tipo, filename, rows, por)
    values ('editar', new.id, new.dataset, new.tipo, new.filename, new.rows, quem);
    return new;
  end if;
end $$;

drop trigger if exists lotes_t_antes_insert on public.lotes;
create trigger lotes_t_antes_insert before insert on public.lotes for each row execute function public.lotes_antes_insert();
drop trigger if exists lotes_t_depois on public.lotes;
create trigger lotes_t_depois after insert or update or delete on public.lotes for each row execute function public.lotes_depois();

-- Restaurar da lixeira (só admin). Reinsere o lote com o mesmo id e conteúdo.
create or replace function public.restaurar_lote(p_id bigint) returns bigint
language plpgsql security definer set search_path = public as $$
declare d jsonb;
begin
  if not public.eh_admin() then raise exception 'Somente administrador'; end if;
  select dados into d from public.lotes_lixeira where lote_id = p_id;
  if d is null then raise exception 'Lote % não está na lixeira', p_id; end if;
  insert into public.lotes (id, dataset, origin, tipo, filename, added_at, rows, min_day, max_day, periodo, payload, content_hash) overriding system value
  values ((d->>'id')::bigint, d->>'dataset', d->>'origin', d->>'tipo', d->>'filename', (d->>'added_at')::timestamptz,
          (d->>'rows')::int, nullif(d->>'min_day','')::int, nullif(d->>'max_day','')::int, d->>'periodo', d->'payload', d->>'content_hash');
  return p_id;
end $$;
revoke all on function public.restaurar_lote(bigint) from public, anon;
grant execute on function public.restaurar_lote(bigint) to authenticated;

-- Menos privilégio em lotes/admins/leitores: só o que o painel usa (RLS continua mandando).
revoke truncate, references, trigger on public.lotes, public.admins, public.leitores from authenticated, anon;
