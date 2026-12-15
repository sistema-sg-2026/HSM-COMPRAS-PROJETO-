-- Teste de permissões do banco do Painel de Compras. Rode DEPOIS de qualquer mudança de policy.
-- Só leitura. Cada consulta deve devolver 0 linhas.

-- 1) As três tabelas precisam de RLS ligado
select 'tabela sem RLS' as problema, c.relname
from pg_class c
where c.relnamespace = 'public'::regnamespace and c.relkind = 'r'
  and c.relname in ('lotes', 'leitores', 'admins') and not c.relrowsecurity;

-- 2) anon só pode ter SELECT em lotes (leitura pública) e nada em leitores/admins
select 'privilégio indevido para anon' as problema, table_name, privilege_type
from information_schema.role_table_grants
where table_schema = 'public' and grantee = 'anon' and table_name in ('lotes', 'leitores', 'admins')
  and not (table_name = 'lotes' and privilege_type = 'SELECT');

-- 3) Escrita em lotes só para authenticated e sempre condicionada a admins
select 'policy de escrita sem checagem de admins' as problema, policyname, cmd
from pg_policies
where schemaname = 'public' and tablename = 'lotes' and cmd in ('INSERT', 'UPDATE', 'DELETE')
  and (roles::text not like '%authenticated%' or roles::text like '%anon%'
       or coalesce(qual, with_check, '') not like '%admins%');

-- 4) Nenhuma policy de escrita pode permitir `true` para anon
select 'policy aberta para anon' as problema, tablename, policyname, cmd
from pg_policies
where schemaname = 'public' and tablename in ('lotes', 'leitores', 'admins')
  and roles::text like '%anon%' and cmd <> 'SELECT';
