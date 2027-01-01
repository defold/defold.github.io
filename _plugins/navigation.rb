# frozen_string_literal: true

require_relative "localization"

module Defold
  # Share the navigation indexes across pages, rebuilding them each time Jekyll
  # reads the site so that local previews pick up changes to the catalogs.
  class NavigationGenerator < Jekyll::Generator
    include Liquid::StandardFilters

    safe true
    priority :low

    TUTORIAL_GROUPS = {
      "getting-started" => "Getting Started",
      "gameplay" => "Gameplay",
      "ui-art" => "UI & Art",
      "rendering" => "Rendering",
      "web" => "Web",
      "scripting-input" => "Scripting & Input",
      "more-tutorials" => "More tutorials"
    }.freeze

    # Populate site.data with the API and Learn menus before Liquid renders pages.
    # Index API filenames by channel so the switcher can find the same reference
    # in another release.
    def generate(site)
      data = site.data
      if data["refindex"]
        branches = data["refindex"].group_by { |ref| ref["branch"] }
        data["api_categories"] = branches.transform_values { |refs| api_categories(refs) }
        data["api_by_filename"] = branches.transform_values do |refs|
          refs.to_h { |ref| [ref["filename"], ref] }
        end
      end

      if data["examplesindex"]
        data["example_categories"] = data["examplesindex"].group_by { |item| item["category"] }.sort.map do |name, items|
          { "name" => name, "items" => items }
        end
      end

      navigation = data.dig("learnindex", "navigation") || {}
      build_manual_navigation(site, navigation["manuals"]) if navigation["manuals"]
      if navigation["tutorials"]
        groups = navigation["tutorials"].group_by { |tutorial| tutorial_group(tutorial) }
        data["tutorial_groups"] = TUTORIAL_GROUPS.filter_map do |key, label|
          { "key" => key, "label" => label, "items" => groups[key] } if groups.key?(key)
        end
      end
    end

    private

    # Choose one group for a tutorial. Name and path overrides take precedence,
    # then the first matching tag rule wins.
    def tutorial_group(tutorial)
      return "rendering" if tutorial["name"] == "Shaders for Beginners"
      return "gameplay" if ["Magic link", "Linker"].include?(tutorial["name"])
      return "ui-art" if %w[/tutorials/main-menu /tutorials/level-complete].include?(tutorial["path"])
      return "more-tutorials" if ["How to Make a Game in Defold", "Tactx Studios tutorials"].include?(tutorial["name"])

      tags = tutorial["tags"] || []
      return "getting-started" if tags.include?("onboarding")
      %w[rendering web ui-art gameplay].each { |tag| return tag if tags.include?(tag) }
      return "scripting-input" if tags.include?("scripting") || tags.include?("input")

      "more-tutorials"
    end

    # Group one channel's references by API type. Each category provides a flat
    # list for the overview and files grouped by namespace for the menus.
    def api_categories(refs)
      refs.group_by { |ref| ref["type"] }.sort.map do |type, entries|
        entries = sort_natural(entries, "namespace")
        namespaces = entries.group_by { |ref| ref["namespace"] }.map do |name, files|
          { "name" => name, "files" => sort_natural(files, "file") }
        end
        { "name" => type, "refs" => entries, "namespaces" => namespaces }
      end
    end

    # Build the sidebar once per locale and use its section order to set the
    # previous and next links on each manual page in that locale.
    def build_manual_navigation(site, sections)
      documents = site.pages.to_h { |page| [page.url.delete_suffix("/"), page.data] }
      pages = site.pages.select { |page| page.data["layout"] == "manual" }
      pages_by_locale = pages.group_by { |page| page.data["locale"] || "en" }
      site.data["manual_sections"] = {}
      site.data["localeindex"].each do |language|
        locale = language["locale"]
        localized = sections.map do |section|
          counts = section["items"].map { |manual| manual["path"] }.tally
          items = section["items"].map do |manual|
            # Keep distinct names for aliases such as PlayStation®4 and PlayStation®5.
            aliased = counts[manual["path"]] > 1
            manual_link(manual, section["name"], locale, documents, site.data, aliased)
          end
          section.merge("items" => items)
        end
        site.data["manual_sections"][locale] = localized
        set_manual_pagers(pages_by_locale.fetch(locale, []), localized)
      end
    end

    # Build a sidebar link and label, falling back to English when a translation
    # is unavailable. A section shortcut should name the translated heading.
    def manual_link(manual, section, locale, documents, data, aliased)
      path = manual["path"]
      link = LocalizedLinks.resolve(data, path, locale)
      url, anchor = link.split("#", 2)
      document = documents.fetch(url.delete_suffix("/"), {})
      title = aliased ? manual["name"] : default(document["title"], manual["name"])
      title = section_title(document["toc"], anchor) || title if anchor
      locales = default(manual["locales"], manual["languages"])
      label = manual["name"]
      if locale != "en"
        english = data.dig("i18n", locale, "docs", "english") || "English"
        # Canonicalizing a trailing slash does not change the document language.
        fallback = url.delete_suffix("/") == path.split("#", 2).first.delete_suffix("/")
        label = fallback ? "#{label} (#{english})" : title
      end
      manual.merge(
        "section" => section, "locales" => locales,
        "link" => link, "label" => label, "title" => title
      )
    end

    def section_title(toc, anchor)
      Array(toc).each do |entry|
        if entry.is_a?(Hash)
          return entry["title"] if entry["anchor"] == anchor
        elsif entry.downcase.tr(" ", "-").delete("/") == anchor
          return entry
        end
      end
      nil
    end

    # Match the full resolved URL. An older /zh/manuals/extension-foo/ is a
    # different manual from /extension-foo/ even when the last segment matches.
    def set_manual_pagers(pages, sections)
      # Adjacent aliases are a single stop in the pager.
      items = sections.flat_map { |section| section["items"] }
                      .chunk { |item| item["path"] }.map { |_, group| group.first }
      paths = items.map { |item| item["link"].delete_suffix("/") }
      pages.each do |page|
        # A manual can appear in several sections. The pager follows the first
        # occurrence, while the sidebar opens the last matching section.
        url = page.url.delete_suffix("/")
        first = paths.index(url)
        next unless first

        last = paths.rindex(url)
        page.data["current_manual"] = items[last]
        page.data["previous_manual"] = items[first - 1] if first.positive?
        page.data["next_manual"] = items[first + 1]
      end
    end
  end
end
