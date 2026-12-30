# CLAUDE.md — Painel de Compras (Hospital São Marcos)

Painel web da Central de Compras. **Está em uso**: a prioridade absoluta é não quebrar o que funciona e não perder dados. Leia este arquivo antes de qualquer alteração.

## O que é

- `index.html`: arquivo único, JavaScript puro, sem build. Publicado no GitHub Pages pela `main`.
- Dados no Supabase (projeto `hsm-compras-painel`), tabela `lotes` (cada upload mensal é um lote em formato colunar compacto no campo `payload`).
- Valores de compras usam **Valor Negociado**.
- Quem opera: o Edgar e, depois, estagiários que enviam os arquivos mensais (existe manual em PDF para eles).

## Regras de ouro

1. **Nunca grave na `main` direto.** Trabalhe em branch e abra Pull Request; a `main` vai ao ar.
2. **Não altere o banco por fora do Git.** Toda mudança vira um arquivo novo em `supabase/migrations/` (`AAAAMMDDHHMMSS_descricao.sql`). SQL ainda não aplicado fica em `supabase/pendentes/`.
3. **O projeto `hsm-compras-painel` é compartilhado hoje com o painel de Serviços Gerais** (tabelas `painel_sg_*` e funções `sg_*`). Nunca mexa nessas tabelas/funções daqui: pertencem a outro sistema, que será separado.
4. **O projeto `hsm-compras` (legado) não é usado por este painel.** Nunca rode SQL deste repositório nele.
5. **Segredos:** só a chave pública (`sb_publishable_…`) pode aparecer no código. `service_role`, `sb_secret_*`, senhas e dados de compras **nunca** entram no Git (veja `.gitignore`).
6. **Dados reais nunca vão para o repositório** (planilhas, `.txt`, `.csv`, JSON de lotes).
7. Não reescreva em framework nem introduza build sem decisão explícita do responsável.

## Banco

- Tabelas: `lotes` (dados), `leitores` e `admins` (listas de e-mail). RLS ligado nas três.
- **Leitura de `lotes` fechada** (30/12/2026, migration `20261230180000_leitura_so_logados.sql`): só quem está logado e consta em `leitores` ou `admins` lê; `anon` não tem acesso. Escrita/remoção só para admins logados (Supabase Auth). Para liberar alguém só para ver: `insert into leitores values ('email')` e criar o usuário no Auth.
- Há uma melhoria de performance pronta e **não aplicada**: `supabase/pendentes/2026-10-08_rls_initplan.sql`.
- Depois de qualquer mudança de policy, rode `supabase/tests/permissoes.sql` e abra o painel como anônimo e como admin.

- **Logins-modelo** (`acessos_modelo`, migration `20261230200000`): um admin e um visualizador compartilhados; entram só na tela "Criar meu acesso" (RPC `criar_meu_acesso`) e geram conta individual `usuario@painel.hsm`. As senhas dos modelos ficam só no Supabase Auth, nunca no Git.

## Fluxo seguro de alteração

1. Entender o pedido e listar o que pode quebrar (upload mensal, exportações, login de admin).
2. Branch → alteração pequena → testar no navegador (anônimo e admin) → PR.
3. Mudança de banco: migration nova + teste de permissões + backup (exportar `lotes` antes).
4. Só então mesclar na `main`.

## Pontos conhecidos

- O CSP do `index.html` ainda usa `'unsafe-inline'` e três CDNs; só o `supabase-js` tem SRI.
- Há 4 consultas ao banco (`.from('lotes')` ×3, `.from('admins')` ×1), candidatas a um módulo único de acesso a dados.
- Exportações de documentos devem exigir login de administrador (pedido do responsável); conferir antes de mexer.
