/*
GeoLite2 External Tables

Usage:
  1. Replace the following variables:
     - __PROJECT_ID__: GCP project ID
     - __DATASET__: BigQuery dataset name
     - __GCS_PREFIX__: GCS path (e.g., gs://my-bucket/geolite2)

  2. Run with bq command:
     sed -e 's/__PROJECT_ID__/your-project/g' \
         -e 's/__DATASET__/your_dataset/g' \
         -e 's|__GCS_PREFIX__|gs://your-bucket/geolite2|g' \
         01_create_external_tables.sql | bq query --use_legacy_sql=false

  Or run directly in BigQuery console
*/

# Blocks table (IPv4)
CREATE OR REPLACE EXTERNAL TABLE `__PROJECT_ID__.__DATASET__.geolite2_blocks_ipv4_raw` (
  network STRING,
  geoname_id STRING,
  registered_country_geoname_id STRING,
  represented_country_geoname_id STRING,
  is_anonymous_proxy STRING,
  is_satellite_provider STRING,
  postal_code STRING,
  latitude STRING,
  longitude STRING,
  accuracy_radius STRING,
  is_anycast STRING
)
OPTIONS (
  format = 'CSV',
  uris = ['__GCS_PREFIX__/GeoLite2-City-Blocks-IPv4.csv'],
  skip_leading_rows = 1
);

# Blocks table (IPv6)
CREATE OR REPLACE EXTERNAL TABLE `__PROJECT_ID__.__DATASET__.geolite2_blocks_ipv6_raw` (
  network STRING,
  geoname_id STRING,
  registered_country_geoname_id STRING,
  represented_country_geoname_id STRING,
  is_anonymous_proxy STRING,
  is_satellite_provider STRING,
  postal_code STRING,
  latitude STRING,
  longitude STRING,
  accuracy_radius STRING,
  is_anycast STRING
)
OPTIONS (
  format = 'CSV',
  uris = ['__GCS_PREFIX__/GeoLite2-City-Blocks-IPv6.csv'],
  skip_leading_rows = 1
);

# Locations table (English)
CREATE OR REPLACE EXTERNAL TABLE `__PROJECT_ID__.__DATASET__.geolite2_locations_en_raw` (
  geoname_id STRING,
  locale_code STRING,
  continent_code STRING,
  continent_name STRING,
  country_iso_code STRING,
  country_name STRING,
  subdivision_1_iso_code STRING,
  subdivision_1_name STRING,
  subdivision_2_iso_code STRING,
  subdivision_2_name STRING,
  city_name STRING,
  metro_code STRING,
  time_zone STRING,
  is_in_european_union STRING
)
OPTIONS (
  format = 'CSV',
  uris = ['__GCS_PREFIX__/GeoLite2-City-Locations-en.csv'],
  skip_leading_rows = 1
);
