# Contributing to Kelv

Thanks for helping make Kelv better. Bug reports, compatibility reports, translations, documentation and code are all useful.

## Before you start

- Search [existing issues](https://github.com/krxshp/kelv/issues) and pull requests.
- For a new feature or a large change, open an issue first so the approach can be discussed.
- Report bugs and compatibility problems here in [krxshp/kelv](https://github.com/krxshp/kelv/issues), not in the original eul repository.
- Do not post credentials, signing certificates or personal information.

## Development

1. Create an issue, or pick an existing one, for a single reviewable change.
2. Create a branch from the latest `master`, for example `fix/12-memory-sampling`.
3. Make small, focused commits and push them regularly.
4. Build with the command in the [README](README.md#install-and-build) and run any relevant tests.
5. Open a pull request against `krxshp/kelv:master` with `Closes #N` in the description.

If you did not have an issue before discovering a small fix, you can file one and link it from the pull request.

## Pull requests

Keep each pull request focused. Describe what changed, how you tested it, and the macOS version, Xcode version and Mac hardware used. Include screenshots for interface changes when possible. Mention any limitations.

When reusing work from another fork or pull request, preserve the original commit authorship where possible and credit the author with a link to the source. Check the license before copying code or assets.

Include benchmark details and raw measurements for performance claims. A successful unsigned build does not by itself verify widgets or hardware sensors.

## Licensing

By contributing, you agree that your contributions are licensed under the repository's [MIT License](LICENSE). Preserve existing copyright notices.
