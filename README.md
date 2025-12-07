# GeoLite2 to BigQuery

Load GeoLite2-City database into BigQuery for IP geolocation lookups.
Supports both IPv4 and IPv6 with BIGNUMERIC clustering for cost-effective queries.

## Prerequisites

- GCP project with a BigQuery dataset
- `gcloud` / `bq` CLI installed
- MaxMind account and license key

## Setup

### 0. Get MaxMind License Key

1. Create account at https://www.maxmind.com/en/geolite2/signup
2. Go to Account > Manage License Keys to generate a key

### 1. Upload CSV to GCS

```bash
./01_setup_geolite2.sh <LICENSE_KEY> <GCS_PREFIX>
# e.g. ./01_setup_geolite2.sh abc123 gs://my-bucket/geolite2
```

### 2. Create BigQuery Tables

```bash
PROJECT_ID="your-project-id"
DATASET="your_dataset"
GCS_PREFIX="gs://your-bucket/geolite2"

# Create external tables
sed -e "s/__PROJECT_ID__/${PROJECT_ID}/g" \
    -e "s/__DATASET__/${DATASET}/g" \
    -e "s|__GCS_PREFIX__|${GCS_PREFIX}|g" \
    02_create_external_tables.sql | bq query --use_legacy_sql=false

# Create UDFs and native table
sed -e "s/__PROJECT_ID__/${PROJECT_ID}/g" \
    -e "s/__DATASET__/${DATASET}/g" \
    03_create_native_table.sql | bq query --use_legacy_sql=false
```

## Usage

### Single IP Lookup

```sql
SELECT country_iso_code, country_name, city_name
FROM `PROJECT.DATASET.geolite2_ip`
WHERE `PROJECT.DATASET.ip_to_bignumeric`('8.8.8.8')
  BETWEEN start_ip_num AND end_ip_num;
```

### JOIN with Access Logs

```sql
-- access_logs is your own table (not included in this dataset)
SELECT
  log.timestamp,
  log.ip_address,
  geo.country_iso_code,
  geo.country_name
FROM `PROJECT.DATASET.access_logs` log
LEFT JOIN `PROJECT.DATASET.geolite2_ip` geo
  ON `PROJECT.DATASET.ip_to_bignumeric`(log.ip_address)
     BETWEEN geo.start_ip_num AND geo.end_ip_num;
```

See `example.sql` for more examples.

## Updating Data

MaxMind updates weekly. EULA requires using data no older than 30 days.

```bash
./01_setup_geolite2.sh <LICENSE_KEY> <GCS_PREFIX>

sed -e "s/__PROJECT_ID__/${PROJECT_ID}/g" \
    -e "s/__DATASET__/${DATASET}/g" \
    03_create_native_table.sql | bq query --use_legacy_sql=false
```

## Files

| File | Description |
|------|-------------|
| `01_setup_geolite2.sh` | Download CSV and upload to GCS |
| `02_create_external_tables.sql` | Create external tables |
| `03_create_native_table.sql` | Create UDFs and native table |
| `example.sql` | Example queries |

## Schema

### geolite2_ip Table

| Column | Type | Description |
|--------|------|-------------|
| network | STRING | CIDR notation |
| start_ip_bytes | BYTES | Start IP (binary) |
| end_ip_bytes | BYTES | End IP (binary) |
| start_ip_num | BIGNUMERIC | Start IP (clustering key) |
| end_ip_num | BIGNUMERIC | End IP |
| is_v4 | BOOL | Is IPv4 |
| country_iso_code | STRING | Country code (JP, US, etc.) |
| country_name | STRING | Country name |
| subdivision_1_name | STRING | Region/state name |
| city_name | STRING | City name |
| ... | | Other location fields |

### UDFs

- `ip_to_bignumeric(STRING) -> BIGNUMERIC`: Convert IP string to BIGNUMERIC
- `ip_bytes_to_bignumeric(BYTES) -> BIGNUMERIC`: Convert IP bytes to BIGNUMERIC

## Why BIGNUMERIC?

- **Clustering support**: BYTES cannot be clustered, BIGNUMERIC can
- **IPv6 support**: INT64 (64-bit) is insufficient, BIGNUMERIC (38 digits) covers IPv6 (128-bit)
- **Unified queries**: Query IPv4/IPv6 with the same table and columns

`CLUSTER BY start_ip_num` enables block pruning for cost-effective range queries.
