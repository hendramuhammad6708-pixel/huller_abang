# AGENTS.md

## Layout

- Two apps, no root manifests/scripts: `backend/` (Laravel 13 API, PHP ^8.3) and `frontend/` (Flutter, Dart ^3.11). API contracts live in `docs/api/*.md` (auth, operator, pelanggan, pengaturan, padi-masuk, penjemuran, bagi-hasil); update the matching doc when payloads, validation, or routes change.
- Backend modules: auth, dashboard summary, operators, pelanggan, pengaturan/kelas-padi, padi-masuk + penjemuran, hasil giling / bagi hasil. Padi status flow: `masuk` -> `dijemur` -> `siap_giling` -> `selesai_giling`; `void` is allowed before `selesai_giling`.
- `README.md` is the source of truth for setup, permissions, and CI.

## Backend (`backend/`)

Run commands from `backend/`.

- Setup: `composer setup` (composer install, `.env` from example, key, migrate, npm install/build). Needs MySQL DB `huller_abang`; setup does not seed.
- Seed: set `OWNER_PASSWORD` (optional `OWNER_USERNAME`, default `owner`) then `php artisan db:seed`. Seeds owner + kelas padi (Kelas 1/2) + pengaturan (`persen_upah=5`, `persen_hak_operator=5`). Empty password only warns.
- Dev: `composer dev` (= `php artisan dev`). For emulator/device expose `php artisan serve --host=0.0.0.0 --port=8000`. Timezone defaults to `Asia/Jakarta`; token TTL is `SANCTUM_EXPIRATION` (default 10080 minutes).
- Tests: `composer test` (clears config then `php artisan test`); focused `php artisan test --filter=BagiHasilTest` or `php artisan test tests/Feature/FooTest.php`. Feature tests use `RefreshDatabase` on MySQL `huller_abang_test` (creds from `.env`) — create the DB yourself. Do not switch to sqlite. CI uses MySQL 8 + PHP 8.4 and runs Pint before tests.
- Style: `vendor/bin/pint` / `vendor/bin/pint --test`.
- Known route drift — check `php artisan route:list --path=api` before trusting an endpoint. `routes/api.php` currently omits routes the controllers/tests/docs/frontend use: `POST /bagi-hasil`, `POST /padi-masuk/{id}/void`, `.../selesai-giling`, `.../hasil-giling`, `GET .../rincian`, `GET /pelanggan/{id}/riwayat-transaksi`, plus the `aktif` and `throttle:login` middleware. It also registers `DELETE /padi-masuk/{id}` although `PadiMasukController` has no `destroy()`. Operator read access to pelanggan/pengaturan/kelas-padi and operator `POST /pelanggan` are real requirements (docs/tests/frontend) but currently owner-only. Expect 401/403/404 failures until this is reconciled.

### API conventions

- Always use `App\Support\ApiResponse::sukses()` / `::gagal()`; envelope is `{success,message,data,errors?}`. JSON errors are registered in `bootstrap/app.php` via `ApiExceptions` and apply only to `api/*`; 422 errors are `[{field,message}]`.
- Pagination: `page`/`limit` (max 100) -> `data.items` + `data.meta.total`. Exceptions: `GET /kelas-padi` returns all items with only `meta.total`; `GET /penjemuran` returns a plain `data` list (no items/meta).
- `GET /padi-masuk` meta also includes `jumlah_aktif` and `total_berat_kg` over the whole filter, excluding void.
- Role alias `role` (`CheckRole`) returns 403 via `ApiResponse`. `aktif` alias (`PastikanAkunAktif`) exists but is not currently attached to routes.

### Padi / hasil giling rules

