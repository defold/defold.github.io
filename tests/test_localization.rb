# frozen_string_literal: true

require "fileutils"
require "jekyll"
require "minitest/autorun"
require "tmpdir"
require_relative "../_plugins/external_embeds"
require_relative "../_plugins/localization"
require_relative "../_plugins/navigation"
require_relative "../_plugins/documentation_urls"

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
      File.write(File.join(data, "manual_redirects.yml"), <<~YAML)
        /manuals/moved: /manuals/intro/
        /manuals/tools: /manuals/intro/
      YAML
      %w[en ru].each do |locale|
        prefix = locale == "en" ? "" : "#{locale}/"
        File.write(File.join(source, "#{prefix}manuals/moved.md"), <<~PAGE)
          ---
          layout: manual
          locale: #{locale}
          title: Moved
          ---
          [Moved](/#{prefix}manuals/intro)
        PAGE
        File.open(File.join(source, "#{prefix}manuals/intro.md"), "a") do |file|
          file.puts "\n[Read more](/manuals/moved/?item=1#setup)"
        end
      end
      File.open(File.join(source, "ru/manuals/intro.md"), "a") do |file|
        file.puts <<~MARKDOWN

          [Tutorial](/ru/tutorials/demo?from=nav#settings)
          [Greek](https://defold.com/gr/manuals/intro#setup)
          [Extension](/extension-demo/zh#section)
          [Missing](/ru/manuals/missing)
          [Asset](/ru/manuals/image.png)
          [External](https://elsewhere.com/ru/manuals/intro)
        MARKDOWN
      end
      write(source, "manuals/tools.md", "manual", "en", "Tools")
      write(source, "ru/manuals/tools.md", "manual", "ru", "Инструменты", "noindex: true")
      write(source, "zh/manuals/legacy.md", "manual", "zh", "旧版手册")
      write(source, "zh/manuals/untitled.md", "manual", "zh", nil, "toc: [{title: Linux 开发, anchor: linux}]")
      write(source, "extension-demo/index.md", "manual", "en", "Extension")
      write(source, "extension-demo/zh/index.md", "manual", "zh", "扩展")
      write(source, "tutorials/demo.md", "tutorial", "en", "Demo")
      write(source, "ru/tutorials/demo.md", "tutorial", "ru", "Пример")
      File.open(File.join(source, "tutorials/demo.md"), "a") { |f| f.puts "\n## Properties\n\n## Properties" }
      File.open(File.join(source, "ru/tutorials/demo.md"), "a") { |f| f.puts "\n## Settings\n\n## Settings" }
      write(source, "untranslated.html", "page", "en", "Untranslated", "language: Lua")
      write(source, "examples.html", "page_with_learnnav", "en", "Examples")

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

  def navigation_catalog
    script = self.class.output.fetch("/js/navigation-languages.js")
    JSON.parse(script.delete_prefix("window.DefoldNavigation = ").delete_suffix(";\n"))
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
    (PAGES - ["search"]).each do |name|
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
    assert_includes html("/"), "<h1>A lightweight game engine for 2D and 3D games</h1>"
    assert_includes html("/"), '<a href="/manuals/script/">game logic in Lua</a>'
    assert_includes html("/"), '<a href="/examples/movement/3d_fps/">Try a 3D example</a>'
    assert_includes html("/showcase/"), "<h1>Games made with Defold</h1>"
    assert_includes html("/ru/")[0, 1024], '<meta charset="utf-8">'
    assert_includes html("/ru/"), "Лёгкий и быстрый."
    assert_includes html("/ru/"), 'href="/ru/download/"'
    %w[/ /ru/].each do |path|
      assert_includes html(path), 'href="/blog/"'
      assert_includes html(path), 'href="/assets/"'
      assert_includes html(path), 'href="/ref/overview_defoldlua/"'
      refute_match %r{href="/ref/go/?"}, html(path)
    end
    assert_includes html("/ru/download/"), "<title>Скачать Defold</title>"
    assert_includes html("/ru/download/"), '<meta name="description" content="Скачайте'
    assert_includes html("/ru/download/"), 'property="og:locale" content="ru_RU"'
    assert_includes html("/ru/download/"), 'property="og:locale:alternate" content="en_US"'
    assert_includes html("/ru/manuals/"), '"@type": "CollectionPage"'
    refute self.class.output.key?("/gr/index.html")
  end

  def test_only_retired_notices_redirect_before_language_groups_are_built
    ["/", "/ru/"].each do |prefix|
      old = "#{prefix}manuals/moved/"
      current = "#{prefix}manuals/intro/"
      assert_includes html(old), %(content="0; url=#{current}")
      assert_includes html(old), 'data-pagefind-ignore="all"'
      assert_empty alternates(old)
      refute_includes self.class.output.fetch("/sitemap.xml"), "#{ORIGIN}#{old}"
      assert_includes html(current), %(href="#{current}?item=1#setup")
    end
    refute_includes html("/manuals/tools/"), 'http-equiv="refresh"'
  end

  def test_graphics_notices_skip_retired_intermediate_pages_and_protect_restored_guides
    page = Struct.new(:url, :data, :content)
    manual = lambda do |path, text|
      locale = path.split("/")[1]
      page.new(path, { "layout" => "manual", "locale" => locale == "manuals" ? "en" : locale }, text)
    end
    pages = [
      manual.call("/manuals/importing-graphics/", "Current guide"),
      manual.call("/pl/manuals/importing-graphics/", "Polish guide"),
      manual.call("/pl/manuals/2dgraphics/", "# Grafika 2D\n\n[Moved](/pl/manuals/graphics)"),
      manual.call("/gr/manuals/2dgraphics/", "# 2D\n\n[Moved](/manuals/graphics)"),
      manual.call("/pl/manuals/graphics/", "Deprecated\n\n* [Import](/pl/manuals/importing-graphics)\n" \
                                          "* [Filter](/pl/manuals/texture-filtering)\n* [Material](/pl/manuals/material)"),
      manual.call("/manuals/2dgraphics/", "# Restored\n\nA complete tutorial.\n\n[See also](/manuals/graphics)"),
      manual.call("/manuals/graphics/", "New guide\n\n* [Import](/manuals/importing-graphics)")
    ]
    data = { "manual_redirects" => JSON.parse(File.read(File.join(ROOT, "_data/manual_redirects.json"))) }
    Defold::ManualRedirects.new.generate(Struct.new(:pages, :data).new(pages, data))

    assert_equal({
      "/pl/manuals/2dgraphics" => "/pl/manuals/importing-graphics/",
      "/gr/manuals/2dgraphics" => "/manuals/importing-graphics/",
      "/pl/manuals/graphics" => "/pl/manuals/importing-graphics/"
    }, data["manual_redirect_targets"])
  end

  def test_chinese_duplicate_only_redirects_while_the_articles_match
    page = Struct.new(:url, :data, :content)
    data = { "manual_redirects" => JSON.parse(File.read(File.join(ROOT, "_data/manual_redirects.json"))) }
    metadata = { "layout" => "manual", "locale" => "zh" }
    source = page.new("/zh/manuals/web-monetization/", metadata.dup, "# 示例 {#示例}\n\n![Demo](/manuals/images/img.png)")
    target = page.new("/extension-webmonetization/zh/", metadata.dup, "# 示例\n\n![Demo](../images/img.png)")
    site = Struct.new(:pages, :data).new([source, target], data)
    generator = Defold::ManualRedirects.new

    target.content += "\n\nNew section"
    generator.generate(site)
    assert_equal "manual", source.data["layout"]
    target.content = target.content.delete_suffix("\n\nNew section")
    generator.generate(site)
    assert_equal target.url, source.data["redirect_to"]
    assert_equal target.url + "?v=1#示例", Defold::LocalizedLinks.resolve(data, "/manuals/web-monetization?v=1#示例", "zh")
    assert_equal false, source.data["sitemap"]
    assert source.data["pagefind_exclude"]
  end

  def test_search_pages_keep_language_links_but_stay_out_of_web_indexes
    versions = SITE_LANGUAGES.to_h { |lang| [lang, lang == "en" ? "/search/" : "/#{lang}/search/"] }
    versions.each do |lang, path|
      page = html(path)
      assert_includes page, %(<html lang="#{lang}">)
      assert_includes page, %(<link rel="canonical" href="#{ORIGIN}#{path}">)
      assert_includes page, '<meta name="robots" content="noindex, follow">'
      assert_empty alternates(path)
      refute_includes page, 'property="og:locale:alternate"'
      refute_includes self.class.output.fetch("/sitemap.xml"), "<loc>#{ORIGIN}#{path}</loc>"
      menu = page[/<details class="topnav-mobile-menu topnav-language".*?<\/details>/m]
      assert_equal versions, menu.scan(/href="([^"]+)" lang="[^"]+" hreflang="([^"]+)"/).to_h.invert
    end
  end

  def test_localized_manual_metadata_falls_back_to_the_document_heading
    page = html("/zh/manuals/untitled/")
    assert_includes page, "<title>Linux 开发 | Defold</title>"
    assert_includes page, '<meta name="description" content="Defold 手册中有关“Linux 开发”的指南。">'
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

  def test_cookie_controls_and_deferred_embeds_use_the_page_language
    SITE_LANGUAGES.each do |lang|
      prefix = lang == "en" ? "" : "/#{lang}"
      nav = YAML.load_file(File.join(ROOT, "_data/i18n", lang, "nav.yml"))
      embeds = YAML.load_file(File.join(ROOT, "_data/i18n", lang, "embeds.yml"))
      home = html("#{prefix}/")
      assert_includes home, %(<section id="cookie-consent" lang="#{lang}")
      assert_includes home, 'href="/privacy-policy/#website-and-cookies"'
      %w[settings title message reject accept close accepted rejected].each do |key|
        assert_includes home, CGI.escapeHTML(nav.fetch("cookie_#{key}"))
      end
      { "showcase" => "YouTube", "download" => "Steam" }.each do |path, provider|
        content = html("#{prefix}/#{path}/")
        assert_includes content, %(class="external-embed" lang="#{lang}")
        assert_includes content, CGI.escapeHTML(embeds.fetch(provider.downcase))
        assert_includes content, CGI.escapeHTML(embeds.fetch("notice").sub("%provider%", provider))
        assert_includes content, "<template><iframe"
        refute_includes content.gsub(/<template>.*?<\/template>/m, ""), "<iframe"
      end
    end
    greek = html("/gr/manuals/intro/")
    assert_includes greek, '<section id="cookie-consent" lang="en"'
    assert_includes greek, "Analytics cookies"
  end

  def test_document_languages_use_actual_pages_and_preserve_links
    path = "/manuals/intro/"
    expected = alternates("/").transform_values { |url| url.delete_suffix("/") + path }
    expected["el"] = "#{ORIGIN}/gr#{path}"
    expected.except("x-default").each_value do |url|
      manual_path = url.delete_prefix(ORIGIN)
      assert_equal expected, alternates(manual_path)
      refute_includes html(manual_path), 'id="learn-detail-language"'
    end
    assert_equal %w[en ru x-default], alternates("/tutorials/demo/").keys.sort
    assert_includes html("/tutorials/demo/"), '<option lang="ru" value="/ru/tutorials/demo/"'
    greek = html("/gr#{path}")
    assert_includes greek, '<html lang="el">'
    assert_includes greek, '"inLanguage": "el"'
    assert_includes greek, "Switch to light mode"
    assert_includes html(path), 'href="/gr/manuals/intro/" lang="el" hreflang="el"'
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
    assert_includes russian, 'href="/manuals/tools/"'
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

  def test_document_links_use_published_urls_across_languages
    assert_includes html("/manuals/intro/"), 'href="/manuals/tools/">Tools</a>'
    assert_includes html("/ru/manuals/intro/"), 'href="/manuals/tools/">Tools</a>'
    assert_includes html("/ru/manuals/intro/"), 'href="/ru/tutorials/demo/?from=nav#settings"'
    assert_includes html("/ru/manuals/intro/"), 'href="/gr/manuals/intro/#setup"'
    assert_includes html("/ru/manuals/intro/"), 'href="/extension-demo/zh/#section"'
    assert_includes html("/ru/manuals/intro/"), 'href="/ru/manuals/missing"'
    assert_includes html("/ru/manuals/intro/"), 'href="/ru/manuals/image.png"'
    assert_includes html("/ru/manuals/intro/"), 'href="https://elsewhere.com/ru/manuals/intro"'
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

  def test_untranslated_pages_share_only_published_navigation_links
    script = "/js/navigation-languages.js"
    fallback = html("/untranslated/")
    # Apply the header before the browser starts parsing the catalog.
    assert_includes fallback, %(<script src="#{script}"></script>)
    start = fallback.index('classList.add("localizing-navigation")')
    ready = fallback.index('dispatchEvent(new Event("defoldnavigationready"))')
    assert_operator fallback.index(script), :<, start
    assert_operator start, :<, fallback.index('class="topnav-shell"')
    assert_operator fallback.index('data-theme-toggle aria-pressed'), :<, ready
    assert_operator ready, :<, fallback.index('id="pagecontent"')
    refute_includes html("/ru/"), %(src="#{script}")
    refute_includes html("/search/"), %(src="#{script}")
    refute_includes html("/zh/manuals/legacy/"), %(src="#{script}")
    catalog = navigation_catalog
    assert_equal SITE_LANGUAGES.sort, catalog.keys.sort
    assert_equal "Support", catalog.dig("en", "labels", "support")
    assert_empty catalog.dig("en", "urls")
    ukrainian = catalog.fetch("uk")
    assert_equal "Підтримка", ukrainian["labels"]["support"]
    assert_equal "/uk/", ukrainian["urls"][""]
    assert_equal "/uk/support/", ukrainian["urls"]["/support"]
    refute ukrainian["urls"].key?("/blog")
    refute ukrainian["urls"].key?("/manuals/intro")
  end

  def test_untranslated_learn_pages_localize_both_menus_before_the_content
    page = html("/examples/")
    %w[manuals tutorials examples videos courses faq].each do |item|
      assert_equal 2, page.scan(%(data-learn-label="#{item}")).size, item
    end
    assert_includes page, 'data-learn-label="learn"'
    ready = page.index('dispatchEvent(new Event("defoldnavigationready"))')
    assert_operator page.index('class="learnnav-mobile"'), :<, ready
    sync = page.index("window.DefoldTheme.syncButtons()", ready)
    assert_operator ready, :<, sync
    assert_operator sync, :<, page.index('id="pagecontent"')
    assert_equal 2, page.scan('action="/search"').size
    catalog = navigation_catalog
    assert_equal "Руководства", catalog.dig("ru", "learn", "manuals")
    assert_equal "Manuals", catalog.dig("en", "learn", "manuals")
    assert_equal "/ru/manuals/", catalog.dig("ru", "urls", "/manuals")
    refute catalog["ru"]["urls"].key?("/examples")
  end

  def test_language_suggestions_require_a_translation_of_the_current_english_page
    home = html("/")
    assert_includes home, 'class="language-suggestion" hidden data-pagefind-ignore>'
    assert_includes home, 'hreflang="ru" data-suggestion="Перейти на русский"'
    refute_includes home, 'hreflang="en" data-suggestion='
    refute_includes home, 'hreflang="el"'
    assert_includes html("/manuals/intro/"), 'hreflang="el" data-suggestion='
    %w[/ /manuals/intro/ /ru/manuals/intro/ /tutorials/].each do |path|
      assert_includes html(path), 'data-sync-language-links'
    end
    %w[/search/ /ru/search/ /untranslated/].each do |path|
      refute_includes html(path), 'data-sync-language-links'
    end
    assert_equal 1, html("/tutorials/demo/").scan("data-suggestion=").size

    %w[/ru/ /ru/manuals/intro/ /manuals/tools/ /untranslated/].each do |path|
      refute_includes html(path), 'class="language-suggestion"'
      refute_includes html(path), 'data-suggestion='
    end
  end

  def test_document_sections_use_rendered_ids_in_both_directions
    %w[/tutorials/demo/ /ru/tutorials/demo/].each do |path|
      outlines = JSON.parse(html(path)[/id="language-sections">(.+?)<\/script>/, 1])
      assert_equal %w[en ru], outlines.flat_map { |entry| entry["languages"] }.sort
      assert_equal %w[properties properties-1], outlines.find { |entry| entry["languages"].include?("en") }["ids"].last(2)
      assert_equal %w[settings settings-1], outlines.find { |entry| entry["languages"].include?("ru") }["ids"].last(2)
    end
    refute_includes html("/manuals/tools/"), "language-sections"
  end

  def test_document_sections_skip_the_cookie_banner_when_a_manual_starts_with_h2
    content = <<~HTML
      <h2 id="cookie-title">Analytics cookies</h2>
      <div class="content-flow" data-pagefind-body>
        <h2 id="http-requests">HTTP requests</h2>
        <h3 id="http-get">HTTP GET</h3>
      </div>
    HTML
    assert_equal %w[http-requests http-get], Defold::DocumentSections.outline(content)["ids"]
  end

  def test_incremental_preview_refreshes_translated_headings
    Dir.mktmpdir("defold-doc-sections") do |dir|
      source = File.join(dir, "source")
      dest = File.join(dir, "site")
      FileUtils.mkdir_p(File.join(source, "_data/i18n/en"))
      FileUtils.cp(File.join(ROOT, "_data/localeindex.json"), File.join(source, "_data"))
      File.write(File.join(source, "_data/i18n/en/docs.yml"), "english: English")
      FileUtils.mkdir_p(File.join(source, "_layouts"))
      File.write(File.join(source, "_layouts/manual.html"), "<!-- document-language-sections -->{{ content }}")
      self.class.write(source, "manuals/intro.md", "manual", "en", "Intro")
      self.class.write(source, "ru/manuals/intro.md", "manual", "ru", "Intro")
      config = Jekyll.configuration("source" => source, "destination" => dest, "permalink" => "pretty",
                                    "cache_dir" => File.join(dir, "cache"), "incremental" => true, "quiet" => true)
      english = File.join(dest, "manuals/intro/index.html")
      2.times { Jekyll::Site.new(config).process }
      refute_includes File.read(english), "language-sections"
      File.open(File.join(source, "ru/manuals/intro.md"), "a") { |f| f.puts "\n## Settings" }
      Jekyll::Site.new(config).process
      assert_includes File.read(english), '"ids":["intro","settings"]'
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

  def test_incremental_preview_tracks_imported_documents_and_navigation
    Dir.mktmpdir("defold-doc-preview") do |dir|
      source = File.join(dir, "source")
      dest = File.join(dir, "site")
      data = File.join(source, "_data")
      FileUtils.mkdir_p(File.join(data, "i18n/en"))
      FileUtils.mkdir_p(File.join(source, "_layouts"))
      FileUtils.cp(File.join(ROOT, "_data/localeindex.json"), data)
      File.write(File.join(data, "i18n/en/docs.yml"), "english: English")
      index = File.join(data, "learnindex.yml")
      File.write(index, <<~YAML)
        navigation:
          manuals:
            - name: Basics
              items: [{name: Intro, path: /manuals/intro}]
      YAML
      File.write(File.join(source, "_layouts/manual.html"), <<~LIQUID)
        {%- assign section = site.data.manual_sections[page.locale].first -%}
        {{ page.alternates | size }} | {{ '/manuals/intro' | localize_url: page }} | {{ section.items.first.label }} | {{ section.name }}
      LIQUID
      FileUtils.mkdir_p(File.join(source, "_includes"))
      FileUtils.cp(File.join(ROOT, "_includes/search_engine_metadata.html"), File.join(source, "_includes"))
      FileUtils.cp(File.join(ROOT, "sitemap.xml"), source)
      File.write(File.join(source, "other.html"), "---\n---\nOther")
      self.class.write(source, "manuals/intro.md", "manual", "en", "Intro")
      self.class.write(source, "ru/manuals/tools.md", "manual", "ru", "Инструменты")
      config = Jekyll.configuration("source" => source, "destination" => dest, "permalink" => "pretty",
                                    "cache_dir" => File.join(dir, "cache"), "incremental" => true, "quiet" => true)
      english = File.join(dest, "manuals/intro/index.html")
      tools = File.join(dest, "ru/manuals/tools/index.html")
      other = File.join(dest, "other/index.html")
      sitemap = File.join(dest, "sitemap.xml")
      2.times { Jekyll::Site.new(config).process }
      File.utime(0, 0, other)

      translation = "ru/manuals/intro.md"
      self.class.write(source, translation, "manual", "ru", "Введение")
      Jekyll::Site.new(config).process
      assert_equal "2 | /manuals/intro/ | Intro | Basics", File.read(english).strip
      assert_equal "0 | /ru/manuals/intro/ | Введение | Basics", File.read(tools).strip
      assert_includes File.read(sitemap), "/ru/manuals/intro/"

      self.class.write(source, translation, "manual", "ru", "Начало")
      Jekyll::Site.new(config).process
      assert_equal "0 | /ru/manuals/intro/ | Начало | Basics", File.read(tools).strip
      self.class.write(source, translation, "manual", "ru", "Начало", "last_modified_at: 2026-02-01")
      Jekyll::Site.new(config).process
      assert_includes File.read(sitemap), "<lastmod>2026-02-01"

      File.utime(0, 0, tools)
      File.open(File.join(source, translation), "a") { |file| file.puts "Body only" }
      Jekyll::Site.new(config).process
      assert_equal 0, File.mtime(tools).to_i

      File.write(index, File.read(index).sub("Basics", "Guides"))
      Jekyll::Site.new(config).process
      assert_equal "0 | /ru/manuals/intro/ | Начало | Guides", File.read(tools).strip
      FileUtils.mv(File.join(source, translation), File.join(dir, "draft.md"))
      Jekyll::Site.new(config).process
      assert_equal "0 | /manuals/intro/ | Intro | Guides", File.read(english).strip
      assert_equal "0 | /manuals/intro/ | Intro (English) | Guides", File.read(tools).strip
      refute_includes File.read(sitemap), "/ru/manuals/intro/"
      assert_equal 0, File.mtime(other).to_i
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
