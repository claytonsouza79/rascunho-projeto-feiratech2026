-- Schema do banco da Feira Tech Vocação, para rodar no SQL Editor do Supabase.
-- (O app também cria essas tabelas sozinho no primeiro start, se ainda não existirem;
--  rodar aqui é opcional, mas útil para conferir tudo antes de configurar o Render.)


CREATE TABLE IF NOT EXISTS stands (
    seq BIGSERIAL,
    id             TEXT PRIMARY KEY,
    name           TEXT NOT NULL,
    group_id       TEXT NOT NULL UNIQUE,
    course         TEXT NOT NULL,
    code_salt      TEXT NOT NULL,
    code_hash      TEXT NOT NULL,
    code_reset_at  TEXT,
    created_at     TEXT NOT NULL,
    -- Cadastrado pelo professor: integrantes do grupo, tipo de projeto,
    -- link (site/vídeo/etc.), GitHub de cada aluno (só Programação/Web
    -- Design) e o(s) tipo(s) de arquivo entregue.
    integrantes    TEXT NOT NULL DEFAULT '[]',
    tipo_projeto   TEXT NOT NULL DEFAULT '',
    link_projeto   TEXT NOT NULL DEFAULT '',
    githubs        TEXT NOT NULL DEFAULT '[]',
    tipos_arquivo  TEXT NOT NULL DEFAULT '[]'
);

CREATE TABLE IF NOT EXISTS visitors (
    seq BIGSERIAL,
    visitor_hash   TEXT PRIMARY KEY,
    profile_type   TEXT NOT NULL,
    name           TEXT,
    contact        TEXT,
    cursos         TEXT NOT NULL DEFAULT '[]',
    group_id       TEXT,
    own_stand_ids  TEXT NOT NULL DEFAULT '[]',
    department     TEXT,
    company_name   TEXT,
    created_at     TEXT NOT NULL,
    checked_in_at  TEXT,
    updated_at     TEXT
);

CREATE TABLE IF NOT EXISTS visits (
    seq BIGSERIAL,
    id                TEXT PRIMARY KEY,
    stand_id          TEXT NOT NULL REFERENCES stands(id) ON DELETE CASCADE,
    stand_nome        TEXT NOT NULL,
    curso             TEXT,
    visitor_hash      TEXT NOT NULL,
    profile_type      TEXT,
    started_at        TEXT NOT NULL,
    finished_at       TEXT,
    duration_seconds  INTEGER,
    stars             INTEGER CHECK (stars IS NULL OR stars BETWEEN 1 AND 5),
    -- Um voto por stand por dispositivo, garantido pelo próprio banco
    UNIQUE (stand_id, visitor_hash)
);
CREATE INDEX IF NOT EXISTS ix_visits_visitor  ON visits(visitor_hash);
CREATE INDEX IF NOT EXISTS ix_visits_finished ON visits(finished_at);

CREATE TABLE IF NOT EXISTS engagements (
    seq BIGSERIAL,
    id            TEXT PRIMARY KEY,
    stand_id      TEXT NOT NULL REFERENCES stands(id) ON DELETE CASCADE,
    stand_nome    TEXT NOT NULL,
    visitor_hash  TEXT NOT NULL,
    type          TEXT NOT NULL CHECK (type IN ('share', 'support')),
    network       TEXT,
    message       TEXT,
    stars         INTEGER,
    status        TEXT CHECK (status IS NULL OR status IN ('pending', 'approved', 'rejected')),
    created_at    TEXT NOT NULL,
    moderated_at  TEXT
);
-- Um apoio (mensagem no mural) por visitante por stand
CREATE UNIQUE INDEX IF NOT EXISTS ux_support_once
    ON engagements(stand_id, visitor_hash) WHERE type = 'support';
CREATE INDEX IF NOT EXISTS ix_eng_stand ON engagements(stand_id);

CREATE TABLE IF NOT EXISTS recoveries (
    seq BIGSERIAL,
    id           TEXT PRIMARY KEY,
    stand_id     TEXT NOT NULL REFERENCES stands(id) ON DELETE CASCADE,
    stand_nome   TEXT NOT NULL,
    requester    TEXT,
    status       TEXT NOT NULL CHECK (status IN ('pending', 'resolved')),
    created_at   TEXT NOT NULL,
    resolved_at  TEXT
);
-- No máximo um pedido pendente por stand
CREATE UNIQUE INDEX IF NOT EXISTS ux_recovery_pending
    ON recoveries(stand_id) WHERE status = 'pending';
