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

  # Render real page templates and catalogs with a small, deliberately uneven
  # set of translations. The manual's URL prefix need not be its language tag.
  def self.output
    @output ||= Dir.mktmpdir("defold-localization") do |dir|
      source = File.join(dir, "source")
      dest = File.join(dir, "site")
      data = File.join(source, "_data")
      FileUtils.mkdir_p(data)
      %w[_layouts _includes sitemap.xml index.html download.html manuals.html tutorials.html search.html].each do |path|
        FileUtils.cp_r(File.join(ROOT, path), source)
      end
      FileUtils.mkdir_p(File.join(data, "i18n"))
      %w[en ru].each do |locale|
        FileUtils.cp_r(File.join(ROOT, "_data/i18n", locale), File.join(data, "i18n"))
      end
      FileUtils.cp(File.join(ROOT, "_data/localeindex.json"), data)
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
      %w[en ru gr].each do |locale|
        prefix = locale == "en" ? "" : "#{locale}/"
        title = { "ru" => "Начало работы", "gr" => "Εισαγωγή" }.fetch(locale, "Intro")
        write(source, "#{prefix}manuals/intro.md", "manual", locale, title)
      end
      write(source, "manuals/tools.md", "manual", "en", "Tools")
      write(source, "ru/manuals/tools.md", "manual", "ru", "Инструменты", "noindex: true")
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
    PAGE
  end

  def html(path)
    self.class.output.fetch("#{path}index.html")
  end

  def alternates(path)
    html(path).scan(/<link rel="alternate" hreflang="([^"]+)" href="([^"]+)">/).to_h
  end

  def test_generated_pages_are_canonical_and_reciprocal
    %w[/ /download/ /manuals/ /tutorials/ /search/].each do |path|
      expected = { "en" => ORIGIN + path, "ru" => "#{ORIGIN}/ru#{path}", "x-default" => ORIGIN + path }
      [path, "/ru#{path}"].each do |version|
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

  def test_document_languages_use_actual_pages_and_preserve_links
    path = "/manuals/intro/"
    expected = { "en" => ORIGIN + path, "ru" => "#{ORIGIN}/ru#{path}",
                 "el" => "#{ORIGIN}/gr#{path}", "x-default" => ORIGIN + path }
    [path, "/ru#{path}", "/gr#{path}"].each { |version| assert_equal expected, alternates(version) }
    greek = html("/gr#{path}")
    assert_includes greek, '<html lang="el">'
    assert_includes greek, '"inLanguage": "el"'
    assert_includes greek, "Switch to light mode"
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
    assert_includes html("/ru/manuals/"), 'href="/ru/manuals/intro/#setup"'
    assert_includes html("/ru/manuals/"), "Начало работы"
    assert_includes html("/ru/tutorials/"), 'href="/ru/tutorials/demo/"'
    assert_includes html("/ru/tutorials/"), "Пример"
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

      File.write(copy, "title: Équipe\ndescription: Notre équipe")
      error = assert_raises(Jekyll::Errors::FatalException) { Jekyll::Site.new(config).process }
      assert_includes error.message, "fr/about.yml"
    end
  end
end
