-- Logins-modelo: um "administrador" e um "visualizador" compartilhados só para ENTRAR NA TELA
-- "Criar meu acesso". Quem entra com eles escolhe o próprio usuário e senha (conta individual).
-- Os logins-modelo NÃO estão em admins/leitores: sozinhos não leem nem gravam dados.
-- As SENHAS dos modelos NÃO ficam neste arquivo (regra: senha nunca entra no Git). Elas são criadas
-- fora do Git (auth.users) e as linhas abaixo só registram qual e-mail interno é modelo e de qual papel.

create table if not exists public.acessos_modelo (
  email text primary key check (email = lower(email)),
  papel text not null check (papel in ('admin','leitor'))
);
alter table public.acessos_modelo enable row level security;
revoke all on public.acessos_modelo from anon, authenticated;   -- sem policy: só as funções abaixo leem

create or replace function public.sou_acesso_modelo() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.acessos_modelo m where m.email = lower(auth.jwt() ->> 'email'));
$$;

create or replace function public.criar_meu_acesso(p_usuario text, p_senha text) returns text
language plpgsql security definer set search_path = public, auth, extensions as $$
declare
  v_modelo text := lower(auth.jwt() ->> 'email');
  v_papel  text;
  v_user   text := lower(trim(coalesce(p_usuario,'')));
  v_mail   text;
  v_id     uuid := gen_random_uuid();
begin
  select papel into v_papel from public.acessos_modelo where email = v_modelo;
  if v_papel is null then raise exception 'Sem permissão para criar acesso.' using errcode = '42501'; end if;
  if v_user !~ '^[a-z0-9._-]{3,30}$' then raise exception 'Usuário: de 3 a 30 letras, números, ponto, traço ou sublinhado (sem espaço).' using errcode = '22023'; end if;
  if length(coalesce(p_senha,'')) < 8 then raise exception 'A senha precisa ter ao menos 8 caracteres.' using errcode = '22023'; end if;
  v_mail := v_user || '@painel.hsm';
  if exists (select 1 from auth.users where lower(email) = v_mail) then
    raise exception 'Esse usuário já existe. Escolha outro.' using errcode = '23505';
  end if;
  insert into auth.users (instance_id,id,aud,role,email,encrypted_password,email_confirmed_at,raw_app_meta_data,raw_user_meta_data,created_at,updated_at,confirmation_token,recovery_token,email_change_token_new,email_change)
  values ('00000000-0000-0000-0000-000000000000', v_id,'authenticated','authenticated', v_mail, extensions.crypt(p_senha, extensions.gen_salt('bf')), now(),
          '{"provider":"email","providers":["email"]}','{}', now(), now(),'','','','');
  insert into auth.identities (provider_id,user_id,identity_data,provider,last_sign_in_at,created_at,updated_at)
  values (v_id::text, v_id, jsonb_build_object('sub',v_id::text,'email',v_mail,'email_verified',true), 'email', now(), now(), now());
  if v_papel = 'admin' then insert into public.admins(email) values (v_mail);
  else insert into public.leitores(email) values (v_mail); end if;
  return v_user;
end $$;

revoke all on function public.sou_acesso_modelo(), public.criar_meu_acesso(text,text) from public, anon;
grant execute on function public.sou_acesso_modelo(), public.criar_meu_acesso(text,text) to authenticated;
