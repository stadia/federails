# frozen_string_literal: true

require 'rails_helper'

RSpec.describe '/federation/inbox (shared)', type: :request do
  let(:actor) { FactoryBot.create :local_actor }
  let(:payload) do
    {
      '@context' => 'https://www.w3.org/ns/activitystreams',
      'id'       => 'https://remote.example/activity/1',
      'type'     => 'Follow',
      'actor'    => 'https://remote.example/actor',
      'object'   => actor.federated_url,
    }.to_json
  end

  before do
    Fedipub::Configuration.verify_signatures = false
  end

  after do
    Fedipub::Configuration.verify_signatures = true
  end

  describe 'POST /federation/inbox' do
    it 'accepts valid activity with 201' do
      allow(Fediverse::Inbox).to receive(:dispatch_request).and_return(true)
      allow(Fediverse::Inbox).to receive(:maybe_forward)

      post fedipub.server_shared_inbox_path, params: payload, headers: { 'Content-Type' => 'application/activity+json' }

      expect(response).to have_http_status(:created)
    end

    it 'returns 415 for unsupported content type' do
      post fedipub.server_shared_inbox_path, params: payload, headers: { 'Content-Type' => 'text/plain' }

      expect(response).to have_http_status(:unsupported_media_type)
    end

    it 'returns 422 for invalid payload' do
      post fedipub.server_shared_inbox_path, params: '{}', headers: { 'Content-Type' => 'application/activity+json' }

      expect(response).to have_http_status(:unprocessable_entity).or have_http_status(:unprocessable_content)
    end

    it 'returns 200 for duplicate activity' do
      allow(Fediverse::Inbox).to receive(:dispatch_request).and_return(:duplicate)

      post fedipub.server_shared_inbox_path, params: payload, headers: { 'Content-Type' => 'application/activity+json' }

      expect(response).to have_http_status(:ok)
    end

    context 'when remote object dereference fails with Faraday::ConnectionFailed' do
      let(:dns_error) do
        Faraday::ConnectionFailed.new('Failed to open TCP connection to dead.example:443 (getaddrinfo: Name or service not known)')
      end

      before do
        allow(Fedipub::Utils::JsonRequest).to receive(:get_json).and_raise(dns_error)
      end

      it 'returns 422 instead of 500 or 201 for Create with an unresolvable object URL' do
        create_payload = {
          '@context' => 'https://www.w3.org/ns/activitystreams',
          'id'       => 'https://remote.example/activities/create-1',
          'type'     => 'Create',
          'actor'    => 'https://remote.example/actor',
          'object'   => 'https://dead.example/notes/1',
        }.to_json

        post fedipub.server_shared_inbox_path, params: create_payload, headers: { 'Content-Type' => 'application/activity+json' }

        expect(response).to have_http_status(:unprocessable_entity).or have_http_status(:unprocessable_content)
      end

      it 'preserves origin verification and returns 422 for Update with an unresolvable object URL' do
        update_payload = {
          '@context' => 'https://www.w3.org/ns/activitystreams',
          'id'       => 'https://remote.example/activities/update-1',
          'type'     => 'Update',
          'actor'    => 'https://remote.example/actor',
          'object'   => 'https://dead.example/notes/1',
        }.to_json

        post fedipub.server_shared_inbox_path, params: update_payload, headers: { 'Content-Type' => 'application/activity+json' }

        expect(response).to have_http_status(:unprocessable_entity).or have_http_status(:unprocessable_content)
      end
    end

    context 'when verify_signatures is true' do
      before { Fedipub::Configuration.verify_signatures = true }

      it 'rejects unsigned POST with 401' do
        post fedipub.server_shared_inbox_path, params: payload, headers: { 'Content-Type' => 'application/activity+json' }

        expect(response).to have_http_status(:unauthorized)
      end
    end
  end
end
