# Painel de Compras — Hospital São Marcos

Arquivo único (`index.html`, JS puro, sem build) publicado no GitHub Pages. Os dados ficam no **Supabase**
(tabela `lotes`); todos que entram veem o mesmo histórico. A leitura é pública (decisão de 08/10/2026: o painel abre sem login); só admins logados enviam/removem lotes.
A segurança é feita pela **RLS do banco** — a tela só esconde botões por conveniência.

## Subir um lote novo (admin)
Entre no painel → aba **Dados** → arraste o arquivo do mês (bruto Compras/Emenda, base consolidada ou consumo `.txt`).
**Consumo mensal:** envie direto o Excel (`.xls`/`.xlsx`) do relatório de saída de materiais no quadro "Controle de Consumo" — o painel agrega por produto (coluna `nm_produto`) e separa Paciente × Consumo Interno (linha sem paciente = interno). O `.txt` antigo ainda é aceito.
Para remover: **Remover** → **Confirmar remoção?** (2 cliques). Outros usuários veem a mudança ao reabrir/voltar à aba.

## Liberar / bloquear um e-mail
1. Supabase → Authentication → Users → **Add user / Invite** (marque *Auto Confirm*). A pessoa usa
   "Primeiro acesso / esqueci a senha" na tela de login para definir a senha.
2. No SQL Editor: `insert into public.leitores values ('pessoa@exemplo.com');`
   (admin: também `insert into public.admins values ('pessoa@exemplo.com');`).
3. Bloquear: `delete from public.leitores where email = '...';` (e de `admins`, se for o caso).
E-mails sempre em minúsculas. Recomendado: Authentication → Sign In → **desligar "Allow new users to sign up"**.

## Migração inicial dos dados (uma vez, no seu computador)
O HTML antigo com os dados **nunca** vai para o Git (está no `.gitignore`).
```
python3 supabase/ferramentas/migrar.py painel_compras.html --dry-run       # confere totais
SUPABASE_ADMIN_EMAIL=voce@exemplo.com python3 supabase/ferramentas/migrar.py painel_compras.html
```
Usa o login do admin com a chave pública — não precisa de `service_role` (que **nunca** deve entrar no repo).

## Publicação
Settings → Pages → *Deploy from a branch* → `main` / `(root)`. O workflow `keepalive` faz um ping a cada 3 dias
para o Supabase grátis não pausar por inatividade. Se pausar: painel do Supabase → **Restore project**.

## Estrutura do repositório

| Caminho | O que é |
|---|---|
| `index.html` | O painel inteiro (HTML + CSS + JS) |
| `CLAUDE.md` | Regras de desenvolvimento e decisões (lido pelo Claude Code) |
| `docs/ARQUITETURA.md` | Como o painel e o banco funcionam |
| `docs/OPERACAO.md` | Rotina mensal, acessos e o que fazer quando algo falha |
| `supabase/migrations/` | Banco versionado (baseline do estado real) |
| `supabase/pendentes/` | SQL pronto que **ainda não foi aplicado** no banco |
| `supabase/historico/` | SQL antigo, só para consulta |
| `supabase/ferramentas/` | Scripts de apoio (`migrar.py`) |
| `supabase/tests/permissoes.sql` | Teste de permissões (deve devolver 0 linhas) |
| `.env.example` | Variáveis usadas pelo `migrar.py` (sem valores secretos) |
| `.github/workflows/keepalive.yml` | Ping a cada 3 dias para o plano grátis não pausar |
