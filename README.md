# immich-patches

Patch files for the [Immich](https://github.com/immich-app/immich) Android app, for my own use.
This repository contains no Immich source: the build downloads an official release and applies
the patches on top, like [Helium](https://github.com/imputnet/helium) does with Chromium.

Not an official Immich build and not affiliated with the Immich team. Please don't report
problems with this build to them.

## Patches

`patches/series` lists the patches and their order. The top of each file says what it does,
where it comes from and when to remove it.

| Patch | What it does |
|---|---|
| `upstream/rehash-in-place-edits` | Uploads the final photo when the camera rewrites it after saving. By the authors of Immich #30608 and #32932, adapted by [alangrainger](https://github.com/alangrainger/immich-apk-rehash-fix) |
| `custom/app-id-and-name` | Installs next to the official app as "Immich Patched" |
| `custom/auto-select-burst-albums` | Backs up new OPPO and OnePlus bursts while Camera is selected |
| `custom/hide-burst-albums` | Hides those burst albums in the backup album selection, with a switch to show them |
| `custom/collapse-bursts-in-timeline` | Shows one photo per burst in the main timeline while the burst uploads and waits to be stacked |
| `custom/manage-people` | Hides, merges and chooses the photo of people, which Immich only offers on the web |
| `custom/trip-suggestions` | Suggests an album for each trip, found by location and date. Creates it only when accepted |

- `patches/upstream/`: changes written upstream that are not in a release yet.
- `patches/custom/`: our own changes.

## Change a patch

```bash
scripts/apply.sh          # Immich + patches in src/, one commit per patch
cd src
# edit, then: git commit --fixup <commit of the patch>
git rebase -i --autosquash patch-base
cd .. && scripts/export.sh
```

A new patch is a new commit whose subject is its path, for example `custom/my-change.patch`,
plus a line in `patches/series`.

## Update Immich

1. Put the new tag in `immich_version.txt`, delete `src/` and run `scripts/apply.sh`.
2. If a patch fails, fix it, or delete it if the release already contains the change.
3. Push. GitHub applies the patches, runs the tests and builds the APK.

A daily job tries the patches on the latest Immich release and fails if one no longer applies.

## Publish

`scripts/release.sh <run id>` downloads the APK of a successful build, signs it with the local key and
creates a GitHub release. The key is in `signing/`, on one machine and never in git or in GitHub. Back it
up: without it, a new version can only be installed after removing the old one.

## Rules

- Never change the database schema version in a patch. It would collide with upstream migrations.
- Keep patches small, and put new code in new files when possible.

## Licence

AGPL-3.0, the same as Immich.
