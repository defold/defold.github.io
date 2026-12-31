# frozen_string_literal: true

module Defold
  # Convert imported, single-line handoffs in place before localization builds
  # its language groups. A restored manual must never be replaced by a redirect.
  class ManualRedirects < Jekyll::Generator
    safe true
    priority :high

    def generate(site)
      redirects = site.data.fetch("manual_redirects", {})
      return if redirects.empty?

      published = site.pages.to_h { |page| [page.url, page.data] }
      targets = site.data["manual_redirect_targets"] = {}
      site.pages.each do |page|
        next unless page.data["layout"] == "manual"

        key = page.url.delete_suffix("/")
        locale = page.data["locale"]
        prefix = locale && locale != "en" ? "/#{locale}" : ""
        destination = redirects[key.delete_prefix(prefix)]
        next unless destination

        localized = prefix + destination
        destination = localized if published.key?(localized)
        notice = page.content.strip
        next if notice.include?("\n")

        links = notice.scan(/\]\(([^)]+)\)/).flatten
        next unless links.size == 1 && links.first.delete_suffix("/") == destination.delete_suffix("/")

        target = published[destination]
        unless target && target["layout"] == "manual" && !target["noindex"] && !target["redirect_to"]
          raise Jekyll::Errors::FatalException, "Invalid manual redirect #{page.url} -> #{destination}"
        end

        targets[key] = destination
        page.data.merge!("layout" => "redirect", "redirect_to" => destination,
                         "pagefind_exclude" => true, "sitemap" => false)
      end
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
        # The project Pages site currently shadows the generated IAC API.
        if destination != "/extension-iac/iac_api/" && canonical?(target, destination)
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
