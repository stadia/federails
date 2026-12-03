require 'rails_helper'

RSpec.describe 'POST federation/inbox with a Note to become a Comment', type: :request do
  # Small tests to check that dispatch works as intended
  describe '.dispatch_request' do
    let(:actor_urls) do
      %w[
        https://mamot.fr/users/mtancoigne
        https://mastodon.me.uk/users/Floppy
      ]
    end
    let(:fediverse_object) do
      {
        # Answer to https://mamot.fr/users/mtancoigne/statuses/113741447018463971,
        # which is the first Note in the discussion.
        '@context' => 'https://www.w3.org/ns/activitystreams',
        'id'       => 'https://mastodon.me.uk/users/Floppy/statuses/113741998973323773/activity',
        'type'     => 'Create',
        'actor'    => 'https://mastodon.me.uk/users/Floppy',
        'object'   => 'https://mastodon.me.uk/users/Floppy/statuses/113741998973323773',
      }.to_json
    end
    let(:headers) { { 'Content-Type' => 'application/activity+json', 'Accept' => 'application/activity+json' } }
    let(:make_request) do
      post fedipub.server_shared_inbox_url, params: fediverse_object, headers: headers
    end

    context 'with a supported Note' do
      around do |example|
        previous = Fedipub::Configuration.verify_signatures
        Fedipub::Configuration.verify_signatures = false
        example.run
      ensure
        Fedipub::Configuration.verify_signatures = previous
      end

      context 'when actors already exist' do
        before do
          VCR.use_cassette 'dummy/fediverse/request/get_comment_actors_200' do
            actor_urls.each { |url| Fedipub::Actor.find_or_create_by_federation_url url }
          end
        end

        it 'creates a Comment' do
          Post.new
          VCR.use_cassette 'dummy/fediverse/request/get_note_comment_200' do
            expect { make_request }.to change(Comment, :count).by 1
          end
        end

        it 'does not provide an actor ID to the inbox object' do
          allow(Fediverse::Inbox).to receive(:dispatch_request).and_call_original
          Post.new
          VCR.use_cassette('dummy/fediverse/request/get_note_comment_200') { make_request }
          expect(Fediverse::Inbox).to have_received(:dispatch_request).with(anything, actor_id: nil)
        end
      end
    end
  end
end