- Validation lives in `PadiMasukRequest` (dates `Y-m-d`, active non-deleted pelanggan, existing kelas, weight >0 max `99999999.99`, catatan max 255) and `SimpanHasilGilingRequest` (`operator_id` defaults to the logged-in user, must be active).
- `App\Services\PadiMasukService` owns state and calculations; violations throw `DomainException`, which controllers map to 409. Finish drying needs >=2 calendar days (`MIN_JEMUR_HARI=2`) and `berat_kering <= berat_basah`; >3 days marks `terlalu_lama`; `persen_susut` is rounded to 2 decimals.
- Saving hasil giling is atomic and one-time, only from `siap_giling`: it snapshots percentages/shares, computes `rendemen = beras_bersih / berat_kering * 100`, updates `pelanggan.saldo_kg`, `stok_upah_huller` (owner/operator), and writes `mutasi_saldo_pelanggan` + `mutasi_stok_upah`.
- `PadiMasukService::format`, `formatPenjemuran`, and `rincian` are the canonical response shapes. `nomor_transaksi` is generated automatically as `PM-<Ymd>-<id4>`.
- Every create/update/void/start/finish/giling calls `PadiMasukService::catat` to append `log_padi_masuk`.

### Schema / auth

- `users`: no email; unique `username`; soft deletes; `role` (`owner|operator`); `aktif`. Sanctum bearer tokens only. Inactive login -> 403; deactivating, changing password, or deleting an operator revokes tokens.
- Tables: `users`, `pelanggan` (soft deletes, `saldo_kg`), `pengaturan` (key/value), `kelas_padi` (`rendemen_persen`), `padi_masuk`, `penjemuran`, `log_padi_masuk`, `log_pengaturan`, `hasil_giling`, `stok_upah_huller`, `mutasi_saldo_pelanggan`, `mutasi_stok_upah`.

## Frontend (`frontend/`)

Run commands from `frontend/`.

- Commands: `flutter pub get`, `flutter analyze`, `flutter test`, `flutter run`. CI pins Flutter `3.44.6`; do not bump without fixing deprecated `package:flutter/material.dart` usage.
- API base is a compile-time define: `--dart-define=API_URL=http://<host>:8000/api`. Default is `http://10.0.2.2:8000/api` (Android emulator -> host); use `localhost` on Windows/web, LAN IP on a physical device. Cleartext HTTP is allowed only in debug/profile manifests; release needs HTTPS. Backend must listen on `0.0.0.0`.
- `lib/core/api_client.dart` is the single HTTP client and is injectable (`ApiClient(klien: MockClient(...))`) for tests. `getSemuaHalaman` walks paginated endpoints. A 401 on a request with a token clears the session and invokes `Sesi.onSesiBerakhir`.
- `lib/core/sesi.dart`: singleton `Sesi.instance`, token persisted in `SharedPreferences` under `token`, restored via `GET /me`. Role guard is `Sesi.instance.owner`.
- `lib/home_shell.dart` is the real shell: owner tabs Dashboard / Padi Masuk / Penjemuran / Pelanggan / Operator / Pengaturan; operator tabs Padi Masuk / Penjemuran. It switches between bottom navigation and a rail by width.
- Tests are in `frontend/test/*.dart` (not only `widget_test.dart`). Unit/widget/controller tests inject `MockClient` or an `ApiClient`; no real backend or network. Focused: `flutter test test/api_client_test.dart --plain-name "..."`.
- Wiring gotcha: `features/bagi_hasil/*`, `features/operator_view/*`, and `features/lainnya/*` exist but are not imported by `home_shell.dart` (unwired after the merge). The dashboard marks Stok Upah / Saldo Titip / Penjualan as "Segera hadir". Pelanggan search/type filtering is client-side after loading all pages; padi and penjemuran filters go to the server.

## Conventions

- Indonesian for identifiers, table/column names, API messages, comments, and commit messages. Commit prefixes mix `feat:` / `fix:` / `chore:` with plain Indonesian sentences.
- `main` is stable, `develop` is integration; use topic branches + PRs. CI (`backend-laravel`, `frontend-flutter`) runs on push/PR to both branches.
