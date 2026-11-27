/// The cloud's tables (docs/10-cloud.md). Applied at start, in order; each
/// step runs once (schema_version). Every row carries its business id:
/// businesses never share rows, so a business can move to another database.
const schemaSteps = <String>[
  // 1 — businesses and their devices.
  '''
  CREATE TABLE businesses (
    id text PRIMARY KEY,
    owner_uid text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT now()
  );
  CREATE INDEX businesses_owner ON businesses (owner_uid);
  CREATE TABLE devices (
    business_id text NOT NULL REFERENCES businesses (id) ON DELETE CASCADE,
    device_id text NOT NULL,
    secret_hash text NOT NULL,
    name text NOT NULL DEFAULT '',
    last_seen timestamptz,
    PRIMARY KEY (business_id, device_id)
  );
  ''',
];
