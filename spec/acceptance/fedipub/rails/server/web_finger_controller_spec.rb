require 'rails_helper'

RSpec.describe Fedipub::Rails::Server::WebFingerController, type: :acceptance do
  resource 'Webfinger', 'Webfinger endpoints'
  let(:headers) { { accept: 'application/jrd+json' } }

  before do
    RSpec::Rails::Api::Metadata.default_expected_content_type = 'application/jrd+json; charset=utf-8'
  end

  entity :webfinger,
         subject: { type: :string, description: 'Subject to find' },
         links:   { type: :array, description: 'List of available links for the actor', of: {
           rel:      { type: :string, description: 'Link descriptor' },
           type:     { type: :string, description: 'Media type', required: false },
           href:     { type: :string, description: 'URL', required: false },
           template: { type: :string, description: 'URL template', required: false },
         } }

  on_get '/.well-known/webfinger', 'Find actor' do
    path_params fields: { resource: { type: :string, description: 'actor address, e.g.: "acct:user@server.tld"' } }
    let(:user) { FactoryBot.create :user }

    # Test that JRD is delivered in response to application/jrd+json
    for_code 200, expect_one: :webfinger do |url|
      # Use the user's id as username in dummy app, as there is no username field on the user's table
      test_response_of url, path_params: { resource: "acct:#{user.id}@localhost" }, headers: headers
    end

    for_code 404, with_content_type: Mime[:jrd] do |url|
      test_response_of url, path_params: { resource: 'acct:john@doe-service.org' }, headers: headers
    end

    for_code 410, with_content_type: Mime[:jrd] do |url|
      user.fedipub_actor.tombstone!
      test_response_of url, path_params: { resource: "acct:#{user.id}@localhost" }, headers: headers
    end
  end
end
