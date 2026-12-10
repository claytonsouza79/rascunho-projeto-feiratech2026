# 1ª Feira Tech dos Jovens da Vocação — Sistema de Gestão (v6 · SQLite)

Sistema web em **Python + Flask + HTML/CSS/JavaScript**: cadastro de stands,
credenciamento do visitante, avaliação por QR Code, mural, dashboard do
expositor, painel do organizador e relatório final.

## O que mudou na v6

| Área | Antes (v5) | Agora (v6) |
|---|---|---|
| Armazenamento | `feira_tech.json` (reescrito inteiro a cada voto) | **SQLite** (`data/feira_tech.db`), modo WAL |
| Desempenho sob carga | caía de ~100 para ~33 req/s com 4 mil avaliações | ~700 req/s constante, p99 < 100 ms (teste local) |
| Voto duplo | checado só no código | checado **também no banco** (índice `UNIQUE`) |
| Dados de teste | o `feira_tech.json` do repositório (com stands/visitas de teste) entrava em produção | banco nasce **vazio** |
| Nome do stand com HTML (XSS) | aceito e executado no painel do admin | recusado no servidor **e** escapado no front-end |
| Senha do admin | a senha padrão do README valia em qualquer lugar | em hospedagem a senha padrão é **recusada** (erro 503 até definir `ADMIN_PASSWORD`) |
| Força bruta | ilimitada | ~20 erros / 5 min por IP → bloqueio temporário (429) |
| QR Codes | usavam o endereço do momento | usam `PUBLIC_URL` (dá para trocar de hospedagem sem reimprimir) |
| HTTPS atrás de proxy | QR podia sair com `http://` | `ProxyFix` ativado em hospedagem |
| Backup | JSON sem códigos de acesso | JSON **e** cópia `.db` consistente (`/api/admin/backup/sqlite`) |
| Vercel | arquivos incluídos, mas não funciona com persistência | removidos (veja "Onde hospedar") |

O front-end e todas as rotas da API continuam iguais.

## Onde hospedar (leia antes de publicar)

Duas formas de guardar os dados: o arquivo SQLite local, ou o Postgres do
Supabase (recomendado se o app vai ficar no Render). Basta definir
`DATABASE_URL` para usar o Supabase — sem ela, continua tudo em SQLite como
antes, sem precisar mudar mais nada.

| Opção | Dados persistem? | Observação |
|---|---|---|
| **Render (qualquer plano, inclusive o gratuito) + Supabase** | ✔ | **Recomendado.** Banco fica no Supabase (grátis até 500 MB); o Render fica sem estado, então nem precisa mais de Persistent Disk nem de plano pago. Ver seção abaixo. |
| **Seu notebook/PC na rede local** (SQLite) | ✔ | Ótimo para o ensaio e como plano B. |
| **Render — plano pago + Persistent Disk** (SQLite) | ✔ | Ainda funciona, mas o caminho com Supabase é mais barato e mais simples de manter. |
| **VPS barato** (Hetzner, Contabo, DigitalOcean…) | ✔ | Funciona com SQLite ou com `DATABASE_URL` apontando pro Supabase. |
| Render **gratuito** + SQLite | ✘ | Dorme após 15 min e **apaga o disco** a cada reinício — é exatamente esse problema que o Supabase resolve. |

### Render + Supabase (passo a passo — recomendado)

