# frozen_string_literal: true

require "fileutils"
require "jekyll"
require "minitest/autorun"
require "tmpdir"
require_relative "../_plugins/localization"
require_relative "../_plugins/navigation"

class LocalizationTest < Minitest::Test
  ROOT = File.expand_path("..", __dir__)
  ORIGIN = "https://defold.com"
  # Full site catalogs only. A language can also have just a subset of pages.
  SITE_LANGUAGES = %w[en zh de es fr it ja ko pl pt ru tr uk].freeze
  PAGES = %w[index community donate download learn manuals open product search showcase support tutorials].freeze

  # Render real page templates and catalogs with a small, deliberately uneven
  # set of translations. The manual's URL prefix need not be its language tag.
  def self.output
    @output ||= Dir.mktmpdir("defold-localization") do |dir|
      source = File.join(dir, "source")
      dest = File.join(dir, "site")
      data = File.join(source, "_data")
      FileUtils.mkdir_p(data)
      (%w[_layouts _includes sitemap.xml] + PAGES.map { |name| "#{name}.html" }).each do |path|
        FileUtils.cp_r(File.join(ROOT, path), source)
      end
      FileUtils.mkdir_p(File.join(data, "i18n"))
      SITE_LANGUAGES.each do |locale|
        FileUtils.cp_r(File.join(ROOT, "_data/i18n", locale), File.join(data, "i18n"))
      end
      FileUtils.cp(File.join(ROOT, "_data/localeindex.json"), data)
      FileUtils.cp(File.join(ROOT, "_data/manual_fragments.yml"), data)
      File.write(File.join(data, "showcase_featured_full.yml"), "[family_bay, banana_kong]")
      File.write(File.join(data, "games.yml"), <<~YAML)
        - {id: family_bay, name: Family Bay, showcase: full, releasedate: March 2024}
        - {id: banana_kong, name: Banana Kong, showcase: full, releasedate: "November 1, 2021"}
      YAML
      File.write(File.join(data, "learnindex.yml"), <<~YAML)
        navigation:
          manuals:
            - name: Getting Started
              items:
                - {name: Intro, path: "/manuals/intro/#setup", tags: []}
                - {name: Tools, path: "/manuals/tools", tags: []}
          tutorials:
            - {name: Demo, path: "/tutorials/demo", tags: []}
      YAML
      (SITE_LANGUAGES + ["gr"]).each do |locale|
        prefix = locale == "en" ? "" : "#{locale}/"
        title = { "ru" => "Начало работы", "gr" => "Εισαγωγή" }.fetch(locale, "Intro")
        write(source, "#{prefix}manuals/intro.md", "manual", locale, title)
      end
      write(source, "manuals/tools.md", "manual", "en", "Tools")
      write(source, "ru/manuals/tools.md", "manual", "ru", "Инструменты", "noindex: true")
      write(source, "zh/manuals/legacy.md", "manual", "zh", "旧版手册")
      write(source, "extension-demo/index.md", "manual", "en", "Extension")
      write(source, "extension-demo/zh/index.md", "manual", "zh", "扩展")
      write(source, "tutorials/demo.md", "tutorial", "en", "Demo")
      write(source, "ru/tutorials/demo.md", "tutorial", "ru", "Пример")
      write(source, "untranslated.html", "page", "en", "Untranslated", "language: Lua")

      Jekyll::Site.new(Jekyll.configuration(
        "source" => source, "destination" => dest, "cache_dir" => File.join(dir, "cache"),
        "url" => ORIGIN, "name" => "Defold", "permalink" => "pretty", "quiet" => true
      )).process
      Dir.glob(File.join(dest, "**", "*")).select { |path| File.file?(path) }
         .to_h { |path| [path.delete_prefix(dest), File.read(path)] }
    end
  end

  def self.write(source, path, layout, locale, title, extra = "")
    file = File.join(source, path)
    FileUtils.mkdir_p(File.dirname(file))
    File.write(file, <<~PAGE)
      ---
      layout: #{layout}
      locale: #{locale}
      title: #{title}
      #{extra}
      ---
      # #{title}

      [Install](/download?os=linux#install) [Tools](/manuals/tools) [Forum](//forum.defold.com)

      [Product](https://defold.com/product/) [Learn](//www.defold.com/learn)
      <a class="example" href='https://www.defold.com/download?os=linux#install'>Download</a>
    PAGE
  end

  def html(path)
    self.class.output.fetch("#{path}index.html")
  end

  def alternates(path)
    html(path).scan(/<link rel="alternate" hreflang="([^"]+)" href="([^"]+)">/).to_h
  end

  # Check the raw catalogs before Jekyll fills in missing strings from English.
  # The first full translation includes fields that English keeps in page front
  # matter, the game database and the FAQ instead of the English catalog.
  def test_full_catalogs_include_all_strings_and_placeholders
    directory = File.join(ROOT, "_data/i18n")
    Dir.glob(File.join(directory, "ru/*.yml")).each do |source|
      expected = catalog_fields(YAML.load_file(source))
      (SITE_LANGUAGES - %w[en ru]).each do |locale|
        file = File.join(directory, locale, File.basename(source))
        fields = catalog_fields(YAML.load_file(file))
        missing = expected.keys - fields.keys
        assert_empty missing, "#{file} is missing #{missing.join(', ')}"
        changed = expected.keys.reject { |key| fields[key] == expected[key] }
        assert_empty changed, "#{file} has different placeholders in #{changed.join(', ')}"
      end
    end
  end

  def catalog_fields(value, path = "", fields = {})
    case value
    when Hash
      value.each { |key, entry| catalog_fields(entry, "#{path}.#{key}", fields) }
    when Array
      value.each_with_index { |entry, index| catalog_fields(entry, "#{path}[#{index}]", fields) }
    else
      fields[path] = value.scan(/%[a-z_]+%|\[[A-Z_]+\]/).sort if value.is_a?(String) && !value.strip.empty?
    end
    fields
  end

  def test_generated_pages_are_canonical_and_reciprocal
    PAGES.each do |name|
      path = name == "index" ? "/" : "/#{name}/"
      versions = SITE_LANGUAGES.to_h { |lang| [lang, lang == "en" ? path : "/#{lang}#{path}"] }
      expected = versions.transform_values { |version| ORIGIN + version }.merge("x-default" => ORIGIN + path)
      versions.each do |lang, version|
        assert_includes html(version), %(<html lang="#{lang}">)
        assert_equal expected, alternates(version)
        assert_includes html(version), %(<link rel="canonical" href="#{ORIGIN}#{version}">)
        assert_includes self.class.output.fetch("/sitemap.xml"), "<loc>#{ORIGIN}#{version}</loc>"
      end
    end
    assert_includes html("/"), "Lightweight and performant."
    assert_includes html("/ru/")[0, 1024], '<meta charset="utf-8">'
    assert_includes html("/ru/"), "Лёгкий и быстрый."
    assert_includes html("/ru/"), 'href="/ru/download/"'
    assert_includes html("/ru/"), 'href="/blog"'
    assert_includes html("/ru/download/"), "<title>Скачать Defold</title>"
    assert_includes html("/ru/download/"), '<meta name="description" content="Скачайте'
    assert_includes html("/ru/download/"), 'property="og:locale" content="ru_RU"'
    assert_includes html("/ru/download/"), 'property="og:locale:alternate" content="en_US"'
    assert_includes html("/ru/manuals/"), '"@type": "CollectionPage"'
    refute self.class.output.key?("/gr/index.html")
  end

  def test_regional_metadata_and_showcase_dates
    assert_includes html("/pt/"), 'property="og:locale" content="pt_BR"'
    assert_includes html("/showcase/"), "March 2024"
    assert_includes html("/ru/showcase/"), "март 2024"
    assert_includes html("/ru/showcase/"), "1 ноября 2021"
    assert_includes html("/fr/showcase/"), "1er novembre 2021"
    assert_includes html("/ja/showcase/"), "2024年3月"
    assert_includes html("/ja/showcase/"), "2021年11月1日"
  end

  def test_document_languages_use_actual_pages_and_preserve_links
    path = "/manuals/intro/"
    expected = alternates("/").transform_values { |url| url.delete_suffix("/") + path }
    expected["el"] = "#{ORIGIN}/gr#{path}"
    expected.except("x-default").each_value do |url|
      assert_equal expected, alternates(url.delete_prefix(ORIGIN))
    end
    assert_equal %w[en ru x-default], alternates("/tutorials/demo/").keys.sort
    greek = html("/gr#{path}")
    assert_includes greek, '<html lang="el">'
    assert_includes greek, '"inLanguage": "el"'
    assert_includes greek, "Switch to light mode"
    assert_includes html(path), '<option lang="el" value="/gr/manuals/intro/"'
    assert_includes greek, "data-pagefind-inline-results"
    assert_includes greek, 'max-results="1"'
    assert_includes greek, "Search the English documentation and API reference"
    home_menu = html("/")[/<details class="topnav-mobile-menu topnav-language".*?<\/details>/m]
    assert_equal SITE_LANGUAGES.sort, home_menu.scan(/hreflang="([^"]+)"/).flatten.sort
    refute self.class.output.key?("/gr/search/index.html")
    russian = html("/ru#{path}")
    assert_includes russian, '<html lang="ru">'
    assert_includes russian, '"inLanguage": "ru"'
    assert_includes russian, 'data-pagefind-filter="Раздел">Руководства'
    assert_includes html("/ru/search/"), 'data-section="Раздел"'
    assert_includes russian, 'Результаты по запросу «[SEARCH_TERM]» — [COUNT]'
    assert_includes html("/ru/search/"), 'Результаты по запросу «[SEARCH_TERM]» — [COUNT]'
    refute_includes html("/search/"), "data-pagefind-translations"
    assert_includes html(path), 'data-pagefind-filter="section">Manuals'
    assert_includes russian, 'href="/ru/download/?os=linux#install"'
    assert_includes russian, 'href="/manuals/tools"'
    refute_includes russian, 'href="/ru/manuals/tools/'
    assert_includes russian, 'href="//forum.defold.com"'
    assert_includes russian, 'href="/ru/product/">Product</a>'
    assert_includes russian, 'href="/ru/learn/">Learn</a>'
    assert_includes russian, 'class="example" href="/ru/download/?os=linux#install">Download</a>'
    refute_includes russian, "data-pagefind-inline-results"
    assert_includes html("/ru/manuals/"), 'href="/ru/manuals/intro/#setup"'
    assert_includes html("/ru/manuals/"), "Начало работы"
    assert_includes html("/ru/tutorials/"), 'href="/ru/tutorials/demo/"'
    assert_includes html("/ru/tutorials/"), "Пример"
  end

  def test_notices_and_alternates_for_imported_manuals
    legacy = html("/zh/manuals/legacy/")
    assert_empty alternates("/zh/manuals/legacy/")
    assert_includes legacy, "本译文由社区成员提供"
    refute_includes legacy, "阅读英文版手册"
    refute_includes legacy, "⟵ 上一篇"

    extension = html("/extension-demo/zh/")
    assert_includes extension, '<html lang="zh">'
    assert_includes extension, 'href="/extension-demo/" hreflang="en">阅读英文版手册'
    assert_equal "#{ORIGIN}/extension-demo/zh/", alternates("/extension-demo/")["zh"]
    assert_equal alternates("/extension-demo/"), alternates("/extension-demo/zh/")
  end

  def test_internal_links_handle_hostnames_and_translated_sections
    data = {
      "localized_urls" => { "ru" => { "" => "/ru/", "/manuals/atlas" => "/ru/manuals/atlas/",
        "/manuals/optimization-size" => "/ru/manuals/optimization-size/" } },
      "manual_fragments" => YAML.load_file(File.join(ROOT, "_data/manual_fragments.yml"))
    }
    resolve = ->(url) { Defold::LocalizedLinks.resolve(data, url, "ru") }
    template = Liquid::Template.parse("{{ body | localize_links: page }}")
    body = "<a href='/manuals/atlas'>Atlas</a>"
    rendered = template.render!({ "page" => { "locale" => "ru" }, "body" => body },
                                registers: { site: Struct.new(:data).new(data) })
    assert_equal "<a href='/ru/manuals/atlas/'>Atlas</a>", rendered
    assert_equal "/ru/", resolve.call("https://defold.com")
    assert_equal "/ru/manuals/atlas/#свойства-изображения", resolve.call("/manuals/atlas#image-properties")
    assert_equal "/ru/manuals/atlas/?from=search#свойства-изображения",
                 resolve.call("https://www.defold.com/manuals/atlas/?from=search#image-properties")
    assert_equal "/ru/manuals/optimization-size/?x=1",
                 resolve.call("/manuals/optimization/?x=1#optimize-application-size")
    %w[https://defold.com/untranslated/ //forum.defold.com/ https://defold.com.example/
       https://defold.com@elsewhere.com/ /ru/manuals/atlas/ #image-properties].each do |url|
      assert_equal url, resolve.call(url)
    end
  end

  def test_search_filters_use_the_same_language_as_the_index
    SITE_LANGUAGES.each do |lang|
      prefix = lang == "en" ? "" : "/#{lang}"
      search_action = lang == "en" ? "/search" : "#{prefix}/search/"
      section = html("#{prefix}/search/")[/data-section="([^"]+)"/, 1]
      refute_nil section, "Missing search section for #{lang}"
      assert_includes html("#{prefix}/manuals/intro/"), %(data-pagefind-filter="#{section}")
      assert_includes html("#{prefix}/manuals/intro/"), %(action="#{search_action}")
    end
  end

  def test_homepage_fallback_is_never_an_alternate
    %w[/manuals/tools/ /ru/manuals/tools/ /untranslated/].each do |path|
      assert_empty alternates(path)
      assert_includes html(path), 'class="topnav-language-caption"'
    end
    assert_includes html("/untranslated/"), '"inLanguage": "en"'
    refute self.class.output.key?("/ru/untranslated/index.html")
    refute_includes self.class.output.fetch("/sitemap.xml"), "/ru/manuals/tools/"
  end

  def test_language_suggestions_require_a_translation_of_the_current_english_page
    home = html("/")
    assert_includes home, 'class="language-suggestion" hidden data-pagefind-ignore data-keep-fragment'
    assert_includes home, 'hreflang="ru" data-suggestion="Перейти на русский"'
    refute_includes home, 'hreflang="en" data-suggestion='
    refute_includes home, 'hreflang="el"'
    assert_includes html("/manuals/intro/"), 'hreflang="el" data-suggestion='
    refute_includes html("/manuals/intro/"), 'data-keep-fragment'
    assert_equal 1, html("/tutorials/demo/").scan("data-suggestion=").size

    %w[/ru/ /ru/manuals/intro/ /manuals/tools/ /untranslated/].each do |path|
      refute_includes html(path), 'class="language-suggestion"'
      refute_includes html(path), 'data-suggestion='
    end
  end

  def test_another_language_can_ship_one_page_with_partial_ui
    Dir.mktmpdir("defold-locale") do |dir|
      source = File.join(dir, "source")
      dest = File.join(dir, "site")
      data = File.join(source, "_data")
      %w[en fr de].each { |locale| FileUtils.mkdir_p(File.join(data, "i18n", locale)) }
      File.write(File.join(data, "localeindex.yml"), <<~YAML)
        - {locale: en, urlprefix: "", name: English, active: true}
        - {locale: fr, urlprefix: francais, name: Français, active: true}
        - {locale: de, urlprefix: de, name: Deutsch, active: false}
      YAML
      File.write(File.join(source, "index.html"), "---\ni18n: home\n---\nHome")
      File.write(File.join(source, "about.html"), <<~PAGE)
        ---
        i18n: about
        ---
        {{ page.t.about.heading }} | {{ page.t.nav.action }} | {{ '/' | localize_url: page }}
      PAGE
      File.write(File.join(data, "i18n/en/nav.yml"), "action: Download")
      copy = File.join(data, "i18n/fr/about.yml")
      File.write(copy, "title: Équipe\ndescription: Notre équipe\nheading: Bonjour")
      File.write(File.join(data, "i18n/de/about.yml"), "title: Team\ndescription: Unser Team\nheading: Hallo")
      config = Jekyll.configuration("source" => source, "destination" => dest, "permalink" => "pretty",
                                    "cache_dir" => File.join(dir, "cache"), "quiet" => true)
      Jekyll::Site.new(config).process
      assert_equal "Bonjour | Download | /", File.read(File.join(dest, "francais/about/index.html")).strip
      refute File.exist?(File.join(dest, "de/about/index.html"))
      refute File.exist?(File.join(dest, "francais/index.html"))

      File.write(copy, "title: Équipe\ndescription: Notre équipe\nheading: Bonjour\nfront_matter: { published: false }")
      Jekyll::Site.new(config).process
      refute File.exist?(File.join(dest, "francais/about/index.html"))

      File.write(copy, "title: Équipe\ndescription: Notre équipe")
      error = assert_raises(Jekyll::Errors::FatalException) { Jekyll::Site.new(config).process }
      assert_includes error.message, "fr/about.yml"
    end
  end

  def test_incremental_preview_refreshes_copy_and_reciprocal_alternates
    Dir.mktmpdir("defold-preview") do |dir|
      source = File.join(dir, "source")
      dest = File.join(dir, "site")
      data = File.join(source, "_data")
      %w[en ru].each { |locale| FileUtils.mkdir_p(File.join(data, "i18n", locale)) }
      FileUtils.cp(File.join(ROOT, "_data/localeindex.json"), data)
      File.write(File.join(source, "index.html"), "---\ni18n: home\n---\n{{ page.t.home.heading }} {{ page.alternates | size }}")
      config = Jekyll.configuration("source" => source, "destination" => dest, "permalink" => "pretty",
                                    "cache_dir" => File.join(dir, "cache"), "incremental" => true, "quiet" => true)
      english = File.join(data, "i18n/en/home.yml")
      russian = File.join(data, "i18n/ru/home.yml")
      File.write(english, "heading: Hello")
      Jekyll::Site.new(config).process
      assert_equal "Hello 0", File.read(File.join(dest, "index.html")).strip

      # Start with a warm incremental cache and edit only the catalog.
      Jekyll::Site.new(config).process
      File.write(english, "heading: Welcome")
      Jekyll::Site.new(config).process
      assert_equal "Welcome 0", File.read(File.join(dest, "index.html")).strip

      File.write(russian, "title: Дом\ndescription: Начало\nheading: Привет")
      Jekyll::Site.new(config).process
      assert_equal "Welcome 2", File.read(File.join(dest, "index.html")).strip
      assert_equal "Привет 2", File.read(File.join(dest, "ru/index.html")).strip

      FileUtils.mv(russian, File.join(dir, "draft.yml"))
      Jekyll::Site.new(config).process
      assert_equal "Welcome 0", File.read(File.join(dest, "index.html")).strip
      refute File.exist?(File.join(dest, "ru/index.html"))
    end
  end
end
