# frozen_string_literal: true

module Defold
  class ExamplePreload < Jekyll::Generator
    safe true

    def generate(site)
      site.pages.each do |page|
        next unless page.data["layout"] == "example"

        loader = site.in_source_dir(File.dirname(page.relative_path), "dmloader.js")
        next unless File.file?(loader)

        # The importer rewrites both loader targets after deduplicating the engines.
        # Let the browser choose at runtime if the threaded build needs a different file.
        targets = File.read(loader).scan(/^\s*(wasm(?:_pthread)?_file):\s*"([^"]+)"/).to_h
        wasm = targets["wasm_file"]
        next unless wasm && wasm == targets["wasm_pthread_file"]
        next unless wasm.match?(%r{\A/examples/wasm/[0-9a-f]{32}\.wasm\z})
        next unless File.file?(site.in_source_dir(wasm.delete_prefix("/")))

        page.data["example_wasm"] = wasm
      end
    end
  end
end
