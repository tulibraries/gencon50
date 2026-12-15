---
title: Blacklight Instance for The Best 50 Years in Gaming site (Version 2.0)
author: Steven Ng
date: 2020-04-14
---

# Blacklight Instance for The Best 50 Years in Gaming site (Version 2)

[![Coverage Status](https://coveralls.io/repos/github/tulibraries/gencon50/badge.svg?branch=main)](https://coveralls.io/github/tulibraries/gencon50?branch=main)

## System Requirements

Requires Ruby 3.4.2

This Blacklight instance requires SolrCloud. The Solr collection is populated by an
external DAG, so this application expects to connect to an already-populated
collection rather than loading source data itself.

For local SolrCloud development, use the TULibraries Ansible SolrCloud Playbook:
https://github.com/tulibraries/ansible-playbook-solrcloud

SolrCloud will require Docker...

## Getting started

Clone the github repository locally and change into the directory

    git clone https://github.com/tulibraries/gencon50.git
    cd gencon50

### Install

Install the gem dependencies (generally we do this in an rvm gemset)

    bundle install

Run the database migration

    bundle exec rails db:migrate

## Configure for Solr

For development, ensure `.env` specifies the desired Gencon50 Solr collection, for example:

```
GENCON50_COLLECTION=gencon50-v3.0.1-prod
```

**NOTE**:
- If you modify the committed `.env` file for local development, do not commit those changes unless you are updating the production Solr collection.
- The deployed SolrCloud instance uses HTTPS. For local development, change
`SOLR_URL` in `.env` to use HTTP, for example:

```
SOLR_URL="http://${SOLRCLOUD_USER}:${SOLRCLOUD_PASSWORD}@${SOLRCLOUD_HOST}/solr/${GENCON50_COLLECTION}"
```

- The application does not populate the Solr collection locally. If you need data in
Solr, run the DAG that manages collection population and point `SOLR_URL` at that
collection.

For local development, set your local Solr environment variables, for example:

```
export SOLRCLOUD_USER="username"
export SOLRCLOUD_PASSWORD="password"
export SOLRCLOUD_HOST="localhost:8090"
```

The `.env` file uses these values to construct `SOLR_URL`.

### Start up SolrCloud

    cd ../ansible-playbook-solrcloud
    make up-lite
    cd ../gencon50

Create a local user. Feel free to use your own email and password

    bundle exec rails runner " User.new(:email => 'test@example.com', :password => 'password', :password_confirmation => 'password').save!"

Start the Gencon50 application

    bundle exec rails server

In a web browser, visit http://localhost:3000 and search the Gencon programs for the first fifty years.

## Running the Tests

Tests run standalone and do not require a live Solr instance or Solr credentials
for routine execution. Request and feature specifications use recorded VCR
cassettes stored in `spec/fixtures/vcr_cassettes`.

Execute the full test suite with:

    bundle exec rspec spec

### VCR Configuration

VCR configuration is centralized in `spec/rails_helper.rb`.

- Recording is disabled by default.
- Requests are matched by HTTP method, URI, and request body.
- Authorization headers and embedded URI credentials are removed before recording.
- The `TEST_SOLR_URL` environment variable controls the test Solr endpoint,
  independently of the `SOLR_URL` used by development and production.
- The default test endpoint is `http://localhost:8090/solr/gencon50-v3.0.1-dev`.

### Recording VCR Cassettes

Recording requires a running Solr instance with a populated Gencon50 collection.
Ensure that the target collection is available and contains the expected data
before recording. An existing SolrCloud instance does not need to be restarted.

Set `TEST_SOLR_URL` to the target Solr endpoint, including authentication
credentials if required. Do not commit credentials to the repository.

To record or replace cassettes for the full test suite:

    VCR=all bundle exec rspec spec

To record or replace cassettes for a specific specification:

    VCR=all bundle exec rspec spec/features/visit_site_spec.rb

The `VCR=all` setting replaces recorded interactions and removes unused
interactions from the affected cassettes.

Individual cassette blocks inherit the centralized recording configuration:

    VCR.use_cassette("responseDefaultIndex") do
      get "?search_field=all_fields&q="
    end

After recording:

1. Review the recorded cassettes for credentials and sensitive information.
2. Verify that recorded requests and responses contain the expected data.
3. Update test assertions where necessary to reflect the recorded dataset.
4. Unset any temporary `TEST_SOLR_URL` override.
5. Run the full test suite with recording disabled:

       VCR=none bundle exec rspec spec

Subsequent test executions use the recorded cassettes without connecting to Solr.

## CI/CD

This project uses GitHub Actions for continuous integration and deployment.

### Continuous Integration
- **Lint and Test**: Runs on all pushes to feature branches (branches other than `main`)
  - Runs Rubocop for code linting
  - Runs Brakeman for security analysis
  - Runs RSpec test suite with SQLite3
  - Builds and compiles assets

### Deployments

#### QA Deploy
- **Trigger**: Pushes to `main` branch

#### Production Deploy
- **Trigger**: Version tags matching `v*.*` pattern (e.g., `v1.0.0`, `v2.1`)
