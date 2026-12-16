# Runbook Operacional — Painel de Status (`devops-status`)

Este runbook orienta o diagnóstico e a recuperação rápida do **Painel de Status** executado em container Nginx (`devops-status:local`), além de delimitar o escopo de observabilidade entre o ambiente containerizado local e a publicação estática no GitHub Pages.

---

## 1. Matriz de Sintomas, Diagnóstico e Recuperação

| Sintoma observado | Comandos de diagnóstico | Como interpretar a saída | Ação de recuperação |
| :--- | :--- | :--- | :--- |
| **`Connection refused` / falha de ligação na porta publicada (ex.: `8088` ou `8080`)** | `curl -i http://127.0.0.1:<PORTA>/`<br>`docker ps -a --filter name=<CONTAINER>` | Se `curl` retornar `Failed to connect ... Could not connect to server` e `docker ps -a` mostrar `Exited (...)` ou ausência de portas mapeadas, o container está parado ou não foi iniciado. | Iniciar o container parado com `docker start <CONTAINER>` (ou recriar com `docker run -d --name <CONTAINER> -p <PORTA>:80 devops-status:local`) e validar novo `HTTP/1.1 200 OK`. |
| **Resposta `HTTP 404 Not Found` em rotas da aplicação** | `curl -s -D - -o /dev/null http://127.0.0.1:<PORTA>/<ROTA>`<br>`docker logs --tail 30 <CONTAINER>` | O erro `[error] ... open() "/usr/share/nginx/html/<ROTA>" failed (2: No such file or directory)` indica ficheiro ausente no bundle estático servido pelo Nginx ou URL incorreta. | Validar a URL solicitada; se o artefacto estiver incompleto, reconstruir a imagem (`docker build --no-cache -t devops-status:local .`) e substituir o container. |
| **Lentidão, consumo anormal de memória/CPU ou suspeita de travamento** | `docker stats --no-stream <CONTAINER>`<br>`docker logs --tail 50 <CONTAINER>` | Compare `CPU %` e `MEM USAGE / LIMIT` com a linha de base esperada (~9–15 MiB de RAM e ~0% CPU em repouso para Nginx estático). Picos persistentes ou excesso de `PIDS` indicam anomalia. | Reiniciar o container (`docker restart <CONTAINER>`), verificar se os recursos estabilizam e inspecionar logs recentes para identificar origem do tráfego. |
| **Indisponibilidade na URL pública do GitHub Pages** | `curl -s -D - -o /dev/null <URL_GITHUB_PAGES>`<br>Verificar aba **Actions** no GitHub | O GitHub Pages serve apenas ficheiros estáticos e não expõe logs internos do Nginx local. Falhas após push costumam decorrer de falha no workflow de build/deploy. | Rever o log do workflow falhado no GitHub Actions, corrigir o build (`npm test && npm run build`) e fazer novo push/merge na `main`. |

---

## 2. Procedimento Padrão de Resposta a Incidentes

1. **Confirmar o sintoma:** testar o endpoint com `curl -s -D - -o /dev/null http://127.0.0.1:<PORTA>/`.
2. **Verificar o estado do runtime:** executar `docker ps -a` e `docker logs --tail 30 <CONTAINER>`.
3. **Coletar métricas pontuais:** executar `docker stats --no-stream <CONTAINER>` antes de reiniciar para preservar evidência de recursos.
4. **Aplicar correção mínima:** executar `docker start <CONTAINER>` ou `docker restart <CONTAINER>`.
5. **Validar recuperação:** confirmar retorno `HTTP/1.1 200 OK` e registar causa, ação e horário.

---

## 3. Critérios de Escalonamento

Escalone o incidente para o responsável técnico/desenvolvimento quando:
- O container voltar ao estado `Exited` imediatamente após `docker start` ou `docker run` (loop de falha de arranque ou erro de configuração no `Dockerfile`/Nginx).
- O `docker build` falhar na etapa `npm test && npm run build`, exigindo correção de código ou dependências.
- A indisponibilidade persistir após reinício do container e reconstrução da imagem, ou afetar a infraestrutura externa (rede do host, daemon Docker inoperante ou indisponibilidade confirmada da plataforma GitHub Pages).

---

## 4. Observabilidade: Papel de Traces Distribuídos vs. Limites do Frontend Estático

- **Como traces ajudariam numa aplicação distribuída:** em uma arquitetura com múltiplos serviços (ex.: frontend → API Gateway → serviço de incidentes → banco de dados/fila), um **trace distribuído** (com `trace_id` propagado entre chamadas) permite acompanhar o caminho completo de cada requisição ponta a ponta, medir a latência de cada etapa (*spans*) e identificar exatamente qual microsserviço ou consulta causou lentidão ou erro `5xx`.
- **Por que o Painel de Status estático não oferece traces:** esta aplicação consiste exclusivamente em ficheiros estáticos (`HTML/CSS/JS`) compilados em tempo de build e servidos diretamente pelo Nginx (ou CDN do GitHub Pages), sem backend próprio, sem chamadas encadeadas entre serviços e sem instrumentação de contexto distribuído no servidor. Por isso, a observabilidade adequada aqui baseia-se em **logs de acesso/erro HTTP** e **métricas de infraestrutura/container** (`docker stats`, status HTTP e pipeline de CI/CD).