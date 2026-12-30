# Operação do Painel de Compras

Resumo para quem opera o painel. O passo a passo com telas está no manual em PDF dos estagiários.

## Rotina mensal (admin)

1. Entre no painel (botão de admin) com seu e-mail e senha.
2. Aba **Dados** → arraste o arquivo do mês (bruto Compras/Emenda, base consolidada ou consumo).
3. Consumo mensal: envie direto o `.txt` do jeito que o sistema exporta (colunas `DATASAIDA`, `QUANT`, `NM_PRODUTO`…) ou o Excel (`.xls`/`.xlsx`) do mesmo relatório. O `.txt` antigo (`DTMOVIMENTO`…) também continua aceito.
4. Todo envio abre uma **prévia** (arquivo, período, registros, valor total, último lote do mesmo tipo e avisos de período repetido). Só grava ao clicar em **Confirmar**. Conteúdo idêntico a um lote já enviado é bloqueado.
5. Para desfazer: **Remover** → **Confirmar remoção?** (2 cliques). O lote vai para a **Lixeira** (aba Dados) e pode ser restaurado.
6. Na aba Dados (admin): **Baixar backup de todos os lotes** (JSON — guarde fora do Git), **Histórico de ações** (quem enviou/removeu/restaurou e quando) e **Lixeira**.

## Acessos

- **Dar acesso de admin:** Supabase → Authentication → Users → *Add user* (marque *Auto Confirm*); a pessoa usa “Primeiro acesso / esqueci a senha”. Depois, no SQL Editor: `insert into public.admins values ('pessoa@exemplo.com');` (e-mail em minúsculas).
- **Tirar acesso:** `delete from public.admins where email = '...';`
- Cada pessoa deve ter conta própria (o histórico registra o e-mail de quem agiu). Use **Trocar senha** no painel (mínimo 12 caracteres).
- Recomendado: Authentication → Sign In → desligar “Allow new users to sign up”.

## Se o painel não abrir ou ficar sem dados

1. O projeto Supabase gratuito pausa por inatividade. Entre em supabase.com → projeto `hsm-compras-painel` → **Restore project**.
2. O workflow `keepalive` faz um ping a cada 3 dias para isso não acontecer; confira em GitHub → Actions se está rodando.
3. Se um lote foi enviado errado, remova-o e envie de novo.

## Antes de qualquer mudança no banco

Exporte os lotes (backup) e combine a mudança com o responsável. Nunca rode SQL neste projeto que mexa em `painel_sg_*` ou `sg_*`: são do painel de Serviços Gerais.

## Assistente virtual

Botão redondo no canto inferior direito do painel. Responde perguntas em português simples (preço, comparação entre fornecedores, gasto, evolução mensal, consumo, top insumos/fornecedores, gasto por categoria) usando só os dados já carregados no navegador — nada é enviado para fora e não há chave de IA. Ele não inventa: se não achar o item, diz que não achou.

## Quem pode ver o painel

O painel exige login. Para dar acesso só de leitura a alguém: (1) adicione o e-mail na tabela `leitores` (SQL: `insert into public.leitores values ('email@dominio.com');`); (2) a pessoa abre o painel e usa **Primeiro acesso / esqueci a senha** para criar a senha. Quem não está em `leitores` nem em `admins` entra mas não vê dados.

## Logins-modelo (primeiro acesso)

Existem dois logins-modelo, um de **administrador** (edita: envia e apaga lotes) e um de **visualizador** (só vê). Quem entra com um deles cai na tela **Criar meu acesso**, escolhe o próprio usuário e senha (mín. 8 caracteres) e passa a usar a conta individual; o login-modelo continua valendo para a próxima pessoa. Os modelos sozinhos não leem nem gravam dados.

- As senhas dos modelos **não ficam no Git**: o responsável as passa às pessoas por fora e pode trocá-las no Supabase (Authentication > Users).
- Contas individuais viram e-mail interno `usuario@painel.hsm` (o painel completa sozinho).
- Para bloquear alguém: apague o usuário em Authentication > Users (ou tire de `admins`/`leitores`).
- Quem tem a senha do modelo de administrador consegue criar contas de administrador: compartilhe só com quem precisa.
