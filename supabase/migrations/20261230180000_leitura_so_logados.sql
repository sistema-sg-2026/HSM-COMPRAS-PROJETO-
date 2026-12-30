-- Fecha a leitura pública de `lotes`: só quem está logado E está na lista de leitores ou admins lê.
-- Revoga a decisão de 08/10/2026 (leitura pública) a pedido do responsável.
-- Escrita/remoção continuam só para admins (policies existentes não mudam).
-- Quem precisa ver o painel sem ser admin: insert into public.leitores values ('email@exemplo.com');

drop policy if exists lotes_select on public.lotes;
create policy lotes_select on public.lotes for select to authenticated
  using (
    exists (select 1 from public.admins   a where a.email = lower((select auth.jwt() ->> 'email')))
    or exists (select 1 from public.leitores l where l.email = lower((select auth.jwt() ->> 'email')))
  );

revoke select on public.lotes from anon;
