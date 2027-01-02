# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [2.0.0](https://github.com/sgerrand/ex_granola/compare/v1.2.0...v2.0.0) (2027-01-02)


### ⚠ BREAKING CHANGES

* functions that call the API return `{:error, %Granola.Error{status: status, body: body}}` for an error response, not `{:error, {status, body}}`. The stream functions raise errors instead of throwing them, so replace `catch {:error, reason}` around a stream with `rescue`.
* **params:** functions that call the API raise `ArgumentError` for an unknown option, where they used to log a warning and carry on. The stream functions also raise if given `:cursor`.

### Features

* **params:** raise for options a function does not know ([#64](https://github.com/sgerrand/ex_granola/issues/64)) ([66bb37e](https://github.com/sgerrand/ex_granola/commit/66bb37e77185f770551258d2d7e4f7b44dc9969a))
* return and raise Granola.Error ([9421a7a](https://github.com/sgerrand/ex_granola/commit/9421a7aa583d08dac8dc64426f188092682a680f))

## [1.2.0](https://github.com/sgerrand/ex_granola/compare/v1.1.2...v1.2.0) (2026-12-30)


### Features

* add Granola.Search ([#58](https://github.com/sgerrand/ex_granola/issues/58)) ([4602336](https://github.com/sgerrand/ex_granola/commit/46023365a0da3e1165bcc2561564bae5d9f67ec4))
* add Granola.Spaces ([#56](https://github.com/sgerrand/ex_granola/issues/56)) ([d942ba4](https://github.com/sgerrand/ex_granola/commit/d942ba49f0ed77ce879aa159b50b85b95363ac35))
* add Granola.TranscriptImports ([#61](https://github.com/sgerrand/ex_granola/issues/61)) ([5a183f3](https://github.com/sgerrand/ex_granola/commit/5a183f3fa3371ee2c030d4d160253eb3012cf206))
* add Granola.Transcripts for long transcripts ([#57](https://github.com/sgerrand/ex_granola/issues/57)) ([c72842c](https://github.com/sgerrand/ex_granola/commit/c72842c248a2f0ca56958ed6968e0d0597051155))
* delete notes and transcripts ([#62](https://github.com/sgerrand/ex_granola/issues/62)) ([2312a90](https://github.com/sgerrand/ex_granola/commit/2312a903deb0008e223362bb1ffd6c6cd4578f8d))
* filter notes by folder and space, and warn about unknown options ([#55](https://github.com/sgerrand/ex_granola/issues/55)) ([fe346e9](https://github.com/sgerrand/ex_granola/commit/fe346e93f3b695db89a0ab68698f2db59a5c3945))

## [1.1.2](https://github.com/sgerrand/ex_granola/compare/v1.1.1...v1.1.2) (2026-12-29)


### Bug Fixes

* **deps:** clear security advisories and audit packages in CI ([#51](https://github.com/sgerrand/ex_granola/issues/51)) ([dc8d204](https://github.com/sgerrand/ex_granola/commit/dc8d204811b0648b4eaf24a6c742c109aeada438))
* escape resource IDs in URL paths ([#52](https://github.com/sgerrand/ex_granola/issues/52)) ([96e31cc](https://github.com/sgerrand/ex_granola/commit/96e31cc87c634d4c670c59cc24b1615f8ac8923a))
* honour :page_size in streams ([#50](https://github.com/sgerrand/ex_granola/issues/50)) ([5c0e999](https://github.com/sgerrand/ex_granola/commit/5c0e999ad3347903f506e5ae9cd17689d8b1d9b3))
* send date filters as ISO 8601 ([#49](https://github.com/sgerrand/ex_granola/issues/49)) ([0daf7ac](https://github.com/sgerrand/ex_granola/commit/0daf7ac18413094e2d9ccb6c1ab65c51206101f5))

## [1.1.1](https://github.com/sgerrand/ex_granola/compare/v1.1.0...v1.1.1) (2026-10-26)


### Bug Fixes

* **deps:** bump req from 0.7.4 to 0.7.5 ([#41](https://github.com/sgerrand/ex_granola/issues/41)) ([44e61aa](https://github.com/sgerrand/ex_granola/commit/44e61aa2feb1150898d9e4eb3c83fd0325931936))

## [1.1.0](https://github.com/sgerrand/ex_granola/compare/v1.0.4...v1.1.0) (2026-09-07)


### Features

* **audit:** add Granola.Audit for the workspace audit log ([#32](https://github.com/sgerrand/ex_granola/issues/32)) ([af0c952](https://github.com/sgerrand/ex_granola/commit/af0c9524efd5365e7c2270ee779efb0c81e7795c))
* support the Granola Webhooks API ([#33](https://github.com/sgerrand/ex_granola/issues/33)) ([bee50a7](https://github.com/sgerrand/ex_granola/commit/bee50a732cb748e621a9b9c3fccdc9845eada462))


### Bug Fixes

* **deps:** bump req from 0.7.3 to 0.7.4 ([#37](https://github.com/sgerrand/ex_granola/issues/37)) ([a81229c](https://github.com/sgerrand/ex_granola/commit/a81229cb853ab71c51a6c76611b8a53f8fc0ad02))
* silence Req deprecation and stop Notes.stream/2 looping ([#34](https://github.com/sgerrand/ex_granola/issues/34)) ([4231600](https://github.com/sgerrand/ex_granola/commit/4231600221c3027fe3cbf6787ade70746b05bcb7))

## [1.0.4](https://github.com/sgerrand/ex_granola/compare/v1.0.3...v1.0.4) (2026-09-03)


### Bug Fixes

* **deps:** bump req from 0.6.3 to 0.7.2 ([#28](https://github.com/sgerrand/ex_granola/issues/28)) ([9339e15](https://github.com/sgerrand/ex_granola/commit/9339e153754b339987b399f0993ab98a793fe8aa))
* **deps:** bump req from 0.7.2 to 0.7.3 ([#30](https://github.com/sgerrand/ex_granola/issues/30)) ([e9b3fc2](https://github.com/sgerrand/ex_granola/commit/e9b3fc2747c00e569cee9d3ee4465ce674de608d))

## [1.0.3](https://github.com/sgerrand/ex_granola/compare/v1.0.2...v1.0.3) (2026-08-04)


### Bug Fixes

* **deps:** bump req from 0.6.2 to 0.6.3 ([#23](https://github.com/sgerrand/ex_granola/issues/23)) ([ae56a64](https://github.com/sgerrand/ex_granola/commit/ae56a647113958b5635dafaffc1fcdad2d01cd53))

## [1.0.2](https://github.com/sgerrand/ex_granola/compare/v1.0.1...v1.0.2) (2026-06-29)


### Bug Fixes

* **deps:** bump req from 0.5.18 to 0.6.1 ([#15](https://github.com/sgerrand/ex_granola/issues/15)) ([b5569a7](https://github.com/sgerrand/ex_granola/commit/b5569a7b5f719337cdd6494f7e6fc405fcad49f2))
* **deps:** bump req from 0.6.1 to 0.6.2 ([#18](https://github.com/sgerrand/ex_granola/issues/18)) ([0990909](https://github.com/sgerrand/ex_granola/commit/09909093dd046e06109d174450eb568c42d6ccdb))

## [1.0.1](https://github.com/sgerrand/ex_granola/compare/v1.0.0...v1.0.1) (2026-06-14)


### Bug Fixes

* **deps:** bump req from 0.5.17 to 0.5.18 ([#11](https://github.com/sgerrand/ex_granola/issues/11)) ([9744feb](https://github.com/sgerrand/ex_granola/commit/9744feb00c0e9bab25b3dcd67654545f8d0ac00a))

## 1.0.0 (2026-04-19)

Initial release.

### Features

* support for listing and fetching notes from the Granola API ([fc97899](https://github.com/sgerrand/ex_granola/commit/fc978996078179032a0278e03041a894fbc1c95b))

#### Added

- `Granola.new/1` — creates a configured API client
- `Granola.Notes.list/2` — lists notes with optional `created_before`, `created_after`, `updated_after`, `cursor`, and `page_size` filters
- `Granola.Notes.get/3` — fetches a single note by ID, with optional transcript via `include: :transcript`
- `Granola.Notes.stream/2` — lazily paginates through all notes as a `Stream`
