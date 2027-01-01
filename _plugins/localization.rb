# frozen_string_literal: true

require "digest/sha2"
require "json"
require "set"
require_relative "document_sections"

module Defold
  # Resolve internal links against the translations and documents Jekyll publishes.
  module LocalizedLinks
    SITE_ORIGIN = %r{\A(?:https?:)?//(?:www\.)?defold\.com(?=[/?#]|\z)}i

    def localize_url(url, page)
      LocalizedLinks.resolve(@context.registers[:site].data, url, page["locale"])
    end

    def self.resolve(data, url, locale)
      return url unless locale && url.is_a?(String)
      return url unless url.start_with?("/") || SITE_ORIGIN.match?(url)

      href, hash, anchor = url.sub(SITE_ORIGIN, "").partition("#")
      path, question, query = href.partition("?")
      key = path.delete_suffix("/")
      targets = data["manual_redirect_targets"]
      if targets
        destination = targets["/#{locale}#{key}"] || targets[key]
        return "#{destination}#{question}#{query}#{hash}#{anchor}" if destination
      end
      override = data.dig("manual_fragments", "#{key}/##{anchor}") unless anchor.empty?

      # Some older links point to sections that have moved to their own page.
      if override && override["path"]
        key = override["path"].delete_suffix("/")
        hash = anchor = ""
      elsif override
        anchor = override[locale] || override["default"] || anchor
      end
      # A link may already include a language prefix or fall back to English.
      # Use the published URL in either case, without guessing from the path.
      target = data.dig("localized_urls", locale, key) unless locale == "en" && !override
      target ||= data.dig("document_urls", key)
      return url unless target

      "#{target}#{question}#{query}#{hash}#{anchor}"
    end

    # Kramdown and the translation files emit these simple quoted anchors.
    # Limit this filter to prose, before adding navigation and language links.
    def localize_links(html, page)
      html.gsub(/(<a\b[^>]*?\shref\s*=\s*)(["'])(.*?)\2/i) do
        prefix, quote, url = Regexp.last_match.captures
        "#{prefix}#{quote}#{localize_url(url, page)}#{quote}"
      end
    end
  end

  class LocalizationGenerator < Jekyll::Generator
    safe true
    priority :normal

    # The manuals use the historical /gr/ path for Greek. Keep paths separate
    # from language tags and Open Graph's language_TERRITORY convention.
    OG_LOCALES = %w[en_US zh_CN de_DE es_ES fr_FR el_GR it_IT ja_JP ko_KR pl_PL pt_BR ru_RU tr_TR uk_UA]
                 .to_h { |tag| [tag.split("_").first, tag] }.freeze
    DOC_LAYOUTS = %w[manual tutorial faq].freeze

    def generate(site)
      translations = site.data["i18n"]
      return unless translations

      languages = site.data.fetch("localeindex").select { |entry| entry["active"] }
      english = translations.fetch("en")
      dictionaries = translations.transform_values { |copy| Jekyll::Utils.deep_merge_hashes(english, copy) }
      generate_translations(site, languages, translations)
      groups = index_pages(site, languages)
      site.data["home_languages"] = groups.fetch("/", [])
      generate_navigation_catalog(site, dictionaries)
      refresh = site.incremental? && catalogs_changed?(site)
      refresh_documentation(site, groups) if site.incremental?

      # Documents (including posts) also render the shared navigation and footer.
      (site.pages + site.collections.values.flat_map(&:docs)).each do |page|
        page.data["regenerate"] = true if refresh
        page.data["locale"] ||= "en"
        locale = page.data["locale"]
        lang = language_tag(locale)
        page.data["t"] = dictionaries.fetch(locale, english)
        page.data["lang"] = lang
        # Some documentation languages have no site interface yet.
        page.data["ui_lang"] = translations.dig(locale, "nav") ? lang : "en"
        page.data["og_locale"] = OG_LOCALES[lang]
        variants = groups[page.data["default_url"]]
        page.data["alternates"] = variants if variants && variants.size > 1
      end
    end

    private

    # English-only pages share one cacheable navigation catalog. English labels
    # let history restores undo a prior translation using the original URLs.
    def generate_navigation_catalog(site, dictionaries)
      return if site.data["home_languages"].size < 2

      catalog = {}
      site.data["home_languages"].each do |home|
        locale = home["locale"]
        copy = dictionaries.fetch(locale)
        urls = site.data["localized_urls"][locale].select { |path, _| path.count("/") <= 1 || path == "/faq/faq" }
        catalog[home["lang"]] = {
          "labels" => copy["nav"],
          "learn" => copy.fetch("docs", {}).slice("learn", "manuals", "tutorials", "examples", "videos", "courses", "faq"),
          "urls" => locale == "en" ? {} : urls
        }
      end

      script = Jekyll::PageWithoutAFile.new(site, site.source, "js", "navigation-languages.js")
      script.data["layout"] = nil
      script.data["regenerate"] = true
      script.content = "window.DefoldNavigation = #{JSON.generate(catalog)};\n"
      site.pages << script
    end

    # Jekyll's incremental builder tracks includes but not data files. A catalog
    # can change shared navigation and alternate links even in other languages.
    def catalogs_changed?(site)
      root = site.in_source_dir(site.config["data_dir"])
      paths = Dir.glob(File.join(root, "{i18n,i18n/**/*,localeindex.*,manual_fragments.*}"))
      # Visit every file and directory so additions and removals are tracked too.
      paths.map { |path| site.regenerator.modified?(path) }.any?
    end

    # Keep a snapshot alongside Jekyll's incremental metadata. Imported documents
    # can appear or disappear without changing any catalog. Body-only edits do
    # not affect other pages, but headings can supply sidebar shortcut labels.
    def refresh_documentation(site, groups)
      metadata = {}
      site.pages.each do |page|
        next unless DOC_LAYOUTS.include?(page.data["layout"])

        metadata[page.url] = page.data.slice("layout", "toc", "sitemap", "last_modified_at")
      end
      indexes = site.data["localized_docs"].transform_values do |docs|
        entries = docs.values.map { |doc| [doc, metadata[doc["url"]]] }
        Digest::SHA256.hexdigest(JSON.generate(entries))
      end
      indexes[:learn] = Digest::SHA256.hexdigest(JSON.generate(site.data["learnindex"]))
      links = groups.transform_values { |variants| variants.map { |variant| variant["url"] } }
      previous, old_links = site.regenerator.metadata[:defold_docs] || [{}, {}]
      site.regenerator.metadata[:defold_docs] = [indexes, links]
      return if previous == indexes && old_links == links

      # English supplies fallback titles across languages. Other translations
      # affect their own navigation and the alternate links on their siblings.
      changed = indexes.keys.select { |locale| indexes[locale] != previous[locale] }
      shared = changed.include?(:learn) || changed.include?("en")
      site.pages.each do |page|
        data = page.data
        key = data["default_url"]
        learn = DOC_LAYOUTS.include?(data["layout"]) || %w[learn learn_hub].include?(data["layout"])
        if page.relative_path == "sitemap.xml" || links[key] != old_links[key] ||
            (learn && (shared || changed.include?(data["locale"] || "en")))
          data["regenerate"] = true
        end
      end
    end

    def language_tag(locale)
      locale == "gr" ? "el" : locale
    end

    # Localized pages reuse the original Liquid, layout and assets. Generate
    # them in memory so importing new manuals cannot overwrite site copy.
    def generate_translations(site, languages, translations)
      sources = site.pages.select { |page| page.data["i18n"] && indexable?(page) }
      destinations = (site.pages + site.static_files + site.documents).to_set { |file| file.destination(site.dest) }
      languages.each do |language|
        locale = language["locale"]
        next if locale == "en" || !translations.key?(locale)

        sources.each do |source|
          key = source.data["i18n"]
          copy = translations.dig(locale, key)
          next unless copy
          next if copy.dig("front_matter", "published") == false

          metadata = %w[title description]
          if metadata.any? { |field| copy[field].to_s.strip.empty? } || (copy.keys - metadata).empty?
            raise Jekyll::Errors::FatalException, "_data/i18n/#{locale}/#{key}.yml needs a title, description and translated content"
          end

          prefix = language.fetch("urlprefix")
          dir = File.dirname(File.join(prefix, source.relative_path))
          page = Jekyll::PageWithoutAFile.new(site, site.source, dir, source.name)
          page.content = source.content
          page.data = source.data.merge(copy.fetch("front_matter", {})).merge(
            "locale" => locale, "permalink" => "/#{prefix}#{source.url}",
            "title" => copy["title"], "description" => copy["description"]
          )
          unless destinations.add?(page.destination(site.dest))
            raise Jekyll::Errors::FatalException, "Translation collides with existing output at #{page.url}"
          end
          site.pages << page
        end
      end
    end

    def indexable?(page)
      data = page.data
      page.html? && data["published"] != false && !data["noindex"] && !data["redirect_to"] &&
        !%w[redirect assetportal_redirect].include?(data["layout"]) && !data["canonical"]
    end

    # Use the same set of real siblings for navigation, links and hreflang.
    # The doc importer already supplies translated pages, including partial sets.
    def index_pages(site, languages)
      urls = site.data["localized_urls"] = {}
      docs = site.data["localized_docs"] = {}
      documents = site.data["document_urls"] = {}
      groups = {}
      pages = site.pages.select do |page|
        (page.data["i18n"] || DOC_LAYOUTS.include?(page.data["layout"])) && indexable?(page)
      end.group_by { |page| page.data["locale"] || "en" }

      languages.each do |language|
        locale = language.fetch("locale")
        lang = language_tag(locale)
        prefix = locale == "en" ? "" : "/#{language.fetch('urlprefix')}"
        urls[locale] = {}
        docs[locale] = {}
        pages.fetch(locale, []).each do |page|
          # Extension imports keep the language under the extension directory.
          if page.url.start_with?("#{prefix}/")
            original = page.url.delete_prefix(prefix)
          elsif page.data["layout"] == "manual" && page.url.match?(%r{\A/extension-[^/]+#{Regexp.escape(prefix)}/})
            original = page.url.sub("#{prefix}/", "/")
          else
            next
          end
          page.data["default_url"] = original
          key = original.delete_suffix("/")
          urls[locale][key] = page.url
          if DOC_LAYOUTS.include?(page.data["layout"]) || %w[manuals tutorials].include?(page.data["i18n"])
            documents[page.url.delete_suffix("/")] = page.url
          end
          if DOC_LAYOUTS.include?(page.data["layout"])
            docs[locale][key] = page.data.slice("title", "brief", "excerpt", "difficulty").merge("url" => page.url)
          end
          (groups[original] ||= []) << {
            "locale" => locale, "lang" => lang, "og_locale" => OG_LOCALES[lang],
            "name" => language.fetch("name").sub(/ \(.*\)\z/, ""), "url" => page.url
          }
        end
      end
      groups
    end
  end
end

Liquid::Template.register_filter(Defold::LocalizedLinks)
