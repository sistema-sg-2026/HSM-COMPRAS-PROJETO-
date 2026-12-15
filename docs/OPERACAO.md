# Operação do Painel de Compras

Resumo para quem opera o painel. O passo a passo com telas está no manual em PDF dos estagiários.

## Rotina mensal (admin)

1. Entre no painel (botão de admin) com seu e-mail e senha.
2. Aba **Dados** → arraste o arquivo do mês (bruto Compras/Emenda, base consolidada ou consumo).
3. Consumo mensal: envie direto o Excel (`.xls`/`.xlsx`) do relatório de saída de materiais; o `.txt` antigo ainda é aceito.
4. Confira os totais na tela. Para desfazer: **Remover** → **Confirmar remoção?** (2 cliques).

## Acessos

- **Dar acesso de admin:** Supabase → Authentication → Users → *Add user* (marque *Auto Confirm*); a pessoa usa “Primeiro acesso / esqueci a senha”. Depois, no SQL Editor: `insert into public.admins values ('pessoa@exemplo.com');` (e-mail em minúsculas).
- **Tirar acesso:** `delete from public.admins where email = '...';`
- Recomendado: Authentication → Sign In → desligar “Allow new users to sign up”.

## Se o painel não abrir ou ficar sem dados

1. O projeto Supabase gratuito pausa por inatividade. Entre em supabase.com → projeto `hsm-compras-painel` → **Restore project**.
2. O workflow `keepalive` faz um ping a cada 3 dias para isso não acontecer; confira em GitHub → Actions se está rodando.
3. Se um lote foi enviado errado, remova-o e envie de novo.

## Antes de qualquer mudança no banco

Exporte os lotes (backup) e combine a mudança com o responsável. Nunca rode SQL neste projeto que mexa em `painel_sg_*` ou `sg_*`: são do painel de Serviços Gerais.
