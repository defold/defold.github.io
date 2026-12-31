# frozen_string_literal: true

module Defold
  # Read the same imported data as the API layout. Keep page.title intact for
  # Pagefind and avoid writing SEO fields into generated Markdown or JSON.
  class ApiMetadata < Jekyll::Generator
    include Liquid::StandardFilters
    safe true

    def generate(site)
      categories = Array(site.data["refindex"]).group_by { |ref| ref.values_at("branch", "type") }
      site.pages.each do |page|
        data = page.data
        next unless data["layout"] == "api" && data["ref"] && data["branch"]

        branch, type, ref = data.values_at("branch", "type", "ref")
        version = site.data.dig("engine_versions", branch)
        channel = [branch.capitalize, version].compact.join(" ")
        category = categories.fetch([branch, type], [])

        if ref == "overview"
          title = "#{type.delete_prefix('Defold ')} API overview"
          modules = category.filter_map { |entry| entry["namespace"]&.split(".")&.first }.uniq
          description = "#{title} (#{channel})"
          description += " — #{modules.first(6).join(', ')}" unless modules.empty?
          description += "…" if modules.size > 6
        else
          # Jekyll strips dots from data keys, including nested Lua modules.
          key = ref.delete(".")
          info = if type == "Extension"
                   site.data.dig("extensions", key, "info")
                 else
                   site.data.dig("ref", branch, key, "info")
                 end
          next unless info

          title, label = reference_labels(info, type, category, channel)
          summary = summary_text(site, info)
          # Prefer the source brief to cutting a long sentence in the head template.
          if info["brief"] && info["brief"] != info["namespace"] && "#{label} — #{summary}".length > 170
            summary = info["brief"]
          end
          description = [label, summary].compact.join(" — ")
        end

        data["api_title"] = title
        data["description"] = description if data["description"].to_s.empty?
      end
    end

    private

    def reference_labels(info, type, category, channel)
      language = info["api_language"] || info["language"]
      name, namespace = info.values_at("name", "namespace")
      if type == "Extension"
        return ["#{namespace} #{language} API (#{name})", "#{namespace} (#{name})"]
      end

      # Several native headers can document the same namespace, even with
      # identical basenames (gameobject/script.h, gamesys/script.h, script/script.h).
      title = "#{name} #{language} API"
      if info["include"] && category.count { |entry| entry["name"] == name } > 1
        header = info["file"]
        if !header || category.count { |entry| entry["file"] == header } > 1
          header = info["include"].delete_prefix("dmsdk/")
        end
        title += " (#{header})"
      elsif language == "Lua" && namespace && !name.casecmp?(namespace)
        title = "#{name} (#{namespace}) Lua API"
      end
      [title, "#{info['include'] || namespace || name} (#{language}, #{channel})"]
    end

    def summary_text(site, info)
      # Engine descriptions are HTML. Extensions supply Markdown with platform icons.
      html = info["description_html"] || site.find_converter_instance(Jekyll::Converters::Markdown)
                                             .convert(info["description"].to_s)
      paragraph = html[%r{\A\s*<p>(.*?)</p>}m, 1]
      return info["brief"] unless paragraph

      strip_html(paragraph).gsub(/\[icon:[^\]]+\]/, "").strip.split(/(?<=\.)\s+/, 2).first
    end
  end
end
