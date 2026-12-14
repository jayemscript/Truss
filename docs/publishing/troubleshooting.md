# Publishing troubleshooting

## Credential file is missing or invalid

The live release command reads the repository-root `crates-api-key.txt`. It must contain one printable token on one line, be ignored by Git and remain untracked. The command never prompts for a replacement or falls back to `cargo login` credentials. Correct the local file and rerun the command.

Credential validation errors do not print the token. Keep the file's contents private when using editors, screen sharing or support logs.

## Git state blocks a live release

Publishing requires branch `main`, a clean working tree and a local commit that exactly matches `origin/main`. Review local changes, commit the intended release and update the remote branch before retrying.

## A crate name or version already exists

Crates.io package versions are immutable. The release manager stops when a package name or exact version conflicts with the release plan. Resume only when saved release state and the registry checksum agree with the reviewed archive. For any other existing crate, confirm package ownership and update the release plan before attempting publication.

## Cargo reports an error after upload

Cargo can report an indexing timeout after the upload has completed. The release manager rechecks crates.io and compares the published checksum with the local archive. If indexing is delayed, it exits without repeating an upload. Run `make cargo-crates-resume` later to check the state again.

## GitHub Release creation fails

Published crate versions and pushed tags cannot be rolled back by the release manager. After fixing GitHub CLI authentication or connectivity, run the resume command. It checks the existing tag and release before continuing. Conflicting tags and releases are never overwritten.

## Archive checks fail

Review the package `include` rules, README, license and source files. The release manager uses verified Cargo packaging and rejects archives containing credentials, website files, package-manager stores or build output. Fix the package manifest and rerun `make cargo-crates-package`.

During a live release, Cargo packages each crate from the clean release checkout immediately before upload. The manager records that archive's checksum before upload and compares it with crates.io before advancing to the next package.

## Website checks fail

Run `make docs-check` and resolve the lint, generated route type, TypeScript or production build error. The pnpm store is outside the repository under local application data.
