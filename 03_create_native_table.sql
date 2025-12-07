/*
GeoLite2 Native Table (IPv4 + IPv6 unified)

Creates a single native table with BIGNUMERIC for clustering-enabled IP lookup.
BIGNUMERIC can hold up to 38 digits, sufficient for 128-bit IPv6 (max ~3.4e38).

Usage:
  sed -e 's/__PROJECT_ID__/your-project/g' \
      -e 's/__DATASET__/your_dataset/g' \
      02_create_native_table.sql | bq query --use_legacy_sql=false

Run this after creating external tables (01_create_external_tables.sql).
Re-run to update data after refreshing GCS files.

Query example:
  SELECT country_iso_code, country_name
  FROM `project.dataset.geolite2_ip`
  WHERE `project.dataset.ip_to_bignumeric`('8.8.8.8')
    BETWEEN start_ip_num AND end_ip_num;
*/


# UDF: Convert BYTES to BIGNUMERIC
# Works for both IPv4 (4 bytes) and IPv6 (16 bytes)
CREATE OR REPLACE FUNCTION `__PROJECT_ID__.__DATASET__.ip_bytes_to_bignumeric`(ip_bytes BYTES)
RETURNS BIGNUMERIC
AS (
  (
    SELECT SUM(
      CAST(byte AS BIGNUMERIC) *
      POW(CAST(256 AS BIGNUMERIC), CAST(BYTE_LENGTH(ip_bytes) - 1 - idx AS BIGNUMERIC))
    )
    FROM UNNEST(TO_CODE_POINTS(ip_bytes)) AS byte WITH OFFSET AS idx
  )
);

# UDF: Convert IP string to BIGNUMERIC (convenience wrapper)
# Works for both IPv4 ("8.8.8.8") and IPv6 ("2001:4860:4860::8888")
CREATE OR REPLACE FUNCTION `__PROJECT_ID__.__DATASET__.ip_to_bignumeric`(ip STRING)
RETURNS BIGNUMERIC
AS (
  `__PROJECT_ID__.__DATASET__.ip_bytes_to_bignumeric`(NET.SAFE_IP_FROM_STRING(ip))
);


CREATE OR REPLACE TABLE `__PROJECT_ID__.__DATASET__.geolite2_ip`
CLUSTER BY start_ip_num
AS

WITH ipv4_ranges AS (
  SELECT
    network,
    SAFE_CAST(geoname_id AS INT64) AS geoname_id,
    SAFE_CAST(registered_country_geoname_id AS INT64) AS registered_country_geoname_id,
    postal_code,
    SAFE_CAST(latitude AS FLOAT64) AS latitude,
    SAFE_CAST(longitude AS FLOAT64) AS longitude,
    SAFE_CAST(accuracy_radius AS INT64) AS accuracy_radius,
    NET.IP_FROM_STRING(SPLIT(network, '/')[OFFSET(0)]) AS start_ip_bytes,
    # end_ip = start_ip | host_mask
    # host_mask = netmask XOR all_ones (inverts netmask to get host bits)
    NET.IP_FROM_STRING(SPLIT(network, '/')[OFFSET(0)])
      | (NET.IP_NET_MASK(4, CAST(SPLIT(network, '/')[OFFSET(1)] AS INT64)) ^ NET.IP_NET_MASK(4, 32)) AS end_ip_bytes,
    TRUE AS is_v4
  FROM `__PROJECT_ID__.__DATASET__.geolite2_blocks_ipv4_raw`
  WHERE network IS NOT NULL AND network != ''
    AND NET.IP_FROM_STRING(SPLIT(network, '/')[OFFSET(0)]) IS NOT NULL
),

ipv6_ranges AS (
  SELECT
    network,
    SAFE_CAST(geoname_id AS INT64) AS geoname_id,
    SAFE_CAST(registered_country_geoname_id AS INT64) AS registered_country_geoname_id,
    postal_code,
    SAFE_CAST(latitude AS FLOAT64) AS latitude,
    SAFE_CAST(longitude AS FLOAT64) AS longitude,
    SAFE_CAST(accuracy_radius AS INT64) AS accuracy_radius,
    NET.IP_FROM_STRING(SPLIT(network, '/')[OFFSET(0)]) AS start_ip_bytes,
    NET.IP_FROM_STRING(SPLIT(network, '/')[OFFSET(0)])
      | (NET.IP_NET_MASK(16, CAST(SPLIT(network, '/')[OFFSET(1)] AS INT64)) ^ NET.IP_NET_MASK(16, 128)) AS end_ip_bytes,
    FALSE AS is_v4
  FROM `__PROJECT_ID__.__DATASET__.geolite2_blocks_ipv6_raw`
  WHERE network IS NOT NULL AND network != ''
    AND NET.IP_FROM_STRING(SPLIT(network, '/')[OFFSET(0)]) IS NOT NULL
),

all_ranges AS (
  SELECT * FROM ipv4_ranges
  UNION ALL
  SELECT * FROM ipv6_ranges
),

locations AS (
  SELECT
    SAFE_CAST(geoname_id AS INT64) AS geoname_id,
    continent_code,
    continent_name,
    country_iso_code,
    country_name,
    subdivision_1_iso_code,
    subdivision_1_name,
    subdivision_2_iso_code,
    subdivision_2_name,
    city_name,
    metro_code,
    time_zone,
    is_in_european_union = '1' AS is_in_european_union
  FROM `__PROJECT_ID__.__DATASET__.geolite2_locations_en_raw`
  WHERE geoname_id IS NOT NULL AND geoname_id != ''
)

SELECT
  r.network,
  r.start_ip_bytes,
  r.end_ip_bytes,
  `__PROJECT_ID__.__DATASET__.ip_bytes_to_bignumeric`(r.start_ip_bytes) AS start_ip_num,
  `__PROJECT_ID__.__DATASET__.ip_bytes_to_bignumeric`(r.end_ip_bytes) AS end_ip_num,
  r.is_v4,
  r.postal_code,
  r.latitude,
  r.longitude,
  r.accuracy_radius,
  loc.continent_code,
  loc.continent_name,
  loc.country_iso_code,
  loc.country_name,
  loc.subdivision_1_iso_code,
  loc.subdivision_1_name,
  loc.subdivision_2_iso_code,
  loc.subdivision_2_name,
  loc.city_name,
  loc.time_zone,
  loc.is_in_european_union,
  reg.country_iso_code AS registered_country_iso_code,
  reg.country_name AS registered_country_name
FROM all_ranges r
LEFT JOIN locations loc ON r.geoname_id = loc.geoname_id
LEFT JOIN locations reg ON r.registered_country_geoname_id = reg.geoname_id;
