# frozen_string_literal: true

require "test_helper"
require "yaml"

class InterfaceManifestTest < IconFlowTest
  ROOT = File.expand_path("..", __dir__)
  INTERFACE = Jekyll::IconFlow::Interface.to_h

  def test_matches_the_committed_interface_yml
    manifest = YAML.load_file(File.join(ROOT, "interface.yml"))

    assert_equal INTERFACE, manifest
  end

  def test_has_every_declared_tag_registered_with_liquid
    registered = Liquid::Template.tags.map(&:first)

    assert_empty(INTERFACE["tags"].keys - registered)
  end

  def test_lists_exactly_the_param_keys_the_tags_and_adapters_read
    sources = %w[icon_tag.rb icon_ref_tag.rb adapter.rb].map do |file|
      File.read(File.join(ROOT, "lib/jekyll/icon_flow", file))
    end.join("\n")
    pattern = /(?:params|options)\s*(?:\[\s*["'](\w+)["']\s*\]|\.delete\(\s*["'](\w+)["']\s*\))/
    used = []
    pos = 0
    while (match = pattern.match(sources, pos))
      used << match.captures.compact.first
      pos = match.end(0)
    end

    assert_equal %w[class pack size title], used.uniq.sort
  end

  def test_declares_exactly_the_config_keys_read_via_dig
    sources = Dir[File.join(ROOT, "lib/**/*.rb")].map { |f| File.read(f) }.join("\n")
    dig_pattern = /dig\("icon_flow",\s*"(\w+)"/
    read = []
    pos = 0
    while (match = dig_pattern.match(sources, pos))
      read << match[1]
      pos = match.end(0)
    end
    read = read.uniq.sort

    assert_equal read, INTERFACE.dig("config", "icon_flow")
  end

  def test_documents_every_tag_param_config_key_and_enum_value
    docs = (Dir[File.join(ROOT, "*.md")] +
            Dir[File.join(ROOT, "docs/**/*.md")])
           .map { |f| File.read(f) }.join("\n")

    missing = undocumented_tags(docs) +
              undocumented_config(docs) +
              undocumented_enums(docs)

    assert_empty missing, "interface items missing from docs:\n  #{missing.join("\n  ")}"
  end

  private

  def undocumented_tags(docs)
    INTERFACE["tags"].flat_map do |tag, spec|
      params = spec["params"].reject { |p| docs.match?(/\b#{p}\s*:/) }
      params.map { |p| "#{tag} param `#{p}:`" }
            .tap { |list| list.unshift("tag `#{tag}`") unless docs.match?(/\b#{tag}\b/) }
    end
  end

  def undocumented_config(docs)
    INTERFACE["config"].flat_map do |section, keys|
      keys.reject { |key| docs.match?(/\b#{key}\b/) }
          .map { |key| "#{section} config `#{key}`" }
    end
  end

  def undocumented_enums(docs)
    INTERFACE["enums"].flat_map do |setting, values|
      values.reject { |v| docs.match?(/\b#{Regexp.escape(v)}\b/) }
            .map { |v| "#{setting} value `#{v}`" }
    end
  end
end
