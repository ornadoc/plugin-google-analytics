<p><a href="https://ornadoc.com"><img src="https://ornadoc.com/logo.svg" alt="Ornadoc" height="40"></a></p>

# google-analytics

An [Ornadoc](https://ornadoc.com) plugin that adds Google Analytics (gtag.js) to every page of a website, in builds and previews, with an optional cookie consent banner.

```sh
orna plugin add https://github.com/ornadoc/plugin-google-analytics
GA_ID=G-XXXXXXXXXX orna build site/ -o dist/    # every page in dist/ now has the tag
```

## Installation

You need the `orna` CLI, see [installing Ornadoc](https://github.com/ornadoc/ornadoc#install), plus `bash`, `find`, `awk`, `sed` and `grep`. On Windows, run `orna` from Git Bash or WSL. Then:

```sh
orna plugin add https://github.com/ornadoc/plugin-google-analytics   # or a local folder: orna plugin add ./plugin-google-analytics
orna plugin list                                             # google-analytics should be listed
```

`orna plugin add` copies the plugin into your plugins folder:

| System | Folder |
|--------|--------|
| Linux | `~/.config/orna/plugins/google-analytics` |
| macOS | `~/Library/Application Support/orna/plugins/google-analytics` |
| Windows | `%AppData%\orna\plugins\google-analytics` |

Set `ORNA_PLUGINS=/path/to/folder` to use another folder, for example one in your project so CI uses the same plugins. Update with `orna plugin update google-analytics`, remove with `orna plugin remove google-analytics`.

## Usage

Set your measurement ID (Google Analytics > Admin > Data streams) once in the site's `.ornarc`, under `plugins:`, or with `GA_ID=G-XXXXXXXXXX`:

```yaml
plugins:
  google-analytics:
    id: G-XXXXXXXXXX
```

The plugin puts the Google tag in the `<head>` of every page of the website, in `orna build <folder>` and in `orna preview <folder>`.

- Without an ID, the pages are left as they are, so local builds can skip tracking: set the ID only with `GA_ID` in your deploy build.
- An ID that is not like `G-XXXXXXXXXX`, a consent value that is not `on` or `off`, or a missing text file stops the step with an error.
- Single documents (`orna build page.orna`) and their PDFs are not changed.

## Cookie consent

Turn on a cookie banner, and the tag loads only after the visitor clicks **Accept**. The choice is kept in the browser, so the banner shows once:

```yaml
plugins:
  google-analytics:
    id: G-XXXXXXXXXX
    consent: on                 # default: off
    consent-text: _cookies.orna # or plain text in quotes
```

| Setting | Environment (wins over `.ornarc`) | Meaning |
|---------|-------------|---------|
| `id` | `GA_ID` | The measurement ID, like `G-XXXXXXXXXX` |
| `consent` | `GA_CONSENT` | `on` shows the banner and waits for **Accept**, `off` (the default) loads the tag on every visit |
| `consent-text` | `GA_CONSENT_TEXT` | The banner's text, or a `.orna` or `.md` file of the site. Default: *This site uses cookies from Google Analytics to count visits.* |

A text file is rendered like a page, so it can have bold text and links. Its path is from the folder of the `.ornarc` (`/` starts at the site folder), and it must be in the site. Start its name with `_` so it is not built as a page. Its links work like a page's: relative to the file, like `privacy.orna`, or from the site root, like `/privacy.orna`. On every page they are written relative to that page, so they work in subfolders and when the site is served from a subfolder:

```markdown
We use cookies from Google Analytics to see which pages are read. [Privacy policy](/privacy.orna)
```

The banner uses the site's theme colors and is not printed.

> [!NOTE]
> Whether you need a consent banner depends on where your visitors are and on local law. The plugin gives you the banner, it does not decide that for you.

## Documentation

- [google-analytics plugin page](https://ornadoc.com/plugins/google-analytics/)
- [All Ornadoc plugins](https://ornadoc.com/plugins/) and [how to write your own](https://ornadoc.com/plugins/#write-your-own)

## Development

The self-test installs the plugin in a temporary folder, builds a small site and checks the pages. It uses `orna` from your `PATH`, or the one in `ORNA`:

```sh
ORNA=/path/to/orna ./test.sh
```

## Security

Please report vulnerabilities privately through [GitHub's private vulnerability reporting](https://github.com/ornadoc/ornadoc/security/advisories/new), not in a public issue.

## License

MIT - see [LICENSE](LICENSE).
