-- PipelineForge Lead Pipeline — SQLite Schema
--
-- This schema is loaded at pipeline startup via pipeline/db/init.py.
-- Each client gets their own pipeline.db file.

-- Tracks the state of each pipeline run
CREATE TABLE IF NOT EXISTS pipeline_runs (
    run_id          TEXT PRIMARY KEY,
    source_id       TEXT NOT NULL,
    status          TEXT NOT NULL DEFAULT 'started',  -- started, scraping, cleaning, deduping, enriching, completed, failed
    leads_scraped   INTEGER NOT NULL DEFAULT 0,
    leads_cleaned   INTEGER NOT NULL DEFAULT 0,
    leads_deduped_removed INTEGER NOT NULL DEFAULT 0,
    leads_deduped_flagged INTEGER NOT NULL DEFAULT 0,
    leads_enriched  INTEGER NOT NULL DEFAULT 0,
    leads_crm_upserted INTEGER NOT NULL DEFAULT 0,
    errors_count    INTEGER NOT NULL DEFAULT 0,
    started_at      TEXT,
    completed_at    TEXT,
    error_message   TEXT,

    -- Index for quick source lookups
    created_at      TEXT NOT NULL DEFAULT (datetime('now'))
);

CREATE INDEX IF NOT EXISTS idx_pipeline_runs_source
    ON pipeline_runs(source_id, started_at);

CREATE INDEX IF NOT EXISTS idx_pipeline_runs_status
    ON pipeline_runs(status);

-- Stores SHA-256 fingerprints of known leads for deduplication
CREATE TABLE IF NOT EXISTS lead_fingerprints (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    email_hash      TEXT,       -- SHA-256 of lowercased email
    phone_hash      TEXT,       -- SHA-256 of digits-only phone
    domain_hash     TEXT,       -- SHA-256 of email domain or company domain
    name_bigram     TEXT,       -- 'surname[:2]|company[:2]'
    lead_email      TEXT,       -- Original email for reference
    created_at      TEXT NOT NULL DEFAULT (datetime('now')),

    -- Unique constraint prevents duplicate fingerprint entries
    UNIQUE(email_hash),
    UNIQUE(phone_hash)
);

CREATE INDEX IF NOT EXISTS idx_lead_fingerprints_email
    ON lead_fingerprints(email_hash);

CREATE INDEX IF NOT EXISTS idx_lead_fingerprints_domain
    ON lead_fingerprints(domain_hash);

CREATE INDEX IF NOT EXISTS idx_lead_fingerprints_bigram
    ON lead_fingerprints(name_bigram);

-- Records all errors during pipeline execution
CREATE TABLE IF NOT EXISTS pipeline_errors (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    run_id          TEXT NOT NULL,
    phase           TEXT NOT NULL,  -- scrape, clean, dedup, enrich, crm_import
    source          TEXT NOT NULL,
    error_class     TEXT NOT NULL,
    error_message   TEXT NOT NULL,
    traceback       TEXT,
    timestamp       TEXT NOT NULL DEFAULT (datetime('now')),

    FOREIGN KEY (run_id) REFERENCES pipeline_runs(run_id)
);

CREATE INDEX IF NOT EXISTS idx_pipeline_errors_run
    ON pipeline_errors(run_id);

CREATE INDEX IF NOT EXISTS idx_pipeline_errors_phase
    ON pipeline_errors(phase);

-- Dedup comparison results for audit trail
CREATE TABLE IF NOT EXISTS dedup_matches (
    id              INTEGER PRIMARY KEY AUTOINCREMENT,
    run_id          TEXT NOT NULL,
    new_lead_email  TEXT NOT NULL,
    existing_lead_email TEXT NOT NULL,
    match_type      TEXT NOT NULL,  -- exact_email, exact_phone, fuzzy_high, fuzzy_medium
    match_score     REAL,
    action_taken    TEXT NOT NULL,  -- skipped, flagged, merged
    created_at      TEXT NOT NULL DEFAULT (datetime('now')),

    FOREIGN KEY (run_id) REFERENCES pipeline_runs(run_id)
);

-- Pipeline configuration (key-value store for dynamic settings)
CREATE TABLE IF NOT EXISTS pipeline_config (
    key             TEXT PRIMARY KEY,
    value           TEXT NOT NULL,
    description     TEXT,
    updated_at      TEXT NOT NULL DEFAULT (datetime('now'))
);

-- Insert default config values
INSERT OR IGNORE INTO pipeline_config (key, value, description) VALUES
    ('schema_version', '1', 'Database schema version for migration tracking'),
    ('pipeline_version', '0.1.0', 'Current pipeline software version');