1. **Crie o projeto no Supabase**: [supabase.com](https://supabase.com) →
   New Project → escolha uma senha forte para o banco (anote-a) e a região
   mais próxima (ex.: São Paulo/`sa-east-1`, se disponível).
2. **Pegue a connection string**: no projeto → *Project Settings* →
   *Database* → *Connection string* → aba **"Transaction pooler"** (porta
   **6543**). Copie a URI e troque `[YOUR-PASSWORD]` pela senha do passo 1.
   Use o *pooler*, não a conexão direta (porta 5432): o Render abre várias
   conexões curtas (cada worker/thread do gunicorn), e o plano free do
   Supabase tem um limite baixo de conexões diretas simultâneas.
3. **(Opcional) rode o schema manualmente**: no Supabase, *SQL Editor* → cole
   o conteúdo de `supabase_schema.sql` deste projeto → Run. Não é
   obrigatório — o app cria as tabelas sozinho no primeiro start — mas é uma
   forma de conferir que a conexão está certa antes de configurar o Render.
4. **Se já tem dados num `.db` local que quer preservar**: rode
   `DATABASE_URL="<sua-connection-string>" python migrate_sqlite_to_supabase.py`
   uma vez, na sua máquina, antes do passo 5.
5. Suba o projeto para um repositório **privado** no GitHub (o `.gitignore`
   já impede versionar banco e senhas).
6. Render → **New → Blueprint** → escolha o repositório (usa o
   `render.yaml`, já sem disco persistente).
7. Quando pedir, informe `DATABASE_URL` (a connection string do passo 2) e
   `ADMIN_PASSWORD` (uma frase longa; **não** use a do exemplo).
8. Abra `https://SEU-APP.onrender.com/health` e confira:
   `"data_path"` deve começar com `"PostgreSQL (Supabase)"`,
   `"admin_configured": true`, e sem `storage_warning`.
9. Defina `PUBLIC_URL` com o endereço definitivo e só então gere e imprima
   os QR Codes.

> **Atenção ao plano free do Supabase**: o projeto é pausado após 7 dias
> sem nenhum acesso (basta abrir o painel do Supabase pra reativar, em
> segundos — não perde dados). Se a feira for daqui a mais de uma semana,
> dê uma passada no painel perto da data para garantir que está ativo.

### Render (passo a passo, só com SQLite — sem Supabase)

1. Suba o projeto para um repositório **privado** no GitHub.
2. Render → **New → Blueprint** → escolha o repositório.
3. Configure manualmente `DATA_PATH=/var/data/feira_tech.db`, adicione um
   Persistent Disk montado em `/var/data` e use um plano pago (Starter+).
4. Informe `ADMIN_PASSWORD`.
5. Abra `/health` e confira `"storage": "sqlite"`, `"persistent": true`.

> Sem `PUBLIC_URL`, os QR Codes apontam para o endereço `onrender.com`. Se você
> trocar de hospedagem depois, terá que reimprimir tudo.

### Variáveis de ambiente

| Variável | Obrigatória | Para quê |
|---|---|---|
| `DATABASE_URL` | **se for usar Supabase** | Connection string do Postgres (pooler, porta 6543) |
| `ADMIN_PASSWORD` | **sim, em hospedagem** | Senha do `/admin` e do `/relatorio` |
| `DATA_PATH` | só sem `DATABASE_URL`, em hospedagem | Caminho do arquivo `.db` no disco persistente |
| `PUBLIC_URL` | recomendada | Endereço usado nos QR Codes |
| `SECRET_KEY` | recomendada | Chave do Flask |
| `PORT`, `HOST`, `FLASK_DEBUG` | não | Execução local |
| `BEHIND_PROXY=1` | não | Força o `ProxyFix` fora do Render (ex.: VPS com nginx) |

## Teste local

### Mac / Linux

```bash
chmod +x run.sh run.command
./run.sh
```

### Windows

```powershell
.\run.bat
```

Abre em `http://localhost:5000` (ou na próxima porta livre). O painel do
organizador fica em `/admin`. A senha local padrão (`admin@feira2025`) só
funciona no seu computador.

Para testar com celulares na mesma rede Wi-Fi, defina uma senha própria
(qualquer pessoa na rede alcança o `/admin`):

```bash
ADMIN_PASSWORD="minha-senha" HOST=0.0.0.0 ./run.sh
# e abra http://IP-DO-COMPUTADOR:5000 no celular
```

### Smoke test

```bash
python smoke_test.py
```

23 verificações (fluxo completo, Trava de Ouro, voto duplo concorrente,
força bruta, XSS, senha padrão em hospedagem, backup…). Usa um banco
temporário e não mexe nos dados reais.

## Dados

```text
data/feira_tech.db      banco SQLite (criado automaticamente)
data/feira_tech.db-wal  arquivos auxiliares do modo WAL (é normal existirem)
```

* **Backup durante o evento:** em `/admin`, botão de backup (JSON), ou abra
  `/api/admin/backup/sqlite?password=SUA_SENHA` para baixar uma cópia `.db`
  consistente (segura com o servidor em uso). Faça isso no meio e no fim do
  evento. A cópia `.db` contém os hashes dos códigos de acesso: trate como dado sensível.
* **Zerar tudo** (antes do evento, depois dos testes): `python reset_data.py`.
* **Importar dados da v5** (`feira_tech.json`):
  `python migrate_json_to_sqlite.py caminho/feira_tech.json`.

## LGPD — atenção

O sistema guarda **nome e contato** (e-mail/telefone) de visitantes, e o
público inclui **jovens e possivelmente menores de idade**. Antes do evento:

* mostre um aviso curto de privacidade no credenciamento (quem é o
  responsável, para que os dados serão usados, por quanto tempo ficam guardados);
* combine com a coordenação/jurídico da Vocação o tratamento de dados de menores;
* defina a data de exclusão do banco e dos backups depois do relatório final;
* nunca versione o `.db`, os backups ou o CSV do credenciamento.

## Rotas

```text
GET  /health                                 diagnóstico (mostra se o banco é persistente)
GET  /api/stands                             lista de stands
POST /api/stands                             cadastra stand (devolve o código do expositor uma única vez)
POST /api/visitors/profile                   credenciamento único
GET  /api/visitors/passport?key=...          progresso do visitante
POST /api/stands/<id>/visits/start           inicia avaliação
POST /api/stands/<id>/visits/<vid>/finish    conclui avaliação (1 a 5)
POST /api/stands/<id>/engagement/share       registra compartilhamento por rede
POST /api/stands/<id>/engagement/support     mensagem para o mural (moderada)
GET  /api/mural                              mural público
GET  /api/admin/dashboard|report|export|...  painel do organizador (senha)
GET  /api/admin/backup                       backup JSON
GET  /api/admin/backup/sqlite                backup .db
GET  /api/admin/qr/<stand_id>                QR Code de qualquer stand
```

## Estrutura

```text
vocacao-feira-tech/
├── app.py                     rotas Flask, segurança básica
├── db_store.py                camada SQLite (regras de negócio)
├── migrate_json_to_sqlite.py  importa dados da v5
├── index.html
├── static/ (style.css, script.js)
├── smoke_test.py
├── reset_data.py
├── run.sh · run.command · run.bat
├── Procfile · render.yaml
├── requirements.txt
└── .env.example
```

## Checklist antes da Feira

```text
[ ] Hospedagem com disco persistente; /health mostra "persistent": true
[ ] ADMIN_PASSWORD forte definida; /admin abre só com ela
[ ] PUBLIC_URL definido e QR Codes gerados DEPOIS disso
[ ] python reset_data.py (ou banco novo) para apagar os dados de teste
[ ] Ensaio com 10+ celulares (iPhone e Android), no Wi-Fi e no 4G/5G
[ ] Rede do local aguenta o público (Wi-Fi com muitos aparelhos costuma ser o gargalo)
[ ] Aviso de privacidade (LGPD) no credenciamento
[ ] Backup .db baixado no meio e no fim do evento
[ ] Um notebook com o projeto rodando localmente como plano B
```
