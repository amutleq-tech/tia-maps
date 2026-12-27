CREATE EXTENSION IF NOT EXISTS postgis;

CREATE TABLE IF NOT EXISTS sites (
    id text PRIMARY KEY,
    name_ar text NOT NULL,
    description text NOT NULL DEFAULT '',
    geom geometry(Point, 4326),
    public_geom geometry(Point, 4326),
    visibility text NOT NULL DEFAULT 'restricted'
        CHECK (visibility IN ('public', 'generalized', 'restricted')),
    source_type text NOT NULL
        CHECK (source_type IN ('FIELD_NOTE', 'AUTHORIZED_SOURCE', 'MOCK_DEMO')),
    is_mock boolean NOT NULL DEFAULT false,
    uncertainty_bounds jsonb NOT NULL DEFAULT '{}'::jsonb,
    sensor_fusion_mode text NOT NULL DEFAULT 'none',
    raw_sha256 char(64),
    record_sha256 char(64),
    exif_policy text NOT NULL DEFAULT 'not_collected'
        CHECK (exif_policy IN ('stripped', 'encrypted_restricted', 'not_collected')),
    created_at timestamptz NOT NULL DEFAULT now(),
    CHECK (NOT is_mock OR source_type = 'MOCK_DEMO'),
    CHECK (source_type <> 'MOCK_DEMO' OR is_mock)
);

CREATE INDEX IF NOT EXISTS sites_public_geom_gix ON sites USING gist (public_geom);
CREATE INDEX IF NOT EXISTS sites_visibility_idx ON sites (visibility);

COMMENT ON COLUMN sites.geom IS 'Sensitive exact geometry; never return from public endpoints.';
COMMENT ON COLUMN sites.public_geom IS 'Public/generalized point, populated only after authorized disclosure review.';
