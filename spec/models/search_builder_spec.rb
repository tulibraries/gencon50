# frozen_string_literal: true

require "rails_helper"

RSpec.describe SearchBuilder do
  let(:config) { CatalogController.blacklight_config }
  let(:builder) { described_class.new(nil, blacklight_config: config) }

  describe "advanced search" do
    let(:clauses) do
      {
        "0" => { field: "title", query: "dungeon" },
        "1" => { field: "game_system_t", query: "Dungeons & Dragons" },
        "2" => { field: "group_t", query: "" }
      }
    end

    let(:expected_clauses) do
      [
        { edismax: { qf: "title_t", pf: "title_t", query: "dungeon" } },
        { edismax: { qf: "game_system_t", pf: "game_system_t", query: "Dungeons & Dragons" } }
      ]
    end

    it "configures all search fields for advanced search" do
      expect(config.search_fields.values.map(&:clause_params)).to all(be_present)
    end

    it "combines populated search clauses using match all" do
      params = builder.with(op: "must", clause: clauses).to_hash

      expect(params.dig("json", "query", "bool", "must")).to eq(expected_clauses)
    end

    it "combines populated search clauses using match any" do
      params = builder.with(op: "should", clause: clauses).to_hash

      expect(params.dig("json", "query", "bool", "should")).to eq(expected_clauses)
    end

    it "configures all four facets for advanced search" do
      expect(config.advanced_search.form_solr_parameters).to include(
        "facet.field" => ["year_facet", "group_facet", "event_type_facet", "game_system_facet"],
        "f.year_facet.facet.limit" => -1,
        "f.group_facet.facet.limit" => -1,
        "f.event_type_facet.facet.limit" => -1,
        "f.game_system_facet.facet.limit" => -1
      )
    end
  end
end
