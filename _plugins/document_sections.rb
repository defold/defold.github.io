# frozen_string_literal: true

require "json"

module Defold
  # Kramdown resolves generated IDs, duplicates and included headings only
  # during rendering. Share the actual outlines between translated documents.
  module DocumentSections
    MARKER = "<!-- document-language-sections -->"

    def self.groups(site)
      site.pages.select do |page|
        page.data["alternates"] && LocalizationGenerator::DOC_LAYOUTS.include?(page.data["layout"])
      end.group_by { |page| page.data["default_url"] }
    end

    def self.outline(html)
      # Start at the document body so headings in shared UI, such as the
      # cookie banner, stay out of manuals that start with an h2.
      body = html.index("data-pagefind-body") || 0
      headings = html[body..].scan(/<h([1-6])\b[^>]*\sid="([^"]+)"/i)
      # Some older translations have a preamble before the document title.
      start = headings.index { |level, _| level == "1" }
      headings = headings.drop(start) if start
      { "levels" => headings.map(&:first).join, "ids" => headings.map(&:last) }
    end

    def self.embed(pages)
      outlines = pages.group_by { |page| outline(page.output) }
      # Most translations reuse all the original IDs. Keep a single copy of
      # each distinct outline and omit the map entirely for identical versions.
      markup = ""
      if outlines.size > 1
        entries = outlines.map do |sections, versions|
          sections.merge("languages" => versions.map { |page| page.data["lang"] })
        end
        json = JSON.generate(entries).gsub("<", '\u003c')
        markup = %(<script type="application/json" id="language-sections">#{json}</script>)
      end
      pages.each { |page| page.output.sub!(MARKER) { markup } }
    end
  end
end

Jekyll::Hooks.register :site, :pre_render do |site|
  next unless site.incremental?

  # Each translation needs the rendered heading IDs of its siblings.
  Defold::DocumentSections.groups(site).each_value do |pages|
    changes = pages.map { |page| site.regenerator.regenerate?(page) }
    pages.each { |page| page.data["regenerate"] = true } if changes.any?
  end
end

Jekyll::Hooks.register :site, :post_render do |site|
  Defold::DocumentSections.groups(site).each_value do |pages|
    Defold::DocumentSections.embed(pages) if pages.first.output
  end
end
