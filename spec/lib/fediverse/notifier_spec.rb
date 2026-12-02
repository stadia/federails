require 'rails_helper'
require 'fediverse/notifier'

module Fediverse
  FakeEntity = Struct.new :federated_url
  FakeActivity = Struct.new :id, :actor, :recipients, :action, :entity, :to, :cc, :bto, :bcc, :audience, :result, :instrument, keyword_init: true

  RSpec.describe Notifier do
    let(:local_actor) { FactoryBot.create(:user).fedipub_actor }
    let(:distant_target_actor) { FactoryBot.create :distant_actor }

    describe 'delivery' do
      context 'when activity creator is distant' do
        let(:distant_actor) { FactoryBot.create :distant_actor }
        let(:activity) { FactoryBot.create :activity, actor: distant_actor }

        it 'does not notify anyone, the remote server will have done it already' do
          expect(described_class.send(:inboxes_for, activity)).to eq []
        end
      end
    end

    describe '#post_to_inboxes' do
      context 'when notifying distant actor' do
        let(:fake_entity) { FakeEntity.new('some_url') }
        let(:fake_activity) { FakeActivity.new(id: 1, actor: local_actor, to: [distant_target_actor.federated_url], action: 'Create', entity: fake_entity) }

        it 'calls post_to_inbox for each recipient, preferring shared inbox' do
          allow(described_class).to receive(:post_to_inbox).and_return(instance_double(Faraday::Response, status: 200, body: ''))
          described_class.post_to_inboxes(fake_activity)
          expect(described_class).to have_received(:post_to_inbox).with(hash_including(inbox_url: distant_target_actor.shared_inbox_url)).once
        end
      end

      context 'when notifying multiple actors on different servers' do
        let(:fake_entity) { FakeEntity.new('some_url') }
        let(:actors) do
          [
            # First two are on the same server
            FactoryBot.create(:distant_actor),
            FactoryBot.create(:distant_actor),
            # Same server but no shared inbox url
            FactoryBot.create(:distant_actor, shared_inbox_url: nil, inbox_url: 'https://example.com/actor/1/inbox'),
            # Different server
            FactoryBot.create(:distant_actor, server: 'elsewhere.com', shared_inbox_url: 'https://elsewhere.com/inbox'),
          ]
        end
        let(:fake_activity) { FakeActivity.new(id: 1, actor: local_actor, to: actors.map(&:federated_url), action: 'Create', entity: fake_entity) }

        it 'delivers to shared inbox for first and second actor' do
          inboxes = described_class.send :inboxes_for, fake_activity
          expect(inboxes).to include('https://example.com/inbox')
        end

        it 'delivers directly to actor without shared inbox' do
          inboxes = described_class.send :inboxes_for, fake_activity
          expect(inboxes).to include('https://example.com/actor/1/inbox')
        end

        it 'delivers to shared inbox for actor on different server' do
          inboxes = described_class.send :inboxes_for, fake_activity
          expect(inboxes).to include('https://elsewhere.com/inbox')
        end

        it 'calls post_to_inbox for each delivery' do
          allow(described_class).to receive(:post_to_inbox).and_return(instance_double(Faraday::Response, status: 200, body: ''))
          described_class.post_to_inboxes(fake_activity)
          expect(described_class).to have_received(:post_to_inbox).exactly(3).times
        end
      end

      context 'when notifying a follower collection' do
        let(:fake_entity) { FakeEntity.new('some_url') }
        let(:fake_activity) { FakeActivity.new(id: 1, actor: local_actor, to: [Fediverse::Collection::PUBLIC], cc: ['https://activitypub.academy/users/begusla_laddaciul/followers'], action: 'Create', entity: fake_entity) }

        before do
          FactoryBot.create :following, actor: distant_target_actor, target_actor: local_actor
        end

        it 'calls post_to_inbox for each recipient, preferring shared inboxes' do
          VCR.use_cassette('fediverse/notifier/get_collection_200') do
            allow(described_class).to receive(:post_to_inbox).and_return(instance_double(Faraday::Response, status: 200, body: ''))
            described_class.post_to_inboxes(fake_activity)
            expect(described_class).to have_received(:post_to_inbox).with(hash_including(inbox_url: 'https://3dp.chat/inbox')).once
          end
        end
      end

      context 'when posting publicly but with no cc' do
        let(:fake_entity) { FakeEntity.new('some_url') }
        let(:fake_activity) { FakeActivity.new(id: 1, actor: local_actor, to: [Fediverse::Collection::PUBLIC], action: 'Create', entity: fake_entity) }

        it 'does not post to any specific inboxes' do
          allow(Fedipub::Utils::JsonRequest).to receive(:post)
          described_class.post_to_inboxes(fake_activity)
          expect(Fedipub::Utils::JsonRequest).not_to have_received(:post)
        end
      end

      context 'when the sender is included in recipients' do
        let(:fake_entity) { FakeEntity.new('some_url') }
        let(:fake_activity) do
          FakeActivity.new(
            id:     1,
            actor:  local_actor,
            to:     [local_actor.federated_url, distant_target_actor.federated_url],
            action: 'Create',
            entity: fake_entity
          )
        end

        it 'does not deliver to the sender inbox' do
          allow(described_class).to receive(:post_to_inbox).and_return(instance_double(Faraday::Response, status: 200, body: ''))
          described_class.post_to_inboxes(fake_activity)

          expect(described_class).to have_received(:post_to_inbox).once
          expect(described_class).not_to have_received(:post_to_inbox).with(hash_including(inbox_url: local_actor.inbox_url))
        end
      end

      context 'when using bto, bcc, and audience addressing' do
        let(:bto_actor) { FactoryBot.create :distant_actor, shared_inbox_url: nil }
        let(:bcc_actor) { FactoryBot.create :distant_actor, shared_inbox_url: nil }
        let(:fake_entity) { FakeEntity.new('some_url') }
        let(:fake_activity) do
          FakeActivity.new(
            id:       1,
            actor:    local_actor,
            to:       [distant_target_actor.federated_url],
            bto:      [bto_actor.federated_url],
            bcc:      [bcc_actor.federated_url],
            audience: [Fediverse::Collection::PUBLIC],
            action:   'Create',
            entity:   fake_entity
          )
        end

        it 'delivers to bto and bcc recipients' do
          allow(described_class).to receive(:post_to_inbox).and_return(instance_double(Faraday::Response, status: 200, body: ''))
          described_class.post_to_inboxes(fake_activity)

          expect(described_class).to have_received(:post_to_inbox).exactly(3).times
        end
      end
    end

    describe '.forward_activity' do
      let(:payload) { { 'id' => 'https://example.com/activities/1', 'type' => 'Create' } }

      it 'forwards to local collection members, excludes the original sender inbox, and signs as the local collection owner' do
        allow(described_class).to receive_messages(collection_to_actors: [local_actor, distant_target_actor], post_to_inbox: instance_double(Faraday::Response, status: 200, body: ''))

        described_class.forward_activity(payload, [local_actor.followers_url], exclude_actor: local_actor.federated_url)

        expect(described_class).to have_received(:post_to_inbox).with(
          hash_including(
            inbox_url: distant_target_actor.inbox_url,
            from:      local_actor
          )
        ).once
        expect(described_class).not_to have_received(:post_to_inbox).with(hash_including(inbox_url: local_actor.inbox_url))
      end
    end

    describe '#collection_to_actors' do
      it 'stops resolving nested collections when max_depth is reached' do
        allow(Collection).to receive(:fetch).with('https://example.com/collection').and_return(['https://example.com/nested'])
        allow(Collection).to receive(:fetch).with('https://example.com/nested').and_return(['https://example.com/actors/1'])
        allow(Fedipub::Actor).to receive(:find_or_create_by_federation_url).with('https://example.com/nested').and_raise(ActiveRecord::RecordNotFound)

        expect(described_class.send(:collection_to_actors, 'https://example.com/collection', max_depth: 1)).to eq([])
      end

      it 'resolves local followers collections without fetching over http' do
        FactoryBot.create :following, actor: distant_target_actor, target_actor: local_actor

        allow(Collection).to receive(:fetch)

        actors = described_class.send(:collection_to_actors, "#{local_actor.followers_url}?page=1")

        expect(actors).to contain_exactly(distant_target_actor)
        expect(Collection).not_to have_received(:fetch)
      end

      it 'excludes local actors from local followers collections' do
        second_local_actor = FactoryBot.create(:user).fedipub_actor
        FactoryBot.create :following, actor: distant_target_actor, target_actor: local_actor
        FactoryBot.create :following, actor: second_local_actor, target_actor: local_actor

        actors = described_class.send(:collection_to_actors, "#{local_actor.followers_url}?page=1")

        expect(actors).to contain_exactly(distant_target_actor)
      end

      it 'returns an empty list when fetching a collection returns an unhandled status' do
        allow(Collection).to receive(:fetch).and_raise(
          Fedipub::Errors::UnhandledResponseStatus,
          'Unhandled status code 500 for GET https://example.com/collection'
        )

        expect(described_class.send(:collection_to_actors, 'https://example.com/collection')).to eq([])
      end
    end

    describe '#post_to_inbox' do
      let(:headers) { {} }
      let(:response) { instance_double(Faraday::Response, status: status, body: body, headers: headers) }
      let(:status) { 400 }
      let(:body) { 'invalid signature' }

      before do
        allow(Fedipub::Utils::JsonRequest).to receive(:post)
          .with(url: distant_target_actor.inbox_url, message: '{}', from: local_actor).and_return(response)
      end

      it 'treats client errors as permanent failures' do
        expect do
          described_class.send(:post_to_inbox, inbox_url: distant_target_actor.inbox_url, message: '{}', from: local_actor)
        end.to raise_error(
          Fedipub::PermanentDeliveryError,
          /HTTP 400 - invalid signature/
        )
      end

      context 'when the remote server rate limits' do
        let(:status) { 429 }
        let(:headers) { { 'Retry-After' => '120' } }
        let(:body) { 'slow down' }

        it 'treats the failure as temporary and preserves Retry-After' do
          expect do
            described_class.send(:post_to_inbox, inbox_url: distant_target_actor.inbox_url, message: '{}', from: local_actor)
          end.to raise_error(
            Fedipub::TemporaryDeliveryError,
            /HTTP 429 \(Retry-After: 120\) - slow down/
          )
        end
      end

      # Fedify answers 401 when it cannot fetch the sender's actor document to confirm key
      # ownership (e.g. a timeout), so 401 is not proof the signature is bad. Mastodon also retries it.
      context 'when the remote server cannot confirm the signer yet' do
        let(:status) { 401 }
        let(:body) { 'The signer and the actor do not match.' }

        it 'treats the failure as temporary' do
          expect do
            described_class.send(:post_to_inbox, inbox_url: distant_target_actor.inbox_url, message: '{}', from: local_actor)
          end.to raise_error(
            Fedipub::TemporaryDeliveryError,
            /HTTP 401 - The signer and the actor do not match\./
          )
        end
      end

      context 'when the remote server times out the request' do
        let(:status) { 408 }
        let(:body) { 'Request Timeout' }

        it 'treats the failure as temporary' do
          expect do
            described_class.send(:post_to_inbox, inbox_url: distant_target_actor.inbox_url, message: '{}', from: local_actor)
          end.to raise_error(
            Fedipub::TemporaryDeliveryError,
            /HTTP 408 - Request Timeout/
          )
        end
      end

      context 'when the inbox redirects' do
        let(:status) { 301 }
        let(:headers) { { 'Location' => 'https://elsewhere.example/inbox' } }

        it 'treats the failure as permanent, since signed POSTs are not redirected' do
          expect do
            described_class.send(:post_to_inbox, inbox_url: distant_target_actor.inbox_url, message: '{}', from: local_actor)
          end.to raise_error(
            Fedipub::PermanentDeliveryError,
            %r{HTTP 301 - redirected to https://elsewhere.example/inbox}
          )
        end
      end

      context 'when the remote server returns a 5xx error' do
        let(:status) { 503 }
        let(:body) { 'maintenance' }

        it 'treats the failure as temporary' do
          expect do
            described_class.send(:post_to_inbox, inbox_url: distant_target_actor.inbox_url, message: '{}', from: local_actor)
          end.to raise_error(
            Fedipub::TemporaryDeliveryError,
            /HTTP 503 - maintenance/
          )
        end
      end
    end

    describe '.deliver_to_inbox' do
      let(:fake_entity) { FakeEntity.new('https://example.com/objects/1') }
      let(:fake_activity) do
        FakeActivity.new(
          id:     1,
          actor:  local_actor,
          to:     [distant_target_actor.federated_url],
          action: 'Create',
          entity: fake_entity
        )
      end

      it 'refuses to send a Create activity when the serialized object is missing' do
        allow(Fedipub::Server::ActivityResource).to receive(:new)
          .and_return(instance_double(Fedipub::Server::ActivityResource, serializable_hash: { id: 'https://example.com/activities/1', type: 'Create', actor: local_actor.federated_url }))
        allow(described_class).to receive(:post_to_inbox)

        expect do
          described_class.deliver_to_inbox(fake_activity, distant_target_actor.inbox_url)
        end.to raise_error(Fedipub::InvalidDeliveryPayloadError, /missing object/)

        expect(described_class).not_to have_received(:post_to_inbox)
      end

      it 'refuses to send an Update activity when object.id is missing' do
        invalid_update = FakeActivity.new(
          id:     1,
          actor:  local_actor,
          to:     [distant_target_actor.federated_url],
          action: 'Update',
          entity: fake_entity
        )

        allow(Fedipub::Server::ActivityResource).to receive(:new)
          .and_return(instance_double(Fedipub::Server::ActivityResource, serializable_hash: {
                                        id:     'https://example.com/activities/1',
                                        type:   'Update',
                                        actor:  local_actor.federated_url,
                                        object: { type: 'Note', id: nil },
                                      }))
        allow(described_class).to receive(:post_to_inbox)

        expect do
          described_class.deliver_to_inbox(invalid_update, distant_target_actor.inbox_url)
        end.to raise_error(Fedipub::InvalidDeliveryPayloadError, /missing object\.id for Update/)

        expect(described_class).not_to have_received(:post_to_inbox)
      end
    end
  end
end
