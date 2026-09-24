require 'rails_helper'
require 'fediverse/notifier'

module Fediverse
  FakeEntity = Struct.new :federated_url
  FakeActivity = Struct.new :id, :actor, :recipients, :action, :entity, :to, :cc, :result, :instrument, keyword_init: true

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

        it 'calls post_to_inbox for each recipient' do
          allow(Fedipub::Utils::JsonRequest).to receive(:post)
          described_class.post_to_inboxes(fake_activity)
          expect(Fedipub::Utils::JsonRequest).to have_received(:post).with(hash_including(url: distant_target_actor.inbox_url)).once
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

        it 'delivers to first actor' do
          inboxes = described_class.send :inboxes_for, fake_activity
          expect(inboxes).to include(actors[0].inbox_url)
        end

        it 'delivers to second actor' do
          inboxes = described_class.send :inboxes_for, fake_activity
          expect(inboxes).to include(actors[1].inbox_url)
        end

        it 'delivers to actor without shared inbox' do
          inboxes = described_class.send :inboxes_for, fake_activity
          expect(inboxes).to include('https://example.com/actor/1/inbox')
        end

        it 'delivers to actor on different server' do
          inboxes = described_class.send :inboxes_for, fake_activity
          expect(inboxes).to include(actors[3].inbox_url)
        end

        it 'calls post_to_inbox for each delivery' do
          allow(Fedipub::Utils::JsonRequest).to receive(:post)
          described_class.post_to_inboxes(fake_activity)
          expect(Fedipub::Utils::JsonRequest).to have_received(:post).exactly(4).times
        end
      end

      context 'when notifying a follower collection' do
        let(:fake_entity) { FakeEntity.new('some_url') }
        let(:fake_activity) { FakeActivity.new(id: 1, actor: local_actor, to: [Fediverse::Collection::PUBLIC], cc: ['https://activitypub.academy/users/begusla_laddaciul/followers'], action: 'Create', entity: fake_entity) }

        before do
          FactoryBot.create :following, actor: distant_target_actor, target_actor: local_actor
        end

        it 'calls post_to_inbox for each recipient' do
          VCR.use_cassette('fediverse/notifier/get_collection_200') do
            allow(Fedipub::Utils::JsonRequest).to receive(:post)
            described_class.post_to_inboxes(fake_activity)
            expect(Fedipub::Utils::JsonRequest).to have_received(:post).with(hash_including(url: 'https://3dp.chat/users/manyfold/inbox')).once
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
    end
  end
end
