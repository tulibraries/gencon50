# frozen_string_literal: true

require "rails_helper"
require "active_support/testing/time_helpers"

RSpec.describe "Catalog Turnstile protection", type: :request do
  include ActiveSupport::Testing::TimeHelpers

  let(:challenge_controller) { BotChallengePage::BotChallengePageController }
  let(:challenge_config) { challenge_controller.bot_challenge_config }

  around do |example|
    original_enabled = challenge_config.enabled
    challenge_config.enabled = true

    example.run
  ensure
    challenge_config.enabled = original_enabled
  end

  describe "GET /catalog/facet/:id" do
    it "challenges an unverified request before retrieving facet values" do
      expect_any_instance_of(CatalogController)
        .not_to receive(:facet)

      get "/catalog/facet/game_system_facet"

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "GET /catalog/facet_suggest/:id" do
    it "challenges an unverified request before retrieving facet suggestions" do
      expect_any_instance_of(CatalogController)
        .not_to receive(:facet)

      get "/catalog/facet_suggest/game_system_facet",
        params: { query_fragment: "bunny" }

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "GET /catalog" do
    it "challenges an unverified request before tracking searches or searching Solr" do
      expect_any_instance_of(Blacklight::SearchService)
        .not_to receive(:search_results)

      expect do
        get "/catalog", params: { q: "turnstile regression test" }
      end.not_to change(Search, :count)

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "GET /catalog/advanced" do
    it "challenges an unverified request before rendering the advanced search form" do
      expect_any_instance_of(CatalogController)
        .not_to receive(:advanced_search)

      get "/catalog/advanced"

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "GET / with advanced search parameters" do
    it "challenges an unverified advanced search before tracking searches or searching Solr" do
      expect_any_instance_of(Blacklight::SearchService)
        .not_to receive(:search_results)

      expect do
        get "/", params: {
          op: "must",
          clause: {
            "0" => { field: "title", query: "dungeon" },
            "1" => { field: "game_system_t", query: "Dungeons & Dragons" }
          }
        }
      end.not_to change(Search, :count)

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "HEAD /catalog" do
    it "blocks an unverified request before tracking searches or searching Solr" do
      expect_any_instance_of(Blacklight::SearchService)
        .not_to receive(:search_results)

      expect do
        head "/catalog", params: { q: "turnstile regression test" }
      end.not_to change(Search, :count)

      expect(response).to have_http_status(:forbidden)
    end

    it "blocks a verified session before tracking searches or searching Solr" do
      verification_response = instance_double(
        HTTP::Response,
        parse: { "success" => true }
      )

      allow_any_instance_of(HTTP::Session)
        .to receive(:post)
        .with(
          challenge_config.cf_turnstile_validation_url,
          hash_including(json: hash_including(response: "test-token"))
        )
        .and_return(verification_response)

      post "/challenge", params: {
        cf_turnstile_response: "test-token"
      }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["success"]).to be(true)

      expect_any_instance_of(Blacklight::SearchService)
        .not_to receive(:search_results)

      expect do
        head "/catalog", params: { q: "turnstile regression test" }
      end.not_to change(Search, :count)

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "POST /catalog" do
    it "rejects POST searches before reaching Solr" do
      expect_any_instance_of(Blacklight::SearchService)
        .not_to receive(:search_results)

      post "/catalog", params: { q: "test" }

      expect(response).to have_http_status(:not_found)
    end
  end

  describe "GET /catalog/:id" do
    it "challenges an unverified request before fetching a document" do
      expect_any_instance_of(Blacklight::SearchService)
        .not_to receive(:fetch)

      get "/catalog/example"

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "POST /challenge" do
    it "allows a verified session to access the catalog" do
      verification_response = instance_double(
        HTTP::Response,
        parse: { "success" => true }
      )

      allow_any_instance_of(HTTP::Session)
        .to receive(:post)
        .with(
          challenge_config.cf_turnstile_validation_url,
          hash_including(json: hash_including(response: "test-token"))
        )
        .and_return(verification_response)

      post "/challenge", params: {
        cf_turnstile_response: "test-token"
      }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["success"]).to be(true)

      allow_any_instance_of(CatalogController)
        .to receive(:index) do |controller|
          controller.head(:ok)
        end

      get "/catalog"

      expect(response).to have_http_status(:ok)
    end

    it "challenges a verified session after 24 hours" do
      verification_response = instance_double(
        HTTP::Response,
        parse: { "success" => true }
      )

      allow_any_instance_of(HTTP::Session)
        .to receive(:post)
        .with(
          challenge_config.cf_turnstile_validation_url,
          hash_including(json: hash_including(response: "test-token"))
        )
        .and_return(verification_response)

      travel_to(Time.utc(2026, 10, 20, 12)) do
        post "/challenge", params: {
          cf_turnstile_response: "test-token"
        }

        expect(response).to have_http_status(:ok)
        expect(response.parsed_body["success"]).to be(true)

        travel 25.hours

        expect_any_instance_of(Blacklight::SearchService)
          .not_to receive(:search_results)

        get "/catalog"

        expect(response).to have_http_status(:forbidden)
      end
    end

    it "challenges a verified session when its fingerprint changes" do
      verification_response = instance_double(
        HTTP::Response,
        parse: { "success" => true }
      )

      allow_any_instance_of(HTTP::Session)
        .to receive(:post)
        .with(
          challenge_config.cf_turnstile_validation_url,
          hash_including(json: hash_including(response: "test-token"))
        )
        .and_return(verification_response)

      post "/challenge",
        params: { cf_turnstile_response: "test-token" },
        headers: { "User-Agent" => "OriginalBrowser/1.0" }

      expect(response).to have_http_status(:ok)
      expect(response.parsed_body["success"]).to be(true)

      expect_any_instance_of(Blacklight::SearchService)
        .not_to receive(:search_results)

      get "/catalog",
        headers: { "User-Agent" => "DifferentBrowser/2.0" }

      expect(response).to have_http_status(:forbidden)
    end
  end

  describe "when Turnstile is disabled" do
    it "allows catalog requests without a challenge" do
      challenge_config.enabled = false

      allow_any_instance_of(CatalogController)
        .to receive(:index) do |controller|
          controller.head(:ok)
        end

      get "/catalog"

      expect(response).to have_http_status(:ok)
    end

    it "does not block HEAD requests" do
      challenge_config.enabled = false

      allow_any_instance_of(CatalogController)
        .to receive(:index) do |controller|
          controller.head(:ok)
        end

      head "/catalog"

      expect(response).to have_http_status(:ok)
    end
  end
end
