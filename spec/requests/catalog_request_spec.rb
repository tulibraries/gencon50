# frozen_string_literal: true

require "rails_helper"
require "net/http"
require "webmock/rspec"
require "vcr"

RSpec.describe "Catalogs", type: :request do

  let(:doc_id) { "2007020969" }
  let(:mock_response) { instance_double(Blacklight::Solr::Response) }
  let(:mock_document) { instance_double(SolrDocument, export_formats: {}) }
  let(:search_service) { instance_double(Blacklight::SearchService) }

  after do
    expect(response).to have_http_status(:ok)
  end

  context "default index" do

    subject {
      VCR.use_cassette("responseDefaultIndex") do
        get "?search_field=all_fields&q="
      end
      response.body
    }

    describe "All fixture items" do
      it { expect(Nokogiri::HTML(subject).at_css(".page-entries").text.squish).to eq("1 - 10 of 260,055") }
    end

    describe "First Item" do
      it { is_expected.to include("2025-SEM25ND287398") }
      it { is_expected.to include("Design in Games") }
    end

    describe "Another item" do
      it { is_expected.to include("2025-RPG25ND286696") }
      it { is_expected.to include("DIABLERIE") }
    end

    describe "Last Item" do
      it { is_expected.to include("2025-RPG25ND283508") }
      it { is_expected.to include("Remnant of a Red Mage") }
      it { is_expected.to include("Mayanna Berinn") }
    end
  end

  context "catalog record page" do
    subject {
      VCR.use_cassette("responseCatalogRecordPage") do
        get "/catalog/2002-8084"
      end
      response.body
    }

    it { is_expected.to include("A Grimm World of Perilous Adventure") }
    it { is_expected.to include("723") }
    it { is_expected.to include("2002-8084") }
    it { is_expected.to include("Hogshead Publishing Limited") }
    it { is_expected.to include("Roleplaying Games") }
    it { is_expected.to include("Warhammer Fantasy Roleplaying, A Grimm World of Perilous Adventure") }
    it { is_expected.to include("101C:5") }
  end

  context "search" do
    describe "all fields" do
      subject {
        VCR.use_cassette("responseSearchAllFields") do
          get "?search_field=all_fields&q=Realms"
        end
        response.body
      }

      it { is_expected.to include("2014-BGM1456564") }
      it { is_expected.to include("1994-700048") }
    end

    describe "summary in all fields" do
      subject {
        search_text = Addressable::URI.encode("Afrika Korps attacks US II Corps in 10th Annual Family Team Event")
        VCR.use_cassette("responseSummaryInAllFields") do
          get "?search_field=all_fields&q=#{search_text}"
        end
        response.body
      }
      it { is_expected.to include("2012-HMN1230462") }
    end

    describe "Title Search" do
      subject {
        VCR.use_cassette("responseTitleSearch") do
          get "?search_field=title&q=War+With+Asgard"
        end
        response.body
      }

      it { is_expected.to include("2012-RPG1229395") }
    end

    describe "Game System Search" do
      subject {
        VCR.use_cassette("responseGameSystemSearch") do
          get "?search_field=game_system_t&q=Dungeons+%26+Dragons"
        end
        response.body
      }

      it { is_expected.to include("2025-RPG25ND285698") }
    end

    describe "Event Type Search" do
      subject {
        VCR.use_cassette("responseEventTypeSearch") do
          get "?search_field=event_type_t&q=BGM+-+Board+Game"
        end
        response.body
      }

      it { is_expected.to include("2025-BGM25ND296854") }
    end

    describe "Long Description Search" do
      subject {
        search_text = "Gary Gygax"
        VCR.use_cassette("responseLongDescriptionSearch") do
          get "/", params: { search_field: "long_description_t", q: search_text }
        end
        response.body
      }

      it "returns the expected record" do
        identifiers = Nokogiri::HTML(subject).css("#documents dd.blacklight-id").map { |node| node.text.squish }

        expect(identifiers).to include("1969-1")
      end
    end

    describe "GM Name Search" do
      subject {
        VCR.use_cassette("responseGMNameSearch") do
          get "?search_field=gm_names_t&q=charles"
        end
        response.body
      }

      it { is_expected.to include("2025-RPG25ND277579") }
    end

    describe "Group Search" do
      subject {
        VCR.use_cassette("responseGroupSearch") do
          get "?search_field=group_t&q=smith"
        end
        response.body
      }

      it { is_expected.to include("2006-NMN00278") }
    end

    describe "Location Search" do
      subject {
        VCR.use_cassette("responseLocationSearch") do
          get "?search_field=location_t&q=marriott"
        end
        response.body
      }

      it { is_expected.to include("2025-WKS25ND293487") }
    end
  end

  context "advanced search" do
    let(:clauses) do
      {
        "0" => { field: "title", query: "dungeon" },
        "1" => { field: "game_system_t", query: "Dungeons & Dragons" }
      }
    end

    it "matches all search clauses" do
      VCR.use_cassette("responseAdvancedSearchMatchAll") do
        get "/", params: { op: "must", clause: clauses }
      end

      html = Nokogiri::HTML(response.body)

      expect(html.at_css(".page-entries").text.squish).to eq("1 - 10 of 325")
    end

    it "matches any search clause" do
      VCR.use_cassette("responseAdvancedSearchMatchAny") do
        get "/", params: { op: "should", clause: clauses }
      end

      html = Nokogiri::HTML(response.body)

      expect(html.at_css(".page-entries").text.squish).to eq("1 - 10 of 16,182")
    end

    it "paginates advanced search results" do
      VCR.use_cassette("responseAdvancedSearchPagination") do
        get "/", params: { op: "must", clause: clauses, page: 2 }
      end

      html = Nokogiri::HTML(response.body)

      expect(html.at_css(".page-entries").text.squish).to eq("11 - 20 of 325")
    end

    it "filters advanced search results by year" do
      VCR.use_cassette("responseAdvancedSearchFacet") do
        get "/", params: { op: "must", clause: clauses, f: { year_facet: ["2019"] } }
      end

      html = Nokogiri::HTML(response.body)

      expect(html.at_css(".page-entries").text.squish).to eq("1 - 10 of 23")
    end
  end

  context "facet" do
    describe "Year Facet Search" do
      subject {
        VCR.use_cassette("responseYearFacetSearch") do
          get "?f[year_facet][]=2001"
        end
        response.body
      }

      it { expect(Nokogiri::HTML(subject).at_css(".page-entries").text.squish).to eq("1 - 10 of 2,559") }
    end

    describe "Group Facet Search" do
      subject {
        VCR.use_cassette("responseGroupFacetSearch") do
          get "?f[group_facet][]=Fantasy+Flight+Games"
        end
        response.body
      }

      it { expect(Nokogiri::HTML(subject).at_css(".page-entries").text.squish).to eq("1 - 10 of 3,696") }
    end

    describe "Event Type Facet Search" do
      subject {
        VCR.use_cassette("responseEventTypeFacetSearch") do
          get "?f[event_type_facet][]=Non-Historical+Miniatures"
        end
        response.body
      }

      it { expect(Nokogiri::HTML(subject).at_css(".page-entries").text.squish).to eq("1 - 10 of 1,007") }
    end

    describe "Game System Facet Search" do
      subject {
        VCR.use_cassette("responseGameSystemFacetSearch") do
          get "?f[game_system_facet][]=Empire%20Builder"
        end
        response.body
      }

      it { expect(Nokogiri::HTML(subject).at_css(".page-entries").text.squish).to eq("1 - 10 of 761") }
    end
  end

  context "Embedded ID's in ID" do
    subject {
      VCR.use_cassette("responseEnbeddedIdsInIdSearch") do
        get "/catalog/2001-2135%202136%202137%202138"
      end
      response.body
    }

    it { is_expected.to include("Pokemon") }

    it "displays all embedded game identifiers" do
      expect(Nokogiri::HTML(subject).at_css("dd.blacklight-game_id_display").text.squish)
        .to eq("#2135, #2136, #2137, #2138")
    end
  end
end
