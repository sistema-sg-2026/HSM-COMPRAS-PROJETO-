# Arquitetura do Painel de Compras

```
Navegador (index.html, GitHub Pages)
   │  supabase-js (chave pública)
   ▼
Supabase (projeto hsm-compras-painel)
   ├─ Auth (e-mail e senha) ── admins/leitores
   └─ public.lotes (RLS): SELECT para todos; INSERT/UPDATE/DELETE só admins
```

## Front

Um único `index.html` (~3,2 mil linhas): HTML, CSS e JS. Biblioteca por CDN com SRI: `supabase-js` 2.45.4. A tela esconde botões de admin por conveniência; **quem garante a segurança é a RLS do banco**.

## Dados

| Tabela | Uso |
|---|---|
| `lotes` | Um registro por arquivo enviado. `dataset` = `itens` (compras), `ordens` (ordens de compra) ou `consumo`. `origin` = `hist` (carga inicial), `mensal` ou `consolidado`. `payload` = dados em formato colunar compacto (função `packRecords`) |
| `admins` | E-mails que podem enviar/remover lotes |
| `leitores` | E-mails de leitura (hoje a leitura é pública, a lista só vale se voltar a exigir login) |

Hoje: 7 lotes (carga histórica de 08/10 e lotes mensais de 09/11).

## Acesso

- **Leitura:** pública (policy `lotes_select` para `anon`).
- **Escrita:** o admin faz login (Supabase Auth) e a policy checa se o e-mail está em `admins`.

## Compartilhamento do projeto

O projeto `hsm-compras-painel` também hospeda o painel de Serviços Gerais (tabelas `painel_sg_*`). A separação está em andamento; este painel não será alterado por ela.
