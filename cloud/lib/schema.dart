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
  // 2 — the mailbox: sealed books and entries; a change counter per business.
  '''
  ALTER TABLE businesses ADD COLUMN changes bigint NOT NULL DEFAULT 0;
  ALTER TABLE devices ADD COLUMN main boolean NOT NULL DEFAULT false;
  CREATE TABLE books (
    business_id text NOT NULL REFERENCES businesses (id) ON DELETE CASCADE,
    version bigint NOT NULL,
    size int NOT NULL,
    at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (business_id, version)
  );
  CREATE TABLE entries (
    business_id text NOT NULL REFERENCES businesses (id) ON DELETE CASCADE,
    seq bigserial NOT NULL,
    from_device text NOT NULL,
    uid text NOT NULL,
    sealed bytea NOT NULL,
    status text NOT NULL DEFAULT 'new',
    note bytea,
    at timestamptz NOT NULL DEFAULT now(),
    PRIMARY KEY (business_id, seq),
    UNIQUE (business_id, from_device, uid)
  );
  ''',
  // 3 — admin (cloud/lib/admin.dart): pause a business; what the admin did.
  '''
  ALTER TABLE businesses ADD COLUMN suspended boolean NOT NULL DEFAULT false;
  CREATE TABLE admin_log (
    id bigserial PRIMARY KEY,
    at timestamptz NOT NULL DEFAULT now(),
    action text NOT NULL,
    business_id text NOT NULL DEFAULT ''
  );
  ''',
];
