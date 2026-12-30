# frozen_string_literal: true

require "cgi"

module Defold
  # Imported tutorials and older posts contain raw iframes. Make them inert
  # during the build, before the browser can request the frame's contents.
  module ExternalEmbeds
    PROVIDERS = {
      "www.youtube.com" => "YouTube",
      "www.youtube-nocookie.com" => "YouTube",
      "store.steampowered.com" => "Steam",
      "wavedash.com" => "Wavedash",
      "063ae443.sibforms.com" => "Brevo"
    }.freeze
    FRAME = %r{<iframe\b[^>]*?\ssrc=["'](https://([^/"']+)/[^"']*)["'][^>]*>\s*</iframe>}i

    def defer_external_embeds(html, page)
      html.gsub(FRAME) do |frame|
        url, host = Regexp.last_match.captures
        provider = PROVIDERS[host]
        next frame unless provider

        # A standalone YouTube player requires a referrer. Link to the watch
        # page for new tabs and visitors without JS, keeping the iframe intact.
        if provider == "YouTube"
          video_id = url[%r{\Ahttps://[^/]+/embed/([\w-]{11})(?:[?#]|\z)}, 1]
          url = "https://www.youtube.com/watch?v=#{video_id}" if video_id && video_id != "videoseries"
        end

        copy = page["t"].fetch("embeds")
        label = copy.fetch(provider.downcase)
        notice = provider == "Brevo" ? copy.fetch("brevo_notice") : copy.fetch("notice").sub("%provider%", provider)
        <<~HTML
          <div class="external-embed" lang="#{page["ui_lang"]}" data-pagefind-ignore>
            <a class="button" href="#{url}" target="_blank" rel="noopener noreferrer">#{CGI.escapeHTML(label)}</a>
            <span>#{CGI.escapeHTML(notice)}</span>
            <template>#{frame}</template>
          </div>
        HTML
      end
    end
  end
end

Liquid::Template.register_filter(Defold::ExternalEmbeds)
