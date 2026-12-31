# frozen_string_literal: true

module Defold
  # The same links arrive via Markdown, generated API descriptions and posts.
  # Resolve only known reference paths, leaving code samples and other hosts alone.
  module ApiLinks
    LINK = %r{(<a\b[^>]*?\shref=["'])(?:https?://(?:www\.)?defold\.com)?(/(?:ref|extension-[\w-]+)/[\w./-]+)([?#][^"']*)?(?=["'])}i

    def self.destinations(pages)
      paths = {}
      pages.each do |page|
        next unless page.data["layout"] == "api" && page.data["ref"]

        path = page.url.delete_suffix("/")
        ref = page.data["ref"]
        paths[path] = if ref == "overview" || page.data["type"] == "Extension"
                        page.url
                      else
                        "#{File.dirname(path)}/#{ref}/"
                      end
      end
      paths
    end

    def self.rewrite(page, paths)
      return unless page.output&.include?("/ref/") || page.output&.include?("/extension-")

      # Some generated links use a symbol prefix as a namespace that does
      # not exist in Stable. Use the actual heading ID in the current channel.
      anchors = nil
      page.output.gsub!(LINK) do |original|
        prefix, path, suffix = Regexp.last_match.captures
        target = paths[path.delete_suffix("/")]
        if target
          path == target ? original : "#{prefix}#{target}#{suffix}"
        elsif page.data["layout"] == "api" && path.start_with?("/ref/") &&
              suffix&.start_with?("##{File.basename(path)}.")
          anchors ||= page.output.scan(/<h[1-6] id="([^"]+)"/).flatten
          symbol = suffix.delete_prefix("#")
          matches = anchors.select { |anchor| anchor == symbol || anchor.start_with?("#{symbol}:") }
          matches.one? ? "#{prefix}##{matches.first}" : original
        else
          original
        end
      end
    end
  end
end

Jekyll::Hooks.register :site, :post_render do |site|
  paths = Defold::ApiLinks.destinations(site.pages)
  (site.pages + site.documents).each do |page|
    Defold::ApiLinks.rewrite(page, paths) if page.output_ext == ".html"
  end
end
