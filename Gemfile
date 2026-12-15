# frozen_string_literal: true

source "https://rubygems.org"
git_source(:github) { |repo| "https://github.com/#{repo}.git" }

gem "rails", "~> 8.1"

gem "benchmark"
gem "blacklight", "~> 9.3.0"
gem "bootsnap", ">= 1.1.0", require: false
gem "bootstrap"
gem "cgi"
gem "csv"
gem "dartsass-rails"
gem "devise", "~> 5.0"
gem "devise-guests"
gem "dotenv-rails"
gem "drb"
gem "logger", "1.7.0"
gem "stringio", "3.2.0"
gem "importmap-rails"
gem "jbuilder", "~> 2.5"
# Rails 8.1 passes positional options to JSON.parse, which JSON 3 no longer accepts.
gem "json", "~> 2.0"
gem "listen", "~> 3.5"
gem "nokogiri"
gem "puma", "~> 7.2"
gem "propshaft"
gem "rsolr", ">= 1.0", "< 3"
gem "solr_wrapper"
gem "sqlite3", ">= 2.1"
gem "turbo-rails"
gem "tzinfo", "~> 2.0"
gem "tzinfo-data", platforms: [:mingw, :mswin, :x64_mingw, :jruby]
gem "zeitwerk", "~> 2.3"

group :production do
  # Application performance monitoring
  gem "skylight"
end

group :development, :test do
  gem "byebug", platforms: [:mri, :mingw, :x64_mingw]
  gem "mutex_m"
  gem "rubocop-rails", require: false
end

group :development do
  gem "brakeman"
  gem "pry-rails"
  gem "spring"
  gem "spring-watcher-listen", "~> 2.1.0"
  gem "web-console", ">= 3.3.0"
  gem "webmock"
end

group :test do
  gem "capybara", ">= 3.36"
  gem "rspec"
  gem "rspec-rails"
  gem "simplecov", require: false
  gem "simplecov-lcov", require: false
  gem "vcr"
end

gem "bot_challenge_page", "= 1.2.0"
