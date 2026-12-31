# defold.github.io

New www.defold.com leveraging GitHub Pages and Jekyll+Liquid to generate a static site. The structure of the static site as well as many of the pages are stored in this repository. Some other parts of the site such as content of the learn section and the asset portal is hosted in other GitHub repositories:

* Assets - [defold.com/assets](https://defold.com/assets) -> [github.com/defold/asset-portal](https://github.com/defold/asset-portal)
* Showcase - [defold.com/showcase](https://defold.com/showcase) -> [github.com/defold/games-showcase](https://github.com/defold/games-showcase)
* Learn
  * Manuals - [defold.com/manuals](https://defold.com/manuals) -> [github.com/defold/doc](https://github.com/defold/doc)
  * Tutorials - [defold.com/tutorials](https://defold.com/tutorials) -> [github.com/defold/doc](https://github.com/defold/doc)
  * FAQ - [defold.com/faq/faq](https://defold.com/faq/faq) -> [github.com/defold/doc](https://github.com/defold/doc)
  * Examples - [defold.com/examples](https://defold.com/examples) -> [github.com/defold/examples](https://github.com/defold/examples)
* Codepad - [defold.com/codepad](https://defold.com/codepad) -> [github.com/defold/codepad](https://github.com/defold/codepad)

# HOW TO UPDATE THE SITE WITH NEW CONTENT
The site uses the `update.py` script from this repository to update the site with updated content from external sources/repositories.

## Requirements
You need to make sure to have the following dependencies installed before using `update.py`:

* Python 3.x
* Requests (http requests)
* PyYAML, Markdown, Pygments

Install dependencies using:

```sh
pip3 install --user requests
pip3 install --user pyyaml
pip3 install --user markdown==3.4.1
pip3 install --user pygments==2.13.0
```

## Usage
The `update.py` script should be run from a terminal. The syntax is as follows:

```sh
python3 update.py [--download] docs codepad refdoc examples asset-portal games-showcase
```

You can use this script when testing locally (see below). The script is also used by GitHub Actions when automatically updating the site when one of the external sources/repositories have changed (see below).

### Options
The script accepts the following options:

* `--download` - Download the required files for each command. If the option is omitted the files are expected to already exist on disk ready for processing.
* `--githubtoken` - GitHub authentication token when committing changes.

### Commands
The script accepts the following commands:

* `docs` - Import manuals, tutorials and FAQ from github.com/defold/doc
* `codepad` - Import CodePad from github.com/defold/codepad
* `refdoc` - Import API reference from latest release at d.defold.com
* `examples` - Import examples from github.com/defold/examples
* `asset-portal` - Import Asset Portal content from github.com/defold/asset-portal
* `games-showcase` - Import Showcase content from github.com/defold/games-showcase
* `commit` - Commit changes to GitHub (for CI use)

The Showcase source of truth is `defold/games-showcase`. `_data/games.json`, `_data/showcase_featured_full.json`, and `images/games` are committed snapshots, like the Asset Portal data and images. Ordinary site builds use these snapshots without downloading showcase content. Showcase content changes trigger the `games-showcase` update; an explicit `all` update also refreshes it. Run `python3 update.py --download games-showcase` to refresh locally. This downloads the upstream archive, copies only new or changed referenced images, removes obsolete image files, and updates the catalog and featured list together. Unchanged images are reused without recompression.

# HOW TO TEST THE SITE LOCALLY
It is recommended that you generate and test the site locally before pushing the changes to the repository. You generate and test the site locally by running `serve.sh`.

## Requirements
You need to make sure you have the following dependencies installed before attempting to generate the site locally using `serve.sh`:

* Ruby
* bundler gem
* Jekyll 4 (installed by Bundler)
* Pagefind (for search indexing)

### 1 Install Ruby
Most macOS versions ship with Ruby preinstalled. It is however recommended that you install a separate Ruby version as you will very likely run into permission issues if trying to install any Ruby gems with the system version of Ruby.

The recommended approach is to use Homebrew to install Ruby:

#### 1.1 Install brew (macOS)
If you don't have Homebrew installed, open a terminal window and install it:

```sh
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
```

#### 1.2 Install Ruby

```sh
brew install ruby
```

Add Ruby to your PATH by adding this line to your shell profile (e.g. `~/.zshrc`):

```sh
export PATH="/opt/homebrew/opt/ruby/bin:$PATH"
```

Then restart your terminal or run:
```sh
source ~/.zshrc
```

#### 1.3 Alternative: Using rbenv
If you prefer to use rbenv for Ruby version management:

```sh
# Install rbenv
brew install rbenv

# Add rbenv to shell profile
echo 'eval "$(rbenv init -)"' >> ~/.zshrc

# Restart terminal or reload profile
source ~/.zshrc

# Install Ruby version specified in .ruby-version file
rbenv install $(cat .ruby-version)
rbenv local $(cat .ruby-version)
```

### 2 Install gems
The site uses bundler to manage gem dependencies. Install bundler first, set config directory, then install all dependencies:

```sh
gem install bundler
bundle config set --local path 'vendor/bundle'
bundle install
```

**Note:** Jekyll supplies its required `csv` dependency. The `logger` gem is listed explicitly for compatibility with Ruby versions where it is no longer part of the default installation.

### 3 Install Pagefind
The site uses Pagefind for search functionality. Install it using:

```sh
python3 -m pip install "pagefind[extended]==1.5.2" "pagefind-bin-extended==1.5.2"
```

Pin both packages: `pagefind[extended]` installs the CLI binary as a separate dependency and does not pin it to the Python package's version. The `serve.sh` script checks the CLI version and provides installation instructions if it is missing or does not match. If `.venv` or `venv` exists, the script uses its Python interpreter; run the installation command with that interpreter too.


## Usage
Launch/serve the site locally:

```sh
./serve.sh
```

Once the site has been built you can test it by pointing your browser to [localhost:4000](http://localhost:4000).

**Note:** If you're using Homebrew Ruby, you may need to set the PATH in your terminal session:
```sh
export PATH="/opt/homebrew/opt/ruby/bin:$PATH"
./serve.sh
```

You can use the `update.py` script to pull in and process content from external sources (docs, asset portal etc)

## How to test local reference documentation

The API reference has three engine release channels: Stable (the released engine), Beta (the upcoming release under testing), and Alpha (ongoing development). Each channel reads its own snapshot from `_data/ref/<channel>/`.

Stable pages use `/ref/<api>/`. The old `/ref/stable/<api>/` URLs redirect there, preserving query strings and function anchors. Beta and Alpha use `/ref/beta/<api>/` and `/ref/alpha/<api>/`. `update.py refdoc` regenerates these pages, redirects, and navigation links together.

The channel selector below API search opens the same API in the selected channel, or its category overview if that API is unavailable. `update.py --download refdoc` also saves the current engine versions from `https://d.defold.com/<channel>/info.json` to `_data/engine_versions.json` for the tooltips, engine API page titles, and visible Lua API version labels (for example, `Version: stable (1.13.1)`). Local imports without `--download` retain those versions. Extension APIs have independent releases and do not show the engine channel selector or engine version numbers.

Copy the `refdoc.zip` to the main folder:

```sh
cp $DYNAMO_HOME/share/ref-doc.zip refdoc_alpha.zip
cp $DYNAMO_HOME/share/ref-doc.zip refdoc_beta.zip
cp $DYNAMO_HOME/share/ref-doc.zip refdoc_stable.zip
./update.py refdoc
./serve.sh
```

### Search-engine indexing and the sitemap

The single `/sitemap.xml` includes canonical HTML pages. API references and category overviews in all three channels are indexable and included, along with extension APIs. Each channel uses its own canonical URLs, so APIs that are not available in Stable can still be discovered. The main navigation and general documentation links use Stable by default. Engine API page titles identify the channel and engine version; Google determines which version appears in search results.

`_includes/search_engine_metadata.html` shares this policy between page heads and the sitemap. Legacy API aliases point to the corresponding reference in their channel and remain excluded; redirect pages are also excluded. Google indexing is independent of Pagefind: `pagefind_exclude` only controls internal search. Set `noindex: true` in front matter to exclude another page from search engines and the sitemap, or `sitemap: false` to omit it from the sitemap only. A page with a different `canonical` URL is omitted from the sitemap.

Search results pages in every language use `noindex, follow` and stay out of the sitemap and `hreflang` metadata. The language menu still links to each translated search page. Internal API search indexes canonical references in all three channels and extension APIs. Crawling remains allowed in `robots.txt` so search engines can read indexing instructions.

Sitemap `lastmod` values come only from an explicit `last_modified_at` front-matter date representing the last significant content update. Unknown update dates are omitted; publication dates and build timestamps are not substituted. The sitemap does not emit `priority` or `changefreq`.

### Checking the Inter-app Communication API deployment

The main build includes the IAC [manual](https://defold.com/extension-iac/) and [reference](https://defold.com/extension-iac/iac_api/). A separate GitHub Pages deployment from `defold/extension-iac` can take precedence over this entire path even when local tests pass.

1. Before changing hosting, compare the project's published `docs/` tree with the main build. Confirm the manual, dependency archive, releases, images and any other downloads still work. Record the current Pages configuration for rollback.
2. Run `node --test tests/test_api_links.js` against the built site. Deploy the main site first. Have the extension maintainer retire the separate project Pages deployment once coverage is confirmed. Leave the extension repository, releases and source documents in place.
3. After the change propagates, run `CHECK_LIVE_IAC=1 node --test --test-name-pattern=IAC tests/test_api_links.js`. Check the manual, links, reference and symbol on production. Restore the previous project Pages configuration if an existing public resource stops working.
4. Inspect the reference URL in Search Console and verify its selected canonical after recrawl. Once the live check passes, review any temporary IAC exclusion in the machine documentation generator.

## Site localization

English keeps its existing URLs. Jekyll builds translated pages at the same paths under the language prefix, for example `/ru/`, `/ru/download/`, and `/ru/manuals/`. The language menu links to published versions of the current page. When a page has no translations, the menu explicitly offers the available homepages instead.

On English pages with translations, the site checks the browser's preferred languages in order and offers a link to the first match. Regional tags such as `fr-CA` can match `fr`. English wins if it appears before another supported language. The site never redirects visitors automatically. Explicit language choices take priority and are stored locally under `defold-language`. Dismissing a suggestion hides it for the tab session. The links also work with JavaScript or browser storage disabled.

English-only pages such as Assets, Blog and the API reference keep the shared navigation in the language last viewed in the tab. A new tab with no navigation history uses the saved language choice. Jekyll builds `/js/navigation-languages.js` from the navigation catalogs and published links. Page content, canonical URLs and the API search index stay in English.

With JavaScript enabled, switching languages keeps Learn filters, search terms and the selected API channel. For documentation links, use the same heading IDs in each translation. When IDs differ, the language switcher matches headings by position only if their heading levels line up throughout the document. Otherwise it opens the translated page without a fragment.

The [site catalogs](_data/i18n/) cover English, Simplified Chinese, French, German, Italian, Japanese, Korean, Polish, Brazilian Portuguese, Russian, Spanish, Turkish and Ukrainian. Each covers the homepage, product, showcase, download, learn, manuals, tutorials, search, community, support, source and donation pages. Greek is available on individual translated documentation pages.

### Add a language

1. Pick an active `locale` from [the manuals registry](_data/localeindex.json). The documentation importer regenerates this file. Keep site translations in `_data/i18n/<locale>/` so they survive imports. For example, French uses `_data/i18n/fr/`. Greek manuals keep the existing `gr` directory and use `el` in HTML and search metadata.
2. Use [the Russian catalog](_data/i18n/ru/) as a guide to file names and keys. Start with `nav.yml` for the shared header, footer and cookie settings, `embeds.yml` for external content buttons and notices, and `home.yml` for the homepage. Write `language_suggestion` in the target language. The homepage also uses the learning cards in `learn.yml`. Translate `docs.yml` and `hubs.yml` for the documentation interface. The actual manuals, tutorials and FAQ still come from [defold/doc](https://github.com/defold/doc).
3. Add each page file when its content is ready. Include a localized `title`, `description`, and visible page copy. A `front_matter` mapping can translate existing layout fields, as in [manuals.yml](_data/i18n/ru/manuals.yml). Keep placeholders such as `%name%` and `%total%`, game IDs, tag keys and link destinations intact. Keep internal links root-relative without a language prefix.
4. In `showcase.yml`, use `date_format` for full dates and optionally `period_format` for a month or quarter and year. [Japanese](_data/i18n/ja/showcase.yml) puts the year first. [French](_data/i18n/fr/showcase.yml) uses `first_day` for the first of each month. In `search.yml`, keep Pagefind placeholders such as `[COUNT]` and `[SEARCH_TERM]`.
5. When the full set of pages is ready, add the language to `SITE_LANGUAGES` in [the localization tests](tests/test_localization.rb). Run `bundle exec ruby tests/test_localization.rb` and `./serve.sh`. Check the localized homepage, links to translated and untranslated content, mobile navigation, and the language menu on both sides of a translation.

Translations can ship one page at a time. Missing UI strings fall back to [English](_data/i18n/en/). Omit the page file or set `front_matter: { published: false }` to keep that URL unpublished. Links to content that is only available in English keep their English destinations. Until a language has its own search page, Learn shows all local results in the search menu and offers a separate link to English search.

### Make a page translatable

Keep the English title and description in the original page. Give the page an `i18n` key, for example `i18n: download`. Move visible strings into `_data/i18n/en/download.yml`, add corresponding translated files, and reuse the same Liquid markup in all languages.

```liquid
<p>{{ page.t.download.intro }}</p>
<a href="{{ '/learn/' | localize_url: page }}">{{ page.t.nav.learn | escape }}</a>
```

Use `localize_links: page` on trusted prose containing inline `<a href="/…">` links. The URL filter also recognizes absolute links to `defold.com` and `www.defold.com`. It preserves query strings and fragments. [Manual fragment overrides](_data/manual_fragments.yml) map a heading to a localized ID, a shared replacement ID (`default`), or a new page (`path`). Prefer stable explicit IDs in the upstream manuals.

[_plugins/localization.rb](_plugins/localization.rb) builds pages and groups existing documentation translations by URL. The page head emits self-canonicals, reciprocal absolute `hreflang` links including the page itself, and an English `x-default` when available. The sitemap lists the canonical pages once. Home menu fallbacks, redirects, and non-indexable pages never become alternate versions. See [Google's localized page guidance](https://developers.google.com/search/docs/specialty/international/localized-versions).

## How to test local documentaion

By setting the `DM_DOC_DIR` environment variable, you can load the documentation directory from your local folder:

```sh
DM_DOC_DIR=/Users/username/work/doc python3 update.py docs
```

The `docs`, `extensions` and `refdoc` commands rebuild `llms/manuals/`, `llms/manuals.md`, `llms-manuals.txt` and `llms-full.txt` from the published English guides in `manuals/` and `extension-*/`. Learn navigation controls the order and labels. Published guides outside that navigation are included automatically. Make changes in the source documentation or in `llms.py` and regenerate the exports.

# Automatic site update using GitHub Actions
The site uses [GitHub Actions](https://github.com/defold/defold.github.io/actions) to automatically trigger `update.py` when an external source/repository has been updated. CI then builds the Jekyll site, generates the Pagefind index, and deploys the built `_site` to GitHub Pages via `actions/deploy-pages`. Ensure the repository Pages settings use “GitHub Actions” for build & deployment.

The script is also triggered once every hour to update the asset portal star count for GitHub hosted assets. The following workflows/jobs have been set up using GitHub Actions:

* [Update site](https://github.com/defold/defold.github.io/blob/master/.github/workflows/update_site.yml) - on change in external repository (triggered using the repository_dispatch event)
  * Asset-portal - Triggered from [asset-portal workflow](https://github.com/defold/asset-portal/blob/master/.github/workflows/trigger-site-rebuild.yml) on change.
  * Games-showcase - Triggered from the [games-showcase publish workflow](https://github.com/defold/games-showcase/blob/master/.github/workflows/publish.yml) after validated game data, image, order, or featured-list changes reach `master`, or when manually dispatched.
  * Docs (manuals, tutorials, faq) - Triggered from [doc workflow](https://github.com/defold/doc/blob/master/.github/workflows/trigger-site-rebuild.yml) on change.
  * Docs (examples) - Triggered from [examples workflow](https://github.com/defold/examples/blob/master/.github/workflows/trigger-site-rebuild.yml) on change.
  * Codepad - Triggered from [codepad workflow](https://github.com/defold/codepad/blob/master/.github/workflows/trigger-site-rebuild.yml) on change.


# Search

## Site search
The site search is powered by [Pagefind](https://pagefind.app), a static site search library. Pagefind automatically generates a search index during the site build process and provides a fast, client-side search interface with filtering and metadata support.

Search includes Stable, Beta, and Alpha API references, with channel and engine version labels. Existing Pagefind content and section weights are multiplied by 1.0 for Stable, 0.9 for Beta, and 0.8 for Alpha. This favors Stable while preserving relevance and staying within Pagefind's maximum weight of 10. Legacy aliases, redirects, and API category overviews remain excluded.

Pagefind indexes documentation separately for each HTML language. The localized search page uses the same section label as its manuals, tutorials and FAQ. Language links on search pages preserve the query and channel. Only the English index contains API references, so the channel selector appears in English search.

Search selects one API channel, defaulting to Stable. The API sidebar defaults to its current channel. Both English search interfaces use three channel buttons backed by Pagefind's filters. On the full search page they appear above the Section filters. Each button counts matching pages in the API section across all channels, independently of the current channel and Section selections. The channel follows both form submissions and “View all results” links to `/search?q=…&channel=beta`. Manuals, tutorials, extensions, and other unversioned content belong to all three filter values, so selecting an API channel keeps that content visible.

## Page search
Functionality for searching and marking within a single page using [Mark.js](https://markjs.io/).

# Author profiles

All website-owned author information lives in: `_data/authors.json`.

You can change a contributor's canonical name, GitHub account, aliases, bio, avatar, links, or support links. Asset and example attribution remains in the upstream `defold/asset-portal` and `defold/examples` repositories.

Running either the `asset-portal` or `examples` update resolves those upstream names through `_data/authors.json`, writes the canonical name and id into the generated asset and example data, and rebuilds the lightweight pages under `authors/`. Author pages read their asset and example cards from the existing generated catalogs at Jekyll build time, so no contribution lists are copied into author profile data.

Aliases are accepted only while importing upstream attribution. They preserve old author URLs and let renamed contributors resolve to one canonical profile; they are not emitted as public author names. An optional `id` should only be used when a renamed profile must retain an existing hash URL; normally the id is derived automatically from `name`.


# Credits

This site uses the following assets:

* [Octicons](https://octicons.github.com/)
