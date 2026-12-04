# frozen_string_literal: true

require "rails_helper"
require "net/http"
require "webmock/rspec"
require "vcr"

RSpec.feature "VisitSites", type: :feature do
  context "Visit catalog" do

    it "performs default search" do
      VCR.use_cassette("defaultSearch") do
        visit("/?utf8=%E2%9C%93&search_field=all_fields&q=")
      end
      expect(page.status_code).to eq(200)
      expect(page).to have_css(".page-entries", exact_text: "1 - 10 of 260,055")
      expect(page).to have_text("2025-SEM25ND287398")
      expect(page).to have_text("2025-RPG25ND283508")
    end

    it "searches the title field" do
      VCR.use_cassette("titleSearch") do
        visit("/?utf8=%E2%9C%93&search_field=title&q=bunny")
      end
      expect(page.status_code).to eq(200)
      expect(page).to have_css(".page-entries", exact_text: "1 - 10 of 40")
      expect(page).to have_text("2025-BGM25ND280825")
      expect(page).to have_text("2025-BGM25ND280826")
      expect(page).to have_text("2025-BGM25ND280827")
      expect(page).to have_text("2024-BGM24ND259017")
      expect(page).to have_text("2019-RPG19149283")
      expect(page).to have_text("2019-RPG19149325")
    end

    it "searches text with facets " do
      VCR.use_cassette("facetAllFieldsSearch") do
        visit("/?f%5Byear_facet%5D%5B%5D=2012&q=strat-o-matic+hockey&search_field=all_fields")
      end
      expect(page.status_code).to eq(200)
      expect(page).to have_text("2012-BGM1234347")
    end
  end

  context "Advanced search" do
    it "displays and submits the advanced search form" do
      VCR.use_cassette("advancedSearchMatchAll") do
        visit("/catalog/advanced")

        expect(page.status_code).to eq(200)
        expect(page).to have_select("op", options: ["all", "any"])
        expect(find("select#op", match: :one).value).to eq("must")

        ["All Fields", "Title", "Game System", "Event Type",
         "Long Description", "GM Names", "Group", "Location"].each_with_index do |label, index|
          field_id = "clause_#{index}_query"

          expect(page).to have_css("input##{field_id}[type='text']")
          expect(page).to have_css("label[for='#{field_id}']", exact_text: label)
        end

        fill_in "clause_1_query", with: "dungeon"
        fill_in "clause_2_query", with: "Dungeons & Dragons"
        click_button "advanced-search-submit"

        expect(page.status_code).to eq(200)
        expect(page).to have_css(".page-entries", exact_text: "1 - 10 of 325")
      end
    end
  end
end
