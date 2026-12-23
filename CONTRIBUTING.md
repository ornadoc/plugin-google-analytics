# Contributing

Issues and pull requests are welcome. By taking part you agree to the [code of conduct](CODE_OF_CONDUCT.md). Report vulnerabilities privately, as the [security policy](SECURITY.md) says, not in an issue.

## Reporting a bug

[Open an issue](https://github.com/ornadoc/plugin-google-analytics/issues/new) with the version you use, the steps or a minimal document that shows the problem, and what you expected to happen.

## Making a change

For anything larger than a small fix, open an issue first so we can agree on the approach.

You need `bash` and `orna`. Run the self-test, which works in a temporary folder:

```sh
ORNA=/path/to/orna ./test.sh    # or ./test.sh with orna on your PATH
```

## Sending a pull request

- Keep it to one change, and say what it does and why.
- Add or update a check in `test.sh` for every fix and feature.
- Update the README when behavior changes.
- Start the commit message with a type, such as `fix: update broken links` or `feat: add an option`.
