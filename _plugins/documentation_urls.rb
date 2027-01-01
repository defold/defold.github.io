# frozen_string_literal: true

module Defold
  # Retire imported notices before localization builds the language groups.
  # Keep a restored manual if its content no longer matches the old handoff.
  class ManualRedirects < Jekyll::Generator
    safe true
    priority :high

    # These notices point to more notices or list several related guides.
    # Check the source links, but send readers straight to the current guide.
    NOTICE_LINKS = {
      "/manuals/2dgraphics" => %w[/manuals/graphics],
      "/manuals/3dgraphics" => %w[/manuals/graphics],
      "/manuals/graphics" => %w[/manuals/importing-graphics /manuals/texture-filtering /manuals/material],
      "/manuals/models" => %w[/manuals/3dgraphics /manuals/model /manuals/model-animation]
    }.freeze

    def generate(site)
      redirects = site.data.fetch("manual_redirects", {})
      return if redirects.empty?

      published = site.pages.to_h { |page| [page.url, page] }
      targets = site.data["manual_redirect_targets"] = {}
      site.pages.each do |page|
        next unless page.data["layout"] == "manual"

        key = page.url.delete_suffix("/")
        locale = page.data["locale"]
        prefix = locale && locale != "en" ? "/#{locale}" : ""
        path = key.delete_prefix(prefix)
        destination = redirects[key] || redirects[path]
        next unless destination

        localized = prefix + destination
        destination = localized if published.key?(localized)
        target = published[destination]
        if key == "/zh/manuals/web-monetization"
          next unless target && article(page) == article(target)
        else
          next unless retired_notice?(page.content, path, prefix, destination)
        end

        unless target && target.data["layout"] == "manual" && !target.data["noindex"] && !target.data["redirect_to"]
          raise Jekyll::Errors::FatalException, "Invalid manual redirect #{page.url} -> #{destination}"
        end

        targets[key] = destination
        page.data.merge!("layout" => "redirect", "redirect_to" => destination,
                         "pagefind_exclude" => true, "sitemap" => false)
      end
    end

    private

    def retired_notice?(content, path, prefix, destination)
      notice = content.strip
      links = notice.scan(/\]\(([^)]+)\)/).flatten.map { |link| link.delete_suffix("/") }
      expected = NOTICE_LINKS[path]
      return !notice.include?("\n") && links == [destination.delete_suffix("/")] unless expected

      lines = notice.lines.map(&:strip).reject(&:empty?)
      lines.shift if lines.first&.start_with?("# ")
      return false unless links.map { |link| link.delete_prefix(prefix) } == expected
      return lines.size == 1 if expected.size == 1

      lines.size == 1 + expected.size && lines.drop(1).all? { |line| line.match?(/\A[*-] /) }
    end

    # The two importers use different image paths, link prefixes and heading IDs.
    def article(page)
      page.content.strip.gsub(/\]\([^)]+\)/, "]").gsub(/ \{#[^}]+\}$/, "")
    end
  end

  # Optional front matter renders the machine-readable files as HTML as well.
  # Only change those HTML pages, leaving each original Markdown file available.
  class MachineDocumentation < Jekyll::Generator
    safe true
    priority :low

    def generate(site)
      published = site.pages.to_h { |page| [page.url, page.data] }
      apis = {}
      Array(site.data["refindex"]).each do |ref|
        next unless ref["branch"] == "stable"

        apis["/llms/apis/#{ref['filename']}/"] = "#{ref['url'].delete_suffix('/')}/"
      end
      site.pages.each do |page|
        next unless page.url.start_with?("/llms/") && page.html?

        # Mustache and other source examples can contain literal Liquid delimiters.
        page.data["render_with_liquid"] = false
        destination = if page.url.start_with?("/llms/manuals/extension-")
                        page.url.delete_prefix("/llms/manuals")
                      elsif page.url.start_with?("/llms/manuals/", "/llms/examples/")
                        page.url.delete_prefix("/llms")
                      else
                        apis[page.url]
                      end
        target = published[destination]
        if canonical?(target, destination)
          page.data["canonical"] = destination
        else
          page.data["noindex"] = true
        end
      end
    end

    private

    def canonical?(target, path)
      return false unless target && %w[manual example api].include?(target["layout"])
      return false if target["canonical"] || target["noindex"] || target["redirect_to"] || target["sitemap"] == false

      target["layout"] != "api" || target["type"] == "Extension" || target["ref"] == File.basename(path)
    end
  end
end
