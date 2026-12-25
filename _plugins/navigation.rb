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
      titles = site.pages.to_h { |page| [page.url.delete_suffix("/"), page.data["title"]] }
      pages = site.pages.select { |page| page.data["layout"] == "manual" }
      pages_by_locale = pages.group_by { |page| page.data["locale"] || "en" }
      site.data["manual_sections"] = {}
      site.data["localeindex"].each do |language|
        locale = language["locale"]
        localized = sections.map do |section|
          items = section["items"].map do |manual|
            manual_link(manual, section["name"], locale, titles, site.data)
          end
          section.merge("items" => items)
        end
        site.data["manual_sections"][locale] = localized
        set_manual_pagers(pages_by_locale.fetch(locale, []), localized)
      end
    end

    # Build a sidebar link and label, falling back to English when a translation
    # is unavailable. Keep the fragment in the link but omit it when looking up
    # the page title for the pager.
    def manual_link(manual, section, locale, titles, data)
      path = manual["path"]
      link = LocalizedLinks.resolve(data, path, locale)
      title = default(titles[link.split("#").first.delete_suffix("/")], manual["name"])
      locales = default(manual["locales"], manual["languages"])
      label = manual["name"]
      if locale != "en"
        english = data.dig("i18n", locale, "docs", "english") || "English"
        label = link == path ? "#{label} (#{english})" : title
      end
      {
        "section" => section, "path" => path, "locales" => locales,
        "link" => link, "label" => label, "title" => title
      }
    end

    # Match pages by URL suffix to ignore locale prefixes. Assign each page its
    # current manual and its neighbors in the combined list of sections.
    def set_manual_pagers(pages, sections)
      items = sections.flat_map { |section| section["items"] }
      suffixes = items.map { |item| "#{item['path']}/" }
      pages.each do |page|
        # A manual can appear in several sections. The pager follows the first
        # occurrence, while the sidebar opens the last matching section.
        first = suffixes.index { |suffix| page.url.end_with?(suffix) } || items.size
        last = suffixes.rindex { |suffix| page.url.end_with?(suffix) }
        page.data["current_manual"] = items[last] if last
        page.data["previous_manual"] = items[first - 1] if first.positive?
        page.data["next_manual"] = items[first + 1]
      end
    end
  end
end
