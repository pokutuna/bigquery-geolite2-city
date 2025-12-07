/*
GeoLite2 Example Queries

Replace __PROJECT_ID__ and __DATASET__ with your values.
*/

# Single IP lookup
SELECT country_iso_code, country_name, city_name
FROM `__PROJECT_ID__.__DATASET__.geolite2_ip`
WHERE `__PROJECT_ID__.__DATASET__.ip_to_bignumeric`('8.8.8.8')
  BETWEEN start_ip_num AND end_ip_num;


# Bulk lookup (IPv4 + IPv6)
WITH ips AS (
  SELECT ip FROM UNNEST([
    '8.8.8.8', '1.1.1.1', '2606:4700::1111', '157.7.184.1'
  ]) AS ip
)
SELECT ips.ip, geo.country_iso_code, geo.country_name, geo.city_name
FROM ips
LEFT JOIN `__PROJECT_ID__.__DATASET__.geolite2_ip` geo
  ON `__PROJECT_ID__.__DATASET__.ip_to_bignumeric`(ips.ip)
     BETWEEN geo.start_ip_num AND geo.end_ip_num;


# Row counts
SELECT
  COUNT(*) AS total,
  COUNTIF(is_v4) AS ipv4,
  COUNTIF(NOT is_v4) AS ipv6
FROM `__PROJECT_ID__.__DATASET__.geolite2_ip`;


# JOIN with access logs
# Note: access_logs table does not exist in this dataset. Replace with your own table.
SELECT
  log.timestamp,
  log.ip_address,
  geo.country_iso_code,
  geo.country_name
FROM `__PROJECT_ID__.__DATASET__.access_logs` log
LEFT JOIN `__PROJECT_ID__.__DATASET__.geolite2_ip` geo
  ON `__PROJECT_ID__.__DATASET__.ip_to_bignumeric`(log.ip_address)
     BETWEEN geo.start_ip_num AND geo.end_ip_num;
