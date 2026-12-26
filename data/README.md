# Data lokasi

`locations.tsv.gz` dibangun dari dataset publik [GeoNames](https://www.geonames.org/):

- `cities15000.zip` — daftar kota dunia
- `countryInfo.txt` — daftar negara

Lisensi data GeoNames: [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

Format internal (TSV):

- `C <negara>` — nama negara kanonik
- `A <alias> <negara kanonik>` — alias negara umum
- `L <kota> <negara> <zona waktu> <populasi>` — data kota

Gunakan `scripts/build-locations.sh` untuk membangun ulang file ini.
