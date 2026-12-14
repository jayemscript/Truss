# Security Policy

## Supported versions

Truss is preparing its first public crates.io release at v0.2.0. No official crates.io versions are available yet. Security reports affecting the current source should include the affected commit or package version. After publication, fixes will target the latest released version. Support for older pre-1.0 versions is not guaranteed.

## Reporting a vulnerability

Please do not report suspected vulnerabilities in public issues or pull requests. Use GitHub's private vulnerability reporting feature for this repository when it is enabled. If that option is unavailable, contact the repository maintainer privately through GitHub and ask for a secure reporting channel. Do not include exploit details in a public message.

Include the affected version or commit, impact, steps to reproduce, and any suggested mitigation. You may report without a proposed fix. Maintainers will acknowledge the report and coordinate a fix and disclosure timeline with the reporter.

Please avoid accessing or modifying data that is not yours, disrupting services, or testing against other users. Limit testing to a local copy or controlled environment.

## Release credentials

The local release tool reads the crates.io token from the ignored `crates-api-key.txt` file at the repository root. Keep that file local, do not place its contents in command arguments or logs, and rotate the token through crates.io if it is exposed. GitHub authentication is managed separately by GitHub CLI.
